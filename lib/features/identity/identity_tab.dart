import 'package:material_ui/material_ui.dart';

import '../../core/models/tag_models.dart';

class IdentityTabView extends StatelessWidget {
  final double scale;
  final double bottomInset;
  final String? pinCode;
  final bool identityUnlocked;
  final String effectiveDisplayName;
  final String fallbackNodeId;
  final String savedDeviceName;
  final String guardianName;
  final String guardianPhone;
  final String medName;
  final String medPhone;
  final String medParentPhone;
  final String medAddress;
  final String medIdName;
  final String medIdNumber;
  final List<ExtraDetailEntry> extraDetails;
  final VoidCallback onSetOrChangePin;
  final VoidCallback onLockNow;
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
    required this.identityUnlocked,
    required this.effectiveDisplayName,
    required this.fallbackNodeId,
    required this.savedDeviceName,
    required this.guardianName,
    required this.guardianPhone,
    required this.medName,
    required this.medPhone,
    required this.medParentPhone,
    required this.medAddress,
    required this.medIdName,
    required this.medIdNumber,
    required this.extraDetails,
    required this.onSetOrChangePin,
    required this.onLockNow,
    required this.onForgotPin,
    required this.onEditOwnerAndDetails,
    required this.onEditGuardian,
    required this.onClearGuardian,
    required this.onClearPersonalDetails,
  });

  @override
  Widget build(BuildContext context) {
    final hasPin = pinCode != null && RegExp(r'^\d{4}$').hasMatch(pinCode!);
    final canViewSensitive = !hasPin || identityUnlocked;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(12, 10, 12, 16 + bottomInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0E131F),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: hasPin ? const Color(0xFF38BDF8) : Colors.white12,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      hasPin ? Icons.lock_rounded : Icons.lock_open_rounded,
                      size: 18,
                      color: hasPin
                          ? (identityUnlocked
                                ? const Color(0xFF30D158)
                                : const Color(0xFF38BDF8))
                          : Colors.white60,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hasPin
                            ? (identityUnlocked
                                  ? '4-Digit PIN Active (Unlocked)'
                                  : '4-Digit PIN Lock Active')
                            : '4-Digit PIN Lock (Not Set)',
                        style: TextStyle(
                          fontSize: 13.5 * scale,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  hasPin
                      ? 'Protects personal/medical details, guardian info, and editing identity/tags.'
                      : 'Optional: set a 4-digit PIN to protect personal/medical details and edits.',
                  style: TextStyle(
                    fontSize: 11.5 * scale,
                    color: Colors.white60,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0284C7),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: onSetOrChangePin,
                      icon: const Icon(Icons.pin_rounded, size: 17),
                      label: Text(
                        hasPin ? 'Change PIN' : 'Set 4-Digit PIN',
                        style: TextStyle(fontSize: 12 * scale),
                      ),
                    ),
                    if (hasPin && identityUnlocked)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                        ),
                        onPressed: onLockNow,
                        icon: const Icon(Icons.lock_rounded, size: 17),
                        label: Text(
                          'Lock Now',
                          style: TextStyle(fontSize: 12 * scale),
                        ),
                      ),
                    if (hasPin)
                      TextButton(
                        onPressed: onForgotPin,
                        child: Text(
                          'Forgot PIN?',
                          style: TextStyle(
                            fontSize: 12 * scale,
                            color: const Color(0xFF38BDF8),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0E131F),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Owner & Device Identity',
                  style: TextStyle(
                    fontSize: 14 * scale,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Display Name: $effectiveDisplayName',
                  style: TextStyle(
                    fontSize: 13 * scale,
                    color: const Color(0xFF38BDF8),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Node Fallback ID: $fallbackNodeId',
                  style: TextStyle(
                    fontSize: 11.5 * scale,
                    color: Colors.white60,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Saved Name: ${savedDeviceName.isNotEmpty ? savedDeviceName : 'Not set (using device model)'}',
                  style: TextStyle(fontSize: 12 * scale, color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0E131F),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Guardian Details (Single)',
                        style: TextStyle(
                          fontSize: 13.5 * scale,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onEditGuardian,
                      icon: const Icon(Icons.edit_rounded, size: 16),
                      label: Text(
                        'Edit',
                        style: TextStyle(fontSize: 12 * scale),
                      ),
                    ),
                  ],
                ),
                if (!canViewSensitive)
                  Text(
                    'Locked by 4-digit PIN. Tap Edit to unlock.',
                    style: TextStyle(
                      fontSize: 12 * scale,
                      color: Colors.white54,
                    ),
                  )
                else if (guardianName.isEmpty && guardianPhone.isEmpty)
                  Text(
                    'No guardian set yet.',
                    style: TextStyle(
                      fontSize: 12 * scale,
                      color: Colors.white54,
                    ),
                  )
                else ...[
                  if (guardianName.isNotEmpty)
                    Text(
                      'Name: $guardianName',
                      style: TextStyle(
                        fontSize: 12.5 * scale,
                        color: Colors.white,
                      ),
                    ),
                  if (guardianPhone.isNotEmpty)
                    Text(
                      'Phone: $guardianPhone',
                      style: TextStyle(
                        fontSize: 12.5 * scale,
                        color: const Color(0xFF38BDF8),
                      ),
                    ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: onClearGuardian,
                      child: Text(
                        'Remove Guardian',
                        style: TextStyle(
                          fontSize: 11.5 * scale,
                          color: const Color(0xFFFF453A),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0E131F),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Personal / Medical Details',
                  style: TextStyle(
                    fontSize: 13.5 * scale,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                if (!canViewSensitive)
                  Text(
                    'Locked by 4-digit PIN. Tap "Edit Details" below to unlock.',
                    style: TextStyle(
                      fontSize: 12 * scale,
                      color: Colors.white54,
                    ),
                  )
                else ...[
                  Text(
                    'Name: ${medName.isNotEmpty ? medName : '-'}',
                    style: TextStyle(
                      fontSize: 12 * scale,
                      color: Colors.white70,
                    ),
                  ),
                  Text(
                    'Phone: ${medPhone.isNotEmpty ? medPhone : '-'}',
                    style: TextStyle(
                      fontSize: 12 * scale,
                      color: Colors.white70,
                    ),
                  ),
                  Text(
                    'Parent Phone: ${medParentPhone.isNotEmpty ? medParentPhone : '-'}',
                    style: TextStyle(
                      fontSize: 12 * scale,
                      color: Colors.white70,
                    ),
                  ),
                  Text(
                    'Address: ${medAddress.isNotEmpty ? medAddress : '-'}',
                    style: TextStyle(
                      fontSize: 12 * scale,
                      color: Colors.white70,
                    ),
                  ),
                  Text(
                    'ID: ${medIdName.isNotEmpty || medIdNumber.isNotEmpty ? '$medIdName $medIdNumber'.trim() : '-'}',
                    style: TextStyle(
                      fontSize: 12 * scale,
                      color: Colors.white70,
                    ),
                  ),
                  if (extraDetails.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    ...extraDetails.map(
                      (e) => Text(
                        '${e.label.isNotEmpty ? e.label : 'Detail'}: ${e.value}',
                        style: TextStyle(
                          fontSize: 12 * scale,
                          color: const Color(0xFF38BDF8),
                        ),
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0284C7),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: onEditOwnerAndDetails,
                      icon: const Icon(Icons.edit_note_rounded, size: 18),
                      label: Text(
                        'Edit Details',
                        style: TextStyle(fontSize: 12 * scale),
                      ),
                    ),
                    if (canViewSensitive)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFFF453A),
                          side: const BorderSide(color: Colors.white24),
                        ),
                        onPressed: onClearPersonalDetails,
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 17,
                        ),
                        label: Text(
                          'Clear Details',
                          style: TextStyle(fontSize: 12 * scale),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
