import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartplug/l10n/app_localizations.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/models/control_path.dart';
import '../../../data/models/event_models.dart';
import '../../../data/repositories/event_repository.dart';
import '../../providers/device_control_provider.dart';
import '../../providers/device_detail_provider.dart';
import '../../providers/device_list_provider.dart';
import '../../providers/ws_provider.dart';
import 'device_detail_strings.dart';

void _openChangeWifi(BuildContext context, dynamic device) {
  context.push(
    Uri(
      path: '/provision/ap-setup',
      queryParameters: {
        'serial': device.serial as String,
        'name': device.displayName as String,
        'wifiOnly': '1',
      },
    ).toString(),
  );
}

/// Back that always works: pop if there is a page below, else go home.
void _goBack(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/');
  }
}

class DeviceDetailScreen extends ConsumerStatefulWidget {
  final String deviceId;
  const DeviceDetailScreen({super.key, required this.deviceId});

  @override
  ConsumerState<DeviceDetailScreen> createState() => _DeviceDetailScreenState();
}

class _DeviceDetailScreenState extends ConsumerState<DeviceDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    // Open on Control: it is what people come here for.
    _tabController = TabController(length: 3, vsync: this, initialIndex: 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(deviceDetailProvider.notifier).fetch(widget.deviceId);
      ref.read(wsProvider.notifier).subscribeToDevice(widget.deviceId);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool _canAdmin(dynamic d) => d?.role == null || d?.role == 'admin';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final s = DeviceStrings.of(context);
    final deviceAsync = ref.watch(deviceDetailProvider);
    final device = deviceAsync.valueOrNull;

    return PopScope(
      canPop: context.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/');
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const BackButtonIcon(),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => _goBack(context),
          ),
          title: Text(device?.displayName ?? ''),
          actions: [
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: s.addPlug,
              onPressed: () => context.push('/provision/ap-setup'),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                switch (value) {
                  case 'shares':
                    context.push('/device/${widget.deviceId}/shares');
                  case 'events':
                    context.push('/device/${widget.deviceId}/events');
                  case 'rename':
                    _showRenameDialog();
                  case 'wifi':
                    final d = ref.read(deviceDetailProvider).valueOrNull;
                    if (d != null) _openChangeWifi(context, d);
                  case 'remove':
                    _confirmRemove();
                }
              },
              itemBuilder: (_) {
                final d = ref.read(deviceDetailProvider).valueOrNull;
                final admin = _canAdmin(d);
                return [
                  if (admin) PopupMenuItem(value: 'rename', child: Text(l10n.rename)),
                  if (admin) PopupMenuItem(value: 'shares', child: Text(l10n.shareAccess)),
                  PopupMenuItem(value: 'events', child: Text(l10n.eventHistory)),
                  if (admin)
                    PopupMenuItem(value: 'wifi', child: Text(l10n.changeWifiPassword)),
                  if (admin)
                    PopupMenuItem(
                      value: 'remove',
                      child: Text(l10n.removeDevice,
                          style: const TextStyle(color: AppTheme.error)),
                    ),
                ];
              },
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            tabs: [
              Tab(text: l10n.infoTab),
              Tab(text: l10n.controlTab),
              Tab(text: l10n.readingsTab),
            ],
          ),
        ),
        body: deviceAsync.when(
          data: (device) => TabBarView(
            controller: _tabController,
            children: [
              _InfoTab(
                device: device,
                canAdmin: _canAdmin(device),
                onRename: _showRenameDialog,
                onRemove: _confirmRemove,
                l10n: l10n,
              ),
              _ControlTab(device: device, deviceId: widget.deviceId, l10n: l10n),
              _ReadingsTab(device: device, deviceId: widget.deviceId, l10n: l10n),
            ],
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => _ErrorView(
            l10n: l10n,
            onRetry: () => ref.read(deviceDetailProvider.notifier).fetch(widget.deviceId),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmRemove() async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.removeDevice),
        content: Text(l10n.removeDeviceConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final device = ref.read(deviceDetailProvider).valueOrNull;
    final removed = await ref
        .read(deviceListProvider.notifier)
        .removeDevice(widget.deviceId, serial: device?.serial);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(removed ? l10n.deviceRemoved : l10n.removeDeviceFailed)),
    );
    if (removed) _goBack(context);
  }

  void _showRenameDialog() {
    final l10n = AppLocalizations.of(context)!;
    final device = ref.read(deviceDetailProvider).valueOrNull;
    if (device == null) return;
    final controller = TextEditingController(text: device.name ?? device.serial);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.renameDevice),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: l10n.nameLabel),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                await ref.read(deviceDetailProvider.notifier).updateName(name);
                if (ctx.mounted) Navigator.pop(ctx);
              }
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}

// ============================================================== shared bits
class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.l10n, required this.onRetry});
  final AppLocalizations l10n;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.cloud_off, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 12),
            Text(l10n.loadDeviceFailed, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(l10n.retry),
            ),
          ]),
        ),
      );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 4, bottom: 6),
          child: Text(title,
              style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
        ),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, this.value, this.trailing, this.onTap});
  final IconData icon;
  final String label;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: Colors.grey[600]),
        title: Text(label, style: TextStyle(color: Colors.grey[700], fontSize: 14)),
        trailing: trailing ??
            Text(value ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        onTap: onTap,
        dense: true,
      );
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13)),
        ]),
      );
}

// ============================================================== info
class _InfoTab extends StatelessWidget {
  const _InfoTab({
    required this.device,
    required this.canAdmin,
    required this.onRename,
    required this.onRemove,
    required this.l10n,
  });
  final dynamic device;
  final bool canAdmin;
  final VoidCallback onRename;
  final VoidCallback onRemove;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final s = DeviceStrings.of(context);
    final state = device.state;
    final ip = (device.lanIp as String?) ?? '';
    final ssid = (device.wifiSsid as String?) ?? '';
    final fw = (device.firmwareVersion as String?) ?? '';

    void copy(String text) {
      Clipboard.setData(ClipboardData(text: text));
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(s.copied), duration: const Duration(seconds: 1)));
    }

    return ListView(padding: const EdgeInsets.all(16), children: [
      _Section(title: s.sectionDevice, children: [
        _Row(
          icon: Icons.label_outline,
          label: l10n.nameLabel,
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(
              child: Text(device.displayName as String,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            if (canAdmin) const Icon(Icons.edit, size: 16),
          ]),
          onTap: canAdmin ? onRename : null,
        ),
        _Row(
          icon: Icons.qr_code_2,
          label: l10n.serialNumber,
          value: device.serial as String,
          onTap: () => copy(device.serial as String),
        ),
        _Row(icon: Icons.memory, label: l10n.firmware, value: fw.isEmpty ? s.unknown : fw),
      ]),
      _Section(title: s.sectionNetwork, children: [
        _Row(icon: Icons.wifi, label: s.wifiNetwork, value: ssid.isEmpty ? s.unknown : ssid),
        _Row(
          icon: Icons.router_outlined,
          label: s.ipAddress,
          value: ip.isEmpty ? s.unknown : ip,
          onTap: ip.isEmpty ? null : () => copy(ip),
        ),
      ]),
      if (state != null)
        _Section(title: s.sectionStatus, children: [
          _Row(
            icon: Icons.power_settings_new,
            label: l10n.powerState,
            trailing: _Pill(state.isOn ? l10n.powerOn : l10n.powerOff,
                state.isOn ? AppTheme.on : Colors.grey),
          ),
          _Row(
            icon: Icons.cloud_outlined,
            label: l10n.connectivity,
            trailing: _Pill(state.isOnline ? l10n.online : l10n.offline,
                state.isOnline ? AppTheme.online : AppTheme.offline),
          ),
          if (state.fault != null)
            _Row(
              icon: Icons.health_and_safety_outlined,
              label: s.health,
              trailing: !state.isOnline
                  ? _Pill(s.healthUnknown, Colors.grey)
                  : state.isRecovering
                      ? _Pill(s.healthRecovering, Colors.orange)
                      : _Pill(state.hasFault ? s.healthError : s.healthOk,
                          state.hasFault ? AppTheme.error : AppTheme.online),
            ),
          if ((state.lastSeenAt as String).isNotEmpty)
            _Row(icon: Icons.schedule, label: l10n.lastSeen, value: formatRelativeTime(state.lastSeenAt)),
        ]),
      if (canAdmin)
        _Section(title: s.sectionActions, children: [
          ListTile(
            leading: const Icon(Icons.wifi_password),
            title: Text(l10n.changeWifiPassword),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openChangeWifi(context, device),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: AppTheme.error),
            title: Text(l10n.removeDevice, style: const TextStyle(color: AppTheme.error)),
            onTap: onRemove,
          ),
        ]),
    ]);
  }
}

// ============================================================== control
class _ControlTab extends ConsumerWidget {
  const _ControlTab({required this.device, required this.deviceId, required this.l10n});
  final dynamic device;
  final String deviceId;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = DeviceStrings.of(context);
    final theme = Theme.of(context);
    final controlState = ref.watch(deviceControlProvider);
    final isOn = device.state?.isOn ?? false;
    final isOnline = device.state?.isOnline ?? false;
    final lastChanged = device.state?.lastChangedAt ?? '';
    final hasLan = (device.lanIp as String?)?.isNotEmpty == true;
    final isViewOnly = device.role == 'view';
    final locked = device.state?.isFaultLocked == true;
    final canTap = !controlState.isLoading && !isViewOnly && !locked;
    final admin = device.role == null || device.role == 'admin';

    return ListView(padding: const EdgeInsets.fromLTRB(24, 32, 24, 24), children: [
      Center(child: _Pill(isOnline ? l10n.connected : l10n.offline,
          isOnline ? AppTheme.online : AppTheme.offline)),
      if (device.state?.hasFault == true) ...[
        const SizedBox(height: 16),
        _Notice(color: Colors.red, title: s.faultTitle, text: s.faultBody),
      ],
      if (device.state?.isRecovering == true) ...[
        const SizedBox(height: 16),
        _Notice(color: Colors.orange, title: s.recoveringTitle, text: s.recoveringBody),
      ],
      const SizedBox(height: 28),
      if (isViewOnly)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(l10n.permView, textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600])),
        ),
      Center(
        child: Semantics(
          button: true,
          label: isOn ? s.tapToTurnOff : s.tapToTurnOn,
          child: GestureDetector(
            onTap: canTap ? () => _toggle(context, ref) : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isOn ? AppTheme.on : theme.colorScheme.surfaceContainerHighest,
                border: Border.all(
                  color: isOn ? AppTheme.on : Colors.grey.shade400,
                  width: isOn ? 0 : 3,
                ),
                boxShadow: isOn
                    ? [BoxShadow(color: AppTheme.on.withValues(alpha: 0.35), blurRadius: 28, spreadRadius: 4)]
                    : null,
              ),
              child: Center(
                child: controlState.isLoading
                    ? CircularProgressIndicator(color: isOn ? Colors.white : AppTheme.on)
                    : Icon(Icons.power_settings_new_rounded,
                        size: 76, color: isOn ? Colors.white : Colors.grey.shade500),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 20),
      Text(isOn ? l10n.powerOn : l10n.powerOff,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: isOn ? AppTheme.on : Colors.grey.shade600,
          )),
      if (locked)
        Text(s.lockedHint,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.error, fontWeight: FontWeight.w600))
      else if (!isViewOnly)
        Text(isOn ? s.tapToTurnOff : s.tapToTurnOn,
            textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[600])),
      if (lastChanged.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text('${l10n.lastChanged} ${formatRelativeTime(lastChanged)}',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey[500])),
      ],
      if (controlState.lastPath != null) ...[
        const SizedBox(height: 10),
        Center(child: _ControlPathChip(path: controlState.lastPath!, l10n: l10n)),
      ],
      if (!isOnline) ...[
        const SizedBox(height: 20),
        _Notice(
          color: Colors.orange,
          title: s.offlineTitle(device.state?.offlineReason),
          text: [
            s.offlineBody(device.state?.offlineReason),
            if (lastChanged.isNotEmpty) s.offlineSince(formatRelativeTime(lastChanged)),
            if (!isViewOnly && device.state?.offlineReason != 'reset')
              hasLan ? l10n.offlineControlHintHomeWifi : l10n.offlineControlHintHotspot,
          ].join('\n\n'),
          actions: [
            if (admin && device.state?.offlineReason != 'reset')
              FilledButton.icon(
                onPressed: () => _openChangeWifi(context, device),
                icon: const Icon(Icons.wifi_password, size: 18),
                label: Text(l10n.changeWifiPassword),
              ),
          ],
        ),
      ],
      if (controlState.error != null) ...[
        const SizedBox(height: 16),
        _Notice(
          color: Colors.red,
          title: l10n.toggleFailed,
          text: l10n.controlFailedTips,
          actions: [
            if (!isViewOnly)
              OutlinedButton.icon(
                onPressed: controlState.isLoading || locked ? null : () => _toggle(context, ref),
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(l10n.retry),
              ),
          ],
        ),
      ],
      const SizedBox(height: 28),
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => context.push('/device/$deviceId/events'),
            icon: const Icon(Icons.history, size: 18),
            label: Text(s.history),
          ),
        ),
        if (admin) ...[
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => context.push('/device/$deviceId/shares'),
              icon: const Icon(Icons.person_add_alt, size: 18),
              label: Text(s.share),
            ),
          ),
        ],
      ]),
      const SizedBox(height: 12),
      Card(
        margin: EdgeInsets.zero,
        child: ExpansionTile(
          leading: const Icon(Icons.tune),
          title: Text(s.advanced),
          shape: const Border(),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Text(s.pathHelp, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            const SizedBox(height: 8),
            _PreferredPathPicker(serial: device.serial as String, l10n: l10n),
          ],
        ),
      ),
    ]);
  }

  String _localizedPath(ControlPath path) => switch (path) {
        ControlPath.softAp => l10n.pathSoftAp,
        ControlPath.lan => l10n.pathLan,
        ControlPath.cloud => l10n.pathCloud,
      };

  void _toggle(BuildContext context, WidgetRef ref) async {
    HapticFeedback.lightImpact();
    final isOn = device.state?.isOn ?? false;
    final result = await ref.read(deviceControlProvider.notifier).togglePower(
          deviceId: deviceId,
          serial: device.serial as String,
          nextPower: isOn ? 'off' : 'on',
          currentState: device.state,
          lanIp: device.lanIp as String?,
        );
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context)..clearSnackBars();
    if (result != null) {
      messenger.showSnackBar(SnackBar(
        content: Text('${result.power == 'on' ? l10n.turnedOn : l10n.turnedOff} · ${_localizedPath(result.path)}'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ));
    } else {
      messenger.showSnackBar(SnackBar(
        content: Text(ref.read(deviceControlProvider).confirmationTimedOut
            ? l10n.powerUnconfirmed
            : l10n.controlFailedTips),
        backgroundColor: AppTheme.error,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: l10n.retry,
          textColor: Colors.white,
          onPressed: () => _toggle(context, ref),
        ),
      ));
    }
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.color, required this.text, this.title, this.actions = const []});
  final MaterialColor color;
  final String text;
  final String? title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.shade200),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (title != null)
            Text(title!, style: TextStyle(fontWeight: FontWeight.w600, color: color.shade900)),
          if (title != null) const SizedBox(height: 4),
          Text(text, style: TextStyle(fontSize: 13, height: 1.4, color: color.shade900)),
          if (actions.isNotEmpty) ...[const SizedBox(height: 10), ...actions],
        ]),
      );
}

class _PreferredPathPicker extends StatefulWidget {
  const _PreferredPathPicker({required this.serial, required this.l10n});
  final String serial;
  final AppLocalizations l10n;

  @override
  State<_PreferredPathPicker> createState() => _PreferredPathPickerState();
}

class _PreferredPathPickerState extends State<_PreferredPathPicker> {
  String _value = 'auto';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final v = await SecureStorage.preferredControlPath(widget.serial);
    if (!mounted) return;
    setState(() => _value = (v == null || v.isEmpty) ? 'auto' : v);
  }

  Future<void> _set(String next) async {
    setState(() => _value = next);
    await SecureStorage.savePreferredControlPath(widget.serial, next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final options = {
      'auto': (Icons.auto_mode, l10n.pathAuto),
      'cloud': (Icons.cloud_outlined, l10n.pathCloud),
      'lan': (Icons.router_outlined, l10n.pathLan),
      'softAp': (Icons.wifi_tethering, l10n.pathSoftAp),
    };
    // Wrap instead of a segmented bar so labels never break mid-word.
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final e in options.entries)
        ChoiceChip(
          avatar: Icon(e.value.$1, size: 18),
          label: Text(e.value.$2),
          selected: _value == e.key,
          onSelected: (_) => _set(e.key),
        ),
    ]);
  }
}

class _ControlPathChip extends StatelessWidget {
  const _ControlPathChip({required this.path, required this.l10n});
  final ControlPath path;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final (icon, color, label) = switch (path) {
      ControlPath.softAp => (Icons.wifi_tethering, Colors.purple, l10n.pathSoftAp),
      ControlPath.lan => (Icons.router_outlined, AppTheme.primary, l10n.pathLan),
      ControlPath.cloud => (Icons.cloud_outlined, AppTheme.online, l10n.pathCloud),
    };
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Text('${l10n.controlVia} ', style: TextStyle(fontSize: 11, color: Colors.grey[500])),
      Icon(icon, size: 13, color: color),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
    ]);
  }
}

// ============================================================== readings / activity
class _ReadingsTab extends StatefulWidget {
  const _ReadingsTab({required this.device, required this.deviceId, required this.l10n});
  final dynamic device;
  final String deviceId;
  final AppLocalizations l10n;

  @override
  State<_ReadingsTab> createState() => _ReadingsTabState();
}

class _ReadingsTabState extends State<_ReadingsTab> {
  late Future<_Activity> _future;
  String _lastKey = '';

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant _ReadingsTab old) {
    super.didUpdateWidget(old);
    // Reload when the plug switched (live update from the server).
    final key = '${widget.device.state?.power}${widget.device.state?.lastChangedAt}';
    if (_lastKey.isNotEmpty && key != _lastKey) _future = _load();
  }

  Future<_Activity> _load() async {
    _lastKey = '${widget.device.state?.power}${widget.device.state?.lastChangedAt}';
    final repo = EventRepository();
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day);
    final recent = await repo.getDeviceEvents(widget.deviceId, limit: 10);
    final today = await repo.getDeviceEvents(
      widget.deviceId,
      limit: 200,
      from: midnight.toUtc().toIso8601String(),
    );
    return _Activity.compute(
      today.events,
      recent.events,
      midnight,
      currentlyOn: widget.device.state?.isOn ?? false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = DeviceStrings.of(context);
    final l10n = widget.l10n;
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: () async {
        setState(() => _future = _load());
        await _future;
      },
      child: FutureBuilder<_Activity>(
        future: _future,
        builder: (context, snap) {
          final a = snap.data;
          return ListView(padding: const EdgeInsets.all(16), children: [
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(Icons.info_outline, color: theme.colorScheme.primary),
                title: Text(s.noMeterTitle, style: const TextStyle(fontSize: 14)),
                subtitle: Text(s.noMeterBody),
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.timer_outlined,
                  label: s.onToday,
                  value: a == null ? '…' : formatDuration(a.onToday),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.swap_vert,
                  label: s.switchesToday,
                  value: a == null ? '…' : _num(context, a.switchesToday),
                ),
              ),
            ]),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(child: Text(s.recentActivity, style: theme.textTheme.titleMedium)),
              TextButton(
                onPressed: () => context.push('/device/${widget.deviceId}/events'),
                child: Text(s.seeAll),
              ),
            ]),
            if (snap.connectionState == ConnectionState.waiting && a == null)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (snap.hasError)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.loadDeviceFailed, textAlign: TextAlign.center),
              )
            else if (a!.recent.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(s.noActivity, textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[600])),
              )
            else
              Card(
                margin: EdgeInsets.zero,
                child: Column(children: [
                  for (final e in a.recent) _eventTile(s, e),
                ]),
              ),
          ]);
        },
      ),
    );
  }

  String _num(BuildContext context, int n) =>
      Localizations.localeOf(context).languageCode == 'fa'
          ? '$n'.replaceAllMapped(RegExp(r'[0-9]'), (m) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)])
          : '$n';

  Widget _eventTile(DeviceStrings s, DeviceEvent e) {
    final (icon, color, label) = switch (e.type) {
      'power_on' => (Icons.power_settings_new, AppTheme.on, s.turnedOnEv),
      'power_off' => (Icons.power_settings_new, Colors.grey, s.turnedOffEv),
      'device_online' => (Icons.cloud_done_outlined, AppTheme.online, s.cameOnline),
      'device_offline' => (Icons.cloud_off_outlined, AppTheme.offline, s.wentOffline),
      'fault' => (Icons.warning_amber_rounded, Colors.red, s.faultEv),
      'fault_recovering' => (Icons.hourglass_top_rounded, Colors.orange, s.faultRecoveringEv),
      'fault_cleared' => (Icons.check_circle_outline, AppTheme.online, s.faultClearedEv),
      _ => (Icons.circle_outlined, Colors.grey, e.type),
    };
    final meta = e.metadata ?? const {};
    final why = switch (e.type) {
      'device_offline' => s.offlineWhy(meta['reason'] as String?),
      'device_online' => s.backWhy(meta['reset_reason'] as String?),
      'power_off' when meta['src'] == 'fault' => s.offByFault,
      'power_on' when meta['src'] == 'fault_recovered' => s.onAfterFault,
      _ => '',
    };
    final who = why.isNotEmpty ? why : s.byWho(e.initiator);
    return ListTile(
      dense: true,
      leading: Icon(icon, color: color),
      title: Text(label),
      subtitle: who.isEmpty ? null : Text(who),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(formatClock(e.occurredAt), style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(formatRelativeTime(e.occurredAt), style: TextStyle(fontSize: 11, color: Colors.grey[600])),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(height: 8),
          Text(value, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
        ]),
      ),
    );
  }
}

class _Activity {
  _Activity(this.onToday, this.switchesToday, this.recent);
  final Duration onToday;
  final int switchesToday;
  final List<DeviceEvent> recent;

  /// On-time since midnight from today's power events (newest first from API).
  static _Activity compute(
    List<DeviceEvent> today,
    List<DeviceEvent> recent,
    DateTime midnight, {
    required bool currentlyOn,
  }) {
    final power = today
        .where((e) => e.type == 'power_on' || e.type == 'power_off')
        .map((e) => (on: e.type == 'power_on', at: DateTime.tryParse(e.occurredAt)?.toLocal()))
        .where((e) => e.at != null)
        .toList()
      ..sort((a, b) => a.at!.compareTo(b.at!));

    final now = DateTime.now();
    // State at midnight: the opposite of the first change today, or the
    // current state if nothing changed today.
    var on = power.isEmpty ? currentlyOn : !power.first.on;
    var since = midnight;
    var total = Duration.zero;
    for (final p in power) {
      if (on && !p.on) total += p.at!.difference(since);
      if (!on && p.on) since = p.at!;
      on = p.on;
    }
    if (on) total += now.difference(since);
    return _Activity(total, power.length, recent);
  }
}
