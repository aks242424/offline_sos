import 'package:material_ui/material_ui.dart';

import '../../core/models/tag_models.dart';
import '../../core/network/nearby_mesh_service.dart';
import '../../core/ui/mesh_theme.dart';

/// Clean Preferences-style Settings list with inline search, crisp icons,
/// hairline dividers, and bottom sheets for detailed controls.
class SettingsTabView extends StatefulWidget {
  final double scale;
  final double bottomInset;
  final bool isDark;
  final VoidCallback? onToggleTheme;
  final String notifMode;
  final bool backgroundModeEnabled;
  final double textScale;
  final List<MeshTagItem> allTags;
  final List<String> builtInTagNames;
  final bool Function(String tagName) isAlertTag;
  final String effectiveDisplayName;
  final Map<String, String> connectedPeers;
  final int discoveredCount;
  final bool meshActive;
  final String? meshDiagnosticHint;
  final int storedMessageCount;
  final int storageBytes;
  final int duplicatesDropped;
  final List<String> diagnosticEvents;
  final VoidCallback? onOpenDiagnostics;
  final Future<void> Function()? onRestartMesh;
  final Future<void> Function()? onOpenPermissions;
  final Future<void> Function()? onRequestBatteryOptimization;
  final ValueChanged<String> onChangeNotifMode;
  final ValueChanged<bool> onToggleBackgroundMode;
  final ValueChanged<double> onChangeTextScale;
  final Future<void> Function(String tagName, bool value) onSetTagAlertOverride;
  final ValueChanged<MeshTagItem> onEditTag;
  final ValueChanged<MeshTagItem> onDeleteCustomTag;
  final VoidCallback onAddCustomTag;
  final VoidCallback? onResetTagPresets;

  const SettingsTabView({
    super.key,
    required this.scale,
    required this.bottomInset,
    this.isDark = true,
    this.onToggleTheme,
    required this.notifMode,
    required this.backgroundModeEnabled,
    required this.textScale,
    required this.allTags,
    required this.builtInTagNames,
    required this.isAlertTag,
    this.effectiveDisplayName = 'OfflineNode',
    this.connectedPeers = const {},
    this.discoveredCount = 0,
    this.meshActive = false,
    this.meshDiagnosticHint,
    this.storedMessageCount = 0,
    this.storageBytes = 0,
    this.duplicatesDropped = 0,
    this.diagnosticEvents = const [],
    this.onOpenDiagnostics,
    this.onRestartMesh,
    this.onOpenPermissions,
    this.onRequestBatteryOptimization,
    required this.onChangeNotifMode,
    required this.onToggleBackgroundMode,
    required this.onChangeTextScale,
    required this.onSetTagAlertOverride,
    required this.onEditTag,
    required this.onDeleteCustomTag,
    required this.onAddCustomTag,
    this.onResetTagPresets,
  });

  @override
  State<SettingsTabView> createState() => _SettingsTabViewState();
}

class _SettingsTabViewState extends State<SettingsTabView> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _searching = false;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _notifShortLabel() {
    switch (widget.notifMode) {
      case 'alerts':
        return 'Alerts only';
      case 'messages':
        return 'Chat only';
      case 'off':
        return 'Muted';
      default:
        return 'Alerts + Chat';
    }
  }

  Future<void> _openNotificationsSheet(BuildContext context) async {
    final options = [
      (
        id: 'both',
        title: 'Alerts + Messages',
        desc: 'Notify on every incoming alert and chat',
        icon: Icons.notifications_active_outlined,
      ),
      (
        id: 'alerts',
        title: 'Only Alerts',
        desc: 'Ring only on emergency SOS alerts',
        icon: Icons.warning_amber_rounded,
      ),
      (
        id: 'messages',
        title: 'Only Messages',
        desc: 'Notify on chat packets only',
        icon: Icons.forum_outlined,
      ),
      (
        id: 'off',
        title: 'Muted (PIN)',
        desc: 'Silent background logging only',
        icon: Icons.notifications_off_outlined,
      ),
    ];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final colors = OfflineSosTheme.colorsOf(ctx);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Notifications',
                style: TextStyle(
                  fontSize: 17 * widget.scale,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              ...options.map((o) {
                final sel = widget.notifMode == o.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: sel ? colors.accent : colors.borderSubtle,
                      ),
                    ),
                    tileColor: colors.surfaceSecondary,
                    leading: Icon(
                      o.icon,
                      size: 20,
                      color: sel ? colors.accent : colors.textSecondary,
                    ),
                    title: Text(
                      o.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      o.desc,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colors.textSecondary,
                      ),
                    ),
                    trailing: sel
                        ? Icon(Icons.check_circle_rounded, color: colors.accent)
                        : null,
                    onTap: () {
                      Navigator.pop(ctx);
                      widget.onChangeNotifMode(o.id);
                    },
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openTextScaleSheet(BuildContext context) async {
    double current = widget.textScale;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final colors = OfflineSosTheme.colorsOf(ctx);
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Text Size · ${(current * 100).round()}%',
                  style: TextStyle(
                    fontSize: 17 * current,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Message font scale preview',
                  style: TextStyle(
                    fontSize: 13 * current,
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Slider(
                  value: current,
                  min: 0.90,
                  max: 1.20,
                  divisions: 6,
                  onChanged: (v) {
                    setSheet(() => current = v);
                    widget.onChangeTextScale(v);
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openMeshConfigSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final c = OfflineSosTheme.colorsOf(ctx);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Mesh Network',
                style: TextStyle(
                  fontSize: 17 * widget.scale,
                  fontWeight: FontWeight.w800,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              _InfoSheetRow(
                label: 'Service ID',
                value: NearbyMeshService.defaultServiceId,
              ),
              const _InfoSheetRow(label: 'Strategy', value: 'P2P_CLUSTER'),
              const _InfoSheetRow(label: 'Hop Limit', value: '3–7 hops'),
              _InfoSheetRow(label: 'Node', value: widget.effectiveDisplayName),
              _InfoSheetRow(
                label: 'Peers',
                value:
                    '${widget.connectedPeers.length} linked · ${(widget.discoveredCount - widget.connectedPeers.length).clamp(0, 99)} scanning',
              ),
              if (widget.onRestartMesh != null) ...[
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    widget.onRestartMesh!();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: c.accent,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Rescan Mesh'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _openTagManagerSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final colors = OfflineSosTheme.colorsOf(ctx);
          return DraggableScrollableSheet(
            initialChildSize: 0.78,
            minChildSize: 0.45,
            maxChildSize: 0.92,
            expand: false,
            builder: (ctx, scrollCtrl) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tags & Preset Messages',
                        style: TextStyle(
                          fontSize: 17 * widget.scale,
                          fontWeight: FontWeight.w800,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Important tags route to Alerts; custom tags default to Chat (PIN needed to switch). Tap a tag to choose preset messages.',
                        style: TextStyle(
                          fontSize: 11.5 * widget.scale,
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                    children: [
                      ...widget.allTags.map((tag) {
                        final isBuiltIn = widget.builtInTagNames.contains(
                          tag.name,
                        );
                        final tagColor = colors.readableTagColor(tag.color);
                        final routedAsAlert = widget.isAlertTag(tag.name);
                        final badgeColor = routedAsAlert
                            ? colors.accent
                            : colors.info;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: colors.surfaceSecondary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(color: colors.borderSubtle),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                            onTap: () {
                              Navigator.pop(ctx);
                              widget.onEditTag(tag);
                            },
                            leading: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: colors.solidTint(tagColor, 0.16),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(tag.icon, size: 19, color: tagColor),
                            ),
                            title: Text(
                              tag.name,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: colors.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              tag.defaultValue?.isNotEmpty == true
                                  ? tag.defaultValue!
                                  : tag.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: colors.textSecondary,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isBuiltIn)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors.solidTint(badgeColor, 0.15),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: colors.solidBorder(
                                          badgeColor,
                                          0.4,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          routedAsAlert
                                              ? Icons.warning_amber_rounded
                                              : Icons.forum_rounded,
                                          size: 13,
                                          color: badgeColor,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          routedAsAlert ? 'Alert' : 'Chat',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: badgeColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                else ...[
                                  InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () async {
                                      await widget.onSetTagAlertOverride(
                                        tag.name,
                                        !routedAsAlert,
                                      );
                                      if (ctx.mounted) setSheet(() {});
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.solidTint(
                                          badgeColor,
                                          0.16,
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: colors.solidBorder(
                                            badgeColor,
                                            0.5,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.lock_outline_rounded,
                                            size: 12,
                                            color: badgeColor,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            routedAsAlert ? 'Alert' : 'Chat',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: badgeColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: colors.danger,
                                    ),
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      widget.onDeleteCustomTag(tag);
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        );
                      }),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            widget.onAddCustomTag();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.accent,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add Tag'),
                        ),
                      ),
                      if (widget.onResetTagPresets != null) ...[
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            widget.onResetTagPresets!();
                          },
                          child: const Text('Reset'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openStorageAndLogSheet(BuildContext context) async {
    final kbRaw = widget.storageBytes / 1024;
    final kbUsed = kbRaw.toStringAsFixed(1);
    final ratio = (kbRaw / 512.0).clamp(0.0, 1.0);
    bool showActivityLog = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final c = OfflineSosTheme.colorsOf(ctx);
          return DraggableScrollableSheet(
            initialChildSize: 0.56,
            minChildSize: 0.36,
            maxChildSize: 0.9,
            expand: false,
            builder: (ctx, scrollCtrl) => ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
              children: [
                Row(
                  children: [
                    Icon(Icons.storage_outlined, size: 20, color: c.info),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Storage & Activity',
                        style: TextStyle(
                          fontSize: 18 * widget.scale,
                          fontWeight: FontWeight.w800,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      '$kbUsed / 512 KB',
                      style: TextStyle(
                        fontSize: 11.5 * widget.scale,
                        fontWeight: FontWeight.w700,
                        color: c.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: widget.storageBytes == 0 ? 0.02 : ratio,
                    minHeight: 6,
                    backgroundColor: c.surfaceMuted,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      ratio > 0.8 ? c.warning : c.info,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StorageSheetStat(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: 'Messages',
                        value: '${widget.storedMessageCount}',
                        color: c.info,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StorageSheetStat(
                        icon: Icons.sd_storage_outlined,
                        label: 'Used Space',
                        value: '$kbUsed KB',
                        color: c.success,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StorageSheetStat(
                        icon: Icons.filter_alt_outlined,
                        label: 'Duplicates',
                        value: '${widget.duplicatesDropped}',
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  decoration: BoxDecoration(
                    color: c.surfaceSecondary,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () =>
                            setSheet(() => showActivityLog = !showActivityLog),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.history_rounded,
                                size: 17,
                                color: c.info,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Recent Events',
                                  style: TextStyle(
                                    fontSize: 13 * widget.scale,
                                    fontWeight: FontWeight.w800,
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                '${widget.diagnosticEvents.length}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: c.textMuted,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                showActivityLog
                                    ? Icons.expand_less_rounded
                                    : Icons.expand_more_rounded,
                                size: 19,
                                color: c.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (showActivityLog) ...[
                        Divider(height: 1, color: c.borderSubtle),
                        if (widget.diagnosticEvents.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Text(
                              'No recent events.',
                              style: TextStyle(color: c.textMuted),
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                            child: Column(
                              children: [
                                for (
                                  int i = 0;
                                  i < widget.diagnosticEvents.length;
                                  i++
                                ) ...[
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 7,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 5,
                                          ),
                                          child: Container(
                                            width: 6,
                                            height: 6,
                                            decoration: BoxDecoration(
                                              color: c.info,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            widget.diagnosticEvents[i],
                                            style: TextStyle(
                                              fontSize: 12 * widget.scale,
                                              height: 1.35,
                                              color: c.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (i < widget.diagnosticEvents.length - 1)
                                    Divider(height: 1, color: c.borderSubtle),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openAboutSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final c = OfflineSosTheme.colorsOf(ctx);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Privacy & About',
                style: TextStyle(
                  fontSize: 17 * widget.scale,
                  fontWeight: FontWeight.w800,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              const _InfoSheetRow(label: 'App', value: 'Offline SOS v2.1'),
              const _InfoSheetRow(
                label: 'Transport',
                value: 'Bluetooth + Wi-Fi via Nearby Connections',
              ),
              const _InfoSheetRow(
                label: 'Privacy',
                value: 'Local-only storage · zero cloud servers',
              ),
              _InfoSheetRow(
                label: 'Service ID',
                value: NearbyMeshService.defaultServiceId,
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
    final kbUsed = (widget.storageBytes / 1024).toStringAsFixed(1);

    final allRows = <_PreferenceItem>[
      _PreferenceItem(
        icon: widget.isDark
            ? Icons.dark_mode_outlined
            : Icons.light_mode_outlined,
        title: 'Appearance',
        valueText: widget.isDark ? 'Dark' : 'Light',
        keywords: 'theme dark light mode color',
        onTap: widget.onToggleTheme,
      ),
      _PreferenceItem(
        icon: Icons.shield_outlined,
        title: 'Run in Background',
        keywords: 'run in background guard service foreground monitoring',
        trailingWidget: Switch(
          value: widget.backgroundModeEnabled,
          onChanged: widget.onToggleBackgroundMode,
        ),
        onTap: () =>
            widget.onToggleBackgroundMode(!widget.backgroundModeEnabled),
      ),
      _PreferenceItem(
        icon: widget.notifMode == 'off'
            ? Icons.notifications_off_outlined
            : Icons.notifications_none_rounded,
        title: 'Notifications',
        valueText: _notifShortLabel(),
        keywords: 'notifications alerts sound mute',
        onTap: () => _openNotificationsSheet(context),
      ),
      _PreferenceItem(
        icon: Icons.text_fields_rounded,
        title: 'Text Size',
        valueText: '${(widget.textScale * 100).round()}%',
        keywords: 'font accessibility text scale size',
        onTap: () => _openTextScaleSheet(context),
      ),
      _PreferenceItem(
        icon: Icons.local_offer_outlined,
        title: 'Tags & Preset Messages',
        valueText: '${widget.allTags.length}',
        keywords: 'tags presets custom sos alert routing',
        onTap: () => _openTagManagerSheet(context),
      ),
      _PreferenceItem(
        icon: Icons.hub_outlined,
        title: 'Mesh Diagnostics',
        valueText:
            '${widget.connectedPeers.length} peer${widget.connectedPeers.length == 1 ? '' : 's'}',
        keywords: 'radar mesh diagnostics peers topology',
        onTap: widget.onOpenDiagnostics,
      ),
      _PreferenceItem(
        icon: Icons.refresh_rounded,
        title: 'Rescan Mesh Network',
        valueText: widget.meshActive ? 'Active' : 'Idle',
        keywords: 'rescan refresh discover bluetooth wifi',
        onTap: () => widget.onRestartMesh?.call(),
      ),
      _PreferenceItem(
        icon: Icons.settings_ethernet_rounded,
        title: 'Mesh Configuration',
        valueText: 'Cluster',
        keywords: 'cluster network hops configuration service',
        onTap: () => _openMeshConfigSheet(context),
      ),
      _PreferenceItem(
        icon: Icons.admin_panel_settings_outlined,
        title: 'Permissions',
        valueText: 'System',
        keywords: 'permissions bluetooth location nearby',
        onTap: () => widget.onOpenPermissions?.call(),
      ),
      _PreferenceItem(
        icon: Icons.battery_saver_rounded,
        title: 'Battery Optimization',
        valueText: 'Unrestricted',
        keywords: 'battery power saver background exemption',
        onTap: () => widget.onRequestBatteryOptimization?.call(),
      ),
      _PreferenceItem(
        icon: Icons.storage_outlined,
        title: 'Storage & Activity',
        valueText: '$kbUsed KB',
        keywords: 'storage bytes packets log activity',
        onTap: () => _openStorageAndLogSheet(context),
      ),
      _PreferenceItem(
        icon: Icons.info_outline_rounded,
        title: 'Privacy & About',
        valueText: 'v2.1',
        keywords: 'about privacy version info',
        onTap: () => _openAboutSheet(context),
      ),
    ];

    final query = _searchQuery.trim().toLowerCase();
    final visibleRows = query.isEmpty
        ? allRows
        : allRows
              .where(
                (r) =>
                    r.title.toLowerCase().contains(query) ||
                    r.keywords.contains(query),
              )
              .toList();

    return ListView(
      padding: EdgeInsets.fromLTRB(0, 4, 0, widget.bottomInset + 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: _searching
                    ? TextField(
                        controller: _searchCtrl,
                        autofocus: true,
                        onChanged: (v) => setState(() => _searchQuery = v),
                        decoration: InputDecoration(
                          hintText: 'Search preferences…',
                          isDense: true,
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: c.textMuted,
                          ),
                          filled: true,
                          fillColor: c.surface,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: c.border),
                          ),
                        ),
                      )
                    : Text(
                        'Preferences',
                        style: TextStyle(
                          fontSize: 20 * s,
                          fontWeight: FontWeight.w800,
                          color: c.textPrimary,
                        ),
                      ),
              ),
              IconButton(
                tooltip: _searching ? 'Close Search' : 'Search Preferences',
                icon: Icon(
                  _searching ? Icons.close_rounded : Icons.search_rounded,
                  size: 23,
                  color: c.textPrimary,
                ),
                onPressed: () {
                  setState(() {
                    if (_searching) {
                      _searching = false;
                      _searchQuery = '';
                      _searchCtrl.clear();
                    } else {
                      _searching = true;
                    }
                  });
                },
              ),
            ],
          ),
        ),

        if (widget.meshDiagnosticHint != null &&
            widget.meshDiagnosticHint!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.warning),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, size: 17, color: c.warning),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.meshDiagnosticHint!,
                      style: TextStyle(
                        fontSize: 12 * s,
                        color: c.warning,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        if (visibleRows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
            child: Center(
              child: Text(
                'No matching settings found',
                style: TextStyle(fontSize: 14 * s, color: c.textMuted),
              ),
            ),
          )
        else
          Material(
            color: c.surface,
            child: Column(
              children: [
                Divider(height: 1, color: c.borderSubtle),
                for (int i = 0; i < visibleRows.length; i++) ...[
                  _PreferenceListRow(
                    item: visibleRows[i],
                    scale: s,
                  ),
                  Divider(
                    height: 1,
                    indent: i == visibleRows.length - 1 ? 0 : 58,
                    color: c.borderSubtle,
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _PreferenceItem {
  final IconData icon;
  final String title;
  final String? valueText;
  final String keywords;
  final Widget? trailingWidget;
  final VoidCallback? onTap;

  const _PreferenceItem({
    required this.icon,
    required this.title,
    this.valueText,
    required this.keywords,
    this.trailingWidget,
    this.onTap,
  });
}

class _PreferenceListRow extends StatelessWidget {
  final _PreferenceItem item;
  final double scale;

  const _PreferenceListRow({required this.item, required this.scale});

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    return InkWell(
      onTap: item.onTap,
      highlightColor: c.solidTint(c.accent, 0.14),
      splashColor: c.solidTint(c.accent, 0.10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Icon(item.icon, size: 22, color: c.textPrimary),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15 * scale,
                  fontWeight: FontWeight.w500,
                  color: c.textPrimary,
                ),
              ),
            ),
            if (item.trailingWidget != null)
              item.trailingWidget!
            else ...[
              if (item.valueText != null) ...[
                Text(
                  item.valueText!,
                  style: TextStyle(
                    fontSize: 12.5 * scale,
                    fontWeight: FontWeight.w600,
                    color: c.textMuted,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: c.textMuted,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StorageSheetStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StorageSheetStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: c.surfaceSecondary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: c.textPrimary,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: c.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoSheetRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoSheetRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: c.surfaceSecondary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: c.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: c.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
