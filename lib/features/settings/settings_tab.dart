import 'package:material_ui/material_ui.dart';

import '../../core/models/tag_models.dart';
import '../../core/ui/mesh_theme.dart';
import '../../core/utils/display_formatters.dart';

class MeshPermissionItem {
  final String id;
  final String title;
  final String description;
  final bool granted;
  final IconData icon;
  final Color color;

  const MeshPermissionItem({
    required this.id,
    required this.title,
    required this.description,
    required this.granted,
    required this.icon,
    required this.color,
  });
}

/// Solid Material grouped Preferences screen with inline search, Text Size &
/// Date/Time/Location button-list pickers, and Permissions/Storage dialogs.
class SettingsTabView extends StatefulWidget {
  final double scale;
  final double bottomInset;
  final bool isDark;
  final VoidCallback? onToggleTheme;
  final String notifMode;
  final bool backgroundModeEnabled;
  final double textScale;
  final MeshDisplayFormats displayFormats;
  final bool hasPinSet;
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
  final Future<List<String>?> Function()? onClearDiagnosticEvents;
  final Future<void> Function()? onRestartMesh;
  final Future<void> Function()? onOpenPermissions;
  final Future<List<MeshPermissionItem>> Function()? onLoadPermissions;
  final Future<void> Function(String permissionId)? onRequestPermission;
  final VoidCallback? onOpenAppSettings;
  final Future<void> Function()? onRequestBatteryOptimization;
  final ValueChanged<String> onChangeNotifMode;
  final ValueChanged<bool> onToggleBackgroundMode;
  final ValueChanged<double> onChangeTextScale;
  final ValueChanged<MeshDisplayFormats>? onChangeDisplayFormats;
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
    this.displayFormats = MeshDisplayFormats.defaults,
    this.hasPinSet = false,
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
    this.onClearDiagnosticEvents,
    this.onRestartMesh,
    this.onOpenPermissions,
    this.onLoadPermissions,
    this.onRequestPermission,
    this.onOpenAppSettings,
    this.onRequestBatteryOptimization,
    required this.onChangeNotifMode,
    required this.onToggleBackgroundMode,
    required this.onChangeTextScale,
    this.onChangeDisplayFormats,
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

  String _formatSummaryLabel() {
    final sampleDate = DateTime(2026, 12, 7, 13, 30);
    return '${widget.displayFormats.formatDate(sampleDate)} · ${widget.displayFormats.formatTime(sampleDate)}';
  }

  Future<void> _openNotificationsDialog(BuildContext context) async {
    final options = [
      (
        id: 'both',
        title: 'Alerts + Messages',
        icon: Icons.notifications_active_rounded,
      ),
      (id: 'alerts', title: 'Only Alerts', icon: Icons.warning_amber_rounded),
      (id: 'messages', title: 'Only Messages', icon: Icons.forum_rounded),
      (
        id: 'off',
        title: widget.hasPinSet ? 'Muted (PIN)' : 'Muted',
        icon: Icons.notifications_off_rounded,
      ),
    ];

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final c = OfflineSosTheme.colorsOf(ctx);
        return _SolidBoxDialog(
          icon: Icons.notifications_rounded,
          iconColor: c.accent,
          title: 'Notifications',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: options.map((o) {
              final sel = widget.notifMode == o.id;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: sel ? c.solidTint(c.accent, 0.14) : c.surfaceSecondary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: sel ? c.accent : c.borderSubtle,
                      width: sel ? 1.5 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    onTap: () {
                      Navigator.pop(ctx);
                      widget.onChangeNotifMode(o.id);
                    },
                    leading: _ColoredIconTile(
                      icon: o.icon,
                      color: sel ? c.accent : c.textSecondary,
                    ),
                    title: Text(
                      o.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: c.textPrimary,
                      ),
                    ),
                    trailing: sel
                        ? Icon(Icons.check_circle_rounded, color: c.accent)
                        : null,
                  ),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  String _dateFormatLabel(MeshDateFormat fmt) {
    switch (fmt) {
      case MeshDateFormat.ddMmmYy:
        return '07 Dec 26';
      case MeshDateFormat.ddMmmYyyy:
        return '07 Dec 2026';
      case MeshDateFormat.ddMmYySlash:
        return '07/12/26';
      case MeshDateFormat.isoYyyyMmDd:
        return '2026-12-07';
    }
  }

  String _timeFormatLabel(MeshTimeFormat fmt) {
    switch (fmt) {
      case MeshTimeFormat.h12AmPm:
        return '1:30 PM (12h)';
      case MeshTimeFormat.h24:
        return '13:30 (24h)';
    }
  }

  String _locationFormatTitle(MeshLocationFormat fmt) {
    switch (fmt) {
      case MeshLocationFormat.decimal4:
        return 'Compact Decimal';
      case MeshLocationFormat.decimal5:
        return 'High Precision';
      case MeshLocationFormat.compass:
        return 'Compass Bearing';
      case MeshLocationFormat.dms:
        return 'DMS Coordinates';
    }
  }

  Future<T?> _showFormatOptionListDialog<T>(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required T currentValue,
    required List<({T value, String title, String sample})> options,
  }) {
    return showDialog<T>(
      context: context,
      builder: (ctx) {
        final c = OfflineSosTheme.colorsOf(ctx);
        return _SolidBoxDialog(
          icon: icon,
          iconColor: color,
          title: title,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: options.map((opt) {
              final sel = opt.value == currentValue;
              return Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Material(
                  color: sel ? c.solidTint(color, 0.14) : c.surfaceSecondary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                    side: BorderSide(
                      color: sel ? color : c.borderSubtle,
                      width: sel ? 1.4 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    dense: true,
                    onTap: () => Navigator.pop(ctx, opt.value),
                    title: Text(
                      opt.title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                      ),
                    ),
                    subtitle: opt.sample.isNotEmpty
                        ? Text(
                            opt.sample,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: c.textSecondary,
                            ),
                          )
                        : null,
                    trailing: sel
                        ? Icon(Icons.check_circle_rounded, color: color)
                        : Icon(
                            Icons.radio_button_unchecked_rounded,
                            size: 18,
                            color: c.textMuted,
                          ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Future<void> _openDisplayFormatsDialog(BuildContext context) async {
    var draft = widget.displayFormats;
    final previewTime = DateTime(2026, 12, 7, 13, 30);
    const previewLat = 26.74123;
    const previewLng = 83.37981;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) {
          final c = OfflineSosTheme.colorsOf(ctx);
          final previewDate = draft.formatDateTime(previewTime);
          final previewLoc = draft.formatCoords(previewLat, previewLng);

          return _SolidBoxDialog(
            icon: Icons.calendar_month_rounded,
            iconColor: c.info,
            title: 'Date, Time & Location',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.surfaceSecondary,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.solidBorder(c.info, 0.45)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'LIVE MESSAGE PREVIEW',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: c.info,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.done_all_rounded,
                            size: 13.5,
                            color: c.success,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Received',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: c.success,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: c.solidTint(c.success, 0.16),
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: c.solidBorder(c.success, 0.4),
                              ),
                            ),
                            child: Text(
                              'Safe',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: c.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              previewDate,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: c.textPrimary,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                              ),
                              child: Text(
                                '•',
                                style: TextStyle(color: c.textMuted),
                              ),
                            ),
                            Icon(
                              Icons.location_on_rounded,
                              size: 13,
                              color: c.info,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              previewLoc,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: c.info,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _FormatSelectorButtonTile(
                  icon: Icons.today_rounded,
                  color: c.info,
                  label: 'Date Format',
                  valueLabel: _dateFormatLabel(draft.dateFormat),
                  onTap: () async {
                    final picked =
                        await _showFormatOptionListDialog<MeshDateFormat>(
                          ctx,
                          icon: Icons.today_rounded,
                          color: c.info,
                          title: 'Select Date Format',
                          currentValue: draft.dateFormat,
                          options: const [
                            (
                              value: MeshDateFormat.ddMmmYy,
                              title: '07 Dec 26',
                              sample: 'Day Month Year (short)',
                            ),
                            (
                              value: MeshDateFormat.ddMmmYyyy,
                              title: '07 Dec 2026',
                              sample: 'Day Month Full Year',
                            ),
                            (
                              value: MeshDateFormat.ddMmYySlash,
                              title: '07/12/26',
                              sample: 'Numeric DD/MM/YY',
                            ),
                            (
                              value: MeshDateFormat.isoYyyyMmDd,
                              title: '2026-12-07',
                              sample: 'ISO YYYY-MM-DD',
                            ),
                          ],
                        );
                    if (picked != null && ctx.mounted) {
                      draft = draft.copyWith(dateFormat: picked);
                      widget.onChangeDisplayFormats?.call(draft);
                      setDialog(() {});
                    }
                  },
                ),
                const SizedBox(height: 8),
                _FormatSelectorButtonTile(
                  icon: Icons.schedule_rounded,
                  color: const Color(0xFF8B5CF6),
                  label: 'Time Format',
                  valueLabel: _timeFormatLabel(draft.timeFormat),
                  onTap: () async {
                    final picked =
                        await _showFormatOptionListDialog<MeshTimeFormat>(
                          ctx,
                          icon: Icons.schedule_rounded,
                          color: const Color(0xFF8B5CF6),
                          title: 'Select Time Format',
                          currentValue: draft.timeFormat,
                          options: const [
                            (
                              value: MeshTimeFormat.h12AmPm,
                              title: '1:30 PM (12h)',
                              sample: '12-hour clock with AM / PM',
                            ),
                            (
                              value: MeshTimeFormat.h24,
                              title: '13:30 (24h)',
                              sample: '24-hour military format',
                            ),
                          ],
                        );
                    if (picked != null && ctx.mounted) {
                      draft = draft.copyWith(timeFormat: picked);
                      widget.onChangeDisplayFormats?.call(draft);
                      setDialog(() {});
                    }
                  },
                ),
                const SizedBox(height: 8),
                _FormatSelectorButtonTile(
                  icon: Icons.location_on_rounded,
                  color: c.success,
                  label: 'Location Format',
                  valueLabel:
                      '${_locationFormatTitle(draft.locationFormat)} ($previewLoc)',
                  onTap: () async {
                    final picked =
                        await _showFormatOptionListDialog<MeshLocationFormat>(
                          ctx,
                          icon: Icons.location_on_rounded,
                          color: c.success,
                          title: 'Select Location Format',
                          currentValue: draft.locationFormat,
                          options: const [
                            (
                              value: MeshLocationFormat.decimal4,
                              title: 'Compact Decimal',
                              sample: '26.7412, 83.3798',
                            ),
                            (
                              value: MeshLocationFormat.decimal5,
                              title: 'High Precision',
                              sample: '26.74123, 83.37981',
                            ),
                            (
                              value: MeshLocationFormat.compass,
                              title: 'Compass Bearing',
                              sample: '26.7412° N, 83.3798° E',
                            ),
                            (
                              value: MeshLocationFormat.dms,
                              title: 'DMS Coordinates',
                              sample: "26°44'28\"N, 83°22'47\"E",
                            ),
                          ],
                        );
                    if (picked != null && ctx.mounted) {
                      draft = draft.copyWith(locationFormat: picked);
                      widget.onChangeDisplayFormats?.call(draft);
                      setDialog(() {});
                    }
                  },
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: c.infoButton,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.done_rounded, size: 18),
                  label: const Text('Done'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openPermissionsDialog(BuildContext context) async {
    if (widget.onLoadPermissions == null) {
      await widget.onOpenPermissions?.call();
      return;
    }

    Future<List<MeshPermissionItem>> loadFuture = widget.onLoadPermissions!();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => FutureBuilder<List<MeshPermissionItem>>(
          future: loadFuture,
          builder: (ctx, snapshot) {
            final c = OfflineSosTheme.colorsOf(ctx);
            final loading =
                snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData;
            final items = snapshot.data ?? const <MeshPermissionItem>[];
            final allowed = items.where((i) => i.granted).toList();
            final denied = items.where((i) => !i.granted).toList();

            return _SolidBoxDialog(
              icon: Icons.admin_panel_settings_rounded,
              iconColor: const Color(0xFF8B5CF6),
              title: 'App Permissions',
              subtitle: loading
                  ? 'Checking permission status…'
                  : '${allowed.length} Allowed · ${denied.length} Not Allowed',
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else
                      Flexible(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (denied.isNotEmpty) ...[
                                Text(
                                  'NOT ALLOWED (${denied.length})',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                    color: c.warning,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                for (final perm in denied)
                                  _PermissionStatusTile(
                                    item: perm,
                                    onAllow: widget.onRequestPermission == null
                                        ? null
                                        : () async {
                                            await widget.onRequestPermission!(
                                              perm.id,
                                            );
                                            loadFuture =
                                                widget.onLoadPermissions!();
                                            if (ctx.mounted) setDialog(() {});
                                          },
                                  ),
                                const SizedBox(height: 10),
                              ],
                              Text(
                                'ALLOWED (${allowed.length})',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: c.success,
                                ),
                              ),
                              const SizedBox(height: 6),
                              if (allowed.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    'No permissions granted yet.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: c.textMuted,
                                    ),
                                  ),
                                )
                              else
                                for (final perm in allowed)
                                  _PermissionStatusTile(item: perm),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              loadFuture = widget.onLoadPermissions!();
                              if (ctx.mounted) setDialog(() {});
                            },
                            icon: const Icon(Icons.refresh_rounded, size: 17),
                            label: const Text('Refresh'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              (widget.onOpenAppSettings ??
                                      widget.onOpenPermissions)
                                  ?.call();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: c.infoButton,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.settings_outlined, size: 17),
                            label: const Text('App Info'),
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
      ),
    );
  }

  Future<void> _openTextSizeDialog(BuildContext context) async {
    final activePct = (widget.textScale * 100).round();
    final picked = await _showFormatOptionListDialog<int>(
      context,
      icon: Icons.text_fields_rounded,
      color: OfflineSosTheme.colorsOf(context).info,
      title: 'Select Text Size',
      currentValue: activePct,
      options: const [
        (value: 50, title: '50%', sample: ''),
        (value: 75, title: '75%', sample: ''),
        (value: 100, title: '100%', sample: ''),
        (value: 125, title: '125%', sample: ''),
        (value: 150, title: '150%', sample: ''),
        (value: 175, title: '175%', sample: ''),
        (value: 200, title: '200%', sample: ''),
      ],
    );
    if (picked != null) {
      widget.onChangeTextScale(picked / 100.0);
    }
  }

  Future<void> _openTagManagerDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) {
          final c = OfflineSosTheme.colorsOf(ctx);
          return Dialog(
            backgroundColor: c.surface,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 24,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: c.border),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.80,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        _ColoredIconTile(
                          icon: Icons.local_offer_rounded,
                          color: c.accent,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tags & Preset Messages',
                                style: TextStyle(
                                  fontSize: 16.5 * widget.scale,
                                  fontWeight: FontWeight.w800,
                                  color: c.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.pop(ctx),
                          icon: Icon(Icons.close_rounded, color: c.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: widget.allTags.map((tag) {
                          final isBuiltIn = widget.builtInTagNames.contains(
                            tag.name,
                          );
                          final tagColor = c.readableTagColor(tag.color);
                          final routedAsAlert = widget.isAlertTag(tag.name);
                          final badgeColor = routedAsAlert ? c.accent : c.info;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Material(
                              color: c.surfaceSecondary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(color: c.borderSubtle),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: ListTile(
                                onTap: () {
                                  Navigator.pop(ctx);
                                  widget.onEditTag(tag);
                                },
                                leading: _ColoredIconTile(
                                  icon: tag.icon,
                                  color: tagColor,
                                ),
                                title: Text(
                                  tag.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: c.textPrimary,
                                  ),
                                ),
                                subtitle: Text(
                                  tag.defaultValue?.isNotEmpty == true
                                      ? tag.defaultValue!
                                      : tag.subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: c.textSecondary,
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
                                          color: c.solidTint(badgeColor, 0.15),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color: c.solidBorder(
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
                                          if (ctx.mounted) setDialog(() {});
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: c.solidTint(
                                              badgeColor,
                                              0.16,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: Border.all(
                                              color: c.solidBorder(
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
                                                routedAsAlert
                                                    ? 'Alert'
                                                    : 'Chat',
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
                                          color: c.danger,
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
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              widget.onAddCustomTag();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: c.accent,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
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
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text('Reset'),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openStorageAndLogDialog(BuildContext context) async {
    bool showActivityLog = false;
    var diagnosticEvents = List<String>.from(widget.diagnosticEvents);

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) {
          final c = OfflineSosTheme.colorsOf(ctx);
          return _SolidBoxDialog(
            icon: Icons.storage_rounded,
            iconColor: c.info,
            title: 'Storage & Activity',
            subtitle:
                '${formatStorageSize(widget.storageBytes)} stored locally',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                        value: formatStorageSize(widget.storageBytes),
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
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: c.surfaceSecondary,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => setDialog(
                                  () => showActivityLog = !showActivityLog,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 6,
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
                                        '${diagnosticEvents.length}',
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
                            ),
                            if (widget.onClearDiagnosticEvents != null)
                              TextButton(
                                key: const ValueKey<String>(
                                  'settings_clear_all_events',
                                ),
                                onPressed: diagnosticEvents.isEmpty
                                    ? null
                                    : () async {
                                        final updatedEvents = await widget
                                            .onClearDiagnosticEvents!
                                            .call();
                                        if (updatedEvents != null) {
                                          setDialog(
                                            () => diagnosticEvents =
                                                List<String>.from(
                                                  updatedEvents,
                                                ),
                                          );
                                        }
                                      },
                                style: TextButton.styleFrom(
                                  foregroundColor: c.danger,
                                  minimumSize: Size.zero,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 6,
                                  ),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  textStyle: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                child: const Text('Clear all'),
                              ),
                          ],
                        ),
                      ),
                      if (showActivityLog) ...[
                        Divider(height: 1, color: c.borderSubtle),
                        if (diagnosticEvents.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Text(
                              'No recent events.',
                              style: TextStyle(color: c.textMuted),
                            ),
                          )
                        else
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 180),
                            child: ListView.separated(
                              shrinkWrap: true,
                              padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                              itemCount: diagnosticEvents.length,
                              separatorBuilder: (_, _) =>
                                  Divider(height: 1, color: c.borderSubtle),
                              itemBuilder: (_, i) => Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 7,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(top: 5),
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
                                        diagnosticEvents[i],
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

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final s = widget.scale;

    final generalRows = <_PreferenceItem>[
      _PreferenceItem(
        icon: widget.isDark
            ? Icons.dark_mode_outlined
            : Icons.light_mode_outlined,
        iconColor: const Color(0xFF8B5CF6),
        title: 'Appearance',
        valueText: widget.isDark ? 'Dark' : 'Light',
        keywords: 'theme dark light mode color appearance',
        onTap: widget.onToggleTheme,
      ),
      _PreferenceItem(
        icon: Icons.shield_outlined,
        iconColor: c.success,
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
        iconColor: c.accent,
        title: 'Notifications',
        valueText: _notifShortLabel(),
        keywords: 'notifications alerts sound mute',
        onTap: () => _openNotificationsDialog(context),
      ),
      _PreferenceItem(
        icon: Icons.calendar_month_outlined,
        iconColor: c.info,
        title: 'Date, Time & Location',
        subtitle: _formatSummaryLabel(),
        valueText: 'Edit',
        keywords: 'date time location format am pm gps presets',
        onTap: () => _openDisplayFormatsDialog(context),
      ),
      _PreferenceItem(
        icon: Icons.text_fields_rounded,
        iconColor: c.info,
        title: 'Text Size',
        valueText: '${(widget.textScale * 100).round()}%',
        keywords: 'text size font accessibility scale',
        onTap: () => _openTextSizeDialog(context),
      ),
    ];

    final meshRows = <_PreferenceItem>[
      _PreferenceItem(
        icon: Icons.local_offer_outlined,
        iconColor: c.accent,
        title: 'Tags & Preset Messages',
        valueText: '${widget.allTags.length}',
        keywords: 'tags presets custom sos alert routing',
        onTap: () => _openTagManagerDialog(context),
      ),
      _PreferenceItem(
        icon: Icons.hub_outlined,
        iconColor: c.success,
        title: 'Mesh Diagnostics',
        valueText:
            '${widget.connectedPeers.length} peer${widget.connectedPeers.length == 1 ? '' : 's'}',
        keywords: 'radar mesh diagnostics peers topology',
        onTap: widget.onOpenDiagnostics,
      ),
      _PreferenceItem(
        icon: Icons.refresh_rounded,
        iconColor: c.info,
        title: 'Rescan Mesh Network',
        valueText: widget.meshActive ? 'Active' : 'Idle',
        keywords: 'rescan refresh discover bluetooth wifi',
        onTap: () => widget.onRestartMesh?.call(),
      ),
    ];

    final systemRows = <_PreferenceItem>[
      _PreferenceItem(
        icon: Icons.admin_panel_settings_outlined,
        iconColor: const Color(0xFF8B5CF6),
        title: 'Permissions',
        valueText: 'Review',
        keywords: 'permissions bluetooth location nearby allowed denied wifi',
        onTap: () => _openPermissionsDialog(context),
      ),
      _PreferenceItem(
        icon: Icons.battery_saver_rounded,
        iconColor: c.success,
        title: 'Battery Optimization',
        valueText: 'Settings',
        keywords: 'battery power saver background unrestricted exemption',
        onTap: () => widget.onRequestBatteryOptimization?.call(),
      ),
      _PreferenceItem(
        icon: Icons.storage_outlined,
        iconColor: c.warning,
        title: 'Storage & Activity',
        subtitle:
            '${widget.storedMessageCount} msgs · ${widget.duplicatesDropped} dropped',
        valueText: formatStorageSize(widget.storageBytes),
        keywords: 'storage bytes packets log activity',
        onTap: () => _openStorageAndLogDialog(context),
      ),
    ];

    final query = _searchQuery.trim().toLowerCase();
    final allSearchable = [...generalRows, ...meshRows, ...systemRows];
    final filteredRows = query.isEmpty
        ? null
        : allSearchable
              .where(
                (r) =>
                    r.title.toLowerCase().contains(query) ||
                    (r.subtitle?.toLowerCase().contains(query) ?? false) ||
                    r.keywords.contains(query),
              )
              .toList();

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 4, 16, widget.bottomInset + 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 6, 0, 12),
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
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: c.border),
                          ),
                        ),
                      )
                    : Text(
                        'Preferences',
                        style: TextStyle(
                          fontSize: 21 * s,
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
            widget.meshDiagnosticHint!.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(14),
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
          const SizedBox(height: 12),
        ],

        if (filteredRows != null) ...[
          if (filteredRows.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: c.border),
              ),
              child: Center(
                child: Text(
                  'No matching settings found',
                  style: TextStyle(fontSize: 14 * s, color: c.textMuted),
                ),
              ),
            )
          else
            _PreferenceGroupCard(items: filteredRows, scale: s),
        ] else ...[
          _PreferenceGroupCard(items: generalRows, scale: s),
          const SizedBox(height: 12),
          _PreferenceGroupCard(items: meshRows, scale: s),
          const SizedBox(height: 12),
          _PreferenceGroupCard(items: systemRows, scale: s),
        ],
      ],
    );
  }
}

class _PreferenceItem {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final String? valueText;
  final String keywords;
  final Widget? trailingWidget;
  final VoidCallback? onTap;

  const _PreferenceItem({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.valueText,
    required this.keywords,
    this.trailingWidget,
    this.onTap,
  });
}

class _PreferenceGroupCard extends StatelessWidget {
  final List<_PreferenceItem> items;
  final double scale;

  const _PreferenceGroupCard({required this.items, required this.scale});

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            _PreferenceListRow(item: items[i], scale: scale),
            if (i < items.length - 1)
              Divider(height: 1, indent: 56, color: c.borderSubtle),
          ],
        ],
      ),
    );
  }
}

class _PreferenceListRow extends StatelessWidget {
  final _PreferenceItem item;
  final double scale;

  const _PreferenceListRow({required this.item, required this.scale});

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final badgeColor = c.readableTagColor(item.iconColor);
    return InkWell(
      onTap: item.onTap,
      highlightColor: c.solidTint(c.accent, 0.12),
      splashColor: c.solidTint(c.accent, 0.08),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: c.solidTint(badgeColor, 0.16),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(item.icon, size: 17.5, color: badgeColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14 * scale,
                      fontWeight: FontWeight.w600,
                      color: c.textPrimary,
                    ),
                  ),
                  if (item.subtitle != null && item.subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11 * scale,
                        color: c.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (item.trailingWidget != null)
              item.trailingWidget!
            else ...[
              if (item.valueText != null) ...[
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 118),
                  child: Text(
                    item.valueText!,
                    maxLines: 2,
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5 * scale,
                      fontWeight: FontWeight.w600,
                      color: c.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Icon(Icons.chevron_right_rounded, size: 19, color: c.textMuted),
            ],
          ],
        ),
      ),
    );
  }
}

class _SolidBoxDialog extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final Widget child;

  const _SolidBoxDialog({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    return Dialog(
      backgroundColor: c.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: c.border),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _ColoredIconTile(icon: icon, color: iconColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: c.textPrimary,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty)
                        Text(
                          subtitle!,
                          style: TextStyle(fontSize: 11.5, color: c.textMuted),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: c.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _ColoredIconTile extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _ColoredIconTile({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    final readable = c.readableTagColor(color);
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: c.solidTint(readable, 0.16),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.solidBorder(readable, 0.35)),
      ),
      child: Icon(icon, size: 18, color: readable),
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
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: c.textPrimary,
              ),
            ),
          ),
          Text(
            label,
            maxLines: 2,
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

class _FormatSelectorButtonTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String valueLabel;
  final VoidCallback onTap;

  const _FormatSelectorButtonTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.valueLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    return Material(
      color: c.surfaceSecondary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: c.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              _ColoredIconTile(icon: icon, color: color),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: c.textMuted,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      valueLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: c.solidTint(color, 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.solidBorder(color, 0.42)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Select',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: color,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionStatusTile extends StatelessWidget {
  final MeshPermissionItem item;
  final VoidCallback? onAllow;

  const _PermissionStatusTile({required this.item, this.onAllow});

  @override
  Widget build(BuildContext context) {
    final c = OfflineSosTheme.colorsOf(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: c.surfaceSecondary,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: c.solidBorder(item.color, 0.38)),
      ),
      child: Row(
        children: [
          _ColoredIconTile(icon: item.icon, color: item.color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
                Text(
                  item.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: c.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (item.granted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: c.solidTint(c.success, 0.16),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                'Allowed',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: c.success,
                ),
              ),
            )
          else if (onAllow != null)
            FilledButton.tonal(
              onPressed: onAllow,
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                backgroundColor: c.solidTint(item.color, 0.2),
                foregroundColor: item.color,
              ),
              child: const Text(
                'Allow',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
              ),
            )
          else
            Text(
              'Denied',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: c.warning,
              ),
            ),
        ],
      ),
    );
  }
}
