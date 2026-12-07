import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/device_endpoints.dart';
import '../../../core/network/device_http_client.dart';
import '../../../core/network/nearby_wifi.dart';
import '../../../core/network/soft_ap_wifi.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../data/models/api_error.dart';
import '../../../data/models/device_models.dart';
import '../../../data/models/household_models.dart';
import '../../../data/repositories/device_repository.dart';
import '../../../data/repositories/provisioning_repository.dart';
import '../../providers/device_list_provider.dart';
import '../../providers/household_provider.dart';
import '../../widgets/step_indicator.dart';
import 'add_plug_strings.dart';

/// Add-plug wizard (firmware 2.x), following the AALE onboarding algorithm:
/// prepare → find plug (auto + manual) → home Wi‑Fi → connect → done.
/// Every step has Back and Start over; an interrupted setup can be resumed.
class AddPlugScreen extends ConsumerStatefulWidget {
  const AddPlugScreen({super.key, this.initialSerial});
  final String? initialSerial;

  @override
  ConsumerState<AddPlugScreen> createState() => _AddPlugScreenState();
}

enum _Step { prepare, reset, find, wifi, joining, failJoin, failCloud, owned, done }

enum _FindHelp { none, serial, name, settings }

const _pendingKey = 'add_plug_pending_v2';
const _secure = FlutterSecureStorage(
  aOptions: AndroidOptions(encryptedSharedPreferences: true),
);

class _AddPlugScreenState extends ConsumerState<AddPlugScreen> with WidgetsBindingObserver {
  final _provRepo = ProvisioningRepository();
  final _deviceRepo = DeviceRepository();
  final _http = DeviceHttpClient();

  _Step _step = _Step.prepare;
  bool _busy = false;
  String? _error;

  // Phone radios: the wizard needs Wi‑Fi (and Location for scanning).
  bool _wifiOff = false;
  bool _locationOff = false;
  Timer? _radioTimer;
  bool _radioDialogOpen = false;

  // Connect-to-plug pop-up.
  final _conn = ValueNotifier<_Conn>(const _Conn(_ConnStage.approve));

  // Account / pairing (fetched while the phone still has internet).
  String? _token;
  String? _homeSsid; // the phone's Wi‑Fi before joining the plug

  // Find
  List<NearbyWifi> _plugs = const [];
  Timer? _scanTimer;
  bool _scanning = false;
  _FindHelp _help = _FindHelp.none;
  final _serialCtrl = TextEditingController();
  final _apNameCtrl = TextEditingController();
  String? _plugSsid;
  String? _serial;

  // Wi‑Fi
  List<NearbyWifi> _networks = const [];
  bool _wifiScanning = false;
  bool _manualSsid = false;
  String? _selectedSsid;
  final _ssidCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _savedPassUsed = false;
  bool _showAllNets = false;

  // Joining
  String? _sentPass;
  DateTime? _sentAt;
  int _stage = 0; // 0 phone online, 1 register, 2 wait online
  Device? _device;
  int _joinEpoch = 0;

  // Done
  final _nameCtrl = TextEditingController();

  AddPlugStrings get s => AddPlugStrings.of(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.initialSerial != null) _serialCtrl.text = widget.initialSerial!;
    WidgetsBinding.instance.addPostFrameCallback((_) => _offerResume());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _radioTimer?.cancel();
    _conn.dispose();
    _scanTimer?.cancel();
    _joinEpoch++;
    for (final c in [_serialCtrl, _apNameCtrl, _ssidCtrl, _passCtrl, _nameCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the Wi‑Fi / Location pop-up or settings: look again now.
    if (state == AppLifecycleState.resumed) _checkRadios();
  }

  bool get _needsRadios => _step == _Step.find || _step == _Step.wifi;

  /// Is the phone's Wi‑Fi (and Location) on? Shows a clear screen and a
  /// pop-up while off, and carries on by itself once the user turns it on.
  Future<void> _checkRadios({bool popup = true}) async {
    if (!_needsRadios) {
      _radioTimer?.cancel();
      return;
    }
    final wifi = await SoftApWifi.isWifiEnabled();
    final loc = await SoftApWifi.isLocationEnabled();
    if (!mounted) return;
    final wasOff = _wifiOff || _locationOff;
    setState(() {
      _wifiOff = !wifi;
      _locationOff = !loc;
      if (_error == s.needWifi || _error == s.needLocation) _error = null;
    });
    final off = _wifiOff || _locationOff;
    if (off) {
      _radioTimer ??= Timer.periodic(const Duration(seconds: 2), (_) => _checkRadios(popup: false));
      if (popup && !_radioDialogOpen) _showRadioDialog();
    } else {
      _radioTimer?.cancel();
      _radioTimer = null;
      if (_radioDialogOpen && mounted) Navigator.of(context, rootNavigator: true).pop();
      if (wasOff) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.radiosOn)));
        if (_step == _Step.find) _startPlugScan();
        if (_step == _Step.wifi) _scanWifi();
      }
    }
  }

  void _openRadioFix() =>
      _wifiOff ? SoftApWifi.openWifiPanel() : SoftApWifi.openLocationSettings();

  Future<void> _showRadioDialog() async {
    _radioDialogOpen = true;
    await showDialog<void>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => AlertDialog(
        icon: Icon(_wifiOff ? Icons.wifi_off : Icons.location_off, size: 48, color: Colors.orange.shade700),
        title: Text(_wifiOff ? s.wifiOffTitle : s.locationOffTitle, textAlign: TextAlign.center),
        content: Text(_wifiOff ? s.wifiOffBody : s.locationOffBody, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.later)),
          FilledButton.icon(
            onPressed: _openRadioFix,
            icon: Icon(_wifiOff ? Icons.wifi : Icons.location_on),
            label: Text(_wifiOff ? s.turnOnWifi : s.turnOnLocation),
          ),
        ],
      ),
    );
    _radioDialogOpen = false;
  }

  Widget _radioOffView(ThemeData theme) => _Page(
        icon: _wifiOff ? Icons.wifi_off : Icons.location_off,
        iconColor: Colors.orange.shade700,
        title: _wifiOff ? s.wifiOffTitle : s.locationOffTitle,
        body: _wifiOff ? s.wifiOffBody : s.locationOffBody,
        extra: [
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 8),
            Flexible(child: Text(s.waitingForRadio, style: TextStyle(color: theme.hintColor))),
          ]),
        ],
        actions: [
          _PrimaryButton(
            label: _wifiOff ? s.turnOnWifi : s.turnOnLocation,
            busy: false,
            onPressed: _openRadioFix,
          ),
        ],
      );

  // ------------------------------------------------------------ navigation
  void _go(_Step step) {
    if (!mounted) return;
    if (step != _Step.find) _scanTimer?.cancel();
    setState(() {
      _step = step;
      _error = null;
    });
    if (step == _Step.find) _startPlugScan();
    if (step == _Step.wifi && _networks.isEmpty) _scanWifi();
    if (step == _Step.find || step == _Step.wifi) _checkRadios();
  }

  Future<void> _startOver() async {
    _joinEpoch++;
    _scanTimer?.cancel();
    await _clearPending();
    if (_plugSsid != null) await SoftApWifi.restoreInternet(preferredSsid: _homeSsid);
    if (!mounted) return;
    setState(() {
      _token = null;
      _plugSsid = null;
      _serial = null;
      _device = null;
      _plugs = const [];
      _networks = const [];
      _help = _FindHelp.none;
      _passCtrl.clear();
    });
    _go(_Step.prepare);
  }

  Future<void> _back() async {
    if (_busy) return;
    switch (_step) {
      case _Step.prepare:
        if (mounted) context.pop();
      case _Step.reset:
        _go(_Step.prepare);
      case _Step.find:
        _go(_Step.prepare);
      case _Step.wifi:
        setState(() => _busy = true);
        await SoftApWifi.restoreInternet(preferredSsid: _homeSsid);
        _plugSsid = null;
        if (mounted) setState(() => _busy = false);
        _go(_Step.find);
      case _Step.joining:
      case _Step.failJoin:
      case _Step.failCloud:
        _joinEpoch++;
        _go(_Step.wifi);
      case _Step.owned:
        context.go('/');
      case _Step.done:
        _finish();
    }
  }

  int get _stepIndex => switch (_step) {
        _Step.prepare || _Step.reset => 0,
        _Step.find => 1,
        _Step.wifi => 2,
        _Step.joining || _Step.failJoin || _Step.failCloud || _Step.owned => 3,
        _Step.done => 4,
      };

  // ------------------------------------------------------------ resume
  Future<void> _savePending() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _pendingKey,
      jsonEncode({
        'serial': _serial,
        'token': _token,
        'plugSsid': _plugSsid,
        'homeSsid': _homeSsid,
        'ssid': _selectedSsid,
        'at': DateTime.now().millisecondsSinceEpoch,
      }),
    );
  }

  Future<void> _clearPending() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingKey);
  }

  Future<void> _offerResume() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pendingKey);
    if (raw == null || !mounted) return;
    final Map<String, dynamic> p;
    try {
      p = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      await _clearPending();
      return;
    }
    final age = DateTime.now().millisecondsSinceEpoch - (p['at'] as int? ?? 0);
    if (age > const Duration(hours: 2).inMilliseconds || p['serial'] == null) {
      await _clearPending();
      return;
    }
    if (!mounted) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.resumeTitle),
        content: Text('${s.resumeBody}\n\n${p['serial']}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.resumeNo)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.resumeYes)),
        ],
      ),
    );
    if (!mounted) return;
    if (yes == true) {
      _serial = p['serial'] as String?;
      _token = p['token'] as String?;
      _plugSsid = p['plugSsid'] as String?;
      _homeSsid = p['homeSsid'] as String?;
      _selectedSsid = p['ssid'] as String?;
      _go(_Step.joining);
      _runJoin();
    } else {
      await _clearPending();
    }
  }

  // ------------------------------------------------------------ account
  /// Household + pairing token. Needs internet, so it runs before the phone
  /// joins the plug's Wi‑Fi.
  Future<bool> _prepareAccount() async {
    if (_token != null) return true;
    try {
      _homeSsid ??= await SoftApWifi.currentSsid();
      final households = await ref.read(householdListProvider.future);
      final admin = households.where((h) => h.role == 'admin').toList();
      String? householdId;
      if (admin.isEmpty) {
        await ref.read(householdListProvider.notifier).create(s.myHome);
        final again = await ref.read(householdListProvider.future);
        householdId = again.where((h) => h.role == 'admin').firstOrNull?.id;
      } else if (admin.length == 1) {
        householdId = admin.single.id;
      } else {
        householdId = await _chooseHousehold(admin);
        if (householdId == null) return false;
      }
      final t = await _provRepo.createPairingToken(householdId: householdId);
      _token = t.token;
      return true;
    } catch (_) {
      if (mounted) setState(() => _error = s.prepAccountFailed);
      return false;
    }
  }

  Future<String?> _chooseHousehold(List<Household> list) => showDialog<String>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: Text(s.chooseHome),
          children: [
            for (final h in list)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, h.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(h.name, style: const TextStyle(fontSize: 16)),
                ),
              ),
          ],
        ),
      );

  Future<void> _fromPrepare() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await _prepareAccount();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) _go(_Step.find);
  }

  // ------------------------------------------------------------ find plug
  void _startPlugScan() {
    _scanTimer?.cancel();
    SoftApWifi.isVpnActive().then((vpn) {
      if (vpn && mounted && _step == _Step.find && _error == null) {
        setState(() => _error = s.vpnOn);
      }
    });
    _scanPlugs();
    // The first answer is often Android's cached list: look again shortly.
    Future.delayed(const Duration(seconds: 6), () {
      if (mounted && _step == _Step.find && _plugs.isEmpty) _scanPlugs();
    });
    // Android allows ~4 scans per 2 minutes per app.
    _scanTimer = Timer.periodic(const Duration(seconds: 30), (_) => _scanPlugs());
  }

  Future<void> _scanPlugs() async {
    if (_scanning || _busy || _step != _Step.find) return;
    _scanning = true;
    try {
      final found = await SoftApWifi.scanPlugHotspots();
      if (mounted) {
        setState(() {
          _plugs = found;
          if (_error == s.needLocation || _error == s.needWifi || _error == s.needPermission) {
            _error = null;
          }
        });
      }
    } on SoftApWifiException catch (e) {
      if (!mounted) return;
      setState(() {
        switch (e.code) {
          case SoftApWifiErrorCode.noPlug:
          case SoftApWifiErrorCode.empty:
            _plugs = const [];
            // The scan worked, so Wi‑Fi/Location/permission are fine now.
            if (_error == s.needLocation || _error == s.needWifi || _error == s.needPermission) {
              _error = null;
            }
          case SoftApWifiErrorCode.scanFailed:
            break; // refused/throttled: keep what we had
          case SoftApWifiErrorCode.locationOff:
            _locationOff = true;
          case SoftApWifiErrorCode.wifiOff:
            _wifiOff = true;
          case SoftApWifiErrorCode.permission:
            _error = s.needPermission;
          default:
            break;
        }
      });
    } finally {
      _scanning = false;
    }
    if (mounted && (_wifiOff || _locationOff)) _checkRadios();
  }

  Future<void> _connectPlug(String ssid) async {
    if (!await SoftApWifi.isWifiEnabled()) {
      await _checkRadios();
      return;
    }
    if (!mounted) return;
    _scanTimer?.cancel();
    setState(() {
      _busy = true;
      _error = null;
    });
    _conn.value = _Conn(_ConnStage.approve, ssid: ssid);
    final dialog = _showConnectDialog();
    try {
      await SoftApWifi.connect(ssid);
      _conn.value = _Conn(_ConnStage.talking, ssid: ssid);
      final info = await _waitForPlug();
      if (info == null) throw SoftApWifiException('unreachable');
      _conn.value = _Conn(_ConnStage.ok, ssid: ssid, serial: info.serial.toUpperCase());
      await Future.delayed(const Duration(milliseconds: 1200));
      if (mounted) Navigator.of(context, rootNavigator: true).pop(true);
      await dialog;
      if (!mounted) return;
      _onPlugConnected(ssid, info);
    } catch (_) {
      await SoftApWifi.restoreInternet(preferredSsid: _homeSsid, timeout: const Duration(seconds: 10));
      final vpn = await SoftApWifi.isVpnActive();
      if (!mounted) return;
      _conn.value = _Conn(_ConnStage.failed, ssid: ssid,
          message: vpn ? s.vpnConnectFailed : s.connectFailed);
      setState(() => _busy = false);
      final retry = await dialog;
      if (!mounted) return;
      if (retry == true) {
        _connectPlug(ssid);
      } else {
        _startPlugScan();
      }
    }
  }

  /// Explains what is happening while Android connects to the plug's Wi‑Fi.
  /// Pops true on success or "try again", false/null on close.
  Future<bool?> _showConnectDialog() => showDialog<bool>(
        context: context,
        useRootNavigator: true,
        barrierDismissible: false,
        builder: (ctx) => PopScope(
          canPop: false,
          child: ValueListenableBuilder<_Conn>(
            valueListenable: _conn,
            builder: (ctx, c, _) {
              final theme = Theme.of(ctx);
              Widget step(int i, String text, {String? hint}) {
                final idx = switch (c.stage) {
                  _ConnStage.approve => 0,
                  _ConnStage.talking => 1,
                  _ConnStage.ok => 2,
                  _ConnStage.failed => -1,
                };
                final done = idx > i;
                final active = idx == i;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: done
                      ? Icon(Icons.check_circle, color: theme.colorScheme.primary)
                      : active
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                          : Icon(Icons.radio_button_unchecked, color: theme.disabledColor),
                  title: Text(text, style: TextStyle(fontWeight: active ? FontWeight.w600 : null)),
                  subtitle: active && hint != null ? Text(hint) : null,
                );
              }

              if (c.stage == _ConnStage.failed) {
                return AlertDialog(
                  icon: Icon(Icons.wifi_off, size: 48, color: theme.colorScheme.error),
                  title: Text(s.connectFailedTitle, textAlign: TextAlign.center),
                  content: Text(c.message ?? s.connectFailed),
                  actions: [
                    TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(s.close)),
                    FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(s.retry)),
                  ],
                );
              }
              return AlertDialog(
                icon: Icon(c.stage == _ConnStage.ok ? Icons.check_circle : Icons.wifi_find,
                    size: 48, color: theme.colorScheme.primary),
                title: Text(c.stage == _ConnStage.ok ? s.connectedTitle : s.connectingTo(c.ssid ?? ''),
                    textAlign: TextAlign.center),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  step(0, s.connStepApprove, hint: s.connStepApproveHint),
                  step(1, s.connStepTalk),
                  if (c.stage == _ConnStage.ok)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('${s.plugFound} · ${c.serial ?? ''}',
                          style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w600)),
                    ),
                ]),
              );
            },
          ),
        ),
      );

  Future<DeviceInfo?> _waitForPlug({Duration timeout = const Duration(seconds: 12)}) async {
    final sw = Stopwatch()..start();
    while (sw.elapsed < timeout) {
      final info = await SoftApWifi.tryGetInfo(timeout: const Duration(seconds: 2));
      if (info != null && info.serial.isNotEmpty) return info;
      await Future.delayed(const Duration(milliseconds: 600));
    }
    return null;
  }

  void _onPlugConnected(String ssid, DeviceInfo info) {
    _plugSsid = ssid;
    _serial = info.serial.toUpperCase();
    setState(() => _busy = false);
    _go(_Step.wifi);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${s.plugFound} · $_serial')),
    );
  }

  Future<void> _manualSerial() async {
    final serial = _serialCtrl.text.trim().toUpperCase();
    if (serial.length < 6) return;
    await _connectPlug(SoftApWifi.ssidFromSerial(serial));
  }

  Future<void> _manualName() async {
    final name = _apNameCtrl.text.trim();
    if (name.isEmpty) return;
    await _connectPlug(name);
  }

  Future<void> _manualSettingsDone() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final info = await _waitForPlug(timeout: const Duration(seconds: 6));
    if (!mounted) return;
    if (info == null) {
      setState(() {
        _busy = false;
        _error = s.notReachable;
      });
      return;
    }
    _onPlugConnected(softApSsidPrefix + info.serial.substring(info.serial.length - 4), info);
  }

  // ------------------------------------------------------------ home Wi‑Fi
  Future<void> _scanWifi() async {
    setState(() => _wifiScanning = true);
    try {
      final all = await SoftApWifi.scanNetworks();
      final nets = all
          .where((n) => !n.ssid.toUpperCase().startsWith(softApSsidPrefix.toUpperCase()))
          .toList();
      if (!mounted) return;
      setState(() => _networks = nets);
      if (_selectedSsid == null) {
        final home = nets.where((n) => n.ssid == _homeSsid).firstOrNull;
        if (home != null) await _selectSsid(home.ssid);
      }
    } catch (_) {
      if (mounted) setState(() => _networks = const []);
    } finally {
      if (mounted) setState(() => _wifiScanning = false);
    }
  }

  Future<void> _selectSsid(String ssid) async {
    final saved = await _secure.read(key: 'wifi_pw_$ssid');
    if (!mounted) return;
    setState(() {
      _selectedSsid = ssid;
      _ssidCtrl.text = ssid;
      _savedPassUsed = saved != null && saved.isNotEmpty;
      if (_savedPassUsed) _passCtrl.text = saved!;
      _error = null;
    });
  }

  Future<void> _send() async {
    final ssid = (_manualSsid ? _ssidCtrl.text : _selectedSsid ?? '').trim();
    final pass = _passCtrl.text;
    if (ssid.isEmpty) return;
    if (pass.isNotEmpty && pass.length < 8) {
      setState(() => _error = s.passwordShort);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _selectedSsid = ssid;
    });
    try {
      await _http.sendWifi(ssid: ssid, password: pass, localToken: _token ?? '');
    } on DeviceHttpException catch (e) {
      debugPrint('AddPlug sendWifi: ${e.message}');
      // The plug switches its radio to join the router right after it
      // answers, so the answer can get lost. Ask the plug what it has.
      bool reallyFailed = e.message == 'password_too_short' || e.message == 'ssid_required';
      if (!reallyFailed) {
        await Future.delayed(const Duration(milliseconds: 800));
        final info = await SoftApWifi.tryGetInfo(timeout: const Duration(seconds: 2));
        reallyFailed = info != null && !info.hasWifi;
      }
      if (reallyFailed) {
        if (!mounted) return;
        setState(() {
          _busy = false;
          _error = e.message == 'password_too_short' ? s.passwordShort : s.sendFailed;
        });
        return;
      }
    }
    _sentPass = pass;
    _sentAt = DateTime.now();
    if (_serial != null && _token != null) {
      await SecureStorage.saveDeviceLocalToken(_serial!, _token!);
    }
    await _savePending();
    if (!mounted) return;
    setState(() => _busy = false);
    _go(_Step.joining);
    _runJoin();
  }

  // ------------------------------------------------------------ joining
  Future<void> _runJoin({bool onlyWait = false}) async {
    final epoch = ++_joinEpoch;
    bool alive() => mounted && epoch == _joinEpoch;
    final serial = _serial;
    final token = _token;
    if (serial == null) return;

    if (!onlyWait) {
      setState(() => _stage = 0);
      await SoftApWifi.restoreInternet(
        preferredSsid: _homeSsid ?? _selectedSsid,
        timeout: const Duration(seconds: 30),
      );
      if (!alive()) return;

      setState(() => _stage = 1);
      _device = await _register(serial, token, alive);
      if (!alive()) return;
      if (_device == null) return; // _register already showed the reason
    }

    setState(() => _stage = 2);
    final online = await _waitOnline(_device!.id, alive,
        timeout: Duration(seconds: onlyWait ? 45 : 70));
    if (!alive()) return;
    if (online != null) {
      _device = online;
      final ssid = _selectedSsid;
      if (ssid != null && _sentPass != null) {
        await _secure.write(key: 'wifi_pw_$ssid', value: _sentPass);
      }
      await _clearPending();
      ref.read(deviceListProvider.notifier).clearRemovedId(online.id);
      ref.read(deviceListProvider.notifier).refresh();
      _nameCtrl.text = online.name?.isNotEmpty == true && online.name != online.serial
          ? online.name!
          : s.defaultName;
      _go(_Step.done);
      return;
    }
    // Not online: is the plug back in setup mode (could not join)?
    bool plugVisible = false;
    try {
      final plugs = await SoftApWifi.scanPlugHotspots();
      plugVisible = plugs.any((p) => p.ssid == _plugSsid);
    } catch (_) {}
    if (!alive()) return;
    _go(plugVisible ? _Step.failJoin : _Step.failCloud);
  }

  Future<Device?> _register(String serial, String? token, bool Function() alive) async {
    final sw = Stopwatch()..start();
    while (sw.elapsed < const Duration(seconds: 40) && alive()) {
      try {
        if (token == null) throw const ApiError(400, 'no token');
        return await _provRepo.register(serial, token, name: s.defaultName);
      } on ApiError catch (e) {
        // Token already used (resume) or device already ours: find it.
        if (e.statusCode == 400 || e.statusCode == 409) {
          final mine = await _findMine(serial);
          if (mine != null) return mine;
          if (e.statusCode == 409) {
            if (alive()) {
              _go(_Step.owned);
              setState(() => _error = null);
            }
            return null;
          }
        }
      } catch (_) {
        // no internet yet — retry
      }
      await Future.delayed(const Duration(seconds: 3));
    }
    if (alive()) {
      _go(_Step.failCloud);
      setState(() => _error = s.noInternetPhone);
    }
    return null;
  }

  Future<Device?> _findMine(String serial) async {
    try {
      final list = await _deviceRepo.list();
      return list.where((d) => d.serial.toUpperCase() == serial.toUpperCase()).firstOrNull;
    } catch (_) {
      return null;
    }
  }

  Future<Device?> _waitOnline(String id, bool Function() alive,
      {required Duration timeout}) async {
    final sw = Stopwatch()..start();
    while (sw.elapsed < timeout && alive()) {
      try {
        final d = await _deviceRepo.get(id);
        if (d.state?.isOnline == true && _isFresh(d.state!.lastSeenAt)) return d;
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 2500));
    }
    return null;
  }

  /// "Online" must come from after we sent Wi‑Fi (not a stale flag).
  bool _isFresh(String lastSeenAt) {
    final sent = _sentAt;
    if (sent == null) return true; // resumed setup
    final seen = DateTime.tryParse(lastSeenAt);
    if (seen == null) return true;
    return seen.isAfter(sent.subtract(const Duration(seconds: 20)));
  }

  /// Reconnect to the plug, read why it failed, and reopen the Wi‑Fi form.
  Future<void> _fixWifi() async {
    final ssid = _plugSsid;
    if (ssid == null) {
      _go(_Step.find);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await SoftApWifi.connect(ssid);
      final info = await _waitForPlug();
      if (info == null) throw SoftApWifiException('unreachable');
      if (!mounted) return;
      final reason = switch (info.lastError) {
        'wrong_password' => s.errWrongPassword,
        'no_ssid' => s.errNoSsid,
        _ => s.errTimeout,
      };
      setState(() => _busy = false);
      _go(_Step.wifi);
      setState(() => _error = reason);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _go(_Step.find);
      setState(() => _error = s.connectFailed);
    }
  }

  // ------------------------------------------------------------ done
  Future<void> _saveName() async {
    final d = _device;
    final name = _nameCtrl.text.trim();
    if (d != null && name.isNotEmpty && name != d.name) {
      try {
        await _deviceRepo.updateName(d.id, name);
        ref.read(deviceListProvider.notifier).refresh();
      } catch (_) {}
    }
  }

  Future<void> _finish() async {
    await _saveName();
    if (!mounted) return;
    final d = _device;
    // Home underneath, device on top: Back from the device page returns home.
    final router = GoRouter.of(context);
    router.go('/');
    if (d != null) router.push('/device/${d.id}');
  }

  Future<void> _addAnother() async {
    await _saveName();
    if (!mounted) return;
    setState(() {
      _token = null;
      _plugSsid = null;
      _serial = null;
      _device = null;
      _plugs = const [];
      _passCtrl.text = _passCtrl.text; // keep for next plug on same Wi‑Fi
    });
    _go(_Step.prepare);
  }

  // ------------------------------------------------------------ UI
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.title),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: s.back,
            onPressed: _busy ? null : _back,
          ),
          actions: [
            if (_step != _Step.prepare && _step != _Step.done)
              TextButton.icon(
                onPressed: _busy ? null : _startOver,
                icon: const Icon(Icons.restart_alt, size: 20),
                label: Text(s.startOver),
              ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StepIndicator(totalSteps: 5, currentStep: _stepIndex, labels: s.stepLabels),
                const SizedBox(height: 20),
                if (_error != null) ...[
                  _Banner(text: _error!, color: theme.colorScheme.error),
                  const SizedBox(height: 12),
                ],
                Expanded(child: _body(theme)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(ThemeData theme) => switch (_step) {
        _Step.prepare => _prepareView(theme),
        _Step.reset => _resetView(theme),
        _Step.find => _findView(theme),
        _Step.wifi => _wifiView(theme),
        _Step.joining => _joiningView(theme),
        _Step.failJoin => _failView(theme, s.failJoinTitle, s.failJoinBody,
            primary: s.fixWifi, onPrimary: _fixWifi),
        _Step.failCloud => _failView(theme, s.failCloudTitle, s.failCloudBody,
            primary: s.checkAgain, onPrimary: () {
              _go(_Step.joining);
              if (_device == null) {
                _runJoin();
              } else {
                _runJoin(onlyWait: true);
              }
            }),
        _Step.owned => _Page(
              icon: Icons.lock_person,
              iconColor: theme.colorScheme.error,
              title: s.ownedTitle,
              body: s.ownedBody,
              actions: [
                _PrimaryButton(label: s.backHome, busy: false, onPressed: () async {
                  await _clearPending();
                  if (mounted) context.go('/');
                }),
                TextButton(onPressed: _startOver, child: Text(s.addAnother)),
              ],
            ),
        _Step.done => _doneView(theme),
      };

  Widget _prepareView(ThemeData theme) => _Page(
        icon: Icons.power,
        title: s.prepTitle,
        body: s.prepBody,
        extra: [
          const SizedBox(height: 16),
          const _BlinkDemo(fast: true),
          const SizedBox(height: 20),
          _Hint(icon: Icons.wifi, text: s.prepHave24),
        ],
        actions: [
          _PrimaryButton(label: s.prepBlinking, busy: _busy, onPressed: _fromPrepare),
          TextButton(
            onPressed: _busy ? null : () => _go(_Step.reset),
            child: Text(s.prepNotBlinking),
          ),
        ],
      );

  Widget _resetView(ThemeData theme) => _Page(
        icon: Icons.touch_app,
        title: s.resetTitle,
        body: s.resetBody,
        extra: const [SizedBox(height: 16), _BlinkDemo(fast: true)],
        actions: [
          _PrimaryButton(label: s.resetDone, busy: _busy, onPressed: _fromPrepare),
        ],
      );

  Widget _findView(ThemeData theme) {
    if (!_busy && (_wifiOff || _locationOff)) return _radioOffView(theme);
    if (_busy) {
      return _Progress(title: s.connecting, subtitle: s.approveDialog);
    }
    return ListView(
      children: [
        Text(s.findTitle, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Row(children: [
          const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 10),
          Expanded(child: Text(_plugs.isEmpty ? s.findSearching : s.findFoundHint)),
          TextButton.icon(
            onPressed: _scanning ? null : _scanPlugs,
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(s.searchAgain),
          ),
        ]),
        const SizedBox(height: 12),
        if (_plugs.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(s.findNone, style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor)),
          ),
        for (final p in _plugs)
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.power)),
              title: Text(p.ssid, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: _signal(p.rssi),
              trailing: FilledButton(onPressed: () => _connectPlug(p.ssid), child: Text(s.connectShort)),
              onTap: () => _connectPlug(p.ssid),
            ),
          ),
        if (_error == s.needPermission)
          OutlinedButton(onPressed: SoftApWifi.openAppSettings, child: Text(s.openAppSettings)),
        const SizedBox(height: 20),
        Text(s.manualMethods, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        _ManualTile(
          icon: Icons.tag,
          title: s.bySerial,
          open: _help == _FindHelp.serial,
          onTap: () => setState(() => _help = _help == _FindHelp.serial ? _FindHelp.none : _FindHelp.serial),
          child: _InlineField(controller: _serialCtrl, hint: s.serialHint, button: s.connectThis, onGo: _manualSerial, caps: true),
        ),
        _ManualTile(
          icon: Icons.wifi_tethering,
          title: s.byName,
          open: _help == _FindHelp.name,
          onTap: () => setState(() => _help = _help == _FindHelp.name ? _FindHelp.none : _FindHelp.name),
          child: _InlineField(controller: _apNameCtrl, hint: s.nameHint, button: s.connectThis, onGo: _manualName),
        ),
        _ManualTile(
          icon: Icons.settings,
          title: s.bySettings,
          open: _help == _FindHelp.settings,
          onTap: () => setState(() => _help = _help == _FindHelp.settings ? _FindHelp.none : _FindHelp.settings),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(s.settingsBody),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: SoftApWifi.openWifiSettings, child: Text(s.openSettings)),
            FilledButton(onPressed: _manualSettingsDone, child: Text(s.iConnected)),
          ]),
        ),
      ],
    );
  }

  Widget _wifiView(ThemeData theme) {
    if (!_busy && _wifiOff) return _radioOffView(theme);
    if (_busy) return _Progress(title: s.sending, subtitle: _selectedSsid ?? '');
    final canSend = (_manualSsid ? _ssidCtrl.text.trim() : _selectedSsid ?? '').isNotEmpty;
    return ListView(
      children: [
        Text(s.wifiTitle, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(s.wifiBody, style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor)),
        const SizedBox(height: 12),
        if (!_manualSsid) ...[
          if (_wifiScanning) const LinearProgressIndicator(),
          if (!_wifiScanning && _networks.isEmpty)
            Padding(padding: const EdgeInsets.all(8), child: Text(s.wifiNone)),
          for (final n in _visibleNetworks())
            RadioListTile<String>(
              value: n.ssid,
              groupValue: _selectedSsid,
              onChanged: (v) => _selectSsid(v!),
              title: Text(n.ssid),
              subtitle: Text(n.is5g ? s.band5 : s.band24,
                  style: TextStyle(color: n.is5g ? Colors.orange.shade800 : null)),
              secondary: Icon(n.secure ? Icons.lock : Icons.lock_open, size: 18),
            ),
          if (!_showAllNets && _networks.length > 5)
            TextButton(
              onPressed: () => setState(() => _showAllNets = true),
              child: Text('${s.showAll} (${_networks.length})'),
            ),
          Row(children: [
            TextButton.icon(
              onPressed: _wifiScanning ? null : _scanWifi,
              icon: const Icon(Icons.refresh),
              label: Text(s.retry),
            ),
            const Spacer(),
            TextButton(onPressed: () => setState(() => _manualSsid = true), child: Text(s.wifiManual)),
          ]),
        ] else ...[
          TextField(
            controller: _ssidCtrl,
            decoration: InputDecoration(labelText: s.wifiName, border: const OutlineInputBorder()),
            onChanged: (_) => setState(() {}),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(onPressed: () => setState(() => _manualSsid = false), child: Text(s.back)),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _passCtrl,
          obscureText: _obscure,
          decoration: InputDecoration(
            labelText: s.wifiPassword,
            border: const OutlineInputBorder(),
            helperText: _savedPassUsed ? s.wifiSaved : null,
            suffixIcon: IconButton(
              icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
        ),
        const SizedBox(height: 20),
        _PrimaryButton(label: s.sendToPlug, busy: false, onPressed: canSend ? _send : null),
      ],
    );
  }

  /// Top 5 by default, always including the selected one.
  List<NearbyWifi> _visibleNetworks() {
    if (_showAllNets || _networks.length <= 5) return _networks;
    final top = _networks.take(5).toList();
    final sel = _networks.where((n) => n.ssid == _selectedSsid).firstOrNull;
    if (sel != null && !top.contains(sel)) top[4] = sel;
    return top;
  }

  Widget _joiningView(ThemeData theme) {
    Widget row(int i, String label) {
      final done = _stage > i;
      final active = _stage == i;
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: done
            ? Icon(Icons.check_circle, color: theme.colorScheme.primary)
            : active
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                : Icon(Icons.radio_button_unchecked, color: theme.disabledColor),
        title: Text(label, style: TextStyle(fontWeight: active ? FontWeight.w600 : null)),
      );
    }

    return ListView(children: [
      Text(s.joinTitle, style: theme.textTheme.headlineSmall),
      const SizedBox(height: 8),
      Text(s.joinBody),
      const SizedBox(height: 16),
      const _BlinkDemo(fast: false),
      const SizedBox(height: 16),
      row(0, s.stageInternet),
      row(1, s.stageRegister),
      row(2, s.stageOnline),
    ]);
  }

  Widget _failView(ThemeData theme, String title, String body,
          {required String primary, required VoidCallback onPrimary}) =>
      _busy
          ? _Progress(title: s.connecting, subtitle: s.approveDialog)
          : _Page(
              icon: Icons.wifi_off,
              iconColor: theme.colorScheme.error,
              title: title,
              body: body,
              actions: [
                _PrimaryButton(label: primary, busy: false, onPressed: onPrimary),
                TextButton(onPressed: _startOver, child: Text(s.startOver)),
              ],
            );

  Widget _doneView(ThemeData theme) => ListView(children: [
        const SizedBox(height: 8),
        Icon(Icons.check_circle, size: 72, color: theme.colorScheme.primary),
        const SizedBox(height: 12),
        Text(s.doneTitle, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(s.doneBody, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        TextField(
          controller: _nameCtrl,
          decoration: InputDecoration(labelText: s.nameLabel, border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (final idea in s.nameIdeas)
            ActionChip(label: Text(idea), onPressed: () => setState(() => _nameCtrl.text = idea)),
        ]),
        const SizedBox(height: 24),
        _PrimaryButton(label: s.finish, busy: false, onPressed: _finish),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: _addAnother, icon: const Icon(Icons.add), label: Text(s.addAnother)),
      ]);

  Widget _signal(int rssi) {
    final bars = rssi >= -55 ? 4 : rssi >= -67 ? 3 : rssi >= -78 ? 2 : 1;
    return Row(children: [
      for (var i = 1; i <= 4; i++)
        Container(
          width: 5,
          height: 4.0 + i * 3,
          margin: const EdgeInsets.only(right: 2),
          color: i <= bars ? Colors.green : Colors.grey.shade300,
        ),
    ]);
  }
}

// ------------------------------------------------------------ small widgets
class _Page extends StatelessWidget {
  const _Page({
    required this.icon,
    required this.title,
    required this.body,
    this.extra = const [],
    this.actions = const [],
    this.iconColor,
  });
  final IconData icon;
  final String title;
  final String body;
  final List<Widget> extra;
  final List<Widget> actions;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: ListView(children: [
          const SizedBox(height: 8),
          Icon(icon, size: 64, color: iconColor ?? theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 12),
          Text(body, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
          ...extra,
        ]),
      ),
      ...actions.expand((w) => [w, const SizedBox(height: 6)]),
    ]);
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.busy, required this.onPressed});
  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 54,
        child: FilledButton(
          onPressed: busy ? null : onPressed,
          child: busy
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
              : Text(label, style: const TextStyle(fontSize: 17)),
        ),
      );
}

class _Progress extends StatelessWidget {
  const _Progress({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 20),
          Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(subtitle, textAlign: TextAlign.center),
        ]),
      );
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Row(children: [
          Icon(Icons.info_outline, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(color: color))),
        ]),
      );
}

class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(children: [
          Icon(icon),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ]),
      );
}

class _ManualTile extends StatelessWidget {
  const _ManualTile({
    required this.icon,
    required this.title,
    required this.open,
    required this.onTap,
    required this.child,
  });
  final IconData icon;
  final String title;
  final bool open;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
        child: Column(children: [
          ListTile(
            leading: Icon(icon),
            title: Text(title),
            trailing: Icon(open ? Icons.expand_less : Icons.expand_more),
            onTap: onTap,
          ),
          if (open) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: child),
        ]),
      );
}

class _InlineField extends StatelessWidget {
  const _InlineField({
    required this.controller,
    required this.hint,
    required this.button,
    required this.onGo,
    this.caps = false,
  });
  final TextEditingController controller;
  final String hint;
  final String button;
  final VoidCallback onGo;
  final bool caps;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          controller: controller,
          textCapitalization: caps ? TextCapitalization.characters : TextCapitalization.none,
          decoration: InputDecoration(hintText: hint, border: const OutlineInputBorder()),
          onSubmitted: (_) => onGo(),
        ),
        const SizedBox(height: 8),
        FilledButton(onPressed: onGo, child: Text(button)),
      ]);
}

/// Animated LED so the user can match what they see on the plug.
class _BlinkDemo extends StatefulWidget {
  const _BlinkDemo({required this.fast});
  final bool fast;

  @override
  State<_BlinkDemo> createState() => _BlinkDemoState();
}

class _BlinkDemoState extends State<_BlinkDemo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.fast ? 200 : 1000),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
        child: FadeTransition(
          opacity: _c,
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: Colors.lightBlueAccent,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.lightBlueAccent.withValues(alpha: 0.8), blurRadius: 14)],
            ),
          ),
        ),
      );
}

enum _ConnStage { approve, talking, ok, failed }

class _Conn {
  const _Conn(this.stage, {this.ssid, this.serial, this.message});
  final _ConnStage stage;
  final String? ssid;
  final String? serial;
  final String? message;
}
