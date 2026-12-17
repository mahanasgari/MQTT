import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/notify/notify_bridge.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart' show appLanguageCode;
import '../../providers/device_list_provider.dart';
import 'notify_strings.dart';

/// Where and what the user wants to be told about their plugs.
class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() => _State();
}

class _State extends ConsumerState<NotificationSettingsScreen> {
  Map<String, dynamic>? _prefs;
  NotifyStatus _status = const NotifyStatus();
  bool _loading = true;
  bool _failed = false;
  bool _sendingTest = false;

  late final AppLifecycleListener _life = AppLifecycleListener(
    onResume: _refreshStatus, // back from Android settings
  );

  @override
  void initState() {
    super.initState();
    _life;
    _load();
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final p = await ApiClient.instance.get<Map<String, dynamic>>('/notify/prefs');
      final st = await NotifyBridge.status();
      if (!mounted) return;
      setState(() {
        _prefs = p;
        _status = st;
        _loading = false;
      });
      NotifyBridge.syncPrefs(p);
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _refreshStatus() async {
    final st = await NotifyBridge.status();
    if (mounted) setState(() => _status = st);
  }

  Future<void> _save(Map<String, dynamic> change) async {
    final before = Map<String, dynamic>.from(_prefs!);
    setState(() => _prefs = {..._prefs!, ...change});
    try {
      final p = await ApiClient.instance.patch<Map<String, dynamic>>('/notify/prefs', body: change);
      if (mounted) setState(() => _prefs = p);
      NotifyBridge.syncPrefs(p);
    } catch (_) {
      if (!mounted) return;
      setState(() => _prefs = before);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(NotifyStrings.of(context).saveFailed)));
    }
  }

  Future<void> _setApp(bool on) async {
    await _save({'via_app': on});
    await NotifyBridge.setAppEnabled(on, lang: appLanguageCode);
    await _refreshStatus();
  }

  Future<void> _allowNotifications() async {
    final ok = await NotifyBridge.requestPermission();
    if (!ok) await NotifyBridge.openNotificationSettings();
    await _refreshStatus();
  }

  Future<void> _test() async {
    final s = NotifyStrings.of(context);
    setState(() => _sendingTest = true);
    try {
      final r = await ApiClient.instance.post<Map<String, dynamic>>('/notify/test');
      final sent = (r['sent'] as List?) ?? const [];
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(sent.isEmpty ? s.testNone : s.testSent)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.saveFailed)));
      }
    } finally {
      if (mounted) setState(() => _sendingTest = false);
    }
  }

  bool _b(String k) => _prefs?[k] == true;

  @override
  Widget build(BuildContext context) {
    final s = NotifyStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.title)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _failed
              ? _error(s)
              : _body(s),
    );
  }

  Widget _error(NotifyStrings s) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(s.loadFailed, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: Text(s.retry)),
          ]),
        ),
      );

  Widget _body(NotifyStrings s) {
    final muted = Set<String>.from(_prefs!['muted_devices'] as List? ?? const []);
    final devices = ref.watch(deviceListProvider).valueOrNull ?? const [];
    final baleAvailable = _b('bale_available');
    final baleLinked = _b('bale_linked');
    final bot = _prefs!['bale_bot'] as String?;

    return ListView(padding: const EdgeInsets.only(bottom: 32), children: [
      if (NotifyBridge.supported && _b('via_app')) ...[
        _header(s.phoneSection),
        _statusTile(
          ok: _status.allowed,
          okText: s.permOk,
          badText: s.permOff,
          hint: s.permOffHint,
          icon: Icons.notifications_active_outlined,
          onFix: _allowNotifications,
          fixLabel: s.allow,
        ),
        _statusTile(
          ok: _status.unrestricted,
          okText: s.batteryOk,
          badText: s.batteryOff,
          hint: s.batteryHint,
          icon: Icons.battery_charging_full,
          onFix: NotifyBridge.openBatterySettings,
          fixLabel: s.allow,
        ),
      ],
      _header(s.whereSection),
      SwitchListTile(
        secondary: const Icon(Icons.phone_android),
        title: Text(s.viaApp),
        subtitle: Text(s.viaAppSub),
        value: _b('via_app'),
        onChanged: _setApp,
      ),
      if (baleAvailable)
        SwitchListTile(
          secondary: const Icon(Icons.chat_bubble_outline),
          title: Text(s.viaBale),
          subtitle: Text(baleLinked ? s.viaBaleSub(bot) : s.baleNotLinked),
          value: _b('via_bale'),
          onChanged: (v) => _save({'via_bale': v}),
        ),
      if (baleAvailable && !baleLinked && bot != null)
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 72, bottom: 8),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: () => NotifyBridge.openUrl('https://ble.ir/$bot'),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: Text(s.openBale),
            ),
          ),
        ),
      if (_b('is_owner'))
        SwitchListTile(
          secondary: const Icon(Icons.sms_outlined),
          title: Text(s.viaSms),
          subtitle: Text(s.viaSmsSub),
          value: _b('via_sms'),
          onChanged: (v) => _save({'via_sms': v}),
        ),
      _header(s.whatSection),
      SwitchListTile(
        secondary: const Icon(Icons.warning_amber_rounded, color: AppTheme.error),
        title: Text(s.evFault),
        value: _b('ev_fault'),
        onChanged: (v) => _save({'ev_fault': v}),
      ),
      SwitchListTile(
        secondary: const Icon(Icons.check_circle_outline, color: AppTheme.online),
        title: Text(s.evRecovered),
        value: _b('ev_recovered'),
        onChanged: (v) => _save({'ev_recovered': v}),
      ),
      SwitchListTile(
        secondary: const Icon(Icons.power_off_outlined),
        title: Text(s.evOffline),
        subtitle: Text(s.evOfflineSub),
        value: _b('ev_offline'),
        onChanged: (v) => _save({'ev_offline': v}),
      ),
      SwitchListTile(
        secondary: const Icon(Icons.power_settings_new),
        title: Text(s.evPower),
        subtitle: Text(s.evPowerSub),
        value: _b('ev_power'),
        onChanged: (v) => _save({'ev_power': v}),
      ),
      _header(s.plugsSection),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
        child: Text(s.plugsHint, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
      ),
      if (devices.isEmpty)
        ListTile(title: Text(s.noPlugs, style: TextStyle(color: Colors.grey[600])))
      else
        for (final d in devices)
          SwitchListTile(
            secondary: const Icon(Icons.power_outlined),
            title: Text(d.name ?? d.serial),
            value: !muted.contains(d.id),
            onChanged: (on) {
              final next = {...muted};
              on ? next.remove(d.id) : next.add(d.id);
              _save({'muted_devices': next.toList()});
            },
          ),
      const SizedBox(height: 16),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: OutlinedButton.icon(
          onPressed: _sendingTest ? null : _test,
          icon: _sendingTest
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.notifications_outlined),
          label: Text(s.sendTest),
        ),
      ),
      const SizedBox(height: 16),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Card(
          child: ListTile(
            leading: const Icon(Icons.wifi_off),
            title: Text(s.noInternetTitle),
            subtitle: Text(s.noInternetBody),
          ),
        ),
      ),
    ]);
  }

  Widget _header(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Text(text,
            style: TextStyle(
                fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary)),
      );

  Widget _statusTile({
    required bool ok,
    required String okText,
    required String badText,
    required String hint,
    required IconData icon,
    required VoidCallback onFix,
    required String fixLabel,
  }) =>
      ListTile(
        leading: Icon(icon, color: ok ? AppTheme.online : Colors.orange),
        title: Text(ok ? okText : badText),
        subtitle: ok ? null : Text(hint),
        trailing: ok
            ? const Icon(Icons.check_circle, color: AppTheme.online)
            : FilledButton(onPressed: onFix, child: Text(fixLabel)),
      );
}
