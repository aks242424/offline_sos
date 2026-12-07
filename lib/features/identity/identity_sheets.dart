import 'package:material_ui/material_ui.dart';

import '../../core/models/tag_models.dart';
import '../../core/ui/mesh_theme.dart';

InputDecoration _sheetInputDecoration(
  OfflineSosColors c, {
  required String label,
  String? hint,
  IconData? icon,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: icon == null ? null : Icon(icon, size: 19, color: c.textMuted),
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: c.surfaceInput,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c.accent, width: 1.5),
    ),
  );
}

class PinSheetResult {
  final String pin;
  final String question;
  final String answer;

  const PinSheetResult({
    required this.pin,
    required this.question,
    required this.answer,
  });
}

class MedicalIdSheetResult {
  final String deviceName;
  final String fullName;
  final String bloodGroup;
  final String allergies;
  final String conditions;
  final String medications;
  final String notes;
  final String phone;
  final String emergencyPhone;
  final String address;
  final String idType;
  final String idNumber;
  final List<ExtraDetailEntry> extras;

  const MedicalIdSheetResult({
    required this.deviceName,
    required this.fullName,
    required this.bloodGroup,
    required this.allergies,
    required this.conditions,
    required this.medications,
    required this.notes,
    required this.phone,
    required this.emergencyPhone,
    required this.address,
    required this.idType,
    required this.idNumber,
    required this.extras,
  });
}

class GuardianSheetResult {
  final String name;
  final String phone;
  final String relationship;

  const GuardianSheetResult({
    required this.name,
    required this.phone,
    required this.relationship,
  });
}

Future<PinSheetResult?> showSetPinBottomSheet(
  BuildContext context, {
  required bool isChanging,
  required String? initialPin,
  required String initialQuestion,
  required String initialAnswer,
  required List<String> securityQuestions,
}) {
  final pinCtrl = TextEditingController(text: initialPin ?? '');
  final ansCtrl = TextEditingController(text: initialAnswer);
  String selectedQ = securityQuestions.contains(initialQuestion)
      ? initialQuestion
      : securityQuestions.first;
  bool obscurePin = true;
  String? errorText;

  return showModalBottomSheet<PinSheetResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) {
        final c = OfflineSosTheme.colorsOf(ctx);
        final pinText = pinCtrl.text.trim();
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: c.surfaceSecondary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.lock_outline_rounded, color: c.info),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isChanging ? 'Change Security PIN' : 'Set Security PIN',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: c.textPrimary,
                            ),
                          ),
                          Text(
                            '4 digits · protects profile, deletion & SOS settings',
                            style: TextStyle(fontSize: 12, color: c.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: c.surfaceSecondary,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(4, (i) {
                      final filled = i < pinText.length;
                      return Container(
                        width: 44,
                        height: 48,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: filled ? c.surfaceElevated : c.surfaceInput,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: filled ? c.info : c.borderStrong,
                            width: filled ? 1.6 : 1,
                          ),
                        ),
                        child: Text(
                          filled
                              ? (obscurePin ? '•' : pinText[i])
                              : '',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: c.textPrimary,
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: obscurePin,
                  maxLength: 4,
                  onChanged: (_) => setLocal(() => errorText = null),
                  decoration: _sheetInputDecoration(
                    c,
                    label: '4-Digit PIN',
                    hint: 'Enter 4 numbers',
                    icon: Icons.pin_outlined,
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscurePin
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        size: 20,
                      ),
                      onPressed: () =>
                          setLocal(() => obscurePin = !obscurePin),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: selectedQ,
                  isExpanded: true,
                  dropdownColor: c.surface,
                  decoration: _sheetInputDecoration(
                    c,
                    label: 'Recovery Question',
                    icon: Icons.help_outline_rounded,
                  ),
                  items: securityQuestions
                      .map(
                        (q) => DropdownMenuItem(
                          value: q,
                          child: Text(
                            q,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => selectedQ = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ansCtrl,
                  onChanged: (_) => setLocal(() => errorText = null),
                  decoration: _sheetInputDecoration(
                    c,
                    label: 'Recovery Answer',
                    hint: 'Used if you forget your PIN',
                    icon: Icons.edit_note_rounded,
                  ),
                ),
                if (errorText != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    errorText!,
                    style: TextStyle(
                      color: c.danger,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: () {
                          final p = pinCtrl.text.trim();
                          final a = ansCtrl.text.trim();
                          if (!RegExp(r'^\d{4}$').hasMatch(p)) {
                            setLocal(() => errorText = 'Enter exactly 4 digits');
                            return;
                          }
                          if (a.isEmpty) {
                            setLocal(
                              () => errorText = 'Enter a recovery answer',
                            );
                            return;
                          }
                          Navigator.pop(
                            ctx,
                            PinSheetResult(
                              pin: p,
                              question: selectedQ,
                              answer: a,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: c.accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text(
                          'Save PIN',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

Future<MedicalIdSheetResult?> showMedicalIdEditorScreen(
  BuildContext context, {
  required String deviceModel,
  required String initialDeviceName,
  required String initialFullName,
  required String initialBloodGroup,
  required String initialAllergies,
  required String initialConditions,
  required String initialMedications,
  required String initialNotes,
  required String initialPhone,
  required String initialEmergencyPhone,
  required String initialAddress,
  required String initialIdType,
  required String initialIdNumber,
  required List<ExtraDetailEntry> initialExtras,
}) {
  const bloodOptions = ['O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-'];
  bool useCustomNodeName = initialDeviceName.trim().isNotEmpty;
  final nameCtrl = TextEditingController(
    text: useCustomNodeName ? initialDeviceName : '',
  );
  final medNameCtrl = TextEditingController(text: initialFullName);
  final medBloodCtrl = TextEditingController(text: initialBloodGroup);
  final medAllergiesCtrl = TextEditingController(text: initialAllergies);
  final medConditionsCtrl = TextEditingController(text: initialConditions);
  final medMedsCtrl = TextEditingController(text: initialMedications);
  final medNotesCtrl = TextEditingController(text: initialNotes);
  final medPhoneCtrl = TextEditingController(text: initialPhone);
  final medParentCtrl = TextEditingController(text: initialEmergencyPhone);
  final medAddrCtrl = TextEditingController(text: initialAddress);
  final medIdNameCtrl = TextEditingController(text: initialIdType);
  final medIdNumCtrl = TextEditingController(text: initialIdNumber);
  final extraRows = initialExtras
      .map(
        (e) => (
          label: TextEditingController(text: e.label),
          value: TextEditingController(text: e.value),
        ),
      )
      .toList();

  return Navigator.of(context).push<MedicalIdSheetResult>(
    MaterialPageRoute<MedicalIdSheetResult>(
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final c = OfflineSosTheme.colorsOf(ctx);
          final selectedBlood = medBloodCtrl.text.trim().toUpperCase();

          Widget sectionBox(String title, List<Widget> children) {
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: c.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: c.textMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...children,
                ],
              ),
            );
          }

          return Scaffold(
            appBar: AppBar(
              title: const Text(
                'Edit Profile & Medical ID',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: c.accent,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      final cleanExtras = extraRows
                          .map(
                            (r) => ExtraDetailEntry(
                              label: r.label.text.trim(),
                              value: r.value.text.trim(),
                            ),
                          )
                          .where(
                            (e) => e.label.isNotEmpty || e.value.isNotEmpty,
                          )
                          .toList();
                      Navigator.pop(
                        ctx,
                        MedicalIdSheetResult(
                          deviceName: useCustomNodeName
                              ? nameCtrl.text.trim()
                              : '',
                          fullName: medNameCtrl.text.trim(),
                          bloodGroup: medBloodCtrl.text.trim().toUpperCase(),
                          allergies: medAllergiesCtrl.text.trim(),
                          conditions: medConditionsCtrl.text.trim(),
                          medications: medMedsCtrl.text.trim(),
                          notes: medNotesCtrl.text.trim(),
                          phone: medPhoneCtrl.text.trim(),
                          emergencyPhone: medParentCtrl.text.trim(),
                          address: medAddrCtrl.text.trim(),
                          idType: medIdNameCtrl.text.trim(),
                          idNumber: medIdNumCtrl.text.trim(),
                          extras: cleanExtras,
                        ),
                      );
                    },
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                sectionBox('NODE & IDENTITY', [
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          avatar: Icon(
                            Icons.smartphone_rounded,
                            size: 15,
                            color: !useCustomNodeName ? c.info : c.textMuted,
                          ),
                          label: Text('Model ($deviceModel)'),
                          selected: !useCustomNodeName,
                          onSelected: (_) =>
                              setLocal(() => useCustomNodeName = false),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          avatar: Icon(
                            Icons.edit_outlined,
                            size: 15,
                            color: useCustomNodeName ? c.accent : c.textMuted,
                          ),
                          label: const Text('Custom Name'),
                          selected: useCustomNodeName,
                          onSelected: (_) =>
                              setLocal(() => useCustomNodeName = true),
                        ),
                      ),
                    ],
                  ),
                  if (useCustomNodeName) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: nameCtrl,
                      decoration: _sheetInputDecoration(
                        c,
                        label: 'Custom Mesh Name',
                        hint: 'Default: $deviceModel',
                        icon: Icons.radar_rounded,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: medNameCtrl,
                    decoration: _sheetInputDecoration(
                      c,
                      label: 'Full Legal Name',
                      icon: Icons.person_outline_rounded,
                    ),
                  ),
                ]),
                sectionBox('MEDICAL ESSENTIALS', [
                  Text(
                    'Blood Group',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: bloodOptions.map((bg) {
                      final sel = selectedBlood == bg;
                      return ChoiceChip(
                        label: Text(bg),
                        selected: sel,
                        selectedColor: c.solidTint(c.accent, 0.22),
                        onSelected: (_) {
                          setLocal(() {
                            medBloodCtrl.text = sel ? '' : bg;
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: medAllergiesCtrl,
                    decoration: _sheetInputDecoration(
                      c,
                      label: 'Allergies',
                      hint: 'e.g. Penicillin, Peanuts',
                      icon: Icons.warning_amber_rounded,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: medConditionsCtrl,
                    decoration: _sheetInputDecoration(
                      c,
                      label: 'Medical Conditions',
                      hint: 'e.g. Asthma, Diabetes',
                      icon: Icons.monitor_heart_outlined,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: medMedsCtrl,
                    decoration: _sheetInputDecoration(
                      c,
                      label: 'Current Medications',
                      hint: 'e.g. EpiPen, Insulin',
                      icon: Icons.medication_outlined,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: medNotesCtrl,
                    maxLines: 2,
                    minLines: 1,
                    decoration: _sheetInputDecoration(
                      c,
                      label: 'Emergency Notes',
                      icon: Icons.sticky_note_2_outlined,
                    ),
                  ),
                ]),
                sectionBox('CONTACTS & LOCATION', [
                  TextField(
                    controller: medPhoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: _sheetInputDecoration(
                      c,
                      label: 'Phone Number',
                      icon: Icons.phone_outlined,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: medParentCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: _sheetInputDecoration(
                      c,
                      label: 'Emergency / Family Phone',
                      icon: Icons.contact_phone_outlined,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: medAddrCtrl,
                    maxLines: 2,
                    minLines: 1,
                    decoration: _sheetInputDecoration(
                      c,
                      label: 'Home Address',
                      icon: Icons.home_outlined,
                    ),
                  ),
                ]),
                sectionBox('ID DOCUMENT & EXTRA FIELDS', [
                  TextField(
                    controller: medIdNameCtrl,
                    decoration: _sheetInputDecoration(
                      c,
                      label: 'ID Type (Passport / National ID)',
                      icon: Icons.badge_outlined,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: medIdNumCtrl,
                    decoration: _sheetInputDecoration(
                      c,
                      label: 'ID Number',
                      icon: Icons.numbers_rounded,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...List.generate(extraRows.length, (i) {
                    final row = extraRows[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: row.label,
                              decoration: _sheetInputDecoration(
                                c,
                                label: 'Field',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: row.value,
                              decoration: _sheetInputDecoration(
                                c,
                                label: 'Value',
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: c.danger,
                            ),
                            onPressed: () =>
                                setLocal(() => extraRows.removeAt(i)),
                          ),
                        ],
                      ),
                    );
                  }),
                  OutlinedButton.icon(
                    onPressed: () => setLocal(
                      () => extraRows.add((
                        label: TextEditingController(),
                        value: TextEditingController(),
                      )),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Extra Field'),
                  ),
                ]),
              ],
            ),
          );
        },
      ),
    ),
  );
}

Future<GuardianSheetResult?> showGuardianBottomSheet(
  BuildContext context, {
  required String initialName,
  required String initialPhone,
  required String initialRelationship,
}) {
  const relPresets = ['Parent', 'Spouse', 'Sibling', 'Friend', 'Doctor'];
  final gNameCtrl = TextEditingController(text: initialName);
  final gPhoneCtrl = TextEditingController(text: initialPhone);
  final gRelCtrl = TextEditingController(text: initialRelationship);

  return showModalBottomSheet<GuardianSheetResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) {
        final c = OfflineSosTheme.colorsOf(ctx);
        final currentRel = gRelCtrl.text.trim();
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Emergency Guardian',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: gNameCtrl,
                  decoration: _sheetInputDecoration(
                    c,
                    label: 'Guardian Name',
                    icon: Icons.person_outline_rounded,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: gPhoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: _sheetInputDecoration(
                    c,
                    label: 'Phone Number',
                    icon: Icons.phone_outlined,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: relPresets.map((rel) {
                    final sel = currentRel.toLowerCase() == rel.toLowerCase();
                    return ChoiceChip(
                      label: Text(rel),
                      selected: sel,
                      onSelected: (_) {
                        setLocal(() => gRelCtrl.text = sel ? '' : rel);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: gRelCtrl,
                  decoration: _sheetInputDecoration(
                    c,
                    label: 'Relationship',
                    icon: Icons.group_outlined,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(
                          ctx,
                          GuardianSheetResult(
                            name: gNameCtrl.text.trim(),
                            phone: gPhoneCtrl.text.trim(),
                            relationship: gRelCtrl.text.trim(),
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: c.accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text(
                          'Save Guardian',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
