# Graph Report - mobile  (2026-12-02)

## Corpus Check
- 112 files · ~84,022 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 2291 nodes · 2795 edges · 86 communities (78 shown, 4 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 18 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `3ae8b23b`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- app_localizations.dart
- app_localizations_en.dart
- app_localizations_fa.dart
- ap_setup_screen.dart
- Win32Window
- SoftApWifiPlugin
- event_provider.dart
- AppDelegate
- provisioning_provider.dart
- provision_error.dart
- websocket_client.dart
- my_application.cc
- auth_provider.dart
- device_models.dart
- secure_storage.dart
- soft_ap_wifi.dart
- app_router.dart
- home_screen.dart
- device_shares_screen.dart
- device_detail_screen.dart
- household_shares_screen.dart
- provisioning_screen.dart
- app_theme.dart
- login_screen.dart
- onboarding_screen.dart
- device_http_client.dart
- households_screen.dart
- device_list_provider.dart
- ws_provider.dart
- offline_device_cache.dart
- device_control_provider.dart
- build
- auth_models.dart
- provisioning_models.dart
- provisioningProvider
- package:flutter/material.dart
- ConsumerState
- device_endpoints.dart
- event_models.dart
- share_models.dart
- device_card.dart
- api_client.dart
- share_provider.dart
- event_history_screen.dart
- claim_device_screen.dart
- control_path_resolver.dart
- package:go_router/go_router.dart
- device_detail_provider.dart
- wWinMain
- deviceListProvider
- soft_ap_wifi_test.dart
- ../../core/theme/app_theme.dart
- household_models.dart
- share_repository.dart
- link_device_screen.dart
- provisioning_repository.dart
- mist_background.dart
- household_provider.dart
- api_session_test.dart
- locale_provider.dart
- app_constants.dart
- device_repository.dart
- auth_repository.dart
- api_constants.dart
- household_repository.dart
- offline_device_cache_test.dart
- List
- ApiClient
- ui_style_provider.dart
- device_ap_client.dart
- String get
- date_formatter.dart
- websocket_reconnect_test.dart
- control_path.dart
- step_indicator.dart
- main.dart
- dev_login.dart
- Notifier
- smartplug
- LaunchImage.imageset/README.md
- bool?
- String?

## God Nodes (most connected - your core abstractions)
1. `SoftApWifiPlugin` - 31 edges
2. `Win32Window` - 24 edges
3. `provisioningProvider` - 18 edges
4. `deviceListProvider` - 17 edges
5. `householdListProvider` - 14 edges
6. `build` - 12 edges
7. `MessageHandler` - 12 edges
8. `_HomeScreenState` - 11 edges
9. `deviceDetailProvider` - 10 edges
10. `FlutterWindow` - 10 edges

## Surprising Connections (you probably didn't know these)
- `build` --references--> `householdListProvider`  [EXTRACTED]
  lib/presentation/screens/households/households_screen.dart → lib/presentation/providers/household_provider.dart
- `wWinMain()` --calls--> `CreateAndAttachConsole()`  [INFERRED]
  windows/runner/main.cpp → windows/runner/utils.cpp
- `Win32Window::Win32Window()` --calls--> `Destroy`  [INFERRED]
  windows/runner/win32_window.cpp → windows/runner/win32_window.h
- `AppLocalizationsEn` --inherits--> `AppLocalizations`  [EXTRACTED]
  lib/l10n/app_localizations_en.dart → lib/l10n/app_localizations.dart
- `AppLocalizationsFa` --inherits--> `AppLocalizations`  [EXTRACTED]
  lib/l10n/app_localizations_fa.dart → lib/l10n/app_localizations.dart

## Import Cycles
- None detected.

## Communities (86 total, 4 thin omitted)

### Community 0 - "app_localizations.dart"
Cohesion: 0.01
Nodes (336): app_localizations_en.dart, app_localizations_fa.dart, accept, accessLabel, addAnotherDevice, addDevice, addShare, allDevices (+328 more)

### Community 1 - "app_localizations_en.dart"
Cohesion: 0.01
Nodes (323): app_localizations.dart, accept, accessLabel, addAnotherDevice, addDevice, addShare, allDevices, apCheckConnection (+315 more)

### Community 2 - "app_localizations_fa.dart"
Cohesion: 0.01
Nodes (322): accept, accessLabel, addAnotherDevice, addDevice, addShare, allDevices, apCheckConnection, apChooseHousehold (+314 more)

### Community 3 - "ap_setup_screen.dart"
Cohesion: 0.03
Nodes (71): ../../../core/network/nearby_wifi.dart, ../../../core/network/soft_ap_ssid.dart, ../../../core/network/soft_ap_wifi.dart, ../../../data/models/provisioning_models.dart, _apReady, _bottomNav, build, _buildConnectToAp (+63 more)

### Community 4 - "Win32Window"
Cohesion: 0.05
Nodes (57): PluginRegistry, RECT, unique_ptr, RegisterPlugins(), DartProject, HWND, LPARAM, LRESULT (+49 more)

### Community 5 - "SoftApWifiPlugin"
Cohesion: 0.06
Nodes (30): IntArray, MainActivity, IntArray, SoftApWifiPlugin, NetworkCallback, BroadcastReceiver, NetworkCallback, BinaryMessenger (+22 more)

### Community 6 - "event_provider.dart"
Cohesion: 0.05
Nodes (39): bool get, ../../data/models/event_models.dart, ../../data/repositories/event_repository.dart, FamilyNotifier, _bandPriority, bySsid, frequency, fromMap (+31 more)

### Community 7 - "AppDelegate"
Cohesion: 0.06
Nodes (27): Any, Cocoa, Flutter, FlutterAppDelegate, FlutterImplicitEngineBridge, FlutterImplicitEngineDelegate, FlutterMacOS, FlutterPluginRegistry (+19 more)

### Community 8 - "provisioning_provider.dart"
Cohesion: 0.06
Nodes (36): ../../data/repositories/provisioning_repository.dart, household_provider.dart, build, cancelCloudWait, claimDevice, claimedDeviceId, clearError, _cloudWaitEpoch (+28 more)

### Community 9 - "provision_error.dart"
Cohesion: 0.06
Nodes (31): endsWith, hex, s, serialMatchesSoftApTail, softApSsidFromSerial, softApTailFromSsid, t, tail (+23 more)

### Community 10 - "websocket_client.dart"
Cohesion: 0.07
Nodes (28): _channel, connect, _connection, _controller, data, deviceId, _deviceIds, disconnect (+20 more)

### Community 11 - "my_application.cc"
Cohesion: 0.09
Nodes (22): FlPluginRegistry, FlView, GApplication, gboolean, gchar, GObject, GtkApplication, fl_register_plugins() (+14 more)

### Community 12 - "auth_provider.dart"
Cohesion: 0.08
Nodes (24): ../../data/repositories/auth_repository.dart, int?, AuthStatus, build, channel, _checkAuth, copyWith, error (+16 more)

### Community 13 - "device_models.dart"
Cohesion: 0.08
Nodes (24): command, connectivity, copyWith, createdAt, DeviceControlRequest, DeviceState, displayName, firmwareVersion (+16 more)

### Community 14 - "secure_storage.dart"
Cohesion: 0.08
Nodes (23): _accessTokenKey, async, clear, clearDeviceLanIp, deviceLanIp, deviceLocalToken, _lanIpKey, lastControlPath (+15 more)

### Community 15 - "soft_ap_wifi.dart"
Cohesion: 0.09
Nodes (22): _channel, code, connect, currentSsid, disconnect, hasInternet, isDeviceReachable, message (+14 more)

### Community 16 - "app_router.dart"
Cohesion: 0.09
Nodes (21): app_route_observer.dart, GoRouter, refresh, _rootNavigatorKey, NavigatorState, ../presentation/providers/auth_provider.dart, ../presentation/screens/device_detail/device_detail_screen.dart, ../presentation/screens/events/event_history_screen.dart (+13 more)

### Community 17 - "home_screen.dart"
Cohesion: 0.10
Nodes (19): ../../../core/storage/secure_storage.dart, createState, didChangeDependencies, dispose, _searchQuery, _selectedHouseholdId, _subscribedRoute, _visibleDevices (+11 more)

### Community 18 - "device_shares_screen.dart"
Cohesion: 0.10
Nodes (21): ../../../core/utils/phone_validator.dart, deviceShareListProvider, build, _buildCreateForm, _confirmRevoke, createState, _creating, deviceId (+13 more)

### Community 19 - "device_detail_screen.dart"
Cohesion: 0.09
Nodes (21): canChangeWifi, createState, device, deviceId, dispose, _infoRow, l10n, _load (+13 more)

### Community 20 - "household_shares_screen.dart"
Cohesion: 0.11
Nodes (20): class, householdShareListProvider, build, _buildCreateForm, createState, _creating, dispose, _handleCreate (+12 more)

### Community 21 - "provisioning_screen.dart"
Cohesion: 0.10
Nodes (19): IconData, _ControlPathChip, _InfoTab, _ReadingsTab, HelpScreen, _OnboardPage, icon, onTap (+11 more)

### Community 22 - "app_theme.dart"
Cohesion: 0.10
Nodes (20): AppTheme, classic, error, light, mistInk, mistOnGold, mistPrimary, mistSurface (+12 more)

### Community 23 - "login_screen.dart"
Cohesion: 0.11
Nodes (19): build, _buildOtpStep, _buildPhoneStep, _channel, _countdown, createState, dispose, _error (+11 more)

### Community 24 - "onboarding_screen.dart"
Cohesion: 0.12
Nodes (18): ../../../core/constants/device_endpoints.dart, _PreferredPathPicker, _PreferredPathPickerState, body, build, createState, dispose, _finish (+10 more)

### Community 25 - "device_http_client.dart"
Cohesion: 0.11
Nodes (17): Client, _client, DeviceInfo, fromJson, fw, getInfo, _headers, ip (+9 more)

### Community 26 - "households_screen.dart"
Cohesion: 0.12
Nodes (17): ConsumerWidget, deviceControlProvider, build, _ControlTab, _toggle, _quickToggle, build, household (+9 more)

### Community 27 - "device_list_provider.dart"
Cohesion: 0.12
Nodes (17): ../../core/storage/offline_device_cache.dart, applyLiveUpdate, _applyServerList, build, _cacheLanIps, clearRemovedId, _currentHouseholdId, deviceListIsOfflineProvider (+9 more)

### Community 28 - "ws_provider.dart"
Cohesion: 0.12
Nodes (16): ../../core/network/websocket_client.dart, WebSocketClient, build, _client, _connectionSubscription, disconnect, isConnected, reconnectAfterLogin (+8 more)

### Community 29 - "offline_device_cache.dart"
Cohesion: 0.12
Nodes (16): async, clear, excludeDeviceIds, excludeIds, _key, load, mergeHouseholdCache, next (+8 more)

### Community 30 - "device_control_provider.dart"
Cohesion: 0.13
Nodes (15): @Deprecated, ../../core/network/control_path_resolver.dart, device_detail_provider.dart, device_list_provider.dart, build, confirmationTimedOut, DeviceControlNotifier, DeviceControlState (+7 more)

### Community 31 - "build"
Cohesion: 0.15
Nodes (16): authProvider, wsProvider, initState, build, build, HomeScreen, _HomeScreenState, initState (+8 more)

### Community 32 - "auth_models.dart"
Cohesion: 0.13
Nodes (14): accessToken, channel, code, expiresIn, expiresInSeconds, fromJson, phone, refreshToken (+6 more)

### Community 33 - "provisioning_models.dart"
Cohesion: 0.13
Nodes (14): ApSetupStep, DeviceLinkRequest, DeviceRegisterRequest, expiresAt, fromJson, householdId, id, name (+6 more)

### Community 34 - "provisioningProvider"
Cohesion: 0.15
Nodes (15): householdListProvider, _preferredHouseholdId, provisioningProvider, didPopNext, _buildFailed, _editWifiPassword, _ensurePairingTokenOrRestart, _handleBack (+7 more)

### Community 35 - "package:flutter/material.dart"
Cohesion: 0.14
Nodes (11): Color, build, LoadingOverlay, message, build, color, label, StateBadge (+3 more)

### Community 36 - "ConsumerState"
Cohesion: 0.19
Nodes (14): ConsumerState, ConsumerStatefulWidget, DeviceDetailScreen, _DeviceDetailScreenState, ApSetupScreen, _ApSetupScreenState, ClaimDeviceScreen, _ClaimDeviceScreenState (+6 more)

### Community 37 - "device_endpoints.dart"
Cohesion: 0.14
Nodes (13): deviceDefaultLanIp, DeviceHttpPaths, info, power, sellerMqttDevicePassword, sellerMqttDeviceUser, sellerMqttHost, sellerMqttPort (+5 more)

### Community 38 - "event_models.dart"
Cohesion: 0.14
Nodes (13): DeviceEvent, deviceId, events, fromJson, id, initiator, initiatorId, metadata (+5 more)

### Community 39 - "share_models.dart"
Cohesion: 0.14
Nodes (13): createdAt, fromJson, granteePhone, id, permission, scope, scopeId, Share (+5 more)

### Community 40 - "device_card.dart"
Cohesion: 0.15
Nodes (13): AppLocalizations, _AppLocalizationsDelegate, AppLocalizationsEn, AppLocalizationsFa, of, device, l10n, onTap (+5 more)

### Community 41 - "api_client.dart"
Cohesion: 0.15
Nodes (12): ../../core/constants/api_constants.dart, ../../data/models/api_error.dart, Future, _client, _headers, instance, _refresh, _refreshInFlight (+4 more)

### Community 42 - "share_provider.dart"
Cohesion: 0.15
Nodes (12): ../../../data/models/share_models.dart, ../../data/repositories/share_repository.dart, accept, build, create, decline, _deviceId, fetch (+4 more)

### Community 43 - "event_history_screen.dart"
Cohesion: 0.18
Nodes (12): eventListProvider, build, createState, deviceId, dispose, EventHistoryScreen, _EventHistoryScreenState, _eventTile (+4 more)

### Community 44 - "claim_device_screen.dart"
Cohesion: 0.15
Nodes (12): createState, dispose, _handleGetToken, initialSerial, initialToken, initState, _nameController, _serialController (+4 more)

### Community 45 - "control_path_resolver.dart"
Cohesion: 0.17
Nodes (11): ../constants/device_endpoints.dart, ../../../data/models/control_path.dart, ../../data/repositories/device_repository.dart, _cloud, ControlPathResolver, _forcedPath, _http, _orderedPaths (+3 more)

### Community 46 - "package:go_router/go_router.dart"
Cohesion: 0.18
Nodes (11): ../../core/utils/date_formatter.dart, incomingShareListProvider, build, build, IncomingSharesScreen, _incomingTile, package:go_router/go_router.dart, ../../providers/share_provider.dart (+3 more)

### Community 47 - "device_detail_provider.dart"
Cohesion: 0.18
Nodes (11): ../../data/models/device_models.dart, Device, applyLiveUpdate, build, DeviceDetailNotifier, _deviceId, fetch, _fetchGen (+3 more)

### Community 48 - "wWinMain"
Cohesion: 0.24
Nodes (9): _In_, _In_opt_, vector, wWinMain(), string, wchar_t, CreateAndAttachConsole(), GetCommandLineArguments() (+1 more)

### Community 49 - "deviceListProvider"
Cohesion: 0.24
Nodes (12): _applyConfirmedUpdate, deviceDetailProvider, deviceListProvider, connect, _handleMessage, _confirmRemove, _showRenameDialog, _leaveWizard (+4 more)

### Community 50 - "soft_ap_wifi_test.dart"
Cohesion: 0.18
Nodes (10): package:flutter/services.dart, package:flutter_test/flutter_test.dart, package:smartplug/core/network/nearby_wifi.dart, package:smartplug/core/network/soft_ap_ssid.dart, package:smartplug/core/network/soft_ap_wifi.dart, main, channel, main (+2 more)

### Community 51 - "../../core/theme/app_theme.dart"
Cohesion: 0.20
Nodes (9): ../../core/theme/app_theme.dart, _HelpSection, _sections, steps, title, package:flutter_localizations/flutter_localizations.dart, package:smartplug/l10n/app_localizations.dart, presentation/providers/locale_provider.dart (+1 more)

### Community 52 - "household_models.dart"
Cohesion: 0.18
Nodes (10): createdAt, deviceCount, fromJson, Household, HouseholdCreateRequest, id, name, role (+2 more)

### Community 53 - "share_repository.dart"
Cohesion: 0.18
Nodes (10): accept, _api, create, decline, listDeviceShares, listIncoming, listMyShares, revoke (+2 more)

### Community 54 - "link_device_screen.dart"
Cohesion: 0.18
Nodes (10): _buildCreateHouseholdForm, _buildHouseholdSelector, createState, deviceId, dispose, _nameController, _newHouseholdController, _selectedHouseholdId (+2 more)

### Community 55 - "provisioning_repository.dart"
Cohesion: 0.20
Nodes (9): ../../core/network/device_ap_client.dart, _api, configureDeviceAp, createPairingToken, getUnlinked, link, ProvisioningRepository, register (+1 more)

### Community 56 - "mist_background.dart"
Cohesion: 0.20
Nodes (9): CustomPainter, build, child, MistBackground, _MistRibbonPainter, paint, shouldRepaint, style (+1 more)

### Community 57 - "household_provider.dart"
Cohesion: 0.20
Nodes (9): ../../../data/models/household_models.dart, ../../data/repositories/household_repository.dart, build, create, delete, _fetch, refresh, rename (+1 more)

### Community 58 - "api_session_test.dart"
Cohesion: 0.20
Nodes (9): Exception, SoftApWifiException, ApiError, package:http/http.dart, package:http/testing.dart, package:smartplug/core/network/api_client.dart, package:smartplug/core/storage/secure_storage.dart, package:smartplug/data/models/api_error.dart (+1 more)

### Community 59 - "locale_provider.dart"
Cohesion: 0.22
Nodes (9): build, SmartPlugApp, build, _load, _localeKey, localeProvider, setLocale, appRouterProvider (+1 more)

### Community 60 - "app_constants.dart"
Cohesion: 0.20
Nodes (9): AppConstants, defaultPageSize, httpTimeout, otpExpireSeconds, otpLength, otpRetryAfterSeconds, wsReconnectDelay, static const Duration (+1 more)

### Community 61 - "device_repository.dart"
Cohesion: 0.22
Nodes (8): _api, control, delete, DeviceRepository, list, updateName, ../models/api_error.dart, ../models/device_models.dart

### Community 62 - "auth_repository.dart"
Cohesion: 0.25
Nodes (7): ../../core/network/api_client.dart, _api, AuthRepository, refresh, sendOtp, verifyOtp, ../models/auth_models.dart

### Community 63 - "api_constants.dart"
Cohesion: 0.25
Nodes (7): device_endpoints.dart, int get, apiBaseUrl, deviceApConfigureUrl, mqttBrokerHost, mqttBrokerPort, wsBaseUrl

### Community 64 - "household_repository.dart"
Cohesion: 0.25
Nodes (7): _api, create, delete, HouseholdRepository, list, update, ../models/household_models.dart

### Community 65 - "offline_device_cache_test.dart"
Cohesion: 0.25
Nodes (7): package:smartplug/core/storage/offline_device_cache.dart, package:smartplug/data/models/device_models.dart, _dev, householdId, id, main, serial

### Community 66 - "List"
Cohesion: 0.48
Nodes (7): AsyncNotifier, DeviceListNotifier, HouseholdListNotifier, DeviceShareListNotifier, HouseholdShareListNotifier, IncomingShareListNotifier, List

### Community 67 - "ApiClient"
Cohesion: 0.29
Nodes (6): ../../core/constants/app_constants.dart, ApiClient, _api, EventRepository, getDeviceEvents, ../models/event_models.dart

### Community 68 - "ui_style_provider.dart"
Cohesion: 0.29
Nodes (6): ../../core/theme/ui_style.dart, build, _pinClassic, setStyle, _uiStyleKey, uiStyleProvider

### Community 69 - "device_ap_client.dart"
Cohesion: 0.29
Nodes (6): device_http_client.dart, configure, DeviceApClient, DeviceApException, DeviceHttpException, typedef

### Community 70 - "String get"
Cohesion: 0.33
Nodes (6): AppUiStyle, AppUiStyleX, fromStorage, storageValue, UiStyleNotifier, String get

### Community 71 - "date_formatter.dart"
Cohesion: 0.29
Nodes (6): date, diff, formatDateTime, formatRelativeTime, now, package:intl/intl.dart

### Community 72 - "websocket_reconnect_test.dart"
Cohesion: 0.33
Nodes (5): dart:async, dart:convert, dart:io, package:smartplug/core/network/websocket_client.dart, main

### Community 73 - "control_path.dart"
Cohesion: 0.40
Nodes (5): ControlPath, ControlPathLabel, ControlResult, path, power

### Community 74 - "step_indicator.dart"
Cohesion: 0.33
Nodes (5): build, currentStep, labels, StepIndicator, totalSteps

### Community 75 - "main.dart"
Cohesion: 0.40
Nodes (4): app.dart, load, main, package:flutter_dotenv/flutter_dotenv.dart

### Community 76 - "dev_login.dart"
Cohesion: 0.40
Nodes (4): isDevLoginBypassPhone, kDevLoginBypassCode, kDevLoginBypassPhones, Set

### Community 77 - "Notifier"
Cohesion: 0.40
Nodes (5): AuthNotifier, AuthState, LocaleNotifier, Locale, Notifier

## Knowledge Gaps
- **1694 isolated node(s):** `apiBaseUrl`, `wsBaseUrl`, `deviceApConfigureUrl`, `mqttBrokerHost`, `mqttBrokerPort` (+1689 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1851 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **4 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AppLocalizations` connect `device_card.dart` to `app_localizations.dart`, `device_detail_screen.dart`?**
  _High betweenness centrality (0.146) - this node is a cross-community bridge._
- **Why does `AppLocalizationsEn` connect `device_card.dart` to `app_localizations_en.dart`?**
  _High betweenness centrality (0.066) - this node is a cross-community bridge._
- **Why does `AppLocalizationsFa` connect `device_card.dart` to `app_localizations_fa.dart`?**
  _High betweenness centrality (0.045) - this node is a cross-community bridge._
- **What connects `apiBaseUrl`, `wsBaseUrl`, `deviceApConfigureUrl` to the rest of the system?**
  _1694 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `app_localizations.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.005934718100890208 - nodes in this community are weakly interconnected._
- **Should `app_localizations_en.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.006172839506172839 - nodes in this community are weakly interconnected._
- **Should `app_localizations_fa.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.006191950464396285 - nodes in this community are weakly interconnected._