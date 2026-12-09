import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartplug/l10n/app_localizations.dart';
import '../../../core/constants/device_endpoints.dart';
import '../../../core/network/nearby_wifi.dart';
import '../../../core/network/soft_ap_ssid.dart';
import '../../../core/network/soft_ap_wifi.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/device_models.dart';
import '../../../data/models/household_models.dart';
import '../../../data/models/provisioning_models.dart';
import '../../providers/device_list_provider.dart';
import '../../providers/household_provider.dart';
import '../../providers/provisioning_provider.dart';
import '../../utils/provision_error.dart';
import '../../widgets/step_indicator.dart';

List<String> _stepLabels(AppLocalizations l10n) => [
      l10n.apStepPrepare,
      l10n.apStepSerial,
      l10n.apStepWifi,
      l10n.apStepPassword,
      l10n.apStepConnect,
    ];

class ApSetupScreen extends ConsumerStatefulWidget {
  final String? initialSerial;
  final String? initialName;
  final bool wifiOnly;

  const ApSetupScreen({
    super.key,
    this.initialSerial,
    this.initialName,
    this.wifiOnly = false,
  });

  @override
  ConsumerState<ApSetupScreen> createState() => _ApSetupScreenState();
}

class _ApSetupScreenState extends ConsumerState<ApSetupScreen>
    with WidgetsBindingObserver {
  ApSetupStep _step = ApSetupStep.instructions;
  final _ssidController = TextEditingController();
  final _passwordController = TextEditingController();
  final _serialController = TextEditingController();
  final _nameController = TextEditingController();
  bool _connectingAp = false;
  bool _apReady = false;
  bool _obscurePassword = true;
  bool _scanningWifi = false;
  bool _scanningPlugs = false;
  bool _readingPlugSerial = false;
  bool _showOtherSsid = false;
  String? _homeSsid;
  String? _connectError;
  String? _scanError;
  String? _expectedSoftApTail;
  String? _selectedSoftApSsid;
  List<NearbyWifi> _wifiNetworks = const [];
  List<NearbyWifi> _plugHotspots = const [];
  bool _leaving = false;
  bool? _canJoinInApp;
  bool _checkingSettingsReturn = false;
  bool _manualJoin = false;
  bool _wifiSent = false;
  bool _openNetwork = false;
  String? _passwordSsid;
  SoftApWifiErrorCode? _scanIssue;
  bool _showManualSerial = false;
  bool _serialFromPlug = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SoftApWifi.supportsInAppJoin().then((supported) {
      if (mounted) setState(() => _canJoinInApp = supported);
    });
    final serial = widget.initialSerial?.trim();
    if (serial != null && serial.isNotEmpty) {
      _serialController.text = serial.toUpperCase();
      _step = widget.wifiOnly
          ? ApSetupStep.pickWifi
          : ApSetupStep.enterSerialOnline;
    }
    final name = widget.initialName?.trim();
    if (name != null && name.isNotEmpty) {
      _nameController.text = name;
    }
    if (widget.wifiOnly) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _prepareWifiOnly());
    }
  }

  Future<void> _prepareWifiOnly() async {
    final serial = _serialController.text.trim().toUpperCase();
    if (serial.isEmpty) return;
    await _captureHomeSsid();
    if (!mounted) return;
    if (_ssidController.text.trim().isEmpty &&
        _homeSsid != null &&
        _homeSsid!.isNotEmpty) {
      _ssidController.text = _homeSsid!;
    }
    final name = _nameController.text.trim();
    ref.read(provisioningProvider.notifier).prepareWifiChange(
          serial: serial,
          name: name.isNotEmpty ? name : null,
        );
    if (!mounted) return;
    await _enterPickWifi();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _checkingSettingsReturn) {
      _checkingSettingsReturn = false;
      if (_step == ApSetupStep.enterSerialOnline) {
        _readPlugSerial();
      } else if (_step == ApSetupStep.connectToAp) {
        _connectThenSend(allowInAppJoin: false);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Fire-and-forget; never block dispose. Native side is now safe (no Wi‑Fi tear-down).
    SoftApWifi.disconnect();
    _ssidController.dispose();
    _passwordController.dispose();
    _serialController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  String get _plugSsid {
    if (_selectedSoftApSsid != null && _selectedSoftApSsid!.isNotEmpty) {
      return _selectedSoftApSsid!;
    }
    final serial =
        ref.read(provisioningProvider).pendingSerial ?? _serialController.text;
    return SoftApWifi.ssidFromSerial(serial);
  }

  bool get _serialValid {
    final serial = _serialController.text.trim().toUpperCase();
    if (serial.isEmpty) return false;
    final tail = _expectedSoftApTail;
    if (tail == null || tail.isEmpty) return true;
    return serialMatchesSoftApTail(serial, tail);
  }

  /// Honest step mapping: Prepare → Serial → Wi‑Fi → Password → Finish.
  int get _stepIndex {
    switch (_step) {
      case ApSetupStep.instructions:
        return 0;
      case ApSetupStep.enterSerialOnline:
        return 1;
      case ApSetupStep.pickWifi:
        return 2;
      case ApSetupStep.enterWifiCreds:
        return 3;
      case ApSetupStep.preparingOnline:
      case ApSetupStep.connectToAp:
      case ApSetupStep.sendingCreds:
      case ApSetupStep.restoringInternet:
      case ApSetupStep.waitingForDevice:
      case ApSetupStep.success:
      case ApSetupStep.failed:
        return 4;
    }
  }

  String _mapSoftApError(Object e, AppLocalizations l10n) {
    if (e is SoftApWifiException) {
      switch (e.code) {
        case SoftApWifiErrorCode.locationOff:
          return l10n.apLocationOff;
        case SoftApWifiErrorCode.wifiOff:
          return l10n.apWifiOff;
        case SoftApWifiErrorCode.empty:
          return l10n.noWifiFound;
        case SoftApWifiErrorCode.noPlug:
          return l10n.noPlugHotspotFound;
        case SoftApWifiErrorCode.permission:
          return l10n.softApErrorPermission;
        case SoftApWifiErrorCode.scanFailed:
          return l10n.softApErrorScanFailed;
        case SoftApWifiErrorCode.unavailable:
          return l10n.softApErrorUnavailable;
        case SoftApWifiErrorCode.unsupported:
          return l10n.softApErrorUnsupported;
        case SoftApWifiErrorCode.notReachable:
          return l10n.softApErrorNotReachable;
        case SoftApWifiErrorCode.settings:
          return l10n.softApErrorSettings;
        case SoftApWifiErrorCode.unknown:
          return l10n.softApErrorUnknown;
      }
    }
    return l10n.softApErrorUnknown;
  }

  void _nextStep() {
    switch (_step) {
      case ApSetupStep.instructions:
        setState(() => _step = ApSetupStep.enterSerialOnline);
        _scanPlugHotspots();
      case ApSetupStep.enterSerialOnline:
        _prepareOnline();
      case ApSetupStep.pickWifi:
        if (_ssidController.text.trim().isNotEmpty) {
          _goToWifiForm();
        }
      case ApSetupStep.enterWifiCreds:
        _goToConnectStep();
      case ApSetupStep.connectToAp:
        if (_apReady && _ssidController.text.trim().isNotEmpty) {
          _sendWifiCreds();
        } else {
          _startJoining();
        }
      case ApSetupStep.preparingOnline:
      case ApSetupStep.sendingCreds:
      case ApSetupStep.restoringInternet:
      case ApSetupStep.waitingForDevice:
      case ApSetupStep.success:
      case ApSetupStep.failed:
        break;
    }
  }

  ApSetupStep? _previousStep() {
    switch (_step) {
      case ApSetupStep.instructions:
        return null;
      case ApSetupStep.enterSerialOnline:
        return ApSetupStep.instructions;
      case ApSetupStep.pickWifi:
        return widget.wifiOnly
            ? (widget.initialSerial == null
                ? ApSetupStep.enterSerialOnline
                : null)
            : ApSetupStep.enterSerialOnline;
      case ApSetupStep.enterWifiCreds:
        return ApSetupStep.pickWifi;
      case ApSetupStep.connectToAp:
        return ApSetupStep.enterWifiCreds;
      case ApSetupStep.preparingOnline:
        return ApSetupStep.enterSerialOnline;
      case ApSetupStep.sendingCreds:
      case ApSetupStep.restoringInternet:
        return null;
      case ApSetupStep.waitingForDevice:
        return ApSetupStep.failed;
      case ApSetupStep.success:
        return null;
      case ApSetupStep.failed:
        final token = ref.read(provisioningProvider).pendingPairingToken;
        if (token != null || widget.wifiOnly) {
          return ApSetupStep.enterWifiCreds;
        }
        if (_serialController.text.trim().isNotEmpty) {
          return ApSetupStep.enterSerialOnline;
        }
        return ApSetupStep.instructions;
    }
  }

  void _handleBack() {
    if (_leaving || _busy) return;
    _checkingSettingsReturn = false;
    if (_step == ApSetupStep.waitingForDevice) {
      ref.read(provisioningProvider.notifier).cancelCloudWait();
      setState(() => _step = ApSetupStep.failed);
      return;
    }
    if (_step == ApSetupStep.failed && _wifiSent) {
      _leaveWizard();
      return;
    }
    final prev = _previousStep();
    if (prev != null) {
      if (prev == ApSetupStep.enterSerialOnline ||
          prev == ApSetupStep.instructions ||
          prev == ApSetupStep.pickWifi ||
          prev == ApSetupStep.enterWifiCreds) {
        SoftApWifi.disconnect();
        _apReady = false;
        _connectingAp = false;
        _connectError = null;
      }
      ref.read(provisioningProvider.notifier).clearError();
      if (!mounted) return;
      setState(() => _step = prev);
      return;
    }
    _leaveWizard();
  }

  bool get _busy =>
      _readingPlugSerial ||
      _connectingAp ||
      _step == ApSetupStep.preparingOnline ||
      _step == ApSetupStep.sendingCreds ||
      _step == ApSetupStep.restoringInternet;

  void _leaveWizard() {
    if (_leaving) return;
    _leaving = true;
    _connectingAp = false;
    SoftApWifi.restoreInternet(preferredSsid: _homeSsid);
    final notifier = ref.read(provisioningProvider.notifier);
    notifier.cancelCloudWait();
    notifier.reset();
    ref.read(deviceListProvider.notifier).refresh();
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  Future<void> _openRegisteredDevice(Device device) async {
    ref.read(deviceListProvider.notifier).refresh();
    setState(() => _step = ApSetupStep.success);
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted || _leaving || _step != ApSetupStep.success) return;
    if (device.householdId != null && device.householdId!.isNotEmpty) {
      context.go('/');
    } else {
      context.pushReplacement('/provision/link/${device.id}');
    }
  }

  Widget _bottomNav({
    required AppLocalizations l10n,
    required String continueLabel,
    required VoidCallback? onContinue,
  }) {
    final showBack = _previousStep() != null;
    return Row(
      children: [
        if (showBack) ...[
          Expanded(
            child: OutlinedButton(
              onPressed: _handleBack,
              child: Text(l10n.backBtn),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: ElevatedButton(
            onPressed: onContinue,
            child: Text(continueLabel),
          ),
        ),
      ],
    );
  }

  Future<void> _captureHomeSsid() async {
    _homeSsid ??= await SoftApWifi.currentSsid();
  }

  Future<void> _prepareOnline() async {
    final serial = _serialController.text.trim().toUpperCase();
    if (!_serialValid || _busy) return;
    _checkingSettingsReturn = false;

    setState(() => _step = ApSetupStep.preparingOnline);
    await SoftApWifi.restoreInternet(preferredSsid: _homeSsid);
    await _captureHomeSsid();
    if (!mounted) return;

    final internetAvailable = await SoftApWifi.hasInternet();
    if (!mounted || _leaving) return;
    if (!internetAvailable) {
      ref.read(provisioningProvider.notifier).setNetworkError();
      setState(() => _step = ApSetupStep.failed);
      return;
    }

    final name = _nameController.text.trim();
    if (widget.wifiOnly) {
      ref.read(provisioningProvider.notifier).prepareWifiChange(
            serial: serial,
            name: name.isNotEmpty ? name : null,
          );
      if (!mounted) return;
      await _enterPickWifi();
      return;
    }

    List<Household>? households;
    try {
      final available = await ref.read(householdListProvider.future);
      households = available.where((row) => row.role == 'admin').toList();
    } catch (_) {
      if (mounted) ref.invalidate(householdListProvider);
    }
    if (!mounted || _leaving) return;
    if (households == null) {
      ref.read(provisioningProvider.notifier).setNetworkError();
      setState(() => _step = ApSetupStep.failed);
      return;
    }
    final eligibleHouseholds = households;
    String? householdId;
    if (eligibleHouseholds.length == 1) {
      householdId = eligibleHouseholds.single.id;
    } else if (eligibleHouseholds.length > 1) {
      final l10n = AppLocalizations.of(context)!;
      householdId = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(l10n.apChooseHousehold),
          children: [
            for (final household in eligibleHouseholds)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, household.id),
                child: Text(household.name),
              ),
          ],
        ),
      );
      if (!mounted || _leaving) return;
      if (householdId == null) {
        setState(() => _step = ApSetupStep.enterSerialOnline);
        return;
      }
    }

    final ok = await ref.read(provisioningProvider.notifier).prepareApOnline(
          serial: serial,
          name: name.isNotEmpty ? name : null,
          householdId: householdId,
        );

    if (!mounted) return;

    if (ok) {
      await _enterPickWifi();
    } else {
      setState(() => _step = ApSetupStep.failed);
    }
  }

  void _goToWifiForm() {
    if (_ssidController.text.trim().isEmpty &&
        _homeSsid != null &&
        _homeSsid!.isNotEmpty) {
      _ssidController.text = _homeSsid!;
    }
    final ssid = _ssidController.text.trim();
    if (_passwordSsid != ssid) {
      _passwordController.clear();
      _openNetwork = false;
    }
    _passwordSsid = ssid;
    setState(() => _step = ApSetupStep.enterWifiCreds);
  }

  void _goToConnectStep() {
    _apReady = false;
    _manualJoin = false;
    _wifiSent = false;
    _connectError = null;
    setState(() => _step = ApSetupStep.connectToAp);
  }

  Future<void> _enterPickWifi() async {
    setState(() => _step = ApSetupStep.pickWifi);
    await _scanWifi();
  }

  bool get _isPreparingPairingToken =>
      !widget.wifiOnly && _step == ApSetupStep.preparingOnline;

  void _editWifiPassword() {
    _wifiSent = false;
    ref.read(provisioningProvider.notifier).cancelCloudWait();
    ref.read(provisioningProvider.notifier).clearError();
    SoftApWifi.disconnect();
    _connectingAp = false;
    _apReady = false;
    _connectError = null;
    // During online token prep there is no SoftAP yet — go back to serial.
    if (_isPreparingPairingToken ||
        (!widget.wifiOnly &&
            ref.read(provisioningProvider).pendingPairingToken == null)) {
      setState(() => _step = ApSetupStep.enterSerialOnline);
      return;
    }
    _enterPickWifi();
  }

  Future<void> _scanWifi() async {
    if (_scanningWifi) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _scanningWifi = true;
      _scanError = null;
      _scanIssue = null;
    });
    try {
      await _captureHomeSsid();
      final list = await SoftApWifi.scanNetworks();
      if (!mounted) return;
      setState(() {
        _wifiNetworks =
            list.where((n) => !n.ssid.startsWith(softApSsidPrefix)).toList();
        _scanningWifi = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _scanningWifi = false;
        _scanIssue = e is SoftApWifiException ? e.code : null;
        _scanError = _mapSoftApError(e, l10n);
      });
    }
  }

  Future<void> _scanPlugHotspots() async {
    if (_scanningPlugs) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _scanningPlugs = true;
      _scanError = null;
      _scanIssue = null;
      _plugHotspots = const [];
    });
    try {
      await _captureHomeSsid();
      final plugs = await SoftApWifi.scanPlugHotspots();
      if (!mounted) return;
      setState(() {
        _plugHotspots = plugs;
        _scanningPlugs = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _scanningPlugs = false;
        _scanIssue = e is SoftApWifiException ? e.code : null;
        _scanError = _mapSoftApError(e, l10n);
      });
    }
  }

  Future<void> _openJoinSettings() async {
    final l10n = AppLocalizations.of(context)!;
    await _captureHomeSsid();
    if (!mounted || _leaving) return;
    setState(() {
      _manualJoin = true;
      _scanError = null;
      _connectError = null;
    });
    _checkingSettingsReturn = true;
    try {
      await SoftApWifi.openWifiSettings();
    } catch (error) {
      _checkingSettingsReturn = false;
      if (!mounted) return;
      setState(() => _connectError = _mapSoftApError(error, l10n));
    }
  }

  Future<void> _selectPlugHotspot(NearbyWifi network) async {
    setState(() {
      _selectedSoftApSsid = network.ssid;
      _expectedSoftApTail = softApTailFromSsid(network.ssid);
      _scanError = null;
      _scanIssue = null;
    });
    if (_canJoinInApp == true) {
      await _readPlugSerial(joinSsid: network.ssid);
    } else {
      await _openJoinSettings();
    }
  }

  Future<void> _readPlugSerial({String? joinSsid}) async {
    if (_readingPlugSerial || _step != ApSetupStep.enterSerialOnline) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _readingPlugSerial = true;
      _scanError = null;
    });
    try {
      if (joinSsid != null) await SoftApWifi.connect(joinSsid);
      final serial = await _pollPlugSerial();
      if (!mounted) return;
      final tail = _expectedSoftApTail;
      if (serial == null) {
        setState(() => _scanError = l10n.softApErrorNotReachable);
      } else if (tail != null && !serialMatchesSoftApTail(serial, tail)) {
        setState(() => _scanError = l10n.apWrongPlug);
      } else {
        setState(() {
          _serialController.text = serial;
          _selectedSoftApSsid ??= SoftApWifi.ssidFromSerial(serial);
          _expectedSoftApTail ??= softApTailFromSsid(_selectedSoftApSsid!);
          _manualJoin = false;
          _serialFromPlug = true;
          _showManualSerial = false;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _scanError = _mapSoftApError(error, l10n));
    } finally {
      if (joinSsid != null) await SoftApWifi.disconnect();
      if (mounted) setState(() => _readingPlugSerial = false);
    }
  }

  Future<String?> _pollPlugSerial() async {
    // ~24s covers firmware SoftAP/HTTP ready even if STA is still associating.
    const attempts = 20;
    for (var attempt = 0; attempt < attempts; attempt++) {
      if (!mounted || _leaving) return null;
      final info = await SoftApWifi.tryGetInfo(
        timeout: const Duration(milliseconds: 800),
      );
      final serial = info?.serial.trim().toUpperCase();
      if (serial != null && serial.isNotEmpty) return serial;
      if (attempt < attempts - 1) {
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }
    }
    return null;
  }

  void _selectWifi(NearbyWifi network) {
    if (network.is5g) return;
    if (_passwordSsid != network.ssid || !network.secure) {
      _passwordController.clear();
    }
    _passwordSsid = network.ssid;
    _openNetwork = !network.secure;
    _ssidController.text = network.ssid;
    _showOtherSsid = false;
    _goToWifiForm();
  }

  void _startJoining() {
    if (_canJoinInApp == true && !_manualJoin) {
      _connectThenSend(allowInAppJoin: true);
    } else {
      _openJoinSettings();
    }
  }

  Future<bool> _ensureOnPlugAp(
    AppLocalizations l10n, {
    required bool allowInAppJoin,
  }) async {
    if (_leaving || _connectingAp) return false;
    setState(() {
      _connectingAp = true;
      _connectError = null;
    });
    try {
      final expected = ref.read(provisioningProvider).pendingSerial ??
          _serialController.text.trim().toUpperCase();
      var actual = (await SoftApWifi.tryGetInfo())?.serial.trim().toUpperCase();
      if (actual != expected && allowInAppJoin) {
        await SoftApWifi.connect(_plugSsid);
        actual = await _pollPlugSerial();
      } else if (actual == null || actual.isEmpty) {
        actual = await _pollPlugSerial();
      }
      if (_leaving || !mounted) return false;
      _apReady = actual == expected && expected.isNotEmpty;
      if (!_apReady) {
        _connectError = actual == null || actual.isEmpty
            ? l10n.softApErrorNotReachable
            : l10n.apWrongPlug;
      }
      return _apReady;
    } catch (error) {
      if (!mounted || _leaving) return false;
      _apReady = false;
      _connectError = _mapSoftApError(error, l10n);
      return false;
    } finally {
      if (mounted) setState(() => _connectingAp = false);
    }
  }

  Future<void> _connectThenSend({required bool allowInAppJoin}) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await _ensureOnPlugAp(l10n, allowInAppJoin: allowInAppJoin);
    if (mounted && !_leaving && ok) await _sendWifiCreds();
  }

  /// SoftAP has no internet — pairing token must already exist from the online step.
  Future<bool> _ensurePairingTokenOrRestart() async {
    if (widget.wifiOnly) return true;
    final token = ref.read(provisioningProvider).pendingPairingToken;
    if (token != null && token.isNotEmpty) return true;
    await SoftApWifi.restoreInternet(preferredSsid: _homeSsid);
    _apReady = false;
    _connectingAp = false;
    ref.read(provisioningProvider.notifier).clearError();
    if (!mounted) return false;
    setState(() => _step = ApSetupStep.enterSerialOnline);
    return false;
  }

  Future<void> _sendWifiCreds() async {
    if (_leaving || !mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final ssid = _ssidController.text.trim();
    if (ssid.isEmpty) return;

    if (!await _ensurePairingTokenOrRestart() || !mounted || _leaving) return;

    if (_step != ApSetupStep.connectToAp || !_apReady) return;
    setState(() => _step = ApSetupStep.sendingCreds);

    // Recheck immediately before the write, including after a manual Settings join.
    final expected = ref.read(provisioningProvider).pendingSerial;
    final actual = (await SoftApWifi.tryGetInfo())?.serial.trim().toUpperCase();
    if (!mounted || _leaving) return;
    if (expected == null || actual != expected) {
      setState(() {
        _apReady = false;
        _connectError = actual == null || actual.isEmpty
            ? l10n.softApErrorNotReachable
            : l10n.apWrongPlug;
        _step = ApSetupStep.connectToAp;
      });
      return;
    }
    final sent = await ref.read(provisioningProvider.notifier).sendApWifiCreds(
          ssid: ssid,
          password: _openNetwork ? '' : _passwordController.text,
        );
    if (!mounted || _leaving) return;
    _wifiSent = sent;
    await _restoreAndFinish();
  }

  Future<void> _restoreAndFinish() async {
    setState(() => _step = ApSetupStep.restoringInternet);
    await SoftApWifi.restoreInternet(
      preferredSsid: _homeSsid ?? _ssidController.text.trim(),
      timeout: const Duration(seconds: 35),
    );
    if (!mounted || _leaving) return;
    if (!_wifiSent) {
      setState(() => _step = ApSetupStep.failed);
      return;
    }
    final internetAvailable = await SoftApWifi.hasInternet();
    if (!mounted || _leaving) return;
    if (!internetAvailable) {
      ref.read(provisioningProvider.notifier).setNetworkError();
      setState(() => _step = ApSetupStep.failed);
      return;
    }
    setState(() => _step = ApSetupStep.waitingForDevice);

    final Device? device;
    if (widget.wifiOnly) {
      device =
          await ref.read(provisioningProvider.notifier).waitUntilDeviceOnline(
                serial: widget.initialSerial ??
                    ref.read(provisioningProvider).pendingSerial,
              );
    } else {
      device =
          await ref.read(provisioningProvider.notifier).finishApCloudRegister();
    }

    if (!mounted || _leaving || _step != ApSetupStep.waitingForDevice) return;

    if (device != null) {
      if (widget.wifiOnly) {
        setState(() => _step = ApSetupStep.success);
        await Future<void>.delayed(const Duration(milliseconds: 800));
        if (!mounted) return;
        ref.read(deviceListProvider.notifier).refresh();
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/');
        }
      } else {
        await _openRegisteredDevice(device);
      }
    } else if (ref.read(provisioningProvider).error != null) {
      // Real timeout/fatal — not user cancel (error stays null on cancel).
      setState(() => _step = ApSetupStep.failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.wifiOnly ? l10n.changeWifi : l10n.wifiSetup,
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _busy ? null : _handleBack,
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StepIndicator(
                totalSteps: 5,
                currentStep: _stepIndex.clamp(0, 4),
                labels: _stepLabels(l10n),
              ),
              const SizedBox(height: 32),
              Expanded(
                child: _step == ApSetupStep.pickWifi
                    ? _buildStepContent(l10n)
                    : LayoutBuilder(
                        builder: (context, constraints) =>
                            SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                                minHeight: constraints.maxHeight),
                            child:
                                IntrinsicHeight(child: _buildStepContent(l10n)),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepContent(AppLocalizations l10n) {
    switch (_step) {
      case ApSetupStep.instructions:
        return _buildInstructions(l10n);
      case ApSetupStep.enterSerialOnline:
        return _buildSerialOnline(l10n);
      case ApSetupStep.connectToAp:
        return _buildConnectToAp(l10n);
      case ApSetupStep.pickWifi:
        return _buildPickWifi(l10n);
      case ApSetupStep.enterWifiCreds:
        return _buildWifiCredsForm(l10n);
      case ApSetupStep.preparingOnline:
        return _buildProgress(l10n.preparingToken, l10n.apPreparingAccount);
      case ApSetupStep.sendingCreds:
        return _buildProgress(l10n.configuringDevice, l10n.sendingCreds);
      case ApSetupStep.restoringInternet:
        return _buildProgress(l10n.apRestoringInternet, l10n.apReturnOnline);
      case ApSetupStep.waitingForDevice:
        return _buildWaiting(l10n);
      case ApSetupStep.success:
        return _buildSuccess(l10n);
      case ApSetupStep.failed:
        return _buildFailed(l10n);
    }
  }

  Widget _buildInstructions(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline, size: 40, color: AppTheme.primary),
        const SizedBox(height: 16),
        Text(
          l10n.apPrepareTitle,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Text(
          l10n.apPrepare1,
          style: TextStyle(fontSize: 15, color: Colors.grey[700], height: 1.6),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.apPrepare2,
          style: TextStyle(fontSize: 15, color: Colors.grey[700], height: 1.6),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.apPrepare3,
          style: TextStyle(fontSize: 15, color: Colors.grey[700], height: 1.6),
        ),
        const Spacer(),
        _bottomNav(
          l10n: l10n,
          continueLabel: l10n.continueBtn,
          onContinue: _nextStep,
        ),
      ],
    );
  }

  Future<void> _openRecoverySetting(Future<void> Function() open) async {
    try {
      await open();
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_mapSoftApError(e, l10n))),
      );
    }
  }

  Widget _scanRecovery(AppLocalizations l10n) => Wrap(
        spacing: 8,
        children: [
          if (_scanIssue == SoftApWifiErrorCode.locationOff)
            TextButton(
              onPressed: () =>
                  _openRecoverySetting(SoftApWifi.openLocationSettings),
              child: Text(l10n.openLocationSettings),
            ),
          if (_scanIssue == SoftApWifiErrorCode.permission)
            TextButton(
              onPressed: () => _openRecoverySetting(SoftApWifi.openAppSettings),
              child: Text(l10n.apOpenAppSettings),
            ),
          if (_scanIssue == SoftApWifiErrorCode.wifiOff ||
              _scanIssue == SoftApWifiErrorCode.empty ||
              _scanIssue == SoftApWifiErrorCode.noPlug ||
              _scanIssue == SoftApWifiErrorCode.scanFailed)
            TextButton(
              onPressed: () =>
                  _openRecoverySetting(SoftApWifi.openWifiSettings),
              child: Text(l10n.openWifiSettings),
            ),
        ],
      );

  Widget _buildSerialOnline(AppLocalizations l10n) {
    final discoveredSerial = _serialController.text.trim().toUpperCase();
    // SoftAP path: serial is discovered from the plug. Manual entry is advanced-only.
    final showSerialField = widget.wifiOnly || _showManualSerial;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.wifi_tethering, size: 40, color: AppTheme.primary),
        const SizedBox(height: 16),
        Text(
          widget.wifiOnly ? l10n.changeWifi : l10n.apSerialOnlineTitle,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Text(
          widget.wifiOnly ? l10n.changeWifiSub : l10n.apSerialOnlineBody,
          style: TextStyle(fontSize: 15, color: Colors.grey[700], height: 1.6),
        ),
        const SizedBox(height: 16),
        if (!widget.wifiOnly) ...[
          OutlinedButton.icon(
            onPressed:
                _scanningPlugs || _readingPlugSerial ? null : _scanPlugHotspots,
            icon: const Icon(Icons.wifi_tethering, size: 18),
            label: Text(l10n.findPlugHotspot),
          ),
          if (_scanningPlugs || _readingPlugSerial) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
            const SizedBox(height: 6),
            Text(
              _readingPlugSerial
                  ? l10n.readingPlugSerial
                  : l10n.scanningPlugHotspots,
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
          ],
          if (_selectedSoftApSsid != null) ...[
            const SizedBox(height: 8),
            Text(
              l10n.plugHotspotSelected(_selectedSoftApSsid!),
              style: TextStyle(fontSize: 13, color: Colors.blue[800]),
            ),
          ],
          if (_scanError != null && _step == ApSetupStep.enterSerialOnline) ...[
            const SizedBox(height: 8),
            Text(
              _scanError!,
              style: const TextStyle(fontSize: 13, color: AppTheme.error),
            ),
            _scanRecovery(l10n),
          ],
          if (_scanIssue == SoftApWifiErrorCode.empty ||
              _scanIssue == SoftApWifiErrorCode.noPlug)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(l10n.apPlugChecklist),
              ),
            ),
          if (!_readingPlugSerial) ...[
            if (_manualJoin)
              Text(l10n
                  .apManualJoinHelp(_selectedSoftApSsid ?? 'SmartPlug-XXXX')),
            if (_connectError != null) Text(_connectError!),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: _openJoinSettings,
                  child: Text(l10n.openWifiSettings),
                ),
                if (_manualJoin)
                  FilledButton(
                    onPressed: _readPlugSerial,
                    child: Text(l10n.apCheckConnection),
                  ),
              ],
            ),
          ],
          if (_plugHotspots.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final network in _plugHotspots)
              ListTile(
                dense: true,
                leading: const Icon(Icons.wifi_tethering),
                title: Text(network.ssid),
                selected: network.ssid == _selectedSoftApSsid,
                onTap: _readingPlugSerial
                    ? null
                    : () => _selectPlugHotspot(network),
              ),
          ],
          if (_serialFromPlug && discoveredSerial.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green[200]!),
              ),
              child: Text(
                l10n.plugSerialFound(discoveredSerial),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.green[900],
                ),
              ),
            ),
          ],
          if (!_showManualSerial) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => setState(() => _showManualSerial = true),
              child: Text(l10n.enterSerialManually),
            ),
          ],
        ],
        if (showSerialField) ...[
          const SizedBox(height: 8),
          TextField(
            controller: _serialController,
            decoration: InputDecoration(
              labelText: l10n.deviceSerial,
              hintText: _expectedSoftApTail != null
                  ? 'SP????${_expectedSoftApTail!}'
                  : 'SP12345678',
              prefixIcon: const Icon(Icons.memory),
              errorText: _serialController.text.trim().isNotEmpty &&
                      !_serialValid &&
                      _expectedSoftApTail != null
                  ? l10n.serialMustEndWith(_expectedSoftApTail!)
                  : null,
            ),
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {
              _serialFromPlug = false;
            }),
          ),
        ],
        const SizedBox(height: 16),
        TextField(
          controller: _nameController,
          decoration: InputDecoration(
            labelText: l10n.deviceNameOptional,
            hintText: l10n.deviceNameHint,
            prefixIcon: const Icon(Icons.edit),
          ),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (_serialValid) _nextStep();
          },
        ),
        const Spacer(),
        _bottomNav(
          l10n: l10n,
          continueLabel:
              widget.wifiOnly ? l10n.continueBtn : l10n.apSerialContinue,
          onContinue: !_serialValid || _readingPlugSerial ? null : _nextStep,
        ),
      ],
    );
  }

  Widget _buildConnectToAp(AppLocalizations l10n) {
    final ssid = _plugSsid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.wifi_tethering, size: 40, color: AppTheme.primary),
        const SizedBox(height: 16),
        Text(
          l10n.apConnectTitle,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        if (_canJoinInApp != null)
          Text(
            _canJoinInApp == true && !_manualJoin
                ? l10n.apConnectBody
                : l10n.apManualJoinHelp(ssid),
            style: TextStyle(fontSize: 15, color: Colors.grey[700], height: 1.6),
          ),
        if (_canJoinInApp != null) const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue[200]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ssid,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.blue[900],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.apNoPasswordHint,
                style: TextStyle(fontSize: 13, color: Colors.blue[800]),
              ),
            ],
          ),
        ),
        if (_canJoinInApp == null) ...[
          const SizedBox(height: 24),
          const Center(child: CircularProgressIndicator()),
        ],
        if (_connectingAp) ...[
          const SizedBox(height: 24),
          const Center(child: CircularProgressIndicator()),
          const SizedBox(height: 12),
          Center(
            child: Text(
              l10n.apConnecting,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            ),
          ),
        ],
        if (_connectError != null) ...[
          const SizedBox(height: 16),
          Text(
            _connectError!,
            style: const TextStyle(fontSize: 13, color: AppTheme.error),
          ),
        ],
        const Spacer(),
        if (!_connectingAp && _canJoinInApp != null)
          _bottomNav(
            l10n: l10n,
            continueLabel: _apReady
                ? l10n.sendToDevice
                : _manualJoin
                    ? l10n.apCheckConnection
                    : _canJoinInApp == true
                        ? l10n.apConnectInApp(ssid)
                        : l10n.apOpenWifiSettings,
            onContinue: _manualJoin && !_apReady
                ? () => _connectThenSend(allowInAppJoin: false)
                : _nextStep,
          ),
        if (!_connectingAp && _canJoinInApp != null) ...[
          if (_manualJoin || _canJoinInApp == true)
            Center(
              child: TextButton(
                onPressed: _openJoinSettings,
                child: Text(l10n.apOpenWifiSettings),
              ),
            ),
          Center(
            child: TextButton(
              onPressed: _editWifiPassword,
              child: Text(l10n.changeWifiPassword),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPickWifi(AppLocalizations l10n) {
    final twoG = _wifiNetworks.where((n) => n.isSelectable).toList();
    final fiveG = _wifiNetworks.where((n) => n.is5g).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.wifi_find, size: 40, color: AppTheme.primary),
        const SizedBox(height: 16),
        Text(
          l10n.pickWifiTitle,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.pickWifiSubtitle,
          style: TextStyle(fontSize: 14, color: Colors.grey[600], height: 1.4),
        ),
        if (_scanningWifi) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
          const SizedBox(height: 8),
          Text(l10n.scanningWifi, style: TextStyle(color: Colors.grey[600])),
        ],
        if (_scanError != null) ...[
          const SizedBox(height: 8),
          Text(
            _scanError!,
            style: const TextStyle(color: AppTheme.error, fontSize: 13),
          ),
          _scanRecovery(l10n),
        ],
        const SizedBox(height: 8),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _scanWifi,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                if (!_scanningWifi &&
                    _scanError == null &&
                    twoG.isEmpty &&
                    fiveG.isEmpty)
                  ListTile(
                    leading: const Icon(Icons.wifi_off),
                    title: Text(l10n.noWifiFound),
                  ),
                for (final n in twoG)
                  ListTile(
                    leading: Icon(
                      n.secure ? Icons.wifi_lock : Icons.wifi,
                      color: AppTheme.primary,
                    ),
                    title: Text(n.ssid),
                    subtitle: n.ssid == _homeSsid
                        ? Text(l10n.thisPhoneWifi)
                        : n.is24g
                            ? null
                            : Text(l10n.apUnknownBand),
                    trailing: Icon(
                      Icons.network_wifi,
                      color: n.rssi > -60
                          ? Colors.green
                          : n.rssi > -75
                              ? Colors.orange
                              : Colors.grey,
                    ),
                    onTap: () => _selectWifi(n),
                  ),
                for (final n in fiveG)
                  ListTile(
                    enabled: false,
                    leading: const Icon(Icons.wifi_off),
                    title: Text(n.ssid),
                    subtitle: Text(l10n.band5Ghz),
                  ),
                ListTile(
                  leading: const Icon(Icons.edit),
                  title: Text(l10n.otherNetwork),
                  onTap: () => setState(() => _showOtherSsid = !_showOtherSsid),
                ),
                if (_showOtherSsid) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: TextField(
                      controller: _ssidController,
                      decoration: InputDecoration(
                        labelText: l10n.otherNetworkHint,
                        prefixIcon: const Icon(Icons.wifi),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        TextButton.icon(
          onPressed: _scanningWifi ? null : _scanWifi,
          icon: const Icon(Icons.refresh, size: 18),
          label: Text(l10n.refreshWifi),
        ),
        _bottomNav(
          l10n: l10n,
          continueLabel: l10n.continueBtn,
          onContinue:
              _ssidController.text.trim().isEmpty ? null : _goToWifiForm,
        ),
      ],
    );
  }

  Widget _buildWifiCredsForm(AppLocalizations l10n) {
    final selected = _ssidController.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.wifi_password, size: 40, color: AppTheme.primary),
        const SizedBox(height: 16),
        Text(
          l10n.apWifiTitle,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Text(
          l10n.pickWifiSubtitle,
          style: TextStyle(fontSize: 14, color: Colors.grey[600]),
        ),
        const SizedBox(height: 16),
        Material(
          color: Colors.blue[50],
          borderRadius: BorderRadius.circular(8),
          child: ListTile(
            leading: const Icon(Icons.wifi, color: AppTheme.primary),
            title: Text(
              selected.isEmpty ? l10n.wifiSsid : selected,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            trailing: TextButton(
              onPressed: _enterPickWifi,
              child: Text(l10n.edit),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (_openNetwork)
          Text(l10n.apOpenNetwork)
        else
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              labelText: l10n.wifiPassword,
              prefixIcon: const Icon(Icons.lock),
              suffixIcon: IconButton(
                tooltip: _obscurePassword
                    ? l10n.showWifiPassword
                    : l10n.hideWifiPassword,
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) {
              if (_ssidController.text.trim().isNotEmpty) _nextStep();
            },
          ),
        const SizedBox(height: 12),
        if (!_openNetwork)
          Text(
            l10n.wrongWifiPasswordHint,
            style:
                TextStyle(fontSize: 13, color: Colors.grey[700], height: 1.4),
          ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.orange[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.orange[200]!),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, size: 16, color: Colors.orange[700]),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.apCredsHint,
                  style: TextStyle(fontSize: 12, color: Colors.orange[800]),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        _bottomNav(
          l10n: l10n,
          continueLabel: l10n.connectToSendWifi,
          onContinue: _ssidController.text.trim().isEmpty ? null : _nextStep,
        ),
      ],
    );
  }

  Widget _buildProgress(String title, String detail) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(detail, textAlign: TextAlign.center),
          ],
        ),
      );

  Widget _buildWaiting(AppLocalizations l10n) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          const SizedBox(height: 20),
          Text(
            l10n.waitingForDevice,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.apWaitUpTo90Seconds,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey[600]),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _editWifiPassword,
            icon: const Icon(Icons.wifi_password, size: 18),
            label: Text(l10n.changeWifiPassword),
          ),
          TextButton(
            onPressed: _handleBack,
            child: Text(l10n.apStopWaiting),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccess(AppLocalizations l10n) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle, size: 64, color: AppTheme.on),
          const SizedBox(height: 16),
          Text(
            widget.wifiOnly ? l10n.wifiSent : l10n.deviceConnected,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            widget.wifiOnly ? l10n.wifiSentBody : l10n.redirectingLink,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildFailed(AppLocalizations l10n) {
    final error = ref.watch(provisioningProvider).error;
    final displayError = localizeProvisionError(error, l10n);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 64, color: AppTheme.error),
          const SizedBox(height: 16),
          Text(
            _wifiSent && error == null
                ? l10n.apWaitingStopped
                : l10n.setupFailed,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _wifiSent && error == null
                  ? l10n.apRetryConfirmationHint
                  : displayError,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
          ),
          const SizedBox(height: 24),
          if (_wifiSent)
            FilledButton(
              onPressed: _restoreAndFinish,
              child: Text(l10n.apRetryConfirmation),
            ),
          if (_wifiSent && error == ProvisionErrorCode.network)
            TextButton(
              onPressed: () =>
                  _openRecoverySetting(SoftApWifi.openWifiSettings),
              child: Text(l10n.openWifiSettings),
            ),
          if (ref.read(provisioningProvider).pendingPairingToken != null ||
              widget.wifiOnly)
            TextButton(
              onPressed: _editWifiPassword,
              child: Text(l10n.changeWifiPassword),
            )
          else
            FilledButton(
              onPressed: () =>
                  setState(() => _step = ApSetupStep.enterSerialOnline),
              child: Text(l10n.tryAgain),
            ),
          TextButton(
            onPressed: _leaveWizard,
            child: Text(l10n.backBtn),
          ),
          TextButton(
            onPressed: () {
              SoftApWifi.disconnect();
              ref.read(provisioningProvider.notifier).reset();
              context.pushReplacement('/provision/claim');
            },
            child: Text(l10n.usePairingCode),
          ),
        ],
      ),
    );
  }
}
