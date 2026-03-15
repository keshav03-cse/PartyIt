import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../app_state.dart';
import '../firestore_service.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'ai_tags.dart';
import 'creating_party_screen.dart';
import 'map_picker_screen.dart';
import 'main.dart';
import 'party_widgets.dart';

class CreatePartyScreen extends StatefulWidget {
  @override
  _CreatePartyScreenState createState() => _CreatePartyScreenState();
}

class _CreatePartyScreenState extends State<CreatePartyScreen>
    with SingleTickerProviderStateMixin {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _ruleCtrl = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  List<File> _images = [];
  final picker = ImagePicker();
  List<String> _tags = [];
  DateTime? _dateTime;
  int _limit = 20;
  String _entry = 'Free';
  double _price = 0;
  List<String> _rules = [];
  bool _loading = false;
  LatLng? selectedLatLng;
  List<String> _activeRuleSuggestions = [];
  final TextEditingController _priceController = TextEditingController();

  late AnimationController _animCtrl;
  late Animation<double> _fade;

  final List<String> _generalRuleSuggestions = [
    "Payment at the start",
    "No pets allowed",
    "No misbehaving with anyone",
    "Couples preferred",
    "ID proof required",
    "Follow host instructions",
    "Entry only after confirmation",
    "Respect personal boundaries",
    "No Smoking"
  ];

  final Map<String, List<String>> _tagBasedRules = {
    "Alcohol": ["Drink responsibly", "21+ only", "No forcing anyone to drink"],
    "Strict No Alcohol": [
      "Alcohol strictly prohibited",
      "Anyone carrying alcohol will be denied entry",
    ],
    "House Party": [
      "Respect neighbors",
      "No loud music after 11 PM",
      "No property damage",
    ],
    "Pool": [
      "Swimwear compulsory",
      "No pushing in pool",
      "Dry off before entering house",
    ],
    "Rooftop": ["No leaning over edges", "No glass bottles allowed"],
    "Couple Friendly": [
      "Respect personal boundaries",
      "No misbehaving with couples",
    ],
    "DJ": ["Song requests limited", "No touching DJ equipment"],
    "Food": ["Food will be served till 10 PM", "No wastage of food"],
    "Games": ["Play fair", "No aggressive behavior"],
    "College": ["Valid college ID required"],
    "Birthday": ["Surprise entry coordination required"],
  };

  @override
  void initState() {
    super.initState();
    _updateRuleSuggestions();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();
    _fade = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeIn));
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _title.dispose();
    _desc.dispose();
    _ruleCtrl.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final picked = await picker.pickMultiImage(imageQuality: 70);
    if (picked != null) {
      setState(() {
        _images = picked.map((e) => File(e.path)).toList();
      });
    }
  }

  bool _validate() {
    return _title.text.trim().isNotEmpty &&
        _desc.text.trim().isNotEmpty &&
        _dateTime != null &&
        selectedLatLng != null &&
        _addressController.text.trim().isNotEmpty &&
        _cityController.text.trim().isNotEmpty &&
        _rules.isNotEmpty &&
        _images.isNotEmpty &&
        (_entry != 'Paid' || _price > 0);
  }

  Future<List<String>> _uploadGallery(String partyId) async {
    List<String> urls = [];
    for (var img in _images) {
      final ref = FirebaseStorage.instance.ref(
        'party_images/$partyId/${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await ref.putFile(img);
      urls.add(await ref.getDownloadURL());
    }
    return urls;
  }

  Future<Position> _getLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) throw Exception('Location services disabled');
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permission permanently denied');
    }
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  Future<void> _submit() async {
    // final appState = Provider.of<AppState>(context, listen: false);

    if (!_validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields before creating the party'),
        ),
      );
      return;
    }

    final confirmed = await showPartyConfirmDialog(
      context,
      title: 'Create Party?',
      message:
          'Your party "${_title.text}" will be visible to everyone nearby. Ready to host?',
      confirmLabel: 'Create Party',
      icon: Icons.celebration_rounded,
    );

    if (!confirmed) return;

    final partyData = {
      'title': _title.text.trim(),
      'description': _desc.text.trim(),
      'location': GeoPoint(selectedLatLng!.latitude, selectedLatLng!.longitude),
      'dateTime': Timestamp.fromDate(_dateTime!),
      'entryType': _entry,
      'price': _entry == 'Paid' ? _price : 0,
      'guestLimit': _limit,
      'rules': _rules,
      'address': _addressController.text.trim(),
      'city': _cityController.text.toLowerCase().trim(),
      'tags': _tags,
    };

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CreatingPartyScreen(partyData: partyData, images: _images),
      ),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('🎉 Party created successfully!')),
      );
      Navigator.pop(context); // auto go back
    } else if (result == false && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to create party')));
    }
  }

  void _updateRuleSuggestions() {
    Set<String> newSuggestions = {};

    // ✅ Always add general rules first
    newSuggestions.addAll(_generalRuleSuggestions);

    // ✅ Add tag-based rules
    for (var tag in _tags) {
      if (_tagBasedRules.containsKey(tag)) {
        newSuggestions.addAll(_tagBasedRules[tag]!);
      }
    }

    // 🔥 Conflict Handling
    if (_tags.contains("Strict No Alcohol")) {
      newSuggestions.removeWhere(
        (rule) =>
            rule.toLowerCase().contains("drink") ||
            rule.toLowerCase().contains("21+"),
      );
    }

    setState(() {
      _activeRuleSuggestions = newSuggestions
          .where((rule) => !_rules.contains(rule))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PartyTheme.bg,
      appBar: AppBar(
        title: const Text('HOST A PARTY'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        top: true,
        bottom: true,
        child: FadeTransition(
          opacity: _fade,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionLabel('Party Details'),
                const SizedBox(height: 12),

                _buildField(
                  controller: _title,
                  label: 'Party Title',
                  hint: 'Give it a vibe 🔥',
                  capitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 12),

                _buildField(
                  controller: _desc,
                  label: 'Description',
                  hint: 'What\'s the scene?',
                  maxLines: 3,
                  capitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 20),

                _sectionLabel('Date & Time'),
                const SizedBox(height: 12),

                GestureDetector(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now().add(const Duration(days: 1)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                      builder: (ctx, child) => Theme(
                        data: Theme.of(ctx).copyWith(
                          colorScheme: const ColorScheme.dark(
                            primary: PartyTheme.purple,
                            surface: PartyTheme.bgElevated,
                          ),
                        ),
                        child: child!,
                      ),
                    );
                    if (d != null) {
                      final t = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.now(),
                        builder: (ctx, child) => Theme(
                          data: Theme.of(ctx).copyWith(
                            colorScheme: const ColorScheme.dark(
                              primary: PartyTheme.purple,
                              surface: PartyTheme.bgElevated,
                            ),
                          ),
                          child: child!,
                        ),
                      );
                      if (t != null) {
                        setState(
                          () => _dateTime = DateTime(
                            d.year,
                            d.month,
                            d.day,
                            t.hour,
                            t.minute,
                          ),
                        );
                      }
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: PartyTheme.bgElevated,
                      border: Border.all(
                        color: _dateTime != null
                            ? PartyTheme.purple
                            : PartyTheme.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          color: _dateTime != null
                              ? PartyTheme.purple
                              : PartyTheme.textSecondary,
                          size: 18,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          _dateTime == null
                              ? 'Pick date & time'
                              : '${_dateTime!.day}/${_dateTime!.month}/${_dateTime!.year}  ${_dateTime!.hour.toString().padLeft(2, '0')}:${_dateTime!.minute.toString().padLeft(2, '0')}',
                          style: TextStyle(
                            color: _dateTime != null
                                ? PartyTheme.textPrimary
                                : PartyTheme.textMuted,
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.chevron_right,
                          color: PartyTheme.textMuted,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                _sectionLabel('Entry'),
                const SizedBox(height: 12),

                Row(
                  children: ['Free', 'Paid'].map((e) {
                    final selected = _entry == e;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _entry = e;
                          if (_entry == 'Free') {
                            _price = 0;
                            _priceController.clear();
                          }
                          ;
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 500),
                          margin: EdgeInsets.only(
                            right: e == 'Free' ? 6 : 0,
                            left: e == 'Paid' ? 6 : 0,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: selected
                                ? const LinearGradient(
                                    colors: [
                                      PartyTheme.purple,
                                      PartyTheme.purpleGlow,
                                    ],
                                  )
                                : null,
                            color: selected ? null : PartyTheme.bgElevated,
                            border: Border.all(
                              color: selected
                                  ? PartyTheme.purple
                                  : PartyTheme.border,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              e,
                              style: TextStyle(
                                fontFamily: 'Rajdhani',
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? Colors.white
                                    : PartyTheme.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                if (_entry == 'Paid') ...[
                  const SizedBox(height: 12),
                  _buildField(
                    controller: _priceController,
                    label: 'Entry Price (₹)',
                    hint: '0',
                    keyboardType: TextInputType.number,
                    onChanged: (v) => _price = double.tryParse(v) ?? 0,
                  ),
                ],

                const SizedBox(height: 20),
                _sectionLabel('Location'),
                const SizedBox(height: 12),

                _buildField(
                  controller: _addressController,
                  label: 'Full Address',
                  hint: 'House no, street, area...',
                  maxLines: 2,
                  capitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 12),
                _buildField(
                  controller: _cityController,
                  label: 'City',
                  hint: 'e.g. Delhi',
                  capitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: _LocationButton(
                        icon: Icons.my_location_rounded,
                        label: 'Use GPS',
                        onPressed: () async {
                          final pos = await _getLocation();
                          setState(() {
                            selectedLatLng = LatLng(
                              pos.latitude,
                              pos.longitude,
                            );
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _LocationButton(
                        icon: Icons.map_rounded,
                        label: 'Pick on Map',
                        onPressed: () async {
                          final LatLng? picked = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => MapPickerScreen(
                                pos:
                                    selectedLatLng ??
                                    const LatLng(28.6139, 77.2090),
                              ),
                            ),
                          );
                          if (picked != null) {
                            setState(() => selectedLatLng = picked);
                          }
                        },
                      ),
                    ),
                  ],
                ),

                if (selectedLatLng != null)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: Colors.green.withOpacity(0.1),
                      border: Border.all(color: Colors.green.withOpacity(0.4)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          color: Colors.green,
                          size: 16,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Location selected ✔',
                          style: TextStyle(color: Colors.green, fontSize: 13),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 20),
                _sectionLabel('Guest Limit'),
                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: PartyTheme.bgCard,
                    border: Border.all(color: PartyTheme.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Max Guests',
                        style: TextStyle(color: PartyTheme.textSecondary),
                      ),
                      Row(
                        children: [
                          _CounterBtn(
                            icon: Icons.remove_rounded,
                            onPressed: _limit > 5
                                ? () => setState(() => _limit--)
                                : null,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              _limit.toString(),
                              style: const TextStyle(
                                fontFamily: 'Rajdhani',
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                color: PartyTheme.textPrimary,
                              ),
                            ),
                          ),
                          _CounterBtn(
                            icon: Icons.add_rounded,
                            onPressed: _limit < 200
                                ? () => setState(() => _limit++)
                                : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),
                _sectionLabel('Party Tags'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: kPartyTags.map((tag) {
                    final selected = _tags.contains(tag);
                    return PartyTagChip(
                      label: tag,
                      selected: selected,
                      onTap: () {
                        setState(() {
                          selected ? _tags.remove(tag) : _tags.add(tag);
                        });
                        _updateRuleSuggestions();
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 20),
                _sectionLabel('Rules'),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ruleCtrl,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(color: PartyTheme.textPrimary),
                        decoration: InputDecoration(
                          hintText: 'Add a rule...',
                          hintStyle: const TextStyle(
                            color: PartyTheme.textMuted,
                          ),
                          filled: true,
                          fillColor: PartyTheme.bgElevated,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: PartyTheme.border,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: PartyTheme.border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: PartyTheme.purple,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        if (_ruleCtrl.text.isNotEmpty) {
                          setState(() {
                            _rules.add(_ruleCtrl.text.trim());
                            _ruleCtrl.clear();
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: PartyTheme.purple,
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),

                if (_rules.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ..._rules.asMap().entries.map((e) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: PartyTheme.bgElevated,
                        border: Border.all(color: PartyTheme.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.rule_rounded,
                            color: PartyTheme.purple,
                            size: 14,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              e.value,
                              style: const TextStyle(
                                color: PartyTheme.textPrimary,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => setState(() => _rules.removeAt(e.key)),
                            child: const Icon(
                              Icons.close_rounded,
                              color: PartyTheme.textMuted,
                              size: 16,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 10),

                Text(
                  "Suggested Rules (Tap to add)",
                  style: TextStyle(fontSize: 12, color: PartyTheme.textMuted),
                ),

                if (_activeRuleSuggestions.isNotEmpty) ...[
                  const SizedBox(height: 12),

                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(
                          scale: CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeOutBack,
                          ),
                          child: FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                        ),

                    child: Wrap(
                      key: ValueKey(_activeRuleSuggestions.join()),
                      spacing: 8,
                      runSpacing: 8,
                      children: _activeRuleSuggestions.map((rule) {
                        final alreadyAdded = _rules.contains(rule);

                        return GestureDetector(
                          onTap: alreadyAdded
                              ? null
                              : () {
                                  setState(() {
                                    _rules.add(rule);
                                  });
                                },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: alreadyAdded
                                  ? const LinearGradient(
                                      colors: [
                                        PartyTheme.purple,
                                        PartyTheme.purpleGlow,
                                      ],
                                    )
                                  : null,
                              color: alreadyAdded
                                  ? null
                                  : PartyTheme.bgElevated,
                              border: Border.all(
                                color: alreadyAdded
                                    ? PartyTheme.purple
                                    : PartyTheme.border,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  rule,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: alreadyAdded
                                        ? Colors.white
                                        : PartyTheme.textSecondary,
                                  ),
                                ),
                                if (alreadyAdded) ...[
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.check_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
                const SizedBox(height: 20),

                const SizedBox(height: 20),
                _sectionLabel('Party Photos'),
                const SizedBox(height: 12),

                GestureDetector(
                  onTap: _pickImages,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _images.isNotEmpty
                            ? PartyTheme.purple
                            : PartyTheme.border,
                        style: BorderStyle.solid,
                      ),
                      color: PartyTheme.bgElevated,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.add_photo_alternate_rounded,
                          color: _images.isNotEmpty
                              ? PartyTheme.purple
                              : PartyTheme.textMuted,
                          size: 36,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _images.isEmpty
                              ? 'Add party photos'
                              : '${_images.length} photo(s) selected',
                          style: TextStyle(
                            color: _images.isNotEmpty
                                ? PartyTheme.purpleLight
                                : PartyTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                if (_images.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 80,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _images.length,
                      itemBuilder: (_, i) => Container(
                        margin: const EdgeInsets.only(right: 8),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(
                            _images[i],
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 28),

                NeonButton(
                  label: 'CREATE PARTY',
                  icon: Icons.celebration_rounded,
                  isLoading: _loading,
                  width: double.infinity,
                  onPressed: _submit,
                ),

                SizedBox(height: MediaQuery.of(context).padding.bottom + 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontFamily: 'Rajdhani',
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: PartyTheme.textPrimary,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    String? hint,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization capitalization = TextCapitalization.none,
    void Function(String)? onChanged,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      textCapitalization: capitalization,
      onChanged: onChanged,
      style: const TextStyle(color: PartyTheme.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: const TextStyle(color: PartyTheme.textMuted),
        filled: true,
        fillColor: PartyTheme.bgElevated,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PartyTheme.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PartyTheme.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PartyTheme.purple, width: 2),
        ),
        labelStyle: const TextStyle(color: PartyTheme.textSecondary),
      ),
    );
  }
}

class _LocationButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _LocationButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: PartyTheme.bgElevated,
          border: Border.all(color: PartyTheme.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: PartyTheme.purpleLight, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: PartyTheme.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CounterBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;

  const _CounterBtn({required this.icon, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: onPressed != null
              ? PartyTheme.purple.withOpacity(0.2)
              : PartyTheme.bgElevated,
          border: Border.all(
            color: onPressed != null ? PartyTheme.purple : PartyTheme.border,
          ),
        ),
        child: Icon(
          icon,
          color: onPressed != null ? PartyTheme.purple : PartyTheme.textMuted,
          size: 18,
        ),
      ),
    );
  }
}
