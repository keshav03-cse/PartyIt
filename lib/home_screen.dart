import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:partyit/party_details_screen.dart';
import 'package:partyit/party_model.dart';
import 'package:partyit/recommended_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_state.dart';
import 'attended_parties_screen.dart';
import 'create_party_screen.dart';
import 'filter_model.dart';
import 'firestore_service.dart';
import 'main.dart';
import 'music_service.dart';
import 'party_widgets.dart';

class HomeScreen extends StatefulWidget {
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  List<String> _citySuggestions = [];
  bool _showSuggestions = false;
  PartyFilter _filter = PartyFilter();
  final FirestoreService _fs = FirestoreService();
  final TextEditingController _cityCtrl = TextEditingController();
  bool isFiltered = false;
  late Future<List<PartyModel>> _recommendedFuture;

  late AnimationController _fabCtrl;
  late AnimationController _headerCtrl;
  late Animation<double> _fabScale;
  late Animation<double> _headerFade;
  late Animation<Offset> _headerSlide;
  bool _showDrawerHint = false;

  late AnimationController _drawerHintCtrl;
  late Animation<double> _pulseAnim;
  // bool _showDrawerHint = true;

  GoogleMapController? _mapController;
  LatLng? _center;
  GeoPoint? _centerGeo;
  String? _city;
  bool _isLoading = true;

  String darkPurpleMapStyle = '''
[
  {"elementType":"geometry","stylers":[{"color":"#1a0f2e"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#bb86fc"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#000000"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#311b92"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#4527a0"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#4a148c"}]},
  {"featureType":"poi","elementType":"geometry","stylers":[{"color":"#2c1259"}]},
  {"featureType":"transit","elementType":"geometry","stylers":[{"color":"#5e35b1"}]}
]
''';



  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _center == null) {
      _loadGPS();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);



    _drawerHintCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 0.9, end: 1.1).animate(
      CurvedAnimation(parent: _drawerHintCtrl, curve: Curves.easeInOut),
    );
    _initDrawerHint();



    _fabCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _headerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _fabScale = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _fabCtrl, curve: Curves.elasticOut),
    );
    _headerFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _headerCtrl, curve: Curves.easeIn),
    );
    _headerSlide = Tween<Offset>(
      begin: const Offset(0, -0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _headerCtrl, curve: Curves.easeOut));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadGPS();
    });
    final user = Provider.of<AppState>(context, listen: false).currentUser!;
    _recommendedFuture = FirestoreService().getRecommendedParties(user);
  }

  Future<void> _initDrawerHint() async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool('hasSeenMenuHint') ?? false;

    if (!seen && mounted) {
      setState(() {
        _showDrawerHint = true; // show permanently until first tap
      });
    }
  }

  Future<void> _handleDrawerTap(BuildContext ctx) async {
    if (_showDrawerHint) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('hasSeenMenuHint', true);

      setState(() {
        _showDrawerHint = false; // permanently hide after first tap
      });
    }

    Scaffold.of(ctx).openDrawer();
  }

  @override
  void dispose() {
    _cityCtrl.dispose();
    _mapController?.dispose();
    _fabCtrl.dispose();
    _headerCtrl.dispose();
    _drawerHintCtrl.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _fetchCitySuggestions(String input) async {
    input = input.toLowerCase().trim();
    if (input.isEmpty) {
      setState(() {
        _citySuggestions = [];
        _showSuggestions = false;
      });
      return;
    }

    final snap = await FirebaseFirestore.instance
        .collection('parties')
        .where('city', isGreaterThanOrEqualTo: input)
        .where('city', isLessThan: '$input\uf8ff')
        .limit(6)
        .get();

    final cities =
    snap.docs.map((d) => d['city'] as String).toSet().toList();

    if (mounted) {
      setState(() {
        _citySuggestions = cities;
        _showSuggestions = cities.isNotEmpty;
      });
    }
  }

  Future<void> _loadGPS() async {
    setState(() => _isLoading = true);

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await Geolocator.openLocationSettings();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception("Location permission denied");
        }
      }
      if (permission == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
        throw Exception("Location permanently denied");
      }

      final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      final gp = GeoPoint(pos.latitude, pos.longitude);

      setState(() {
        _center = LatLng(pos.latitude, pos.longitude);
        _centerGeo = gp;
        _city = null;
        _isLoading = false;
      });
      _headerCtrl.forward();
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Location error: $e")));
      }
    }
  }

  Future<void> _searchCity(String city) async {
    city = city.toLowerCase().trim();
    if (city.isEmpty) return;

    setState(() {
      _filter = PartyFilter();
      isFiltered = false;
    });
    _fs.resetFilters();
    setState(() => _isLoading = true);

    try {
      final snap = await FirebaseFirestore.instance
          .collection('parties')
          .where('city', isEqualTo: city)
          .limit(1)
          .get();

      if (snap.docs.isEmpty) {
        setState(() => _isLoading = false);
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('No parties in $city')));
        }
        return;
      }

      final gp = snap.docs.first['location'] as GeoPoint;

      setState(() {
        _city = city;
        _centerGeo = gp;
        _center = LatLng(gp.latitude, gp.longitude);
        _isLoading = false;
      });

      await Future.delayed(const Duration(milliseconds: 600));
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(_center!, 12));
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _openFilterSheet() {
    DateTime? selectedDate = _filter.date;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        String? entryType = _filter.entryType;
        double min = _filter.minPrice ?? 0;
        double max = _filter.maxPrice ?? 5000;

        return StatefulBuilder(
          builder: (c, setStateSheet) {
            return Container(
              decoration: const BoxDecoration(
                color: PartyTheme.bgCard,
                borderRadius:
                BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(
                  top: BorderSide(color: PartyTheme.border),
                ),
              ),
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: PartyTheme.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Filter Parties',
                    style: TextStyle(
                      fontFamily: 'Rajdhani',
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: PartyTheme.textPrimary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Entry type
                  const Text('Entry Type',
                      style: TextStyle(
                          color: PartyTheme.textSecondary, fontSize: 13)),
                  const SizedBox(height: 10),
                  Row(
                    children: ['Free', 'Paid', null].map((e) {
                      final label = e ?? 'All';
                      final selected = entryType == e;
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: GestureDetector(
                          onTap: () =>
                              setStateSheet(() => entryType = e),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 800),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: selected
                                  ? PartyTheme.purple.withOpacity(0.2)
                                  : PartyTheme.bgElevated,
                              border: Border.all(
                                color: selected
                                    ? PartyTheme.purple
                                    : PartyTheme.border,
                              ),
                            ),
                            child: Text(
                              label,
                              style: TextStyle(
                                color: selected
                                    ? PartyTheme.purpleLight
                                    : PartyTheme.textSecondary,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  if (entryType == 'Paid') ...[
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Price Range',
                            style: TextStyle(
                                color: PartyTheme.textSecondary,
                                fontSize: 13)),
                        Text(
                          '₹${min.toInt()} – ₹${max.toInt()}',
                          style: const TextStyle(
                            color: PartyTheme.purpleLight,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderThemeData(
                        trackHeight: 4,
                        activeTrackColor: PartyTheme.purple,
                        inactiveTrackColor: PartyTheme.border,
                        thumbColor: PartyTheme.purple,
                        overlayColor: PartyTheme.purple.withOpacity(0.2),
                        rangeThumbShape:
                        const RoundRangeSliderThumbShape(
                            enabledThumbRadius: 10),
                      ),
                      child: RangeSlider(
                        min: 0,
                        max: 5000,
                        divisions: 100,
                        values: RangeValues(min, max),
                        onChanged: (v) =>
                            setStateSheet(() {
                              min = v.start;
                              max = v.end;
                            }),
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Date
                  GestureDetector(
                    onTap: () async {
                      final d = await showDatePicker(
                        context: context,
                        firstDate: DateTime.now(),
                        lastDate:
                        DateTime.now().add(const Duration(days: 365)),
                        initialDate: selectedDate ?? DateTime.now(),
                        builder: (context, child) {
                          return Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.dark(
                                primary: PartyTheme.purple,
                                surface: PartyTheme.bgElevated,
                              ),
                            ),
                            child: child!,
                          );
                        },
                      );
                      if (d != null) setStateSheet(() => selectedDate = d);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: PartyTheme.bgElevated,
                        border: Border.all(color: PartyTheme.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today,
                              color: PartyTheme.textSecondary, size: 18),
                          const SizedBox(width: 10),
                          Text(
                            selectedDate == null
                                ? 'Any date'
                                : '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}',
                            style: const TextStyle(
                                color: PartyTheme.textPrimary),
                          ),
                          const Spacer(),
                          const Icon(Icons.chevron_right,
                              color: PartyTheme.textMuted, size: 18),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() {
                              _filter = PartyFilter();
                              isFiltered = false;
                            });
                            _fs.resetFilters();
                            Navigator.pop(context);
                          },
                          style: OutlinedButton.styleFrom(
                            side:
                            const BorderSide(color: PartyTheme.border),
                            padding:
                            const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Clear',
                              style: TextStyle(color: PartyTheme.textSecondary)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: NeonButton(
                          label: 'Apply',
                          onPressed: () {
                            setState(() {
                              _filter = PartyFilter(
                                entryType: entryType,
                                minPrice:
                                entryType == 'Paid' ? min : null,
                                maxPrice:
                                entryType == 'Paid' ? max : null,
                                date: selectedDate,
                              );
                              isFiltered = true;
                            });
                            _fs.setFilters(_filter);
                            Navigator.pop(context);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Set<Marker> _markers(List<PartyModel> list) {
    return list.map((p) {
      return Marker(
        markerId: MarkerId(p.id),
        position: LatLng(p.location.latitude, p.location.longitude),
        infoWindow: InfoWindow(title: p.title, snippet: p.city),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => PartyDetailsScreen(partyId: p.id)),
        ),
      );
    }).toSet();
  }

  Widget _buildRecommended() {
    return FutureBuilder<List<PartyModel>>(
      future: _recommendedFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return SizedBox(
            height: 200,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 3,
              itemBuilder: (_, i) => Container(
                width: 250,
                margin: const EdgeInsets.all(8),
                child: const ShimmerBox(height: 250, radius: 16),
              ),
            ),
          );
        }

        final list = snapshot.data!.take(7).toList();
        if (list.isEmpty) return const SizedBox();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: '✨ For You',
              actionLabel: 'See All',
              onAction: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => RecommendedScreen()),
                );
              },
            ),
            SizedBox(
              height: 200,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(left: 16),
                itemCount: list.length,
                itemBuilder: (c, i) {
                  final p = list[i];
                  return AnimatedListItem(
                    index: i,
                    child: GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              PartyDetailsScreen(partyId: p.id),
                        ),
                      ),
                      child: Container(
                        width: 170,
                        margin: const EdgeInsets.only(right: 12, bottom: 8, top: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: PartyTheme.bgCard,
                          border: Border.all(color: PartyTheme.border),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 24,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(16)),
                              child: p.gallery.isNotEmpty
                                  ? Image.network(
                                p.gallery[0],
                                height: 80,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    Container(
                                      height: 80,
                                      color: PartyTheme.bgElevated,
                                      child: const Icon(Icons.image,
                                          size: 40,
                                          color: PartyTheme.textMuted),
                                    ),
                              )
                                  : Container(
                                height: 80,
                                color: PartyTheme.bgElevated,
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: 'Rajdhani',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: PartyTheme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      p.city,
                                      style: const TextStyle(
                                        fontFamily: 'Rajdhani',
                                        fontSize: 11,
                                        color: PartyTheme.textSecondary,
                                      ),
                                    ),
                                    // const Spacer(),
                                    SizedBox(height: 10,),
                                    Row(
                                      mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                      children: [
                                        Container(
                                          padding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            borderRadius:
                                            BorderRadius.circular(6),
                                            color:
                                            Colors.green.withOpacity(0.15),
                                            border: Border.all(
                                                color: Colors.green
                                                    .withOpacity(0.4)),
                                          ),
                                          child: Text(
                                            p.entryType == 'Free'
                                                ? 'FREE'
                                                : '₹${p.price.toInt()}',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: p.entryType == 'Free'
                                                  ? Colors.green
                                                  : PartyTheme.gold,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        if (p.reasons.isNotEmpty)
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: p.reasons.map((reason) {
                                              return Text(
                                                reason, // no replaceAll
                                                style: const TextStyle(
                                                  fontSize: 9,
                                                  color: PartyTheme.purpleLight,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              );
                                            }).toList(),
                                          ),

                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPartyTile(PartyModel p, int index) {
    return AnimatedListItem(
      index: index,
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => PartyDetailsScreen(partyId: p.id)),
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: PartyTheme.bgCard,
            border: Border.all(color: PartyTheme.border),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: p.gallery.isNotEmpty
                    ? Image.network(
                  p.gallery[0],
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 60,
                    height: 60,
                    color: PartyTheme.bgElevated,
                    child: const Icon(Icons.image,
                        color: PartyTheme.textMuted),
                  ),
                )
                    : Container(
                  width: 60,
                  height: 60,
                  color: PartyTheme.bgElevated,
                  child: const Icon(Icons.celebration,
                      color: PartyTheme.purple),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Rajdhani',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: PartyTheme.textPrimary,
                      ),
                    ),
                    Text(
                      p.city,
                      style: const TextStyle(
                          fontSize: 12, color: PartyTheme.textSecondary),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (p.tags.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: PartyTheme.purple.withOpacity(0.15),
                            ),
                            child: Text(
                              p.tags.first,
                              style: const TextStyle(
                                fontSize: 10,
                                color: PartyTheme.purpleLight,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Icon(Icons.people_outline,
                            size: 12, color: PartyTheme.textMuted),
                        const SizedBox(width: 3),
                        Text(
                          '${p.guestLimit} slots',
                          style: const TextStyle(
                              fontSize: 10, color: PartyTheme.textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      gradient: LinearGradient(
                        colors: p.entryType == 'Free'
                            ? [
                          Colors.green.withOpacity(0.2),
                          Colors.green.withOpacity(0.1),
                        ]
                            : [
                          PartyTheme.gold.withOpacity(0.2),
                          PartyTheme.gold.withOpacity(0.1),
                        ],
                      ),
                    ),
                    child: Text(
                      p.entryType == 'Free' ? 'FREE' : '₹${p.price.toInt()}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: p.entryType == 'Free'
                            ? Colors.green
                            : PartyTheme.gold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Icon(Icons.chevron_right,
                      color: PartyTheme.textMuted, size: 18),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer(AppState appState) {
    return Drawer(
      backgroundColor: PartyTheme.bgCard,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [PartyTheme.purple, PartyTheme.pink],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border:
                      Border.all(color: Colors.white.withOpacity(0.5), width: 2),
                      image: appState.currentUser?.photoUrl != null
                          ? DecorationImage(
                          image: NetworkImage(
                              appState.currentUser!.photoUrl!),
                          fit: BoxFit.cover)
                          : null,
                    ),
                    child: appState.currentUser?.photoUrl == null
                        ? const Icon(Icons.person,
                        color: Colors.white, size: 28)
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appState.currentUser?.name ?? 'Party Animal',
                          style: const TextStyle(
                            fontFamily: 'Rajdhani',
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          appState.currentUser?.phone ?? '',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            ...[
              _DrawerItem(
                icon: Icons.celebration_rounded,
                label: 'Join Requests',
                onTap: () => Navigator.pushNamed(context, '/my'),
              ),
              _DrawerItem(
                icon: Icons.message_rounded,
                label: 'Messages',
                onTap: () => Navigator.pushNamed(context, '/messages'),
              ),
              _DrawerItem(
                icon: Icons.person_rounded,
                label: 'Profile',
                onTap: () => Navigator.pushNamed(context, '/profile'),
              ),
              _DrawerItem(
                icon: Icons.history_rounded,
                label: 'Attended Parties',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AttendedPartiesScreen(
                          uid: appState.currentUser!.uid),
                    ),
                  );
                },
              ),
            ].map((item) => item),

            Divider(),

            ListTile(
              leading: Icon(Icons.music_note),
              title: Text("Now Playing"),
              subtitle: Text(MusicService().currentSong),
            ),

            ListTile(
              leading: Icon(
                MusicService().isPlaying ? Icons.pause : Icons.play_arrow,
              ),
              title: Text(
                MusicService().isPlaying ? "Pause Music" : "Resume Music",
              ),
              onTap: () async {
                if (MusicService().isPlaying) {
                  await MusicService().stop();
                } else {
                  await MusicService().resume();
                }
                (context as Element).markNeedsBuild();
              },
            ),

            ListTile(
              leading: Icon(Icons.skip_next),
              title: Text("Next Song"),
              onTap: () async {
                await MusicService().playNext();
                (context as Element).markNeedsBuild();
              },
            ),

            const Spacer(),
            const Divider(color: PartyTheme.border),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.local_fire_department,
                      color: PartyTheme.pink, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'PartyIt v1.0',
                    style: const TextStyle(
                        color: PartyTheme.textMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    if (_isLoading || _center == null || _centerGeo == null) {
      return Scaffold(
        backgroundColor: PartyTheme.bg,
        appBar: AppBar(title: const Text('PARTYIT')),
        drawer: _buildDrawer(appState),
        body: const PartyLoadingWidget(),
      );
    }

    return Scaffold(
      backgroundColor: PartyTheme.bg,
      drawer: _buildDrawer(appState),
      floatingActionButton: ScaleTransition(
        scale: _fabScale,
        child: FloatingActionButton.extended(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => CreatePartyScreen()),
          ),
          backgroundColor: PartyTheme.purple,
          elevation: 8,
          icon: const Icon(Icons.add_rounded, color: Colors.white),
          label: const Text(
            'HOST PARTY',
            style: TextStyle(
              fontFamily: 'Rajdhani',
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: Colors.white,
            ),
          ),
        ),
      ),
      body: SafeArea(
        bottom: true,
        child: Column(
          children: [
            // Custom app bar with search
            FadeTransition(
              opacity: _headerFade,
              child: SlideTransition(
                position: _headerSlide,
                child: Container(
                  color: PartyTheme.bg,
                  padding: EdgeInsets.only(
                    top: 10,
                    left: 16,
                    right: 16,
                    bottom: 12,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Builder(
                            builder: (ctx) => GestureDetector(
                              onTap: () => _handleDrawerTap(ctx),
                              child: Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.center,
                                children: [
                                  // ✨ Pulsing Glow Ring
                                  if (_showDrawerHint)
                                    AnimatedBuilder(
                                      animation: _pulseAnim,
                                      child: Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: PartyTheme.purple.withOpacity(0.6),
                                            width: 2,
                                          ),
                                        ),
                                      ),
                                      builder: (context, child) {
                                        return Transform.scale(
                                          scale: _pulseAnim.value,
                                          child: child,
                                        );
                                      },
                                    ),

                                  // 👤 Actual Profile Avatar
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: PartyTheme.bgElevated,
                                      border: Border.all(color: PartyTheme.border),
                                      image: appState.currentUser?.photoUrl != null
                                          ? DecorationImage(
                                        image: NetworkImage(
                                            appState.currentUser!.photoUrl!),
                                        fit: BoxFit.cover,
                                      )
                                          : null,
                                    ),
                                    child: appState.currentUser?.photoUrl == null
                                        ? const Icon(Icons.person,
                                        size: 20,
                                        color: PartyTheme.textSecondary)
                                        : null,
                                  ),

                                  // 🧠 Hint Text (floating above avatar)
                                  if (_showDrawerHint)
                                    Positioned(
                                      top: -22,
                                      child: FadeTransition(
                                        opacity: _drawerHintCtrl,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: PartyTheme.purple.withOpacity(0.9),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: const Text(
                                            'Tap for menu',
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const ShaderMask(
                            blendMode: BlendMode.srcIn,
                            shaderCallback: _purpleToPickShader,
                            child: Text(
                              'PARTYIT',
                              style: TextStyle(
                                fontFamily: 'Rajdhani',
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 4,
                              ),
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: _openFilterSheet,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: isFiltered
                                    ? PartyTheme.purple.withOpacity(0.2)
                                    : PartyTheme.bgElevated,
                                border: Border.all(
                                  color: isFiltered
                                      ? PartyTheme.purple
                                      : PartyTheme.border,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.tune_rounded,
                                    color: isFiltered
                                        ? PartyTheme.purple
                                        : PartyTheme.textSecondary,
                                    size: 18,
                                  ),
                                  if (isFiltered) ...[
                                    const SizedBox(width: 4),
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: PartyTheme.pink,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Search bar
                      Column(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: PartyTheme.bgElevated,
                              border: Border.all(color: PartyTheme.border),
                            ),
                            child: TextField(
                              controller: _cityCtrl,
                              textCapitalization: TextCapitalization.words,
                              onChanged: _fetchCitySuggestions,
                              onSubmitted: (v) {
                                _showSuggestions = false;
                                _searchCity(v);
                              },
                              style: const TextStyle(
                                  color: PartyTheme.textPrimary),
                              decoration: InputDecoration(
                                hintText: 'Search city for parties...',
                                prefixIcon: const Icon(Icons.search_rounded,
                                    color: PartyTheme.textSecondary, size: 20),
                                suffixIcon: _city != null
                                    ? IconButton(
                                  icon: const Icon(Icons.close_rounded,
                                      color: PartyTheme.textSecondary,
                                      size: 18),
                                  onPressed: () {
                                    _cityCtrl.clear();
                                    setState(() {
                                      _filter = PartyFilter();
                                      _showSuggestions = false;
                                      _citySuggestions.clear();
                                      _city = null;
                                    });
                                    _fs.resetFilters();
                                    _loadGPS();
                                  },
                                )
                                    : null,
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                    vertical: 14),
                                filled: false,
                              ),
                            ),
                          ),
                          if (_showSuggestions)
                            Container(
                              margin: const EdgeInsets.only(top: 4),
                              decoration: BoxDecoration(
                                color: PartyTheme.bgCard,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: PartyTheme.border),
                              ),
                              child: Column(
                                children: _citySuggestions.map((city) {
                                  return ListTile(
                                    dense: true,
                                    leading: const Icon(Icons.location_on,
                                        color: PartyTheme.purple, size: 16),
                                    title: Text(
                                      city.toUpperCase(),
                                      style: const TextStyle(
                                        color: PartyTheme.textPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    onTap: () {
                                      _cityCtrl.text = city;
                                      setState(() {
                                        _showSuggestions = false;
                                        _citySuggestions.clear();
                                      });
                                      _searchCity(city);
                                    },
                                  );
                                }).toList(),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Map + list
            Expanded(
              child: StreamBuilder<List<PartyModel>>(
                key: ValueKey(
                  '${_centerGeo!.latitude}-${_centerGeo!.longitude}-$_city-${_filter.hashCode}',
                ),
                stream: _fs.streamParties(
                  center: _centerGeo!,
                  city: _city,
                  filter: _filter,
                ),
                builder: (context, snap) {
                  if (!snap.hasData) {
                    return const PartyLoadingWidget();
                  }

                  final list = snap.data!;
                  final h = MediaQuery.of(context).size.height;

                  return Stack(
                    children: [
                      // Map
                      Column(
                        children: [
                          SizedBox(
                            height: h * 0.3,
                            child: ClipRRect(
                              child: GoogleMap(
                                initialCameraPosition: CameraPosition(
                                  target: _center!,
                                  zoom: 12,
                                ),
                                onMapCreated: (c) {
                                  _mapController = c;
                                  _mapController?.setMapStyle(darkPurpleMapStyle);
                                },

                                myLocationEnabled: true,
                                markers: _markers(list),
                                mapType: MapType.normal,
                                compassEnabled: false,
                                zoomControlsEnabled: false,
                              ),
                            ),
                          ),
                          Expanded(child: Container(color: Colors.transparent)),
                        ],
                      ),

                      // Sliding panel
                      DraggableScrollableSheet(
                        initialChildSize: 0.7,
                        minChildSize: 0.7,
                        maxChildSize: 1.0,
                        snap: true,
                        builder: (context, scrollController) {
                          return Container(
                            decoration: const BoxDecoration(
                              color: PartyTheme.bg,
                              borderRadius:
                              BorderRadius.vertical(top: Radius.circular(24)),
                              border: Border(
                                top: BorderSide(color: PartyTheme.border),
                              ),
                            ),
                            child: ListView(
                              controller: scrollController,
                              padding: const EdgeInsets.only(bottom: 100),
                              children: [
                                // Drag handle
                                Center(
                                  child: Container(
                                    margin: const EdgeInsets.only( bottom: 16),
                                    height: 4,
                                    width: 40,
                                    decoration: BoxDecoration(
                                      color: PartyTheme.border,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ),

                                if (!isFiltered) _buildRecommended(),

                                SectionHeader(
                                  title: '🎉 Nearby Parties',
                                ),

                                if (list.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.all(40),
                                    child: Column(
                                      children: [
                                        Text('🎈', style: TextStyle(fontSize: 48)),
                                        SizedBox(height: 16),
                                        Text(
                                          'No parties found nearby',
                                          style: TextStyle(
                                            fontFamily: 'Rajdhani',
                                            fontSize: 20,
                                            color: PartyTheme.textSecondary,
                                          ),
                                        ),
                                        Text(
                                          'Be the first to host one!',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: PartyTheme.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  ...list.asMap().entries.map(
                                          (e) => _buildPartyTile(e.value, e.key)),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Shader _purpleToPickShader(Rect bounds) =>
      const LinearGradient(
        colors: [PartyTheme.purple, PartyTheme.pink],
      ).createShader(bounds);
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: PartyTheme.bgElevated,
        ),
        child: Icon(icon, color: PartyTheme.purpleLight, size: 20),
      ),
      title: Text(
        label,
        style: const TextStyle(
          color: PartyTheme.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: const Icon(Icons.chevron_right,
          color: PartyTheme.textMuted, size: 18),
      onTap: onTap,
    );
  }
}
