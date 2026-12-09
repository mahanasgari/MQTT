/**
 * AALE SmartPlug — ESP8266 firmware v2
 *
 * One radio rule: during setup the plug is EITHER a SoftAP (phone joins it)
 * OR a Wi-Fi client (joins the home router). Never both at once while
 * provisioning — that is what made the 1.0.x line unreliable.
 *
 * States
 *   SETUP       SoftAP "SmartPlug-XXXX" (open) at 192.168.4.1, captive page.
 *               LED: fast blink (5/s).  Relay clicks once on entry.
 *   CONNECTING  Wi-Fi client only, trying the saved router.
 *               LED: medium blink (1/s).
 *   ONLINE      Joined router. LAN HTTP + seller MQTT (cloud).
 *               LED: one short blink every 5 s when the server is connected,
 *                    double blink every 2 s when Wi-Fi is up but server is not.
 *   AP_FALLBACK Saved router unreachable for a while (power cut, router off):
 *               SoftAP for local ON/OFF without a router; retries the router
 *               every few minutes. LED: fast blink.
 *
 * Button (FLASH / GPIO0)
 *   short press  toggle relay
 *   hold 5 s     forget Wi-Fi -> SETUP (serial and pairing data kept)
 *
 * HTTP (SoftAP and LAN)
 *   GET  /v1/info   serial, fw, mode, power, mqtt, ip, wifi_ssid, last_error
 *   GET  /v1/state  {"power":"on|off"}
 *   POST /v1/power  {"power":"on|off"}            (X-Device-Token on LAN)
 *   POST /v1/setup  {"ssid","password",[mqtt_*],[pairing_token|local_token]}
 *   POST /v1/reset  forget Wi-Fi (SoftAP or valid token only)
 *
 * MQTT (seller broker only; customers never run one)
 *   pub tele/{serial}/online (retained, LWT), tele/{serial}/state, /event
 *   sub cmnd/{serial}/power  ("on"/"off" or {"power":"on"})
 *
 * Updates over Wi-Fi: ArduinoOTA, host "smartplug-xxxx", password = OTA_PASS.
 */

#include <ESP8266WiFi.h>
#include <ESP8266WebServer.h>
#include <DNSServer.h>
#include <ArduinoOTA.h>
#include <PubSubClient.h>
#include <ArduinoJson.h>
#include <EEPROM.h>

#if __has_include("seller_defaults.h")
#include "seller_defaults.h"
#endif
#ifndef SELLER_MQTT_HOST
#define SELLER_MQTT_HOST ""
#endif
#ifndef SELLER_MQTT_PORT
#define SELLER_MQTT_PORT 1883
#endif
#ifndef SELLER_MQTT_USER
#define SELLER_MQTT_USER ""
#endif
#ifndef SELLER_MQTT_PASS
#define SELLER_MQTT_PASS ""
#endif
// Optional second broker address, tried when the first cannot be reached
// (office LAN without hairpin NAT). Leave empty for customer builds.
#ifndef SELLER_MQTT_HOST_ALT
#define SELLER_MQTT_HOST_ALT ""
#endif
#ifndef OTA_PASS
#define OTA_PASS "aale-ota"
#endif

#define FW_VERSION "2.2.0"
// Board selection: -DBOARD_AALE for the AALE plug, -DBOARD_ESP01S for
// ESP-01S relay boards, nothing for a NodeMCU/Wemos dev board.
#ifdef BOARD_AALE
// GPIO1 (TX) and GPIO3 (RX) are used as I/O, so this build has no serial log.
#define RELAY_PIN 3          // RX pin drives the relay
#ifndef RELAY_ACTIVE_HIGH
#define RELAY_ACTIVE_HIGH 1
#endif
#define LED_PIN 1            // TX pin: status LED
#define LED_ACTIVE_LOW 0     // AALE board: HIGH = lit
#define BUTTON_PIN 0         // key, active-low: tap = on/off, hold 5 s = reset
#define FAULT_PIN 2          // 1 = OK, 0 = fault (must be 1 at power-up to boot)
#define NO_SERIAL
#elif defined(BOARD_ESP01S)
#define RELAY_PIN 0          // ESP-01S relay board drives the relay from GPIO0
#ifndef RELAY_ACTIVE_HIGH
#define RELAY_ACTIVE_HIGH 0  // most ESP-01S relay boards: GPIO0 LOW = relay ON
#endif
#define LED_PIN 2            // blue LED on the ESP-01S, active-low
#define BUTTON_PIN -1        // no button: power-cycle 3x quickly to reset Wi-Fi
#else
#define RELAY_PIN 5          // D1
#define RELAY_ACTIVE_HIGH 1
#define LED_PIN 2            // on-board LED, active-low
#define BUTTON_PIN 0         // FLASH button, active-low
#endif
#ifndef FAULT_PIN
#define FAULT_PIN -1
#endif
#ifndef LED_ACTIVE_LOW
#define LED_ACTIVE_LOW 1     // LED to VCC through a resistor: LOW = lit
#endif
#ifdef NO_SERIAL
#define LOGF(...) do {} while (0)
#define LOGLN(x) do {} while (0)
#else
#define LOGF(...) Serial.printf(__VA_ARGS__)
#define LOGLN(x) Serial.println(x)
#endif
#define QUICK_BOOTS 3        // power-cycles within QUICK_BOOT_MS -> forget Wi-Fi
#define QUICK_BOOT_MS 8000UL

// Timings (ms)
#define JOIN_TIMEOUT_FIRST 30000UL   // right after the app sent credentials
#define JOIN_TIMEOUT_BOOT 45000UL    // saved creds after power-up
#define FALLBACK_AP_TIME 180000UL    // stay in SoftAP fallback before retrying
#define SETUP_RETRY_TIME 600000UL    // failed first join: let the user fix it first
#define LONG_PRESS_MS 5000UL
#define FAULT_RECOVER_MS 20000UL      // fault gone this long -> relay back

// ---------------------------------------------------------------- storage
struct __attribute__((packed)) Persist {
  char magic[4];  // "SP3"
  char ssid[33];
  char pass[65];
  char token[97];
  char mqttHost[65];
  uint16_t mqttPort;
  char mqttUser[33];
  char mqttPass[65];
  uint8_t power;
};

// Layout written by firmware 1.0.x ("SP2") — migrated on first boot.
struct __attribute__((packed)) PersistV2 {
  char magic[4];
  char ssid[33];
  char pass[65];
  char serial[17];
  char token[33];
  char mqttHost[65];
  uint16_t mqttPort;
  char mqttUser[33];
  char mqttPass[65];
  uint8_t power;
  uint8_t hasWifi;
};

Persist cfg;

// ---------------------------------------------------------------- runtime
enum State { ST_SETUP, ST_CONNECTING, ST_ONLINE, ST_AP_FALLBACK };
State state = ST_SETUP;
unsigned long stateSince = 0;
unsigned long joinTimeout = JOIN_TIMEOUT_BOOT;
bool joinIsFirst = false;      // credentials just arrived from the app
String serialNo;
String apName;
String lastError = "";         // wrong_password | no_ssid | timeout | ""
bool powerOn = false;
bool restartPending = false;
unsigned long restartAt = 0;
bool joinPending = false;
unsigned long joinAt = 0;

ESP8266WebServer server(80);
DNSServer dns;
WiFiClient netClient;
PubSubClient mqtt(netClient);
unsigned long lastMqttTry = 0;

// ---------------------------------------------------------------- helpers
static void copyStr(char *dst, size_t n, const String &s) {
  memset(dst, 0, n);
  strncpy(dst, s.c_str(), n - 1);
}

void saveCfg() {
  EEPROM.put(0, cfg);
  EEPROM.commit();
}

void loadCfg() {
  EEPROM.get(0, cfg);
  if (memcmp(cfg.magic, "SP3", 3) == 0) return;

  PersistV2 old;
  EEPROM.get(0, old);
  bool hadOld = memcmp(old.magic, "SP2", 3) == 0;
  memset(&cfg, 0, sizeof(cfg));
  memcpy(cfg.magic, "SP3", 3);
  if (hadOld) {
    memcpy(cfg.ssid, old.ssid, sizeof(cfg.ssid));
    memcpy(cfg.pass, old.pass, sizeof(cfg.pass));
    memcpy(cfg.token, old.token, sizeof(old.token));
    memcpy(cfg.mqttHost, old.mqttHost, sizeof(cfg.mqttHost));
    cfg.mqttPort = old.mqttPort;
    memcpy(cfg.mqttUser, old.mqttUser, sizeof(cfg.mqttUser));
    memcpy(cfg.mqttPass, old.mqttPass, sizeof(cfg.mqttPass));
    cfg.power = old.power;
  }
  cfg.ssid[32] = cfg.pass[64] = cfg.token[96] = 0;
  cfg.mqttHost[64] = cfg.mqttUser[32] = cfg.mqttPass[64] = 0;
  saveCfg();
}

bool hasWifi() { return cfg.ssid[0] != 0; }

void ledSet(bool lit) { digitalWrite(LED_PIN, (lit == (LED_ACTIVE_LOW != 0)) ? LOW : HIGH); }

void relayWrite(bool on) {
  digitalWrite(RELAY_PIN, (RELAY_ACTIVE_HIGH ? on : !on) ? HIGH : LOW);
}

const char *stateName() {
  switch (state) {
    case ST_SETUP: return "setup";
    case ST_CONNECTING: return "connecting";
    case ST_ONLINE: return "online";
    default: return "ap_fallback";
  }
}

void publishState(const char *src);
void publishStateOnly(const char *src);

// Fault lock: while the board reports a fault (or the 20 s recovery runs)
// the relay is held off and nothing (app, button, hotspot page) can switch it.
enum FaultPhase { FP_OK, FP_FAULT, FP_RECOVERING };
FaultPhase faultPhase = FP_OK;
bool resumePower = false;          // relay state to restore after recovery
bool faultLocked() { return faultPhase != FP_OK; }

void setPower(bool on, const char *src) {
  if (on && faultLocked()) return;  // never switch on during a fault
  powerOn = on;
  relayWrite(on);
  if (cfg.power != (on ? 1 : 0)) {
    cfg.power = on ? 1 : 0;
    saveCfg();
  }
  publishState(src);
}

// ---------------------------------------------------------------- radio
void startSoftAP() {
  WiFi.disconnect(true);
  WiFi.mode(WIFI_AP);
  WiFi.softAPConfig(IPAddress(192, 168, 4, 1), IPAddress(192, 168, 4, 1),
                    IPAddress(255, 255, 255, 0));
  WiFi.softAP(apName.c_str(), NULL, 6, false, 4);
  dns.start(53, "*", IPAddress(192, 168, 4, 1));
}

void stopSoftAP() {
  dns.stop();
  WiFi.softAPdisconnect(true);
}

// A clean MQTT disconnect does not trigger the broker's last-will, so say
// "offline" ourselves before leaving (setup / fallback / reset).
void mqttGoodbye(const char *reason) {
  if (mqtt.connected()) {
    mqtt.publish((String("tele/") + serialNo + "/online").c_str(),
                 (String("{\"status\":\"offline\",\"reason\":\"") + reason + "\"}").c_str(),
                 true);
    mqtt.loop();
    delay(50);
  }
  mqtt.disconnect();
}

void enter(State s) {
  state = s;
  stateSince = millis();
  switch (s) {
    case ST_SETUP:
    case ST_AP_FALLBACK:
      mqttGoodbye(s == ST_SETUP ? "reset" : "wifi");
      startSoftAP();
      if (s == ST_SETUP && !faultLocked()) {  // audible "ready" click, then restore power
        relayWrite(!powerOn);
        delay(150);
        relayWrite(powerOn);
      }
      break;
    case ST_CONNECTING:
      stopSoftAP();
      WiFi.mode(WIFI_STA);
      WiFi.setAutoReconnect(true);
      WiFi.begin(cfg.ssid, cfg.pass);
      break;
    case ST_ONLINE:
      lastError = "";
      joinIsFirst = false;
      lastMqttTry = 0;
      break;
  }
}

void beginJoin(bool first) {
  joinIsFirst = first;
  joinTimeout = first ? JOIN_TIMEOUT_FIRST : JOIN_TIMEOUT_BOOT;
  lastError = "";
  enter(ST_CONNECTING);
}

void forgetWifi() {
  memset(cfg.ssid, 0, sizeof(cfg.ssid));
  memset(cfg.pass, 0, sizeof(cfg.pass));
  saveCfg();
  lastError = "";
  WiFi.disconnect(true);
  enter(ST_SETUP);
}

WiFiEventHandler onDisc;
void watchDisconnects() {
  onDisc = WiFi.onStationModeDisconnected([](const WiFiEventStationModeDisconnected &e) {
    if (state != ST_CONNECTING) return;
    switch (e.reason) {
      case WIFI_DISCONNECT_REASON_NO_AP_FOUND: lastError = "no_ssid"; break;
      case WIFI_DISCONNECT_REASON_AUTH_FAIL:
      case WIFI_DISCONNECT_REASON_4WAY_HANDSHAKE_TIMEOUT:
      case WIFI_DISCONNECT_REASON_HANDSHAKE_TIMEOUT:
      case WIFI_DISCONNECT_REASON_AUTH_EXPIRE: lastError = "wrong_password"; break;
      default: break;
    }
  });
}

// ---------------------------------------------------------------- fault input
// FAULT_PIN reads 1 when the hardware is OK and 0 when it reports a fault.
bool faultRaw = false;             // debounced pin: true = fault
bool faultPin = false;             // last raw reading
unsigned long faultPinSince = 0;
unsigned long recoverSince = 0;
#define FAULT_DEBOUNCE_MS 300UL

const char *faultName() {
  if (FAULT_PIN < 0) return "none";
  switch (faultPhase) {
    case FP_FAULT: return "error";
    case FP_RECOVERING: return "recovering";
    default: return "ok";
  }
}

// ---------------------------------------------------------------- MQTT
String topic(const char *kind) { return String("tele/") + serialNo + "/" + kind; }

void publishStateOnly(const char *src) {
  if (!mqtt.connected()) return;
  String body = String("{\"power\":\"") + (powerOn ? "on" : "off") +
                "\",\"fault\":\"" + faultName() +
                "\",\"connectivity\":\"online\",\"ip\":\"" +
                WiFi.localIP().toString() + "\",\"mac\":\"" + WiFi.macAddress() +
                "\",\"fw\":\"" FW_VERSION "\",\"rssi\":" + String(WiFi.RSSI()) +
                ",\"src\":\"" + src + "\"}";
  mqtt.publish(topic("state").c_str(), body.c_str(), true);
}

// Power change: state + immutable event.
void publishState(const char *src) {
  if (!mqtt.connected()) return;
  publishStateOnly(src);
  String ev = String("{\"type\":\"power_") + (powerOn ? "on" : "off") +
              "\",\"src\":\"" + src + "\"}";
  mqtt.publish(topic("event").c_str(), ev.c_str());
}

void onMqtt(char *t, byte *payload, unsigned int len) {
  String msg;
  for (unsigned int i = 0; i < len; i++) msg += (char)payload[i];
  msg.trim();
  msg.toLowerCase();
  msg.replace(" ", "");
  if (faultLocked() && msg != "status" && msg != "ping") {
    publishStateOnly("fault_locked");   // app sees: still off, still faulted
    return;
  }
  if (msg == "on" || msg.indexOf("\"power\":\"on\"") >= 0) setPower(true, "mqtt");
  else if (msg == "off" || msg.indexOf("\"power\":\"off\"") >= 0) setPower(false, "mqtt");
  else if (msg == "toggle") setPower(!powerOn, "mqtt");
  else if (msg == "status" || msg == "ping") publishStateOnly("status");
}

// Broker login: firmware owns it (the app never ships broker secrets).
// Try the shared device account first, then the legacy "username = serial".
const char *mqttUserFor(int i) {
  if (i == 0 && strlen(SELLER_MQTT_USER)) return SELLER_MQTT_USER;
  return serialNo.c_str();
}
int mqttUserIdx = 0;
IPAddress brokerIp;

unsigned long mqttBackoff = 3000;
int mqttHostIdx = 0;

const char *mqttHostFor(int i) {
  return (i == 1 && strlen(SELLER_MQTT_HOST_ALT)) ? SELLER_MQTT_HOST_ALT : SELLER_MQTT_HOST;
}

unsigned long lastHeartbeat = 0;
bool firstConnect = true;  // first broker login since power-up

// Why the chip started: tells the server whether the plug lost power.
const char *bootReason() {
  switch (ESP.getResetInfoPtr()->reason) {
    case REASON_DEFAULT_RST: return "power_on";       // power was cut / plugged in
    case REASON_EXT_SYS_RST: return "reset_pin";
    case REASON_SOFT_RESTART: return "restart";       // OTA update, reboot
    case REASON_DEEP_SLEEP_AWAKE: return "wake";
    default: return "crash";                          // watchdog / exception
  }
}

void mqttTick() {
  if (mqtt.connected()) {
    mqtt.loop();
    if (millis() - lastHeartbeat > 60000) {  // liveness for the server
      lastHeartbeat = millis();
      publishStateOnly("heartbeat");
    }
    return;
  }
  if (!strlen(SELLER_MQTT_HOST) || !strlen(SELLER_MQTT_PASS)) return;
  if (lastMqttTry && millis() - lastMqttTry < mqttBackoff) return;
  lastMqttTry = millis();
  if (!WiFi.hostByName(mqttHostFor(mqttHostIdx), brokerIp, 2000))
    brokerIp = IPAddress(0, 0, 0, 0);
  mqtt.setServer(brokerIp, SELLER_MQTT_PORT);
  mqtt.setCallback(onMqtt);
  mqtt.setSocketTimeout(2);
  mqtt.setKeepAlive(15);  // broker notices a dead plug in ~25 s
  mqtt.setBufferSize(512);
  netClient.setTimeout(2000);
  String will = topic("online");
  if (brokerIp != IPAddress(0, 0, 0, 0) &&
      mqtt.connect(serialNo.c_str(), mqttUserFor(mqttUserIdx), SELLER_MQTT_PASS,
                   will.c_str(), 1, true, "{\"status\":\"offline\",\"reason\":\"lost\"}")) {
    mqttBackoff = 3000;
    mqtt.subscribe((String("cmnd/") + serialNo + "/power").c_str(), 1);
    String online = String("{\"status\":\"online\",\"ip\":\"") +
                    WiFi.localIP().toString() + "\",\"mac\":\"" + WiFi.macAddress() +
                    "\",\"firmware_version\":\"" FW_VERSION "\",\"rssi\":" +
                    String(WiFi.RSSI()) + ",\"reset_reason\":\"" +
                    (firstConnect ? bootReason() : "reconnect") + "\"}";
    firstConnect = false;
    mqtt.publish(will.c_str(), online.c_str(), true);
    publishStateOnly("boot");
    lastHeartbeat = millis();
    return;
  }
  int rc = mqtt.state();  // 4 bad credentials, 5 not authorized, <0 network
  if (rc == 4 || rc == 5) mqttUserIdx = (mqttUserIdx + 1) % 2;
  else if (strlen(SELLER_MQTT_HOST_ALT)) mqttHostIdx = (mqttHostIdx + 1) % 2;
  // Back off so HTTP, button and OTA stay responsive: 3s,6s,12s ... 60s.
  mqttBackoff = mqttBackoff >= 30000 ? 60000 : mqttBackoff * 2;
}

// Fault events: fault (relay forced off), fault_recovering (pin OK again,
// 20 s countdown), fault_cleared (lock released, relay restored).
void publishFaultEvent(const char *type) {
  if (!mqtt.connected()) return;
  String ev = String("{\"type\":\"") + type + "\",\"src\":\"device\",\"fault\":\"" +
              faultName() + "\",\"resume_power\":\"" + (resumePower ? "on" : "off") +
              "\",\"recover_s\":" + String(FAULT_RECOVER_MS / 1000) + "}";
  mqtt.publish(topic("event").c_str(), ev.c_str());
}

FaultPhase faultReported = FP_OK;  // last phase sent to the broker

void enterFault() {
  if (faultPhase == FP_OK) resumePower = powerOn;  // remember what to restore
  faultPhase = FP_FAULT;
  if (powerOn) {
    powerOn = false;               // cfg.power keeps the user's choice
    relayWrite(false);
    publishState("fault");         // power_off event, src = fault
  } else {
    relayWrite(false);
  }
}

void faultTick() {
  if (FAULT_PIN < 0) return;
  bool pin = digitalRead(FAULT_PIN) == LOW;
  unsigned long now = millis();
  if (pin != faultPin) { faultPin = pin; faultPinSince = now; }
  if (faultPin != faultRaw && now - faultPinSince >= FAULT_DEBOUNCE_MS) {
    faultRaw = faultPin;
    if (faultRaw) enterFault();
    else if (faultPhase == FP_FAULT) { faultPhase = FP_RECOVERING; recoverSince = now; }
  }
  if (faultPhase == FP_RECOVERING && now - recoverSince >= FAULT_RECOVER_MS) {
    faultPhase = FP_OK;
    if (resumePower) setPower(true, "fault_recovered");
  }
  // Report each phase change once MQTT is up (also a fault at power-on).
  if (faultPhase != faultReported && mqtt.connected()) {
    faultReported = faultPhase;
    publishStateOnly("fault");
    publishFaultEvent(faultPhase == FP_FAULT ? "fault"
                      : faultPhase == FP_RECOVERING ? "fault_recovering" : "fault_cleared");
  }
}

// ---------------------------------------------------------------- HTTP
bool fromSoftAP() {
  IPAddress r = server.client().remoteIP();
  return r[0] == 192 && r[1] == 168 && r[2] == 4;
}

bool authorized() {
  if (!cfg.token[0] || fromSoftAP()) return true;
  return server.header("X-Device-Token") == String(cfg.token);
}

void sendJson(int code, const String &body) {
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.send(code, "application/json", body);
}

String jsonEscape(const char *s) {
  String o;
  for (; *s; s++) {
    if (*s == '"' || *s == '\\') o += '\\';
    o += *s;
  }
  return o;
}

// Public: lets the app find and identify the plug. Wi-Fi name only with token.
void handleInfo() {
  bool auth = authorized();
  bool sta = WiFi.status() == WL_CONNECTED;
  String b = String("{\"serial\":\"") + serialNo + "\",\"fw\":\"" FW_VERSION
             "\",\"mode\":\"" + (sta ? "sta" : "ap") + "\",\"state\":\"" + stateName() +
             "\",\"power\":\"" + (powerOn ? "on" : "off") + "\",\"fault\":\"" + faultName() +
             "\",\"mqtt\":" +
             (mqtt.connected() ? "true" : "false") + ",\"ip\":\"" +
             (sta ? WiFi.localIP().toString() : WiFi.softAPIP().toString()) +
             "\",\"wifi_ssid\":\"" + (auth ? jsonEscape(cfg.ssid) : String("")) + "\",\"has_wifi\":" +
             (hasWifi() ? "true" : "false") + ",\"last_error\":\"" + lastError +
             "\",\"rssi\":" + String(sta ? WiFi.RSSI() : 0) + ",\"ap\":\"" + apName +
             "\",\"uptime\":" + String(millis() / 1000) +
             ",\"mqtt_rc\":" + String(mqtt.state()) +
             ",\"broker_ip\":\"" + brokerIp.toString() + "\",\"dns\":\"" +
             WiFi.dnsIP().toString() + "\",\"gw\":\"" + WiFi.gatewayIP().toString() + "\"}";
  sendJson(200, b);
}

void handleState() {
  if (!authorized()) return sendJson(401, "{\"ok\":false,\"error\":\"token\"}");
  sendJson(200, String("{\"power\":\"") + (powerOn ? "on" : "off") + "\"}");
}

void handlePower() {
  if (!authorized()) return sendJson(401, "{\"ok\":false,\"error\":\"token\"}");
  StaticJsonDocument<128> doc;
  String p;
  if (!deserializeJson(doc, server.arg("plain"))) p = doc["power"] | "";
  else p = server.arg("power");
  p.toLowerCase();
  if (p == "toggle") p = powerOn ? "off" : "on";
  if (p != "on" && p != "off")
    return sendJson(400, "{\"ok\":false,\"error\":\"bad_power\"}");
  if (faultLocked())
    return sendJson(409, String("{\"ok\":false,\"error\":\"fault\",\"fault\":\"") +
                             faultName() + "\",\"power\":\"off\"}");
  setPower(p == "on", state == ST_ONLINE ? "http_lan" : "http_ap");
  sendJson(200, String("{\"ok\":true,\"power\":\"") + p + "\"}");
}

void storeCredentials(const String &ssid, const String &pass) {
  copyStr(cfg.ssid, sizeof(cfg.ssid), ssid);
  copyStr(cfg.pass, sizeof(cfg.pass), pass);
}

void handleSetup() {
  String plain = server.arg("plain");
  String ssid, pass;
  bool isForm = !(plain.length() && plain[0] == '{');
  if (isForm) {
    ssid = server.arg("ssid");
    pass = server.arg("password");
  } else {
    DynamicJsonDocument doc(1024);
    if (deserializeJson(doc, plain))
      return sendJson(400, "{\"ok\":false,\"error\":\"bad_json\"}");
    ssid = (const char *)(doc["ssid"] | "");
    pass = (const char *)(doc["password"] | "");
    if (doc.containsKey("local_token"))
      copyStr(cfg.token, sizeof(cfg.token), doc["local_token"] | "");
    else if (doc.containsKey("pairing_token"))
      copyStr(cfg.token, sizeof(cfg.token), doc["pairing_token"] | "");
  }
  ssid.trim();
  if (!ssid.length()) return sendJson(400, "{\"ok\":false,\"error\":\"ssid_required\"}");
  if (pass.length() > 0 && pass.length() < 8)
    return sendJson(400, "{\"ok\":false,\"error\":\"password_too_short\"}");

  storeCredentials(ssid, pass);
  saveCfg();

  if (isForm) {
    server.send(200, "text/html",
                "<html><head><meta name='viewport' content='width=device-width'>"
                "</head><body style='font-family:sans-serif;text-align:center;"
                "padding:40px'><h2>Saved</h2><p>The plug is joining your Wi-Fi."
                "<br>Its light will blink slowly when it is online.</p></body></html>");
  } else {
    sendJson(200, String("{\"ok\":true,\"joining\":true,\"serial\":\"") + serialNo + "\"}");
  }
  // Let the response reach the phone, then switch radio to client mode.
  joinPending = true;
  joinAt = millis() + 1500;
}

void handleReset() {
  if (!authorized()) return sendJson(401, "{\"ok\":false,\"error\":\"token\"}");
  sendJson(200, "{\"ok\":true}");
  restartPending = true;  // forgetWifi after response
  restartAt = millis() + 500;
}

void handleRoot() {
  String s = String(
      "<!DOCTYPE html><html><head><meta charset='utf-8'>"
      "<meta name='viewport' content='width=device-width,initial-scale=1'>"
      "<title>AALE Plug</title><style>"
      "body{font-family:sans-serif;max-width:420px;margin:auto;padding:20px;"
      "background:#0f1115;color:#eee;text-align:center}"
      "input,button{font-size:18px;padding:12px;margin:6px 0;width:100%;"
      "box-sizing:border-box;border-radius:10px;border:0}"
      "button{background:#22a06b;color:#fff;font-weight:700}"
      ".off{background:#444}.row{display:flex;gap:10px}"
      ".hint{color:#aaa;font-size:14px}</style></head><body>"
      "<h2>AALE Plug</h2><p class='hint'>") +
      serialNo + " &middot; " + stateName() + "</p><h1>" + (powerOn ? "ON" : "OFF") +
      "</h1>" + (faultLocked() ? "<p style='color:#f66'>Fault: the plug is locked off.</p>" : "") + "<div class='row'><form method='POST' action='/v1/power' style='flex:1'>"
      "<input type='hidden' name='power' value='on'><button>ON</button></form>"
      "<form method='POST' action='/v1/power' style='flex:1'>"
      "<input type='hidden' name='power' value='off'><button class='off'>OFF"
      "</button></form></div><hr style='border-color:#333;margin:24px 0'>"
      "<h3>Connect to home Wi-Fi</h3><p class='hint'>2.4 GHz network only.</p>"
      "<form method='POST' action='/v1/setup'>"
      "<input name='ssid' placeholder='Wi-Fi name' required value='" +
      String(cfg.ssid) +
      "'><input name='password' type='password' placeholder='Wi-Fi password'>"
      "<button>Save &amp; connect</button></form>";
  if (lastError.length())
    s += "<p style='color:#f66'>Last attempt failed: " + lastError + "</p>";
  s += "</body></html>";
  server.send(200, "text/html", s);
}

void handleNotFound() {
  if (state == ST_SETUP || state == ST_AP_FALLBACK) {  // captive portal
    server.sendHeader("Location", "http://192.168.4.1/", true);
    server.send(302, "text/plain", "");
  } else {
    sendJson(404, "{\"ok\":false}");
  }
}

void startHttp() {
  const char *hdrs[] = {"X-Device-Token"};
  server.collectHeaders(hdrs, (size_t)1);
  server.on("/", HTTP_GET, handleRoot);
  server.on("/v1/info", HTTP_GET, handleInfo);
  server.on("/v1/state", HTTP_GET, handleState);
  server.on("/v1/power", HTTP_POST, [] {
    bool form = server.hasArg("power") && !server.arg("plain").startsWith("{");
    if (form && authorized()) {
      String p = server.arg("power");
      if (!faultLocked()) setPower(p == "on", state == ST_ONLINE ? "http_lan" : "http_ap");
      server.sendHeader("Location", "/", true);
      server.send(303, "text/plain", "");
      return;
    }
    handlePower();
  });
  server.on("/v1/setup", HTTP_POST, handleSetup);
  server.on("/configure", HTTP_POST, handleSetup);  // legacy path
  server.on("/v1/reset", HTTP_POST, handleReset);
  server.onNotFound(handleNotFound);
  server.begin();
}

// ---------------------------------------------------------------- LED / button
void ledTick() {
  unsigned long t = millis();
  bool lit;
  if (faultPhase == FP_FAULT) {           // 3 blinks every 5 s
    unsigned long m = t % 5000;
    ledSet(m < 1500 && (m % 500) < 200);
    return;
  }
  if (faultPhase == FP_RECOVERING) {      // very fast flicker: 20 s countdown
    ledSet((t / 40) % 2 == 0);
    return;
  }
  switch (state) {
    case ST_SETUP:
    case ST_AP_FALLBACK: lit = (t / 100) % 2 == 0; break;            // fast
    case ST_CONNECTING: lit = (t / 500) % 2 == 0; break;             // medium
    default:
#ifdef LED_SHOWS_POWER
      if (mqtt.connected()) lit = powerOn;           // test build: LED = relay state
#else
      if (mqtt.connected()) lit = (t % 5000) < 120;                  // slow
#endif
      else { unsigned long m = t % 2000; lit = m < 120 || (m > 300 && m < 420); }
  }
  ledSet(lit);
}

unsigned long btnDownAt = 0;
bool btnLongDone = false;

void buttonTick() {
  if (BUTTON_PIN < 0) return;
  bool down = digitalRead(BUTTON_PIN) == LOW;
  unsigned long now = millis();
  if (faultLocked()) { btnDownAt = 0; return; }   // key does nothing during a fault
  if (down) {
    if (!btnDownAt) { btnDownAt = now; btnLongDone = false; }
    if (!btnLongDone && now - btnDownAt >= LONG_PRESS_MS) {
      btnLongDone = true;
      for (int i = 0; i < 6; i++) { ledSet(i % 2 == 0); delay(80); }
      forgetWifi();
    }
  } else if (btnDownAt) {
    unsigned long held = now - btnDownAt;
    btnDownAt = 0;
    if (!btnLongDone && held > 40 && held < 1500) setPower(!powerOn, "button");
  }
}

// ---------------------------------------------------------------- state machine
void stateTick() {
  unsigned long in = millis() - stateSince;
  wl_status_t ws = WiFi.status();

  switch (state) {
    case ST_SETUP:
      dns.processNextRequest();
      // A first join failed (router briefly off?): retry quietly later.
      if (WiFi.softAPgetStationNum() > 0) stateSince = millis();  // user is here
      if (hasWifi() && in > SETUP_RETRY_TIME) beginJoin(false);
      break;

    case ST_CONNECTING:
      if (ws == WL_CONNECTED) { enter(ST_ONLINE); break; }
      if (ws == WL_WRONG_PASSWORD) lastError = "wrong_password";
      else if (ws == WL_NO_SSID_AVAIL) lastError = "no_ssid";
      if (in > joinTimeout) {
        if (!lastError.length()) lastError = "timeout";
        // Fresh credentials that do not work: back to SETUP so the app can
        // read last_error and the user can retry. Saved ones: fallback AP.
        if (joinIsFirst) enter(ST_SETUP);
        else enter(ST_AP_FALLBACK);
      }
      break;

    case ST_ONLINE:
      if (ws != WL_CONNECTED) {
        mqtt.disconnect();
        joinIsFirst = false;
        joinTimeout = JOIN_TIMEOUT_BOOT;
        state = ST_CONNECTING;          // auto-reconnect is already running
        stateSince = millis();
        break;
      }
      mqttTick();
      ArduinoOTA.handle();
      break;

    case ST_AP_FALLBACK:
      dns.processNextRequest();
      // Retry the router when nobody is using the SoftAP.
      if (WiFi.softAPgetStationNum() > 0) stateSince = millis();
      if (in > FALLBACK_AP_TIME && hasWifi()) beginJoin(false);
      break;
  }
}

// Unplug/replug QUICK_BOOTS times, each within QUICK_BOOT_MS, to forget
// Wi-Fi. Works on every board; the only reset on boards without a button.
const int QB_ADDR = sizeof(Persist) + 8;
bool quickBootArmed = false;

void quickBootCheck() {
  uint8_t magic = EEPROM.read(QB_ADDR), n = EEPROM.read(QB_ADDR + 1);
  if (magic != 0xB7) n = 0;
  n++;
  if (n >= QUICK_BOOTS) {
    EEPROM.write(QB_ADDR, 0xB7); EEPROM.write(QB_ADDR + 1, 0); EEPROM.commit();
    LOGLN("quick power-cycles: forgetting Wi-Fi");
    cfg.ssid[0] = 0; cfg.pass[0] = 0;
    saveCfg();
    return;
  }
  EEPROM.write(QB_ADDR, 0xB7); EEPROM.write(QB_ADDR + 1, n); EEPROM.commit();
  quickBootArmed = true;
}

void quickBootTick() {
  if (quickBootArmed && millis() > QUICK_BOOT_MS) {
    quickBootArmed = false;
    EEPROM.write(QB_ADDR + 1, 0); EEPROM.commit();
  }
}

// ---------------------------------------------------------------- setup/loop
void setup() {
#ifndef NO_SERIAL
  Serial.begin(115200);
#endif
  pinMode(RELAY_PIN, OUTPUT);
  if (FAULT_PIN >= 0) pinMode(FAULT_PIN, INPUT_PULLUP);
  pinMode(LED_PIN, OUTPUT);
  if (BUTTON_PIN >= 0) pinMode(BUTTON_PIN, INPUT_PULLUP);
  ledSet(false);

  char buf[24];
  snprintf(buf, sizeof(buf), "SP%08X", ESP.getChipId());
  serialNo = buf;
  snprintf(buf, sizeof(buf), "SmartPlug-%04X", ESP.getChipId() & 0xFFFF);
  apName = buf;

  EEPROM.begin(sizeof(Persist) + 16);
  loadCfg();
  quickBootCheck();
  powerOn = cfg.power == 1;
  // Fault already present at start-up: keep the relay off from the first moment.
  if (FAULT_PIN >= 0 && digitalRead(FAULT_PIN) == LOW) {
    faultPin = faultRaw = true;
    faultPinSince = millis();
    enterFault();
  } else {
    relayWrite(powerOn);
  }

  WiFi.persistent(false);       // our EEPROM is the only source of truth
  WiFi.setSleepMode(WIFI_NONE_SLEEP);
  WiFi.hostname(apName);

  String host = apName;
  host.toLowerCase();
  ArduinoOTA.setHostname(host.c_str());
  ArduinoOTA.setPassword(OTA_PASS);
  ArduinoOTA.begin(false);

  watchDisconnects();
  startHttp();
  if (hasWifi()) beginJoin(false);
  else enter(ST_SETUP);
  LOGF("\nAALE plug %s fw %s state %s\n", serialNo.c_str(), FW_VERSION,
       stateName());
}

void loop() {
  server.handleClient();
  stateTick();
  buttonTick();
  faultTick();
  quickBootTick();
  ledTick();

  if (joinPending && (long)(millis() - joinAt) >= 0) {
    joinPending = false;
    beginJoin(true);
  }
  if (restartPending && (long)(millis() - restartAt) >= 0) {
    restartPending = false;
    forgetWifi();
  }
  delay(2);
}
