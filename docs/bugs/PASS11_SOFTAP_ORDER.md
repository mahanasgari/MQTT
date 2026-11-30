# Pass 11 — SoftAP token-before-AP

## Problem
`startApProvisioning` called `createPairingToken` + cloud `register` while the phone was already on the plug SoftAP (no internet). Buyers hit chicken-egg failure mid-setup.

## Fix
1. **Online prep** (`prepareApOnline`): serial + optional name → `POST /devices/pairing-token` while on internet; cache token in `ProvisioningState`.
2. **SoftAP only** (`sendApWifiCreds`): push SSID/password + cached token to `http://192.168.4.1`.
3. **After SoftAP** (`finishApCloudRegister`): user rejoins home Wi‑Fi; app retries cloud `register` up to ~90s.
4. Wizard UI: Prepare → Serial (online) → Connect SoftAP → Home Wi‑Fi → Wait.
5. Web/guide copy (en+fa) aligned with the same order.
6. Live WS updates now refresh `lan_ip` / `wifi_ssid` into device list + SecureStorage.

## Verify
- `flutter analyze` on SoftAP + device list providers: clean
- APK: `/home/mahan/builds/app-debug.apk` (mirrored from `/home/mahan/builds/smartplug-mobile`)
- **Still needs**: physical phone SoftAP → LAN → cloud smoke on lab plug

## Install
```bash
adb install -r /home/mahan/builds/app-debug.apk
```
