# Graph Report - MQTT-Mobile-WEB  (2026-11-12)

## Corpus Check
- 269 files · ~101,286 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 3261 nodes · 4738 edges · 202 communities (152 shown, 35 thin omitted)
- Extraction: 96% EXTRACTED · 4% INFERRED · 0% AMBIGUOUS · INFERRED: 205 edges (avg confidence: 0.92)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `48c36385`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- win32_window.cpp
- app_localizations.dart
- AppDelegate
- Docker Compose DB Service (postgres:15-alpine)
- app_localizations_en.dart
- [id]/page.tsx
- device_models.dart
- Linux Desktop CMake Project
- index.ts
- navigation.ts
- websocket_client.dart
- device_service.py
- login_screen.dart
- soft_ap_wifi.dart
- auth_provider.dart
- my_application.cc
- app_localizations_fa.dart
- auth.tsx
- ap_setup_screen.dart
- devDependencies
- provisioning_provider.dart
- device_list_provider.dart
- Base
- devices.py
- از اینجا شروع کنید — راهنمای جامع SmartPlug
- device_shares_screen.dart
- package:flutter/material.dart
- compilerOptions
- User
- routers/auth.py
- SmartPlug Production Deployment Guide
- households.py
- Start Here — SmartPlug Setup Guide
- next.config.ts
- event_provider.dart
- iOS AppIcon Asset Catalog (AppIcon.appiconset)
- package:flutter_riverpod/flutter_riverpod.dart
- MQTT محلی در مقابل VPS
- API Contract
- macOS App Icon Platform Assets
- Fixed this pass
- provisioning_models.dart
- device_control_provider.dart
- auth_models.dart
- share_models.dart
- راهنمای پیکربندی MQTT (Mosquitto)
- SmartPlug — IoT Smart Plug Platform
- device_detail_screen.dart
- device_http_client.dart
- onboarding_screen.dart
- file.svg Static Asset
- Verified OK (no changes needed)
- app_theme.dart
- api_client.dart
- secure_storage.dart
- shares.py
- dashboard/page.tsx
- ws_provider.dart
- AGENTS.md — MQTT-Mobile-WEB
- wWinMain
- locale_provider.dart
- Fixed this pass
- household_models.dart
- app_constants.dart
- List
- Tables
- claim_device_screen.dart
- راه‌اندازی سریع با Docker
- nearby_wifi.dart
- package:smartplug/l10n/app_localizations.dart
- Pass 6
- Remaining after Wave 3
- event_models.dart
- date_formatter.dart
- phone_validator.dart
- Product Specification — Smart Plug Platform
- link_device_screen.dart
- offline_device_cache.dart
- AGENTS.md
- راهنمای استقرار (خلاصه فارسی)
- استقرار روی VPS
- household_shares_screen.dart
- Device Provisioning Sequence
- Cloud/Local Hybrid Behavior
- BACKEND_SMOKE.md
- Android Launcher Icon Asset Set (ic_launcher.png, mipmap density variants)
- Black Placeholder Launch Splash
- راهنمای پنل مدیریت پلتفرم
- api
- Device Registration Flow
- event_history_screen.dart
- Launch Screen Customization
- control_path_resolver.dart
- vps-up.sh
- SoftApWifiPlugin
- Dart Analyzer Configuration
- event.py
- tele/{serial}/online
- device_endpoints.dart
- docker-up.sh
- mqtt-test.sh script
- eslint.config.mjs
- postcss.config.mjs
- exceptions.py
- PostgreSQL 15
- POST /auth/refresh
- RFC 7807 Error Responses
- pydantic
- pydantic-settings
- Soft Delete Pattern
- alembic
- asyncpg
- fastapi
- sqlalchemy[asyncio]
- Device
- DeviceState?
- Exception
- String?
- flutter_dotenv
- go_router
- http
- smartplug Mobile App
- web_socket_channel
- MQTT Server Setup (Mosquitto)
- api_constants.dart
- frontend/README.md
- Server Architecture
- smartplug
- Device Provisioning Flow (First Boot)
- api_error.dart
- Quick Start with Docker
- provisioning_repository.dart
- device_ap_client.dart
- Pass 8 — Household-scope share E2E (backend, curl)
- Settings
- event_repository.dart
- gmqtt
- home_screen.dart
- Flash SmartPlug firmware
- soft_ap_ssid.dart
- control_path.dart
- docker-entrypoint.sh
- AppLocalizations
- SmartPlug ESP8266 firmware
- flash.sh script
- FlutterWindow
- SmartPlug Documentation
- Lab account (dev overnight)
- Win32Window
- flutter_riverpod
- Overnight master plan — complete SmartPlug apps
- MessageHandler
- python-jose[cryptography]
- Pass 7 — Share E2E (backend, curl)
- Sharing + household sections
- Pass 3 — Wave 3 polish
- Multi-device + offline / online control
- Ideas backlog (implement if time)
- Onboarding + provisioning
- How one user runs several plugs — with and without internet
- Wave 1 — implement P0
- Pass 0 — bugs found before Wave 1 agents finish
- Pass 1 — bug hunt (after Wave 1 impl)
- Web alignment (cloud + guides)
- Backend hardening
- Overnight status — morning brief
- RegisterPlugins
- Point
- Size
- Pass 11 — SoftAP token-before-AP
- چند دستگاه برای یک کاربر — با اینترنت و بدون اینترنت
- Wave 2 — bugfix + harden
- Shipped
- auth_repository.dart
- Morning checklist
- share_repository.dart
- device_repository.dart
- Pass 9 — Web frontend TypeScript sanity
- Pass 10 — Multi-device via API (local-test)
- household_repository.dart
- dev_login.dart
- main.py
- Phase 0 — SoftAP → LAN → cloud smoke
- Production / pilot deploy
- SMS OTP — AmootSMS
- QR / deep-link claim
- Wave 3 — Pilot-first platform completion

## God Nodes (most connected - your core abstractions)
1. `User` - 46 edges
2. `Device` - 42 edges
3. `Base` - 26 edges
4. `Win32Window` - 24 edges
5. `Household` - 22 edges
6. `UUIDMixin` - 21 edges
7. `api` - 20 edges
8. `TimestampMixin` - 19 edges
9. `SharePermission` - 19 edges
10. `create_local_test_device()` - 19 edges

## Surprising Connections (you probably didn't know these)
- `Share via Phone Number` --semantically_similar_to--> `Sharing`  [INFERRED] [semantically similar]
  AGENTS.md → product_spec.md
- `Phone-number OTP Authentication` --semantically_similar_to--> `JWT Authentication`  [INFERRED] [semantically similar]
  AGENTS.md → architecture.md
- `Cloud MQTT Broker` --semantically_similar_to--> `MQTT Broker (EMQX/Mosquitto)`  [INFERRED] [semantically similar]
  architecture.md → AGENTS.md
- `Cloud/Local Dual MQTT` --semantically_similar_to--> `Cloud/Local Hybrid Behavior`  [INFERRED] [semantically similar]
  AGENTS.md → architecture.md
- `Device Provisioning Flow` --conceptually_related_to--> `Device Provisioning Sequence`  [INFERRED]
  AGENTS.md → architecture.md

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **iOS AppIcon size variants (iPhone, iPad, App Store)** — mobile_ios_runner_assets_xcassets_appicon_appiconset_icon_app_1024x1024_1x, mobile_ios_runner_assets_xcassets_appicon_appiconset_icon_app_20x20_1x, mobile_ios_runner_assets_xcassets_appicon_appiconset_icon_app_20x20_2x, mobile_ios_runner_assets_xcassets_appicon_appiconset_icon_app_20x20_3x, mobile_ios_runner_assets_xcassets_appicon_appiconset_icon_app_29x29_1x, mobile_ios_runner_assets_xcassets_appicon_appiconset_icon_app_29x29_2x, mobile_ios_runner_assets_xcassets_appicon_appiconset_icon_app_29x29_3x, mobile_ios_runner_assets_xcassets_appicon_appiconset_icon_app_40x40_1x, mobile_ios_runner_assets_xcassets_appicon_appiconset_icon_app_40x40_2x, mobile_ios_runner_assets_xcassets_appicon_appiconset_icon_app_40x40_3x, mobile_ios_runner_assets_xcassets_appicon_appiconset_icon_app_60x60_2x, mobile_ios_runner_assets_xcassets_appicon_appiconset_icon_app_60x60_3x, mobile_ios_runner_assets_xcassets_appicon_appiconset_icon_app_76x76_1x, mobile_ios_runner_assets_xcassets_appicon_appiconset_icon_app_76x76_2x, mobile_ios_runner_assets_xcassets_appicon_appiconset_icon_app_83_5x83_5_2x [EXTRACTED 1.00]
- **Backend Docker Compose Stack** — backend_docker_compose_app_service, backend_docker_compose_db_service, backend_docker_compose_pgdata_volume, backend_docker_compose_port_5433 [EXTRACTED 1.00]
- **Flutter Web PWA and Favicon Icons** — mobile_web_favicon, mobile_web_icons_icon_192, mobile_web_icons_icon_512, mobile_web_icons_icon_maskable_192, mobile_web_icons_icon_maskable_512 [EXTRACTED 1.00]
- **ic_launcher.png across Android mipmap density buckets** — mobile_android_app_src_main_res_mipmap_hdpi_ic_launcher_launcher_icon_asset_set, concept_mipmap_density_variants [EXTRACTED 1.00]
- **iOS LaunchImage.imageset Splash Screens** — mobile_ios_runner_assets_xcassets_launchimage_imageset_launchimage, mobile_ios_runner_assets_xcassets_launchimage_imageset_launchimage_2x, mobile_ios_runner_assets_xcassets_launchimage_imageset_launchimage_3x [EXTRACTED 1.00]
- **macOS AppIcon.appiconset Multi-Resolution Icons** — mobile_macos_runner_assets_xcassets_appicon_appiconset_app_icon_16, mobile_macos_runner_assets_xcassets_appicon_appiconset_app_icon_32, mobile_macos_runner_assets_xcassets_appicon_appiconset_app_icon_64, mobile_macos_runner_assets_xcassets_appicon_appiconset_app_icon_128, mobile_macos_runner_assets_xcassets_appicon_appiconset_app_icon_256, mobile_macos_runner_assets_xcassets_appicon_appiconset_app_icon_512, mobile_macos_runner_assets_xcassets_appicon_appiconset_app_icon_1024 [EXTRACTED 1.00]
- **Backend Python Dependency Stack** — backend_requirements_fastapi, backend_requirements_uvicorn, backend_requirements_sqlalchemy, backend_requirements_asyncpg, backend_requirements_alembic, backend_requirements_gmqtt, backend_requirements_python_jose [INFERRED 0.85]
- **Flutter Desktop CMake Build Pipeline** — mobile_linux_cmakelists, mobile_linux_flutter_cmakelists_linux_flutter_library, mobile_linux_runner_cmakelists_linux_executable, mobile_windows_cmakelists, mobile_windows_flutter_cmakelists_windows_flutter_library, mobile_windows_runner_cmakelists_windows_executable [INFERRED 0.85]
- **End-to-End Device Provisioning** — product_spec_md_device_provisioning, architecture_md_provisioning_flow, db_schema_md_pairing_tokens, api_contract_md_patch_devices_link [INFERRED 0.85]
- **Next.js Starter Template UI Icons** — frontend_public_file, frontend_public_globe, frontend_public_window [INFERRED 0.85]
- **Next.js and Vercel Branding Logos** — frontend_public_next, frontend_public_vercel, frontend_public_next_wordmark, frontend_public_vercel_triangle [INFERRED 0.85]
- **Phone OTP to JWT Auth Stack** — agents_md_phone_otp_auth, api_contract_md_post_auth_send_otp, api_contract_md_post_auth_verify_otp, architecture_md_jwt_auth [INFERRED 0.95]
- **Real-time State Pipeline** — product_spec_md_device, api_contract_md_mqtt_tele_state, agents_md_fastapi_backend, api_contract_md_ws_device_state [INFERRED 0.95]
- **smartplug Multi-Platform Application Targets** — mobile_linux_cmakelists_smartplug_binary, mobile_windows_cmakelists_smartplug_binary, mobile_web_index_html_smartplug [INFERRED 0.95]

## Communities (202 total, 35 thin omitted)

### Community 0 - "win32_window.cpp"
Cohesion: 0.16
Nodes (15): wchar_t, Scale(), Create, Destroy, SetQuitOnClose, Show, UpdateTheme, Win32Window::Win32Window() (+7 more)

### Community 1 - "app_localizations.dart"
Cohesion: 0.01
Nodes (230): app_localizations_en.dart, app_localizations_fa.dart, accept, accessLabel, addAnotherDevice, addDevice, addShare, allDevices (+222 more)

### Community 2 - "AppDelegate"
Cohesion: 0.06
Nodes (27): Any, Cocoa, Flutter, FlutterAppDelegate, FlutterImplicitEngineBridge, FlutterImplicitEngineDelegate, FlutterMacOS, FlutterPluginRegistry (+19 more)

### Community 3 - "Docker Compose DB Service (postgres:15-alpine)"
Cohesion: 0.40
Nodes (5): Docker Compose App Service (FastAPI uvicorn), Docker Compose DB Service (postgres:15-alpine), pgdata Docker Volume, PostgreSQL Port Mapping 5433:5432, uvicorn[standard]

### Community 4 - "app_localizations_en.dart"
Cohesion: 0.01
Nodes (216): accept, accessLabel, addAnotherDevice, addDevice, addShare, allDevices, apCheckConnection, apConnectBody (+208 more)

### Community 5 - "[id]/page.tsx"
Cohesion: 0.14
Nodes (20): AddDevicePage(), Step, STEPS, DeviceSharesPage(), SECTION_IDS, MySharesPage(), LoginPageContent(), Button() (+12 more)

### Community 6 - "device_models.dart"
Cohesion: 0.08
Nodes (25): command, connectivity, copyWith, createdAt, Device, DeviceControlRequest, DeviceState, displayName (+17 more)

### Community 7 - "Linux Desktop CMake Project"
Cohesion: 0.09
Nodes (30): Linux Desktop CMake Project, GTK Application ID com.example.smartplug, APPLY_STANDARD_SETTINGS Build Function, GTK+ 3.0 Dependency, Linux Relocatable Install Bundle, smartplug Linux Executable, flutter_assemble Custom Target, GTK GLIB GIO PkgConfig Dependencies (+22 more)

### Community 8 - "index.ts"
Cohesion: 0.08
Nodes (38): request(), tryRefresh(), AdminDeviceCreateRequest, AdminDeviceListResponse, AdminDeviceUpdateRequest, AdminEventListResponse, AdminHouseholdListResponse, AdminHouseholdResponse (+30 more)

### Community 9 - "navigation.ts"
Cohesion: 0.14
Nodes (14): AdminLayout(), AuthLayout(), HelpPanel(), HelpPanelProps, SECTION_KEYS, LanguageSwitcher(), links, Navbar() (+6 more)

### Community 10 - "websocket_client.dart"
Cohesion: 0.07
Nodes (28): dart:async, _channel, connect, _controller, data, deviceId, disconnect, dispose (+20 more)

### Community 11 - "device_service.py"
Cohesion: 0.09
Nodes (28): apply_local_telemetry(), availability_status(), create_device_event(), get_device_by_serial(), handle_availability_message(), handle_event_message(), handle_state_message(), normalize_network_telemetry() (+20 more)

### Community 12 - "login_screen.dart"
Cohesion: 0.07
Nodes (40): ConsumerState, ConsumerStatefulWidget, ../../../core/constants/dev_login.dart, ../../../core/storage/secure_storage.dart, authProvider, wsProvider, DeviceDetailScreen, _DeviceDetailScreenState (+32 more)

### Community 13 - "soft_ap_wifi.dart"
Cohesion: 0.12
Nodes (15): _channel, connect, currentSsid, disconnect, isDeviceReachable, message, openWifiSettings, scanNetworks (+7 more)

### Community 14 - "auth_provider.dart"
Cohesion: 0.08
Nodes (26): ../../data/repositories/auth_repository.dart, int?, AuthNotifier, AuthState, AuthStatus, build, _checkAuth, copyWith (+18 more)

### Community 15 - "my_application.cc"
Cohesion: 0.09
Nodes (22): FlPluginRegistry, FlView, GApplication, gboolean, gchar, GObject, GtkApplication, fl_register_plugins() (+14 more)

### Community 16 - "app_localizations_fa.dart"
Cohesion: 0.01
Nodes (217): app_localizations.dart, accept, accessLabel, addAnotherDevice, addDevice, addShare, allDevices, apCheckConnection (+209 more)

### Community 17 - "auth.tsx"
Cohesion: 0.17
Nodes (10): metadata, vazirmatn, Providers(), AuthContext, AuthContextType, AuthProvider(), decodeToken(), User (+2 more)

### Community 18 - "ap_setup_screen.dart"
Cohesion: 0.04
Nodes (62): ../../../core/network/nearby_wifi.dart, ../../../core/network/soft_ap_wifi.dart, ../../../data/models/provisioning_models.dart, deviceListProvider, provisioningProvider, didPopNext, _apReady, ApSetupScreen (+54 more)

### Community 19 - "devDependencies"
Cohesion: 0.05
Nodes (37): eslint, eslint-config-next, dependencies, next, next-intl, react, react-dom, devDependencies (+29 more)

### Community 20 - "provisioning_provider.dart"
Cohesion: 0.06
Nodes (32): ../../data/repositories/provisioning_repository.dart, household_provider.dart, build, cancelCloudWait, claimDevice, claimedDeviceId, clearError, _cloudWaitEpoch (+24 more)

### Community 21 - "device_list_provider.dart"
Cohesion: 0.10
Nodes (20): ../../core/storage/offline_device_cache.dart, ../../data/models/device_models.dart, ../../data/repositories/device_repository.dart, applyLiveUpdate, build, DeviceDetailNotifier, _deviceId, fetch (+12 more)

### Community 22 - "Base"
Cohesion: 0.22
Nodes (18): do_run_migrations(), run_async_migrations(), run_migrations_online(), AutomationRule, Base, SoftDeleteMixin, TimestampMixin, UUIDMixin (+10 more)

### Community 23 - "devices.py"
Cohesion: 0.09
Nodes (67): require_device_permission(), Device, HouseholdMember, _broadcast_state(), control_device(), create_device_pairing_token(), create_local_test_device(), create_provisioning_pairing_token() (+59 more)

### Community 24 - "از اینجا شروع کنید — راهنمای جامع SmartPlug"
Cohesion: 0.09
Nodes (23): از اینجا شروع کنید — راهنمای جامع SmartPlug, اسکریپت‌های آماده, الف) MQTT محلی (Mosquitto داخل Docker), انتشار روی VPS, انتشار وضعیت آزمایشی (local), ب) MQTT روی VPS (بروکر از راه دور), حالت MQTT: محلی یا VPS, روش الف — از پنل کاربر (سریال واقعی) (+15 more)

### Community 25 - "device_shares_screen.dart"
Cohesion: 0.11
Nodes (19): ../../../core/utils/phone_validator.dart, deviceShareListProvider, build, _buildCreateForm, _confirmRevoke, createState, _creating, deviceId (+11 more)

### Community 26 - "package:flutter/material.dart"
Cohesion: 0.06
Nodes (34): Color, IconData, _ControlPathChip, _InfoTab, _ReadingsTab, HelpScreen, _OnboardPage, build (+26 more)

### Community 27 - "compilerOptions"
Cohesion: 0.07
Nodes (28): compilerOptions, allowJs, esModuleInterop, incremental, isolatedModules, jsx, lib, module (+20 more)

### Community 28 - "User"
Cohesion: 0.15
Nodes (34): AdminDeviceCreateRequest, AdminDeviceUpdateRequest, AdminPairingTokenRequest, require_platform_admin(), User, admin_create_device(), admin_create_pairing_token(), admin_list_devices() (+26 more)

### Community 29 - "routers/auth.py"
Cohesion: 0.08
Nodes (38): AsyncSession, post, refresh_token_endpoint(), send_otp(), verify_otp_endpoint(), DevOtpResponse, get_dev_otp(), AsyncSession (+30 more)

### Community 30 - "SmartPlug Production Deployment Guide"
Cohesion: 0.06
Nodes (35): Application, Backend (`/opt/smartplug/backend/.env`), Database backup, Deploy new API version, Deployment procedure, Docker deployment strategy, Document map, Environment variables (+27 more)

### Community 31 - "households.py"
Cohesion: 0.21
Nodes (20): Household, create_household(), delete_household(), get_household(), list_households(), AsyncSession, delete, get (+12 more)

### Community 32 - "Start Here — SmartPlug Setup Guide"
Cohesion: 0.10
Nodes (20): 1. Environment setup, 2. Choose MQTT mode, 3. Health check, 4. Login and platform admin, 5. Register a device, 6. MQTT test, 7. Stop, Listen for commands (+12 more)

### Community 34 - "event_provider.dart"
Cohesion: 0.12
Nodes (17): ../../data/models/event_models.dart, ../../data/repositories/event_repository.dart, FamilyNotifier, build, copyWith, currentDeviceId, error, EventListNotifier (+9 more)

### Community 35 - "iOS AppIcon Asset Catalog (AppIcon.appiconset)"
Cohesion: 0.12
Nodes (17): Flutter Default App Icon (blue geometric F logo on white), iOS AppIcon Asset Catalog (AppIcon.appiconset), Icon-App-1024x1024@1x (iOS marketing / App Store), Icon-App-20x20@1x (iPad notification), Icon-App-20x20@2x (iPhone/iPad notification), Icon-App-20x20@3x (iPhone notification), Icon-App-29x29@1x (iPad settings), Icon-App-29x29@2x (iPhone/iPad settings) (+9 more)

### Community 36 - "package:flutter_riverpod/flutter_riverpod.dart"
Cohesion: 0.06
Nodes (28): app_route_observer.dart, GoRouter, refresh, _rootNavigatorKey, main, main, NavigatorState, package:flutter_riverpod/flutter_riverpod.dart (+20 more)

### Community 37 - "MQTT محلی در مقابل VPS"
Cohesion: 0.12
Nodes (16): MQTT محلی در مقابل VPS, اجرا, اجرا, تست, تست, تنظیم `.env`, تنظیم `.env`, حالت Local (Mosquitto در Docker) (+8 more)

### Community 38 - "API Contract"
Cohesion: 0.06
Nodes (35): 1. Authentication, 2. Households, 3. Devices, 4. Real-time State, 5. Events, 6. Sharing, 7. MQTT Topics, 8. Error Responses (+27 more)

### Community 39 - "macOS App Icon Platform Assets"
Cohesion: 0.14
Nodes (15): macOS App Icon Platform Assets, Flutter Default Framework Branding, Flutter Web PWA Icon Platform Assets, Flutter Logo macOS App Icon (1024px), Flutter Logo macOS App Icon (128px), Flutter Logo macOS App Icon (16px), Flutter Logo macOS App Icon (256px), Flutter Logo macOS App Icon (32px) (+7 more)

### Community 40 - "Fixed this pass"
Cohesion: 0.18
Nodes (10): 1. `_ControlPathChip` flutter-analyze false positive, 2. Duplicate `/households` route in GoRouter, 3. View-only power button visually indistinguishable from interactive, 4. Offline cache overwritten by household-filtered fetch, 5. Device detail failure tips incomplete, Fixed this pass, flutter analyze, Pass 2 — Mobile bug-fix (Wave 2) (+2 more)

### Community 41 - "provisioning_models.dart"
Cohesion: 0.13
Nodes (14): ApSetupStep, DeviceLinkRequest, DeviceRegisterRequest, expiresAt, fromJson, householdId, id, name (+6 more)

### Community 42 - "device_control_provider.dart"
Cohesion: 0.10
Nodes (21): @Deprecated, ../../core/network/control_path_resolver.dart, device_detail_provider.dart, device_list_provider.dart, _applyOptimisticUpdate, build, clearError, DeviceControlNotifier (+13 more)

### Community 43 - "auth_models.dart"
Cohesion: 0.14
Nodes (13): accessToken, code, expiresIn, expiresInSeconds, fromJson, phone, refreshToken, retryAfterSeconds (+5 more)

### Community 44 - "share_models.dart"
Cohesion: 0.14
Nodes (13): createdAt, fromJson, granteePhone, id, permission, scope, scopeId, Share (+5 more)

### Community 45 - "راهنمای پیکربندی MQTT (Mosquitto)"
Cohesion: 0.15
Nodes (13): ACL, تست از راه دور, تست سریع با Docker (توسعه), خطای رایج: `Duplicate persistence_location`, خطای رایج: `include_dir` کامنت شده, خطای رایج: TLS بدون گواهی, راهنمای پیکربندی MQTT (Mosquitto), فایروال (+5 more)

### Community 46 - "SmartPlug — IoT Smart Plug Platform"
Cohesion: 0.05
Nodes (44): 1. Clone & enter, 2. Backend setup, 3. Frontend setup, 4. Mobile setup (optional), API Reference, Architecture Overview, Backend, Backend (`backend/.env`) (+36 more)

### Community 47 - "device_detail_screen.dart"
Cohesion: 0.06
Nodes (40): ConsumerWidget, ../../core/utils/date_formatter.dart, deviceControlProvider, incomingShareListProvider, build, _ControlTab, createState, device (+32 more)

### Community 48 - "device_http_client.dart"
Cohesion: 0.11
Nodes (17): Client, _client, DeviceInfo, fromJson, fw, getInfo, _headers, ip (+9 more)

### Community 49 - "onboarding_screen.dart"
Cohesion: 0.12
Nodes (18): ../../../core/constants/device_endpoints.dart, _PreferredPathPicker, _PreferredPathPickerState, body, build, createState, dispose, _finish (+10 more)

### Community 50 - "file.svg Static Asset"
Cohesion: 0.29
Nodes (13): file.svg Static Asset, Document Icon with Folded Corner and Text Lines, globe.svg Static Asset, Globe World Icon with Meridians and Parallels, next.svg Static Asset, Next.js Wordmark Logo, vercel.svg Static Asset, Vercel Triangle Logo Mark (+5 more)

### Community 51 - "Verified OK (no changes needed)"
Cohesion: 0.14
Nodes (13): 1. Backend — Provisioner `best < 0` guard too strict (CRITICAL), 2. Backend — `list_accessible_device_ids` leaked linked provisioned devices (MODERATE), 3. Mobile — Rename/delete errors used wrong localization key (MINOR), 4. Mobile — Delete dialog used less-informative confirmation string (MINOR), Backend — household share expands to all devices, Backend — view cannot control, Backend — view cannot create/revoke shares, Bug Pass 5 — Edge Cases & Hardening (+5 more)

### Community 52 - "app_theme.dart"
Cohesion: 0.15
Nodes (12): AppTheme, error, light, off, offline, on, online, primary (+4 more)

### Community 53 - "api_client.dart"
Cohesion: 0.18
Nodes (10): ../../core/constants/api_constants.dart, ../../data/models/api_error.dart, _client, _headers, instance, _request, _tryRefresh, package:http/http.dart (+2 more)

### Community 54 - "secure_storage.dart"
Cohesion: 0.09
Nodes (22): _accessTokenKey, async, clear, deviceLanIp, deviceLocalToken, _lanIpKey, lastControlPath, _lastPathKey (+14 more)

### Community 55 - "shares.py"
Cohesion: 0.18
Nodes (24): SharePermission, create_share(), incoming_shares(), list_shares(), AsyncSession, delete, get, patch (+16 more)

### Community 56 - "dashboard/page.tsx"
Cohesion: 0.11
Nodes (23): DashboardPage(), EnrichedEvent, EVENT_COLORS, DeviceDetailPage(), DashboardDeviceCard(), DashboardDeviceCardProps, relativeTime(), DeviceCard() (+15 more)

### Community 57 - "ws_provider.dart"
Cohesion: 0.12
Nodes (16): ../../core/network/websocket_client.dart, WebSocketClient, build, _client, connect, disconnect, isConnected, reconnectAfterLogin (+8 more)

### Community 58 - "AGENTS.md — MQTT-Mobile-WEB"
Cohesion: 0.13
Nodes (15): AGENTS.md — MQTT-Mobile-WEB, Backend commands (from `backend/`), Backend gotchas, Frontend commands (from `frontend/`), Frontend gotchas, Full stack Docker (repo root — recommended for MQTT testing), Key constraints, Mobile commands (from `mobile/`) (+7 more)

### Community 59 - "wWinMain"
Cohesion: 0.24
Nodes (9): _In_, _In_opt_, wWinMain(), string, wchar_t, CreateAndAttachConsole(), GetCommandLineArguments(), Utf8FromUtf16() (+1 more)

### Community 60 - "locale_provider.dart"
Cohesion: 0.33
Nodes (5): build, _load, _localeKey, setLocale, package:shared_preferences/shared_preferences.dart

### Community 61 - "Fixed this pass"
Cohesion: 0.22
Nodes (8): Backend, Fixed this pass, Frontend, Manual smoke checklist, Pass 2 — Backend + Web bug-fix wave, Still open / verify, Verified correct (no changes needed), Verified correct (no changes needed)

### Community 62 - "household_models.dart"
Cohesion: 0.18
Nodes (10): createdAt, deviceCount, fromJson, Household, HouseholdCreateRequest, id, name, role (+2 more)

### Community 63 - "app_constants.dart"
Cohesion: 0.20
Nodes (9): AppConstants, defaultPageSize, httpTimeout, otpExpireSeconds, otpLength, otpRetryAfterSeconds, wsReconnectDelay, static const Duration (+1 more)

### Community 64 - "List"
Cohesion: 0.21
Nodes (12): AsyncNotifier, List, DeviceListNotifier, HouseholdListNotifier, DeviceShareListNotifier, HouseholdShareListNotifier, IncomingShareListNotifier, build (+4 more)

### Community 65 - "Tables"
Cohesion: 0.15
Nodes (13): `automation_rules` (future), `device_events`, `device_network_config`, `device_states`, `devices`, `household_members`, `households`, `otp_codes` (+5 more)

### Community 66 - "claim_device_screen.dart"
Cohesion: 0.15
Nodes (13): ClaimDeviceScreen, _ClaimDeviceScreenState, createState, dispose, _handleGetToken, initialSerial, initialToken, initState (+5 more)

### Community 67 - "راه‌اندازی سریع با Docker"
Cohesion: 0.20
Nodes (10): راه‌اندازی سریع با Docker, عیب‌یابی, مستندات مرتبط, پیش‌نیازها, ۱. تنظیم محیط, ۲. اجرای سرویس‌ها, ۳. بررسی سلامت سرویس‌ها, ۴. تست MQTT (+2 more)

### Community 68 - "nearby_wifi.dart"
Cohesion: 0.17
Nodes (11): bySsid, frequency, fromMap, is24g, is5g, list, mergeWifiScans, NearbyWifi (+3 more)

### Community 69 - "package:smartplug/l10n/app_localizations.dart"
Cohesion: 0.28
Nodes (8): build, SmartPlugApp, localeProvider, appRouterProvider, package:flutter_localizations/flutter_localizations.dart, package:smartplug/l10n/app_localizations.dart, presentation/providers/locale_provider.dart, routes/app_router.dart

### Community 70 - "Pass 6"
Cohesion: 0.40
Nodes (4): Also fixed overnight, Fixed, Open, Pass 6

### Community 71 - "Remaining after Wave 3"
Cohesion: 0.40
Nodes (4): After pilot green, Done, Remaining after Wave 3, You still do on phone

### Community 72 - "event_models.dart"
Cohesion: 0.14
Nodes (13): Map, DeviceEvent, deviceId, events, fromJson, id, initiator, initiatorId (+5 more)

### Community 73 - "date_formatter.dart"
Cohesion: 0.29
Nodes (6): date, diff, formatDateTime, formatRelativeTime, now, package:intl/intl.dart

### Community 74 - "phone_validator.dart"
Cohesion: 0.29
Nodes (6): _e164Pattern, formatPhoneError, isValidE164, null, trimmed, return

### Community 75 - "Product Specification — Smart Plug Platform"
Cohesion: 0.11
Nodes (18): Share via Phone Number, Sharing REST API, share_permissions table, 1. Overview, 2. Target users, 3. Entities, 4. Features (v1), 5. Non-goals (explicitly excluded in v1) (+10 more)

### Community 76 - "link_device_screen.dart"
Cohesion: 0.07
Nodes (32): ../../core/theme/app_theme.dart, ../../../data/models/household_models.dart, ../../data/repositories/household_repository.dart, Household, build, create, delete, _fetch (+24 more)

### Community 77 - "offline_device_cache.dart"
Cohesion: 0.20
Nodes (9): dart:convert, async, clear, _key, load, OfflineDeviceCache, save, static const (+1 more)

### Community 78 - "AGENTS.md"
Cohesion: 0.15
Nodes (13): FastAPI Backend, Flutter Mobile App, Next.js 16 Web Frontend, 1. System Context, 2. Cloud/Local Hybrid Behavior, 3. Device Provisioning Flow, 4. MQTT Topic Structure, 5. Tech decisions (+5 more)

### Community 79 - "راهنمای استقرار (خلاصه فارسی)"
Cohesion: 0.25
Nodes (8): استقرار تولید (خلاصه), توسعه محلی — Docker (توصیه شده), راهنمای استقرار (خلاصه فارسی), متغیرهای مهم `.env`, مستندات کامل انگلیسی, معماری, پنل مدیریت, چک‌لیست امنیت

### Community 80 - "استقرار روی VPS"
Cohesion: 0.25
Nodes (8): استقرار روی VPS, عیب‌یابی, چه چیزی روی سرور بالا می‌آید؟, ۱. روی VPS, ۲. ورود و تست بدون سخت‌افزار, ۳. دستگاه واقعی (ESP) به MQTT سرور, ۴. اگر Mosquitto از قبل روی VPS نصب است, ۵. فایروال و Mosquitto میزبان

### Community 81 - "household_shares_screen.dart"
Cohesion: 0.07
Nodes (30): class, ../../../data/models/share_models.dart, ../../data/repositories/share_repository.dart, accept, build, create, decline, _deviceId (+22 more)

### Community 82 - "Device Provisioning Sequence"
Cohesion: 0.06
Nodes (37): Device Provisioning Flow, Event Sourcing, MQTT Topic Structure, Phone-number OTP Authentication, Devices REST API, GET /devices/{id}/events, handle_state_message, Households REST API (+29 more)

### Community 83 - "Cloud/Local Hybrid Behavior"
Cohesion: 0.40
Nodes (5): Cloud/Local Dual MQTT, MQTT Broker (EMQX/Mosquitto), Cloud/Local Hybrid Behavior, Cloud MQTT Broker, Local MQTT Broker (LAN)

### Community 85 - "Android Launcher Icon Asset Set (ic_launcher.png, mipmap density variants)"
Cohesion: 0.40
Nodes (5): Android App Launcher Icon, Flutter UI Framework, Mipmap Density Variants (mdpi, hdpi, xhdpi, xxhdpi, xxxhdpi), Flutter Logo (default boilerplate launcher graphic), Android Launcher Icon Asset Set (ic_launcher.png, mipmap density variants)

### Community 86 - "Black Placeholder Launch Splash"
Cohesion: 0.60
Nodes (5): Black Placeholder Launch Splash, Solid Black Splash Screen (1x), Solid Black Splash Screen (2x), Solid Black Splash Screen (3x), iOS Launch Image Platform Assets

### Community 87 - "راهنمای پنل مدیریت پلتفرم"
Cohesion: 0.29
Nodes (7): API (برای اتوماسیون), ایجاد توکن جفت‌سازی, بخش‌ها, ثبت سریال کارخانه, دسترسی, راهنمای پنل مدیریت پلتفرم, نکات

### Community 88 - "api"
Cohesion: 0.15
Nodes (7): EVENT_COLORS, PowerToggle(), PowerToggleProps, Spinner(), api, AdminStatsResponse, ShareResponse

### Community 90 - "Device Registration Flow"
Cohesion: 0.06
Nodes (33): Access control details, API reference (registration-related), Authentication, Commercial ownership model, Customer journey, Database flow, Device Registration Flow, Devices (+25 more)

### Community 91 - "event_history_screen.dart"
Cohesion: 0.18
Nodes (12): eventListProvider, build, createState, deviceId, dispose, EventHistoryScreen, _EventHistoryScreenState, _eventTile (+4 more)

### Community 92 - "Launch Screen Customization"
Cohesion: 0.40
Nodes (4): Runner Assets.xcassets, Launch Screen Customization, Launch Screen Assets, Runner Xcode Workspace

### Community 93 - "control_path_resolver.dart"
Cohesion: 0.18
Nodes (10): ../constants/device_endpoints.dart, ../../../data/models/control_path.dart, _cloud, ControlPathResolver, _forcedPath, _http, _orderedPaths, setPower (+2 more)

### Community 94 - "vps-up.sh"
Cohesion: 0.40
Nodes (4): CORS_ORIGINS, NEXT_PUBLIC_API_URL, NEXT_PUBLIC_DEFAULT_LOCALE, vps-up.sh script

### Community 95 - "SoftApWifiPlugin"
Cohesion: 0.07
Nodes (24): BinaryMessenger, ConnectivityManager, FlutterActivity, FlutterEngine, MethodCall, MethodCallHandler, MethodChannel, IntArray (+16 more)

### Community 96 - "Dart Analyzer Configuration"
Cohesion: 0.67
Nodes (3): Dart Analyzer Configuration, Dart Static Analyzer, flutter_lints Recommended Lint Set

### Community 97 - "event.py"
Cohesion: 0.67
Nodes (3): DeviceEventListResponse, DeviceEventResponse, BaseModel

### Community 101 - "device_endpoints.dart"
Cohesion: 0.15
Nodes (12): deviceDefaultLanIp, DeviceHttpPaths, info, power, sellerMqttDevicePassword, sellerMqttDeviceUser, sellerMqttHost, sellerMqttPort (+4 more)

### Community 107 - "exceptions.py"
Cohesion: 0.40
Nodes (4): AppException, Exception, FastAPI, register_exception_handlers()

### Community 136 - "MQTT Server Setup (Mosquitto)"
Cohesion: 0.06
Nodes (32): Access control (ACL), Additional measures, Backend service account, Backend wildcard subscriptions, Backend wiring, Cloud → Device (backend publishes, ESP subscribes), Connect parameters, Device → Cloud (ESP publishes, backend subscribes) (+24 more)

### Community 137 - "api_constants.dart"
Cohesion: 0.14
Nodes (12): app.dart, device_endpoints.dart, int get, apiBaseUrl, deviceApConfigureUrl, mqttBrokerHost, mqttBrokerPort, wsBaseUrl (+4 more)

### Community 138 - "frontend/README.md"
Cohesion: 0.50
Nodes (3): Deploy on Vercel, Getting Started, Learn More

### Community 139 - "Server Architecture"
Cohesion: 0.06
Nodes (32): Cloud / local hybrid control paths, Core services (backend), Data model (multi-device), Device command flow (full trace), Discovery and listing, Failure modes and HTTP codes, Future horizontal scaling, Monitoring hooks (+24 more)

### Community 141 - "Device Provisioning Flow (First Boot)"
Cohesion: 0.07
Nodes (28): Cloud / local hybrid during provisioning, `cmnd/{serial}/power`, Device Provisioning Flow (First Boot), Diagnostic commands, Factory reset / re-provisioning, Firmware ↔ backend payload contract, High-level flow, Multi-device provisioning in one home (+20 more)

### Community 142 - "api_error.dart"
Cohesion: 0.20
Nodes (9): bool get, ApiError, detail, isNotFound, isRateLimited, isUnauthorized, isValidationError, statusCode (+1 more)

### Community 143 - "Quick Start with Docker"
Cohesion: 0.18
Nodes (11): 1. Configure environment, 2. Start the stack, 3. Verify services, 4. Test MQTT, 5. Register a device, 6. Stop, Persian guide, Prerequisites (+3 more)

### Community 144 - "provisioning_repository.dart"
Cohesion: 0.20
Nodes (9): ../../core/network/device_ap_client.dart, _api, configureDeviceAp, createPairingToken, getUnlinked, link, ProvisioningRepository, register (+1 more)

### Community 145 - "device_ap_client.dart"
Cohesion: 0.29
Nodes (6): device_http_client.dart, configure, DeviceApClient, DeviceApException, DeviceHttpException, typedef

### Community 146 - "Pass 8 — Household-scope share E2E (backend, curl)"
Cohesion: 0.22
Nodes (8): IDs (this run), Notes / gotchas, Pass 8 — Household-scope share E2E (backend, curl), Phones used, Raw artifact, Repro (curl outline), Result: **PASS** (all checks green), vs Pass 7 (device scope)

### Community 148 - "event_repository.dart"
Cohesion: 0.29
Nodes (6): ../../core/constants/app_constants.dart, ../../core/network/api_client.dart, _api, EventRepository, getDeviceEvents, ../models/event_models.dart

### Community 150 - "home_screen.dart"
Cohesion: 0.08
Nodes (24): build, _HelpSection, _sections, steps, title, build, createState, didChangeDependencies (+16 more)

### Community 151 - "Flash SmartPlug firmware"
Cohesion: 0.33
Nodes (5): After flash — SoftAP test, Already built, Enter program mode, Flash SmartPlug firmware, Flash (while holding FLASH)

### Community 153 - "soft_ap_ssid.dart"
Cohesion: 0.40
Nodes (4): hex, s, softApSsidFromSerial, tail

### Community 154 - "control_path.dart"
Cohesion: 0.40
Nodes (5): ControlPath, ControlPathLabel, ControlResult, path, power

### Community 156 - "AppLocalizations"
Cohesion: 0.40
Nodes (6): LocalizationsDelegate, AppLocalizations, _AppLocalizationsDelegate, AppLocalizationsEn, AppLocalizationsFa, of

### Community 157 - "SmartPlug ESP8266 firmware"
Cohesion: 0.40
Nodes (4): Flash (Arduino IDE), Quick SoftAP test (no app), Setup (Wi‑Fi + seller MQTT), SmartPlug ESP8266 firmware

### Community 159 - "FlutterWindow"
Cohesion: 0.13
Nodes (13): DartProject, HWND, LPARAM, LRESULT, UINT, WPARAM, FlutterWindow, flutter_controller_ (+5 more)

### Community 160 - "SmartPlug Documentation"
Cohesion: 0.33
Nodes (6): Docker Compose profiles (summary), English guides (`docs/en/`), Persian guides (`docs/fa/`), Root-level references (English), SmartPlug Documentation, Start here

### Community 162 - "Win32Window"
Cohesion: 0.24
Nodes (12): OnCreate, OnDestroy, HWND, Win32Window, child_content_, GetClientArea, OnCreate, OnDestroy (+4 more)

### Community 164 - "Overnight master plan — complete SmartPlug apps"
Cohesion: 0.18
Nodes (10): Feature plan index, Implementation order (simplest first), Many devices, online + offline, Non-goals tonight (unless free time), Overnight master plan — complete SmartPlug apps, Pass schedule (repeat 3+ times), Product answers (your concerns), Sharing & sections (+2 more)

### Community 165 - "MessageHandler"
Cohesion: 0.36
Nodes (10): HWND, LPARAM, LRESULT, UINT, WPARAM, EnableFullDpiSupportIfAvailable(), GetHandle, GetThisFromHandle (+2 more)

### Community 167 - "Pass 7 — Share E2E (backend, curl)"
Cohesion: 0.25
Nodes (7): Notes / gotchas, Pass 7 — Share E2E (backend, curl), Phones used, Raw artifact, Repro (curl outline), Result: **PASS** (all checks green), Share IDs (this run)

### Community 168 - "Sharing + household sections"
Cohesion: 0.25
Nodes (7): Acceptance, Backend tasks, Flows, Mental model, Mobile tasks, Sharing + household sections, Web tasks

### Community 169 - "Pass 3 — Wave 3 polish"
Cohesion: 0.33
Nodes (5): Manual smoke, Not in this pass, Pass 3 — Wave 3 polish, Shipped (small / high value), Verified unchanged (no code needed)

### Community 170 - "Multi-device + offline / online control"
Cohesion: 0.29
Nodes (6): Acceptance, Backend tasks, Mobile tasks, Multi-device + offline / online control, Rules, User story

### Community 171 - "Ideas backlog (implement if time)"
Cohesion: 0.29
Nodes (6): Future (doc only), Ideas backlog (implement if time), Multi-device, Reliability, Sharing, UX

### Community 172 - "Onboarding + provisioning"
Cohesion: 0.33
Nodes (5): Acceptance, First-run pages, Onboarding + provisioning, Provision wizard, Tasks

### Community 173 - "How one user runs several plugs — with and without internet"
Cohesion: 0.33
Nodes (5): How one user runs several plugs — with and without internet, Many devices, Offline checklist for buyers, Sharing / adding a person, Short answer

### Community 174 - "Wave 1 — implement P0"
Cohesion: 0.33
Nodes (5): Backend, Done when, Mobile, Wave 1 — implement P0, Web

### Community 175 - "Pass 0 — bugs found before Wave 1 agents finish"
Cohesion: 0.40
Nodes (4): Critical, Mobile build, Pass 0 — bugs found before Wave 1 agents finish, Product gaps (being implemented Wave 1)

### Community 176 - "Pass 1 — bug hunt (after Wave 1 impl)"
Cohesion: 0.40
Nodes (4): Fixed this pass, Manual smoke, Pass 1 — bug hunt (after Wave 1 impl), Still open / verify

### Community 177 - "Web alignment (cloud + guides)"
Cohesion: 0.40
Nodes (4): Acceptance, Scope, Tasks, Web alignment (cloud + guides)

### Community 178 - "Backend hardening"
Cohesion: 0.40
Nodes (4): Backend hardening, Likely fixes, Must verify, Tests (manual / smoke)

### Community 179 - "Overnight status — morning brief"
Cohesion: 0.14
Nodes (13): Docs index, Household share E2E (Pass 8), Morning follow-up (same day), Multi-device API (Pass 10), Not auto-committed, Ops, Overnight status — morning brief, Share E2E (+5 more)

### Community 181 - "Point"
Cohesion: 0.50
Nodes (3): Point, x, y

### Community 182 - "Size"
Cohesion: 0.50
Nodes (3): Size, height, width

### Community 183 - "Pass 11 — SoftAP token-before-AP"
Cohesion: 0.33
Nodes (5): Fix, Install, Pass 11 — SoftAP token-before-AP, Problem, Verify

### Community 184 - "چند دستگاه برای یک کاربر — با اینترنت و بدون اینترنت"
Cohesion: 0.40
Nodes (4): اشتراک, پاسخ کوتاه, چند دستگاه برای یک کاربر — با اینترنت و بدون اینترنت, چند پریز

### Community 185 - "Wave 2 — bugfix + harden"
Cohesion: 0.50
Nodes (3): Focus, Then Wave 3, Wave 2 — bugfix + harden

### Community 186 - "Shipped"
Cohesion: 0.18
Nodes (10): 1. Mobile onboarding — households & sharing, 2. Web shares / incoming polish, 3. Backend `GET /devices/{id}` role for sharees, 4. Morning checklist doc, 5. Flutter analyze, Manual verify, Not in this pass, Pass 4 — overnight polish (+2 more)

### Community 187 - "auth_repository.dart"
Cohesion: 0.25
Nodes (7): ApiClient, _api, AuthRepository, refresh, sendOtp, verifyOtp, ../models/auth_models.dart

### Community 188 - "Morning checklist"
Cohesion: 0.20
Nodes (9): 1. Install mobile APK (phone on USB / wireless adb), 2. Start stack (if not running), 3. Mobile smoke (10 min), 4. Web smoke (5 min), 5. Backend quick check (sharee role), 6. Read overnight output, 7. Disk note, 8. When happy (+1 more)

### Community 189 - "share_repository.dart"
Cohesion: 0.18
Nodes (10): accept, _api, create, decline, listDeviceShares, listIncoming, listMyShares, revoke (+2 more)

### Community 190 - "device_repository.dart"
Cohesion: 0.25
Nodes (7): _api, control, delete, DeviceRepository, list, updateName, ../models/device_models.dart

### Community 191 - "Pass 9 — Web frontend TypeScript sanity"
Cohesion: 0.22
Nodes (8): Command, `device.permission` grep, Graphify, Intentional `permission` (not leftovers), Manual follow-up (optional), Pass 9 — Web frontend TypeScript sanity, Related, Scope: role / permission / households / incoming shares

### Community 192 - "Pass 10 — Multi-device via API (local-test)"
Cohesion: 0.25
Nodes (7): Devices after pass, Household IDs, Notes / gotchas, Pass 10 — Multi-device via API (local-test), Phones used, Repro (curl outline), Result: **PASS** (multi-device + household filter)

### Community 193 - "household_repository.dart"
Cohesion: 0.25
Nodes (7): _api, create, delete, HouseholdRepository, list, update, ../models/household_models.dart

### Community 194 - "dev_login.dart"
Cohesion: 0.40
Nodes (4): isDevLoginBypassPhone, kDevLoginBypassCode, kDevLoginBypassPhones, Set

### Community 196 - "main.py"
Cohesion: 0.08
Nodes (28): get_db(), get_current_user(), AsyncSession, User, configure_logging(), lifespan(), FastAPI, health_check() (+20 more)

### Community 199 - "Phase 0 — SoftAP → LAN → cloud smoke"
Cohesion: 0.29
Nodes (6): Cloud path, LAN path, Pass criteria, Phase 0 — SoftAP → LAN → cloud smoke, Prep, SoftAP path (if plug in setup / re-provision)

### Community 200 - "Production / pilot deploy"
Cohesion: 0.29
Nodes (6): Buyer runbook (one page), Constraint on current VPS (`<VPS_PUBLIC_IP>`), Mobile, Pilot compose (recommended), Production / pilot deploy, SMS

### Community 202 - "SMS OTP — AmootSMS"
Cohesion: 0.33
Nodes (5): AmootSMS setup, Dev bypass (no SMS), Production checklist, Providers, SMS OTP — AmootSMS

### Community 203 - "QR / deep-link claim"
Cohesion: 0.40
Nodes (4): App, Format, Packaging, QR / deep-link claim

### Community 204 - "Wave 3 — Pilot-first platform completion"
Cohesion: 0.40
Nodes (4): Done this wave, Env highlights, Phase 0 (you), Wave 3 — Pilot-first platform completion

## Ambiguous Edges - Review These
- `Globe World Icon with Meridians and Parallels` → `Browser Window Icon with Title-Bar Control Dots`  [AMBIGUOUS]
  frontend/public/globe.svg · relation: conceptually_related_to
- `Device Provisioning Sequence` → `devices table`  [AMBIGUOUS]
  architecture.md · relation: conceptually_related_to

## Knowledge Gaps
- **1944 isolated node(s):** `docker-entrypoint.sh script`, `docker-up.sh script`, `mqtt-test.sh script`, `vps-up.sh script`, `NEXT_PUBLIC_API_URL` (+1939 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 2236 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **35 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **What is the exact relationship between `Globe World Icon with Meridians and Parallels` and `Browser Window Icon with Title-Bar Control Dots`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._
- **What is the exact relationship between `Device Provisioning Sequence` and `devices table`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._
- **Why does `AppLocalizations` connect `AppLocalizations` to `app_localizations.dart`, `device_detail_screen.dart`?**
  _High betweenness centrality (0.058) - this node is a cross-community bridge._
- **Why does `LocaleNotifier` connect `navigation.ts` to `locale_provider.dart`, `auth_provider.dart`?**
  _High betweenness centrality (0.049) - this node is a cross-community bridge._
- **Why does `Locale` connect `navigation.ts` to `auth.tsx`?**
  _High betweenness centrality (0.048) - this node is a cross-community bridge._
- **Are the 32 inferred relationships involving `User` (e.g. with `get_current_user()` and `require_device_permission()`) actually correct?**
  _`User` has 32 INFERRED edges - model-reasoned connections that need verification._
- **Are the 30 inferred relationships involving `Device` (e.g. with `require_device_permission()` and `admin_create_device()`) actually correct?**
  _`Device` has 30 INFERRED edges - model-reasoned connections that need verification._