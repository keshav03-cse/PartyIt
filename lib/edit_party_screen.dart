// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter/material.dart';
// import 'package:partyit/party_model.dart';
//
// class EditPartyScreen extends StatefulWidget {
//   final PartyModel party;
//   EditPartyScreen({required this.party});
//
//   @override
//   _EditPartyScreenState createState() => _EditPartyScreenState();
// }
//
// class _EditPartyScreenState extends State<EditPartyScreen> {
//   late TextEditingController title;
//   late TextEditingController desc;
//   late TextEditingController address;
//   late TextEditingController guestLimit;
//   late TextEditingController rules;
//   late TextEditingController city;
//
//   late DateTime dateTime;
//
//   @override
//   void initState() {
//     super.initState();
//     title = TextEditingController(text: widget.party.title);
//     desc = TextEditingController(text: widget.party.description);
//     address = TextEditingController(text: widget.party.address);
//     guestLimit =
//         TextEditingController(text: widget.party.guestLimit.toString());
//     rules = TextEditingController(text: widget.party.rules.join(', '));
//     dateTime = widget.party.dateTime;
//     city = TextEditingController(text: widget.party.city);
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: Text('Edit Party')),
//       body: SingleChildScrollView(
//         padding: EdgeInsets.all(16),
//         child: Column(
//           children: [
//             TextField(controller: title,textCapitalization: TextCapitalization.sentences, decoration: InputDecoration(labelText: 'Title')),
//             TextField(controller: desc,textCapitalization: TextCapitalization.sentences, decoration: InputDecoration(labelText: 'Description')),
//             TextField(controller: address,textCapitalization: TextCapitalization.sentences, decoration: InputDecoration(labelText: 'Full Address')),
//             TextField(controller: city,textCapitalization: TextCapitalization.words, decoration: InputDecoration(labelText: 'City')),
//             TextField(
//               controller: guestLimit,
//               keyboardType: TextInputType.number,
//               decoration: InputDecoration(labelText: 'Guest Limit'),
//             ),
//             TextField(
//               controller: rules,
//               textCapitalization: TextCapitalization.sentences,
//               decoration: InputDecoration(labelText: 'Rules (comma separated)'),
//             ),
//
//             SizedBox(height: 12),
//
//             ListTile(
//               title: Text("Date & Time"),
//               subtitle: Text(dateTime.toString()),
//               trailing: Icon(Icons.calendar_today),
//               onTap: () async {
//                 final d = await showDatePicker(
//                   context: context,
//                   initialDate: dateTime,
//                   firstDate: DateTime.now(),
//                   lastDate: DateTime(2100),
//                 );
//                 if (d == null) return;
//
//                 final t = await showTimePicker(
//                   context: context,
//                   initialTime: TimeOfDay.fromDateTime(dateTime),
//                 );
//                 if (t == null) return;
//
//                 setState(() {
//                   dateTime = DateTime(
//                     d.year,
//                     d.month,
//                     d.day,
//                     t.hour,
//                     t.minute,
//                   );
//                 });
//               },
//             ),
//
//             SizedBox(height: 20),
//
//             ElevatedButton(
//               child: Text('Save Changes'),
//               onPressed: () async {
//                 await FirebaseFirestore.instance
//                     .collection('parties')
//                     .doc(widget.party.id)
//                     .update({
//                   'title': title.text,
//                   'description': desc.text,
//                   'address': address.text,
//                   'guestLimit': int.parse(guestLimit.text),
//                   'rules': rules.text
//                       .split(',')
//                       .map((e) => e.trim())
//                       .toList(),
//                   'dateTime': Timestamp.fromDate(dateTime),
//                   'city': city.text,
//                 });
//
//                 Navigator.pop(context);
//               },
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:partyit/party_model.dart';
import 'main.dart';
import 'party_widgets.dart';

class EditPartyScreen extends StatefulWidget {
  final PartyModel party;
  const EditPartyScreen({required this.party});
  @override
  _EditPartyScreenState createState() => _EditPartyScreenState();
}

class _EditPartyScreenState extends State<EditPartyScreen> with SingleTickerProviderStateMixin {
  late TextEditingController title, desc, address, guestLimit, rules, city;
  late DateTime dateTime;
  bool _saving = false;
  late AnimationController _animCtrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    title = TextEditingController(text: widget.party.title);
    desc = TextEditingController(text: widget.party.description);
    address = TextEditingController(text: widget.party.address);
    guestLimit = TextEditingController(text: widget.party.guestLimit.toString());
    rules = TextEditingController(text: widget.party.rules.join(', '));
    dateTime = widget.party.dateTime;
    city = TextEditingController(text: widget.party.city);
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
    _fade = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeIn));
  }

  @override
  void dispose() {
    for (final c in [title, desc, address, guestLimit, rules, city]) c.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  Widget _field(TextEditingController ctrl, String label, {int maxLines = 1, TextCapitalization cap = TextCapitalization.none, TextInputType kt = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: ctrl,
        maxLines: maxLines,
        keyboardType: kt,
        textCapitalization: cap,
        style: const TextStyle(color: PartyTheme.textPrimary),
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: PartyTheme.bgElevated,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: PartyTheme.border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: PartyTheme.border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: PartyTheme.purple, width: 2)),
          labelStyle: const TextStyle(color: PartyTheme.textSecondary),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PartyTheme.bg,
      appBar: AppBar(title: const Text('EDIT PARTY')),
      body: SafeArea(
        top: true,
        bottom: true,
        child: FadeTransition(
          opacity: _fade,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _field(title, 'Party Title', cap: TextCapitalization.sentences),
                _field(desc, 'Description', maxLines: 3, cap: TextCapitalization.sentences),
                _field(address, 'Full Address', maxLines: 2, cap: TextCapitalization.sentences),
                _field(city, 'City', cap: TextCapitalization.words),
                _field(guestLimit, 'Guest Limit', kt: TextInputType.number),
                _field(rules, 'Rules (comma separated)', cap: TextCapitalization.sentences),

                const SizedBox(height: 8),

                GestureDetector(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: dateTime,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2100),
                      builder: (ctx, child) => Theme(
                        data: Theme.of(ctx).copyWith(colorScheme: const ColorScheme.dark(primary: PartyTheme.purple, surface: PartyTheme.bgElevated)),
                        child: child!,
                      ),
                    );
                    if (d == null) return;
                    final t = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(dateTime),
                      builder: (ctx, child) => Theme(
                        data: Theme.of(ctx).copyWith(colorScheme: const ColorScheme.dark(primary: PartyTheme.purple, surface: PartyTheme.bgElevated)),
                        child: child!,
                      ),
                    );
                    if (t == null) return;
                    setState(() => dateTime = DateTime(d.year, d.month, d.day, t.hour, t.minute));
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
                        const Icon(Icons.calendar_today_rounded, color: PartyTheme.textSecondary, size: 18),
                        const SizedBox(width: 10),
                        Text(
                          '${dateTime.day}/${dateTime.month}/${dateTime.year}  ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}',
                          style: const TextStyle(color: PartyTheme.textPrimary),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                NeonButton(
                  label: 'SAVE CHANGES',
                  icon: Icons.check_rounded,
                  isLoading: _saving,
                  width: double.infinity,
                  onPressed: () async {
                    final confirmed = await showPartyConfirmDialog(
                      context,
                      title: 'Save Changes?',
                      message: 'Update your party details? Guests will see the new information.',
                      confirmLabel: 'Save',
                      icon: Icons.save_rounded,
                    );
                    if (!confirmed) return;

                    setState(() => _saving = true);
                    try {
                      await FirebaseFirestore.instance
                          .collection('parties')
                          .doc(widget.party.id)
                          .update({
                        'title': title.text,
                        'description': desc.text,
                        'address': address.text,
                        'guestLimit': int.tryParse(guestLimit.text) ?? widget.party.guestLimit,
                        'rules': rules.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                        'dateTime': Timestamp.fromDate(dateTime),
                        'city': city.text.toLowerCase(),
                      });
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('✅ Party updated!')),
                        );
                        Navigator.pop(context);
                      }
                    } finally {
                      setState(() => _saving = false);
                    }
                  },
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
