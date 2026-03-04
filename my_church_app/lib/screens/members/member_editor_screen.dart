import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:drift/drift.dart' as drift;

import '../../app/app_state.dart';
import '../../db/app_db.dart';

class MemberEditorScreen extends StatefulWidget {
  final Member? member;
  final bool readOnly;

  const MemberEditorScreen({super.key, this.member, this.readOnly = false});

  @override
  State<MemberEditorScreen> createState() => _MemberEditorScreenState();
}

class _MemberEditorScreenState extends State<MemberEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController firstName;
  late final TextEditingController lastName;
  late final TextEditingController phone;
  late final TextEditingController nationalId;
  late final TextEditingController address;
  late final TextEditingController maritalStatus;
  late final TextEditingController membershipStatus;
  late final TextEditingController ministry;
  late final TextEditingController cellGroup;

  DateTime? birthday;
  DateTime? baptismDate;

  @override
  void initState() {
    super.initState();
    final m = widget.member;
    firstName = TextEditingController(text: m?.firstName ?? '');
    lastName = TextEditingController(text: m?.lastName ?? '');
    phone = TextEditingController(text: m?.phone ?? '');
    nationalId = TextEditingController(text: m?.nationalId ?? '');
    address = TextEditingController(text: m?.address ?? '');
    maritalStatus = TextEditingController(text: m?.maritalStatus ?? '');
    membershipStatus = TextEditingController(text: m?.membershipStatus ?? 'Active');
    ministry = TextEditingController(text: m?.ministry ?? '');
    cellGroup = TextEditingController(text: m?.cellGroup ?? '');
    birthday = m?.birthday;
    baptismDate = m?.baptismDate;
  }

  @override
  void dispose() {
    firstName.dispose();
    lastName.dispose();
    phone.dispose();
    nationalId.dispose();
    address.dispose();
    maritalStatus.dispose();
    membershipStatus.dispose();
    ministry.dispose();
    cellGroup.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final db = context.read<AppDb>();

    final readOnly = widget.readOnly;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.member == null ? 'Add Member' : 'Member Profile'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  child: Text(firstName.text.isNotEmpty ? firstName.text[0] : '?'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Photo field included (MVP placeholder).\\nLater we can add camera/gallery + storage.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _field(firstName, 'First name', readOnly, required: true),
            const SizedBox(height: 12),
            _field(lastName, 'Last name', readOnly, required: true),
            const SizedBox(height: 12),
            _field(phone, 'Phone', readOnly),
            const SizedBox(height: 12),
            _field(nationalId, 'ID / Passport', readOnly),
            const SizedBox(height: 12),
            _field(address, 'Address', readOnly, maxLines: 2),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(child: _dateTile('Birthday', birthday, readOnly, (d) => setState(() => birthday = d))),
                const SizedBox(width: 12),
                Expanded(child: _dateTile('Baptism date', baptismDate, readOnly, (d) => setState(() => baptismDate = d))),
              ],
            ),
            const SizedBox(height: 12),

            _field(maritalStatus, 'Marital status', readOnly),
            const SizedBox(height: 12),
            _field(membershipStatus, 'Membership status (Active/Visitor/etc)', readOnly),
            const SizedBox(height: 12),
            _field(ministry, 'Ministry (e.g. Worship, Ushering)', readOnly),
            const SizedBox(height: 12),
            _field(cellGroup, 'Cell group', readOnly),

            const SizedBox(height: 20),
            if (!readOnly)
              FilledButton.icon(
                onPressed: () async {
                  if (!_formKey.currentState!.validate()) return;

                  final data = MembersCompanion(
                    orgId: drift.Value(app.session.orgId),
                    branchId: drift.Value(app.session.branchId),
                    firstName: drift.Value(firstName.text.trim()),
                    lastName: drift.Value(lastName.text.trim()),
                    phone: drift.Value(phone.text.trim().isEmpty ? null : phone.text.trim()),
                    nationalId: drift.Value(nationalId.text.trim().isEmpty ? null : nationalId.text.trim()),
                    address: drift.Value(address.text.trim().isEmpty ? null : address.text.trim()),
                    birthday: drift.Value(birthday),
                    baptismDate: drift.Value(baptismDate),
                    maritalStatus: drift.Value(maritalStatus.text.trim().isEmpty ? null : maritalStatus.text.trim()),
                    membershipStatus: drift.Value(membershipStatus.text.trim().isEmpty ? 'Active' : membershipStatus.text.trim()),
                    ministry: drift.Value(ministry.text.trim().isEmpty ? null : ministry.text.trim()),
                    cellGroup: drift.Value(cellGroup.text.trim().isEmpty ? null : cellGroup.text.trim()),
                  );

                  await db.upsertMember(data, id: widget.member?.id);
                  if (mounted) Navigator.pop(context);
                },
                icon: const Icon(Icons.save),
                label: const Text('Save'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label, bool readOnly, {bool required = false, int maxLines = 1}) {
    return TextFormField(
      controller: c,
      readOnly: readOnly,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      validator: required ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null : null,
    );
  }

  Widget _dateTile(String label, DateTime? value, bool readOnly, void Function(DateTime?) onPicked) {
    return InkWell(
      onTap: readOnly ? null : () async {
        final now = DateTime.now();
        final initial = value ?? DateTime(now.year - 20, 1, 1);
        final picked = await showDatePicker(
          context: context,
          firstDate: DateTime(1900),
          lastDate: DateTime(now.year + 1),
          initialDate: initial,
        );
        onPicked(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        child: Text(value == null ? 'Not set' : '\-\-\'),
      ),
    );
  }
}
