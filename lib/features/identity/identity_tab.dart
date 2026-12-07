import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/tag_models.dart';
import '../../core/ui/mesh_theme.dart';

class IdentityTabView extends StatefulWidget {
  final double scale;
  final double bottomInset;
  final String? pinCode;
  final String effectiveDisplayName;
  final String deviceModel;
  final String fallbackNodeId;
  final String savedDeviceName;
  final String guardianName;
  final String guardianPhone;
  final String guardianRelationship;
  final String medName;
  final String medPhone;
  final String medParentPhone;
  final String medAddress;
  final String medIdName;
  final String medIdNumber;
  final String medBloodGroup;
  final String medAllergies;
  final String medConditions;
  final String medMedications;
  final String medNotes;
  final List<ExtraDetailEntry> extraDetails;
  final int? avatarIndex;
  final ValueChanged<int>? onChangeAvatar;
  final VoidCallback onSetOrChangePin;
  final int pinLockDurationSeconds;
  final Future<void> Function(int seconds)? onChangePinLockDuration;
  final Future<bool> Function() onVerifyPin;
  final VoidCallback onRemovePin;
  final VoidCallback onForgotPin;
  final VoidCallback onEditOwnerAndDetails;
  final VoidCallback onEditGuardian;
  final VoidCallback onClearGuardian;
  final VoidCallback onClearPersonalDetails;

  const IdentityTabView({
    super.key,
    required this.scale,
    required this.bottomInset,
    required this.pinCode,
    required this.effectiveDisplayName,
    this.deviceModel = 'Local Node',
    required this.fallbackNodeId,
    required this.savedDeviceName,
    required this.guardianName,
    required this.guardianPhone,
    this.guardianRelationship = '',
    required this.medName,
    required this.medPhone,
    required this.medParentPhone,
    required this.medAddress,
    required this.medIdName,
    required this.medIdNumber,
    this.medBloodGroup = '',
    this.medAllergies = '',
    this.medConditions = '',
    this.medMedications = '',
    this.medNotes = '',
    required this.extraDetails,
    this.avatarIndex,
    this.onChangeAvatar,
    required this.onSetOrChangePin,
    this.pinLockDurationSeconds = 60,
    this.onChangePinLockDuration,
    required this.onVerifyPin,
    required this.onRemovePin,
    required this.onForgotPin,
    required this.onEditOwnerAndDetails,
    required this.onEditGuardian,
    required this.onClearGuardian,
    required this.onClearPersonalDetails,
  });

  @override
  State<IdentityTabView> createState() => _IdentityTabViewState();
}

class _IdentityTabViewState extends State<IdentityTabView> {
  static final math.Random _rng = math.Random();
  bool _showFullDetails = false;
  bool _protectedRevealed = false;
  late int _localAvatarSeed;

  @override
  void initState() {
    super.initState();
    _localAvatarSeed =
        widget.avatarIndex ??
        ((widget.fallbackNodeId.hashCode ^ widget.effectiveDisplayName.hashCode)
                .abs() %
            _NodeGraphicAvatar.variants.length);
  }

  @override
  void didUpdateWidget(covariant IdentityTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.avatarIndex != null && widget.avatarIndex != _localAvatarSeed) {
      _localAvatarSeed = widget.avatarIndex!;
    }
    if (widget.pinCode != oldWidget.pinCode) {
      _protectedRevealed = false;
    }
  }

  bool get _hasPinSet => widget.pinCode != null && widget.pinCode!.length == 4;

  bool get _hideSensitive => _hasPinSet && !_protectedRevealed;

  bool get _hasBasicFields =>
      widget.medName.isNotEmpty ||
      widget.medPhone.isNotEmpty ||
      widget.medAddress.isNotEmpty;

  bool get _hasClinicalFields =>
      widget.medBloodGroup.isNotEmpty ||
      widget.medAllergies.isNotEmpty ||
      widget.medConditions.isNotEmpty ||
      widget.medMedications.isNotEmpty ||
      widget.medNotes.isNotEmpty ||
      widget.medParentPhone.isNotEmpty ||
      widget.medIdName.isNotEmpty ||
      widget.medIdNumber.isNotEmpty ||
      widget.extraDetails.any((e) => e.value.isNotEmpty);

  bool get _hasMedicalFields => _hasBasicFields || _hasClinicalFields;

  bool get _hasExpandableFields =>
      widget.medParentPhone.isNotEmpty ||
      widget.medIdName.isNotEmpty ||
      widget.medIdNumber.isNotEmpty ||
      widget.extraDetails.any((e) => e.value.isNotEmpty);

  void _shuffleAvatar() {
    final count = _NodeGraphicAvatar.variants.length;
    var next = _rng.nextInt(count);
    if (next == _localAvatarSeed) {
      next = (next + 1) % count;
    }
    setState(() => _localAvatarSeed = next);
    widget.onChangeAvatar?.call(next);
  }

  Future<void> _revealProtectedWithPin() async {
    final ok = await widget.onVerifyPin();
    if (ok && mounted) {
      setState(() => _protectedRevealed = true);
    }
  }

  Future<void> _copyText(
    BuildContext context,
    String text,
    String label,
  ) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Copied $label: $text')));
  }

  String _formatDurationLabel(int seconds) {
    if (seconds < 60) return '$seconds sec';
    final mins = seconds ~/ 60;
    final rem = seconds % 60;
    if (rem == 0) return '$mins min';
    return '$mins min ${rem}s';
  }

  Future<void> _openLockoutDurationDialog(BuildContext context) async {
    const presets = [30, 60, 300, 900, 1800];
    final customCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final c = OfflineSosTheme.colorsOf(ctx);
        return Dialog(
          backgroundColor: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: c.border),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Wrong PIN Lockout Time',
                  style: TextStyle(
                    fontSize: 16 * widget.scale,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'After 5 wrong PIN attempts, lock PIN checks for:',
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
                const SizedBox(height: 12),
                for (final sec in presets) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Material(
                      color: widget.pinLockDurationSeconds == sec
                          ? c.solidTint(c.info, 0.16)
                          : c.surfaceSecondary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: widget.pinLockDurationSeconds == sec
                              ? c.info
                              : c.borderSubtle,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        dense: true,
                        onTap: () async {
                          Navigator.pop(ctx);
                          await widget.onChangePinLockDuration?.call(sec);
                        },
                        title: Text(
                          _formatDurationLabel(sec),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: c.textPrimary,
                          ),
                        ),
                        trailing: widget.pinLockDurationSeconds == sec
                            ? Icon(Icons.check_circle_rounded, color: c.info)
                            : null,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: customCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: 'Custom minutes (1–60)',
                          filled: true,
                          fillColor: c.surfaceInput,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () async {
                        final mins = int.tryParse(customCtrl.text.trim());
                        if (mins == null || mins < 1 || mins > 60) return;
                        Navigator.pop(ctx);
                        await widget.onChangePinLockDuration?.call(mins * 60);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: c.infoButton,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Set'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openPinOptionsSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final c = OfflineSosTheme.colorsOf(ctx);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Text(
                  'PIN Security',
                  style: TextStyle(
                    fontSize: 17 * widget.scale,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
              ),
              ListTile(
                leading: Icon(Icons.key_rounded, color: c.info),
                title: const Text('Change PIN'),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onSetOrChangePin();
                },
              ),
              ListTile(
                leading: Icon(Icons.timer_outlined, color: c.warning),
                title: const Text('Wrong PIN Lockout'),
                subtitle: Text(
                  'Max 5 attempts · Lock ${_formatDurationLabel(widget.pinLockDurationSeconds)}',
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _openLockoutDurationDialog(context);
                },
              ),
              ListTile(
                leading: Icon(Icons.help_outline_rounded, color: c.warning),
                title: const Text('Forgot PIN'),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onForgotPin();
                },
              ),
              ListTile(
                leading: Icon(Icons.no_encryption_outlined, color: c.danger),
                title: Text('Remove PIN', style: TextStyle(color: c.danger)),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onRemovePin();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final s = widget.scale;
    final hasGuardian =
        widget.guardianName.isNotEmpty || widget.guardianPhone.isNotEmpty;
    final usingCustomName = widget.savedDeviceName.trim().isNotEmpty;
    final hasMedicalFooterActions =
        (!_hideSensitive && _hasExpandableFields) ||
        (_hasPinSet && _protectedRevealed) ||
        (!_hideSensitive && _hasMedicalFields);

    final basicRows = <Widget>[
      if (widget.medName.isNotEmpty)
        _GroupedDetailRow(
          icon: Icons.person_outline_rounded,
          label: 'Full Name',
          value: widget.medName,
          iconColor: c.info,
          scale: s,
        ),
      if (widget.medPhone.isNotEmpty)
        _GroupedDetailRow(
          icon: Icons.phone_outlined,
          label: 'Phone Number',
          value: widget.medPhone,
          iconColor: c.success,
          scale: s,
          onCopy: () => _copyText(context, widget.medPhone, 'Phone Number'),
        ),
      if (widget.medAddress.isNotEmpty)
        _GroupedDetailRow(
          icon: Icons.home_outlined,
          label: 'Address',
          value: widget.medAddress,
          iconColor: c.info,
          scale: s,
        ),
    ];

    final privateMedicalRows = <Widget>[
      if (widget.medAllergies.isNotEmpty)
        _GroupedDetailRow(
          icon: Icons.warning_amber_rounded,
          label: 'Allergies',
          value: widget.medAllergies,
          iconColor: c.danger,
          scale: s,
        ),
      if (widget.medConditions.isNotEmpty)
        _GroupedDetailRow(
          icon: Icons.monitor_heart_outlined,
          label: 'Medical Conditions',
          value: widget.medConditions,
          iconColor: c.warning,
          scale: s,
        ),
      if (widget.medMedications.isNotEmpty)
        _GroupedDetailRow(
          icon: Icons.medication_outlined,
          label: 'Medications',
          value: widget.medMedications,
          iconColor: c.info,
          scale: s,
        ),
      if (widget.medNotes.isNotEmpty)
        _GroupedDetailRow(
          icon: Icons.sticky_note_2_outlined,
          label: 'Emergency Notes',
          value: widget.medNotes,
          iconColor: c.textSecondary,
          scale: s,
        ),
      if (_showFullDetails && _hasExpandableFields) ...[
        if (widget.medParentPhone.isNotEmpty)
          _GroupedDetailRow(
            icon: Icons.contact_phone_outlined,
            label: 'Emergency Phone',
            value: widget.medParentPhone,
            iconColor: c.warning,
            scale: s,
            onCopy: () =>
                _copyText(context, widget.medParentPhone, 'Emergency Phone'),
          ),
        if (widget.medIdName.isNotEmpty || widget.medIdNumber.isNotEmpty)
          _GroupedDetailRow(
            icon: Icons.badge_outlined,
            label: widget.medIdName.isNotEmpty
                ? widget.medIdName
                : 'ID Document',
            value: widget.medIdNumber.isNotEmpty
                ? widget.medIdNumber
                : widget.medIdName,
            iconColor: c.accent,
            scale: s,
            onCopy: widget.medIdNumber.isNotEmpty
                ? () => _copyText(context, widget.medIdNumber, 'ID Number')
                : null,
          ),
        for (final extra in widget.extraDetails)
          if (extra.value.isNotEmpty)
            _GroupedDetailRow(
              icon: Icons.label_outline_rounded,
              label: extra.label.isNotEmpty ? extra.label : 'Extra',
              value: extra.value,
              iconColor: c.textSecondary,
              scale: s,
            ),
      ],
    ];

    final unlockedAllRows = [...basicRows, ...privateMedicalRows];

    final guardianRows = <Widget>[
      if (hasGuardian) ...[
        _GroupedDetailRow(
          icon: Icons.shield_outlined,
          label: 'Guardian Name',
          value: widget.guardianName.isNotEmpty
              ? widget.guardianName
              : 'Unnamed Guardian',
          iconColor: c.success,
          scale: s,
        ),
        if (widget.guardianRelationship.isNotEmpty)
          _GroupedDetailRow(
            icon: Icons.family_restroom_outlined,
            label: 'Relationship',
            value: widget.guardianRelationship,
            iconColor: c.info,
            scale: s,
          ),
        if (widget.guardianPhone.isNotEmpty)
          _GroupedDetailRow(
            icon: Icons.call_outlined,
            label: 'Guardian Phone',
            value: widget.guardianPhone,
            iconColor: c.success,
            scale: s,
            onCopy: () =>
                _copyText(context, widget.guardianPhone, 'Guardian Phone'),
          ),
      ],
    ];

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 10, 16, widget.bottomInset + 24),
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.border),
          ),
          child: Row(
            children: [
              GestureDetector(
                key: const ValueKey<String>('identity_avatar_button'),
                onTap: _shuffleAvatar,
                child: Tooltip(
                  message: 'Switch Avatar',
                  child: _NodeGraphicAvatar(
                    variantIndex: _localAvatarSeed,
                    surfaceColor: c.surface,
                    size: 54,
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            widget.effectiveDisplayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17 * s,
                              fontWeight: FontWeight.w800,
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: c.solidTint(
                              usingCustomName ? c.accent : c.info,
                              0.16,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            usingCustomName ? 'Custom' : 'Model',
                            style: TextStyle(
                              fontSize: 9.5 * s,
                              fontWeight: FontWeight.w700,
                              color: usingCustomName ? c.accent : c.info,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(
                          Icons.smartphone_rounded,
                          size: 13,
                          color: c.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '${widget.deviceModel} · #${widget.fallbackNodeId}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12 * s,
                              fontWeight: FontWeight.w600,
                              color: c.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Shuffle Avatar',
                onPressed: _shuffleAvatar,
                icon: Icon(Icons.shuffle_rounded, size: 18, color: c.textMuted),
              ),
              IconButton(
                tooltip: 'Copy Node ID',
                onPressed: () => _copyText(
                  context,
                  '${widget.effectiveDisplayName} (#${widget.fallbackNodeId})',
                  'Node ID',
                ),
                icon: Icon(Icons.copy_rounded, size: 18, color: c.info),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _hasPinSet ? c.solidBorder(c.success, 0.35) : c.border,
            ),
          ),
          child: Row(
            children: [
              Icon(
                _hasPinSet
                    ? Icons.verified_user_rounded
                    : Icons.shield_outlined,
                size: 20,
                color: _hasPinSet ? c.success : c.info,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _hasPinSet ? 'PIN Active' : 'PIN Protection Off',
                      style: TextStyle(
                        fontSize: 14.5 * s,
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                      ),
                    ),
                    Text(
                      _hasPinSet
                          ? 'Asked before sensitive actions'
                          : 'Protect records & settings with a 4-digit PIN',
                      style: TextStyle(fontSize: 11 * s, color: c.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (_hasPinSet)
                FilledButton.tonalIcon(
                  onPressed: () => _openPinOptionsSheet(context),
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.tune_rounded, size: 16),
                  label: const Text('Manage PIN'),
                )
              else
                ElevatedButton.icon(
                  onPressed: widget.onSetOrChangePin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: c.infoButton,
                    foregroundColor: Colors.white,
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.key_rounded, size: 16),
                  label: const Text('Set PIN'),
                ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        Container(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 11, 10, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: c.solidTint(c.danger, 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.medical_information_rounded,
                        size: 19,
                        color: c.danger,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Emergency Medical ID',
                            style: TextStyle(
                              fontSize: 15 * s,
                              fontWeight: FontWeight.w800,
                              color: c.textPrimary,
                            ),
                          ),
                          if (!_hideSensitive &&
                              widget.medBloodGroup.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Container(
                              key: const ValueKey<String>(
                                'identity_medical_blood_group_badge',
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: c.solidTint(c.danger, 0.16),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.bloodtype_rounded,
                                    size: 14,
                                    color: c.danger,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    widget.medBloodGroup,
                                    style: TextStyle(
                                      fontSize: 13 * s,
                                      fontWeight: FontWeight.w900,
                                      color: c.danger,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    TextButton.icon(
                      key: const ValueKey<String>('identity_medical_edit'),
                      onPressed: widget.onEditOwnerAndDetails,
                      style: TextButton.styleFrom(
                        foregroundColor: c.danger,
                        backgroundColor: c.solidTint(c.danger, 0.12),
                        visualDensity: VisualDensity.compact,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      icon: const Icon(Icons.edit_rounded, size: 15),
                      label: const Text('Edit'),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: c.borderSubtle),
              if (_hideSensitive) ...[
                if (basicRows.isNotEmpty)
                  Column(
                    children: [
                      for (int i = 0; i < basicRows.length; i++) ...[
                        basicRows[i],
                        if (i < basicRows.length - 1)
                          Divider(height: 1, indent: 48, color: c.borderSubtle),
                      ],
                    ],
                  )
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(15, 12, 15, 10),
                    child: Text(
                      'No name, phone, or address saved.',
                      style: TextStyle(fontSize: 12 * s, color: c.textMuted),
                    ),
                  ),
                Divider(height: 1, color: c.borderSubtle),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 16,
                        color: c.warning,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Clinical records require PIN',
                          style: TextStyle(
                            fontSize: 12 * s,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: _revealProtectedWithPin,
                        child: const Text('View (PIN)'),
                      ),
                    ],
                  ),
                ),
              ] else if (!_hasMedicalFields)
                Padding(
                  padding: const EdgeInsets.all(15),
                  child: Text(
                    'No medical details saved.',
                    style: TextStyle(fontSize: 12.5 * s, color: c.textMuted),
                  ),
                )
              else
                Column(
                  children: [
                    for (int i = 0; i < unlockedAllRows.length; i++) ...[
                      unlockedAllRows[i],
                      if (i < unlockedAllRows.length - 1)
                        Divider(height: 1, indent: 48, color: c.borderSubtle),
                    ],
                  ],
                ),
              if (hasMedicalFooterActions) ...[
                Divider(height: 1, color: c.borderSubtle),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (!_hideSensitive && _hasExpandableFields)
                        TextButton.icon(
                          onPressed: () => setState(
                            () => _showFullDetails = !_showFullDetails,
                          ),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: Icon(
                            _showFullDetails
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            size: 17,
                          ),
                          label: Text(
                            _showFullDetails
                                ? 'Hide full details'
                                : 'Show full details',
                          ),
                        ),
                      if (_hasPinSet && _protectedRevealed)
                        TextButton.icon(
                          onPressed: () =>
                              setState(() => _protectedRevealed = false),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(
                            Icons.visibility_off_outlined,
                            size: 15,
                          ),
                          label: const Text('Hide'),
                        ),
                      if (!_hideSensitive && _hasMedicalFields)
                        TextButton.icon(
                          onPressed: widget.onClearPersonalDetails,
                          style: TextButton.styleFrom(
                            foregroundColor: c.danger,
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 15,
                          ),
                          label: const Text('Clear'),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 12),

        Container(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 11, 10, 10),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: c.solidTint(c.info, 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.contact_emergency_outlined,
                        size: 19,
                        color: c.info,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Guardian Contact',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15 * s,
                          fontWeight: FontWeight.w800,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    Tooltip(
                      message: hasGuardian ? 'Edit Guardian' : 'Add Guardian',
                      child: TextButton.icon(
                        key: const ValueKey<String>('identity_guardian_edit'),
                        onPressed: widget.onEditGuardian,
                        style: TextButton.styleFrom(
                          foregroundColor: c.info,
                          backgroundColor: c.solidTint(c.info, 0.12),
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        icon: Icon(
                          hasGuardian
                              ? Icons.edit_rounded
                              : Icons.person_add_alt_1_rounded,
                          size: 15,
                        ),
                        label: Text(hasGuardian ? 'Edit' : 'Add'),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: c.borderSubtle),
              if (!hasGuardian)
                Padding(
                  padding: const EdgeInsets.all(15),
                  child: Text(
                    'No guardian added.',
                    style: TextStyle(fontSize: 12.5 * s, color: c.textMuted),
                  ),
                )
              else
                Column(
                  children: [
                    for (int i = 0; i < guardianRows.length; i++) ...[
                      guardianRows[i],
                      if (i < guardianRows.length - 1)
                        Divider(height: 1, indent: 48, color: c.borderSubtle),
                    ],
                  ],
                ),
              if (hasGuardian) ...[
                Divider(height: 1, color: c.borderSubtle),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: widget.onClearGuardian,
                      style: TextButton.styleFrom(
                        foregroundColor: c.danger,
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.person_remove_rounded, size: 15),
                      label: const Text('Remove'),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _NodeGraphicAvatar extends StatelessWidget {
  static const List<({Color bg, IconData icon})> variants = [
    (bg: Color(0xFF0EA5E9), icon: Icons.satellite_alt_rounded),
    (bg: Color(0xFF8B5CF6), icon: Icons.explore_rounded),
    (bg: Color(0xFF10B981), icon: Icons.podcasts_rounded),
    (bg: Color(0xFFF97316), icon: Icons.bolt_rounded),
    (bg: Color(0xFFEC4899), icon: Icons.auto_awesome_rounded),
    (bg: Color(0xFF3B82F6), icon: Icons.shield_moon_rounded),
    (bg: Color(0xFF14B8A6), icon: Icons.compass_calibration_rounded),
    (bg: Color(0xFFE11D48), icon: Icons.rocket_launch_rounded),
  ];

  final int variantIndex;
  final Color surfaceColor;
  final double size;

  const _NodeGraphicAvatar({
    required this.variantIndex,
    required this.surfaceColor,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final v = variants[variantIndex % variants.length];
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _AvatarRingsPainter(
              color: v.bg,
              surfaceColor: surfaceColor,
              seed: variantIndex,
            ),
          ),
          Container(
            width: size * 0.68,
            height: size * 0.68,
            decoration: BoxDecoration(color: v.bg, shape: BoxShape.circle),
            child: Icon(v.icon, size: size * 0.38, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _AvatarRingsPainter extends CustomPainter {
  final Color color;
  final Color surfaceColor;
  final int seed;

  _AvatarRingsPainter({
    required this.color,
    required this.surfaceColor,
    required this.seed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = size.width / 2;

    canvas.drawCircle(
      center,
      outer,
      Paint()..color = Color.lerp(surfaceColor, color, 0.18)!,
    );
    canvas.drawCircle(
      center,
      outer - 2,
      Paint()
        ..color = Color.lerp(surfaceColor, color, 0.42)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    final angle = (seed * 0.85) + 0.6;
    final orbitR = outer - 2;
    final dotCenter = Offset(
      center.dx + orbitR * math.cos(angle),
      center.dy + orbitR * math.sin(angle),
    );
    canvas.drawCircle(dotCenter, 3.2, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _AvatarRingsPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.surfaceColor != surfaceColor ||
      oldDelegate.seed != seed;
}

class _GroupedDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;
  final double scale;
  final VoidCallback? onCopy;

  const _GroupedDetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
    required this.scale,
    this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11 * scale,
                    fontWeight: FontWeight.w600,
                    color: c.textMuted,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13.5 * scale,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          if (onCopy != null)
            IconButton(
              tooltip: 'Copy $label',
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.copy_rounded, size: 16, color: c.textMuted),
              onPressed: onCopy,
            ),
        ],
      ),
    );
  }
}
