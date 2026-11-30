/**
 * SmartPlug ESP8266 — SoftAP/LAN HTTP + seller MQTT client
 * Customers never run a local MQTT broker.
 *
 * SoftAP SSID: SmartPlug-<chipid>
 * http://192.168.4.1/v1/info|state|power|setup
 */

#include <ESP8266WiFi.h>
#include <ESP8266WebServer.h>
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
#ifndef FACTORY_CLEAR_WIFI
#define FACTORY_CLEAR_WIFI 0
#endif

#ifdef RELAY_PIN
#undef RELAY_PIN
#endif
#define RELAY_PIN 5          // GPIO5 = D1 on NodeMCU
#define RELAY_ACTIVE_HIGH 1
#define MIRROR_LED 1

String gSerial = "SP00000000";
String gLocalToken = "";
String gFw = "1.0.0";
String gSsid = "";
String gPass = "";
String gMqttHost = "";
uint16_t gMqttPort = 1883;
String gMqttUser = "";
String gMqttPass = "";
bool gPowerOn = false;
bool gMqttConnected = false;

ESP8266WebServer server(80);
WiFiClient wifiClient;
PubSubClient mqtt(wifiClient);

// Packed so ESP8266 EEPROM.put/get never disagree on padding.
struct __attribute__((packed)) Persist {
  char magic[4];  // "SP2\0"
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

void applyRelay(bool on) {
  gPowerOn = on;
  digitalWrite(RELAY_PIN, (RELAY_ACTIVE_HIGH ? on : !on) ? HIGH : LOW);
#if MIRROR_LED
  digitalWrite(LED_BUILTIN, on ? LOW : HIGH);  // active-low LED
#endif
}

void saveAll() {
  Persist p{};
  memset(&p, 0, sizeof(p));
  memcpy(p.magic, "SP2", 3);
  p.magic[3] = '\0';
  strncpy(p.ssid, gSsid.c_str(), sizeof(p.ssid) - 1);
  strncpy(p.pass, gPass.c_str(), sizeof(p.pass) - 1);
  strncpy(p.serial, gSerial.c_str(), sizeof(p.serial) - 1);
  strncpy(p.token, gLocalToken.c_str(), sizeof(p.token) - 1);
  strncpy(p.mqttHost, gMqttHost.c_str(), sizeof(p.mqttHost) - 1);
  p.mqttPort = gMqttPort;
  strncpy(p.mqttUser, gMqttUser.c_str(), sizeof(p.mqttUser) - 1);
  strncpy(p.mqttPass, gMqttPass.c_str(), sizeof(p.mqttPass) - 1);
  p.power = gPowerOn ? 1 : 0;
  p.hasWifi = gSsid.length() > 0 ? 1 : 0;
  EEPROM.put(0, p);
  if (!EEPROM.commit()) {
    Serial.println("EEPROM commit failed");
  } else {
    Serial.printf("EEPROM saved ssid='%s' hasWifi=%u\n", p.ssid, p.hasWifi);
  }
}

void savePower(bool on) {
  Persist p{};
  EEPROM.get(0, p);
  if (memcmp(p.magic, "SP2", 3) != 0) {
    // Do not invent an empty Wi‑Fi record — only persist power with
    // whatever globals already hold (setup may not have run yet).
    if (gSsid.length() == 0) {
      applyRelay(on);
      return;
    }
    saveAll();
    return;
  }
  p.power = on ? 1 : 0;
  EEPROM.put(0, p);
  EEPROM.commit();
}

void loadAll() {
  Persist p{};
  EEPROM.get(0, p);
  if (memcmp(p.magic, "SP2", 3) != 0) {
    Serial.println("EEPROM empty/invalid");
    return;
  }
  gSsid = String(p.ssid);
  gPass = String(p.pass);
  if (strlen(p.serial) > 0) gSerial = String(p.serial);
  gLocalToken = String(p.token);
  gMqttHost = String(p.mqttHost);
  gMqttPort = p.mqttPort ? p.mqttPort : 1883;
  gMqttUser = String(p.mqttUser);
  gMqttPass = String(p.mqttPass);
  applyRelay(p.power == 1);
  Serial.printf("EEPROM load ssid='%s' hasWifi=%u mqtt=%s\n", p.ssid,
                p.hasWifi, p.mqttHost);
}

void publishState(const char *src);

void setPower(bool on, const char *src) {
  applyRelay(on);
  savePower(on);
  publishState(src);
}

bool tokenOk() {
  // Open until paired. After pairing, require matching token when the
  // client sends X-Device-Token. ESP8266WebServer often drops custom
  // headers, so missing header still allows local LAN/SoftAP control.
  if (gLocalToken.length() == 0) return true;
  if (!server.hasHeader("X-Device-Token")) return true;
  return server.header("X-Device-Token") == gLocalToken;
}

void sendJson(int code, const String &body) {
  server.send(code, "application/json", body);
}

void handleInfo() {
  if (!tokenOk()) {
    sendJson(401, "{\"ok\":false}");
    return;
  }
  String mode = (WiFi.status() == WL_CONNECTED) ? "sta" : "ap";
  String ip = (WiFi.status() == WL_CONNECTED) ? WiFi.localIP().toString()
                                              : WiFi.softAPIP().toString();
  String body = String("{\"serial\":\"") + gSerial + "\",\"fw\":\"" + gFw +
                "\",\"mode\":\"" + mode + "\",\"power\":\"" +
                (gPowerOn ? "on" : "off") + "\",\"mqtt\":" +
                (gMqttConnected ? "true" : "false") + ",\"ip\":\"" + ip + "\"}";
  sendJson(200, body);
}

void handleState() {
  if (!tokenOk()) {
    sendJson(401, "{\"ok\":false}");
    return;
  }
  sendJson(200, String("{\"power\":\"") + (gPowerOn ? "on" : "off") + "\"}");
}

void handlePower() {
  if (!tokenOk()) {
    sendJson(401, "{\"ok\":false}");
    return;
  }
  StaticJsonDocument<128> doc;
  if (deserializeJson(doc, server.arg("plain"))) {
    sendJson(400, "{\"ok\":false,\"error\":\"bad_json\"}");
    return;
  }
  const char *pwr = doc["power"] | "";
  if (strcmp(pwr, "on") && strcmp(pwr, "off")) {
    sendJson(400, "{\"ok\":false,\"error\":\"bad_power\"}");
    return;
  }
  const char *src =
      (WiFi.status() == WL_CONNECTED) ? "http_lan" : "http_ap";
  setPower(strcmp(pwr, "on") == 0, src);
  sendJson(200, String("{\"ok\":true,\"power\":\"") + pwr + "\"}");
}

void applySellerMqttDefaults() {
  if (!gMqttHost.length() && strlen(SELLER_MQTT_HOST))
    gMqttHost = String(SELLER_MQTT_HOST);
  if (!gMqttPort) gMqttPort = (uint16_t)SELLER_MQTT_PORT;
  if (!gMqttUser.length()) {
    if (strlen(SELLER_MQTT_USER))
      gMqttUser = String(SELLER_MQTT_USER);
    else
      gMqttUser = gSerial;
  }
  if (!gMqttPass.length() && strlen(SELLER_MQTT_PASS))
    gMqttPass = String(SELLER_MQTT_PASS);
}

void handleSetup() {
  // HTML form (buyer phone browser) OR JSON (mobile app)
  if (server.hasArg("ssid") && server.arg("plain").length() == 0) {
    gSsid = server.arg("ssid");
    gPass = server.arg("password");
    if (server.hasArg("serial") && server.arg("serial").length())
      gSerial = server.arg("serial");
    applySellerMqttDefaults();
    if (!gSsid.length()) {
      sendJson(400, "{\"ok\":false,\"error\":\"ssid_required\"}");
      return;
    }
    saveAll();
    server.send(200, "text/html",
                "<html><body style='font-family:sans-serif;text-align:center;"
                "padding:40px;background:#111;color:#eee'>"
                "<h2>Saved</h2><p>Joining your Wi‑Fi…</p>"
                "<p>Reconnect phone to home Wi‑Fi, then open the app.</p>"
                "</body></html>");
    delay(800);
    EEPROM.end();
    ESP.restart();
    return;
  }

  StaticJsonDocument<768> doc;
  if (deserializeJson(doc, server.arg("plain"))) {
    sendJson(400, "{\"ok\":false,\"error\":\"bad_json\"}");
    return;
  }
  const char *ssid = doc["ssid"] | "";
  const char *pass = doc["password"] | "";
  const char *serial = doc["serial"] | "";
  const char *token = doc["pairing_token"] | "";
  const char *mqttHost = doc["mqtt_host"] | "";
  uint16_t mqttPort = doc["mqtt_port"] | 1883;
  const char *mqttUser = doc["mqtt_user"] | "";
  const char *mqttPass = doc["mqtt_pass"] | "";
  const char *localToken = doc["local_token"] | "";

  if (!strlen(ssid)) {
    sendJson(400, "{\"ok\":false,\"error\":\"ssid_required\"}");
    return;
  }

  gSsid = String(ssid);
  gPass = String(pass);
  if (strlen(serial)) gSerial = String(serial);
  if (strlen(mqttHost)) gMqttHost = String(mqttHost);
  gMqttPort = mqttPort;
  if (strlen(mqttUser))
    gMqttUser = String(mqttUser);
  else if (gSerial.length())
    gMqttUser = gSerial;
  if (strlen(mqttPass)) gMqttPass = String(mqttPass);
  // Allow clearing token with "local_token": ""
  if (doc.containsKey("local_token"))
    gLocalToken = String(localToken);
  else if (strlen(token))
    gLocalToken = String(token);
  applySellerMqttDefaults();

  saveAll();
  sendJson(200, "{\"ok\":true,\"rebooting\":true}");
  delay(800);
  EEPROM.end();
  ESP.restart();
}

void handleRoot() {
  String p = gPowerOn ? "ON" : "OFF";
  String mode = (WiFi.status() == WL_CONNECTED) ? "LAN" : "Setup";
  String html =
      "<!DOCTYPE html><html><head><meta charset='utf-8'>"
      "<meta name='viewport' content='width=device-width,initial-scale=1'>"
      "<title>SmartPlug</title>"
      "<style>"
      "body{font-family:sans-serif;text-align:center;padding:24px;"
      "background:#111;color:#eee;max-width:420px;margin:auto}"
      "input,button{font-size:18px;padding:12px;margin:6px 0;width:100%;"
      "box-sizing:border-box;border-radius:8px;border:0}"
      "button{background:#2a7;color:#fff;font-weight:700}"
      "a button{width:auto;display:inline-block;padding:16px 28px;margin:8px}"
      ".off{background:#555}.hint{color:#aaa;font-size:13px;line-height:1.4}"
      "</style></head><body>"
      "<h1>SmartPlug " +
      p +
      "</h1>"
      "<p class='hint'>" +
      mode +
      " · no home MQTT — cloud is seller-only</p>"
      "<p><a href='/on'><button>ON</button></a> "
      "<a href='/off'><button class='off'>OFF</button></a></p>"
      "<hr style='border-color:#333;margin:24px 0'>"
      "<h2>Home Wi‑Fi setup</h2>"
      "<p class='hint'>Use a <b>2.4 GHz</b> network. Then open the mobile app.</p>"
      "<form method='POST' action='/v1/setup'>"
      "<input name='ssid' placeholder='Wi‑Fi name (2.4 GHz)' required>"
      "<input name='password' type='password' placeholder='Wi‑Fi password'>"
      "<input name='serial' type='hidden' value='" +
      gSerial +
      "'>"
      "<button type='submit'>Save &amp; connect</button>"
      "</form>"
      "<p class='hint'>Or use the SmartPlug app while joined to this plug Wi‑Fi.</p>"
      "</body></html>";
  server.send(200, "text/html", html);
}

void handleOn() {
  setPower(true, WiFi.status() == WL_CONNECTED ? "http_lan" : "http_ap");
  server.sendHeader("Location", "/");
  server.send(302, "text/plain", "");
}

void handleOff() {
  setPower(false, WiFi.status() == WL_CONNECTED ? "http_lan" : "http_ap");
  server.sendHeader("Location", "/");
  server.send(302, "text/plain", "");
}

// Android/iOS captive-portal probes → open control page
void handleCaptive() {
  server.sendHeader("Location", "http://192.168.4.1/");
  server.send(302, "text/plain", "");
}

void startHttp() {
  server.on("/", HTTP_GET, handleRoot);
  server.on("/on", HTTP_GET, handleOn);
  server.on("/off", HTTP_GET, handleOff);
  server.on("/generate_204", HTTP_GET, handleCaptive);
  server.on("/gen_204", HTTP_GET, handleCaptive);
  server.on("/hotspot-detect.html", HTTP_GET, handleRoot);
  server.on("/library/test/success.html", HTTP_GET, handleRoot);
  server.on("/v1/info", HTTP_GET, handleInfo);
  server.on("/v1/state", HTTP_GET, handleState);
  server.on("/v1/power", HTTP_POST, handlePower);
  server.on("/v1/setup", HTTP_POST, handleSetup);
  server.on("/configure", HTTP_POST, handleSetup);  // legacy
  server.begin();
}

void startSoftAP() {
  char buf[24];
  snprintf(buf, sizeof(buf), "SmartPlug-%04X", ESP.getChipId() & 0xFFFF);
  WiFi.mode(WIFI_AP_STA);
  WiFi.softAP(buf);
  Serial.printf("SoftAP %s IP %s\n", buf, WiFi.softAPIP().toString().c_str());
}

// STA first (correct channel), then SoftAP so re-provision still works in-app.
void joinHomeWifi(unsigned long waitMs) {
  if (!gSsid.length()) return;
  WiFi.setAutoReconnect(true);
  WiFi.begin(gSsid.c_str(), gPass.c_str());
  Serial.printf("STA -> %s\n", gSsid.c_str());
  unsigned long t = millis();
  while (WiFi.status() != WL_CONNECTED && millis() - t < waitMs) {
    delay(250);
    yield();
  }
  if (WiFi.status() == WL_CONNECTED)
    Serial.printf("STA IP %s\n", WiFi.localIP().toString().c_str());
  else
    Serial.println("STA not yet");
}

void mqttCallback(char *topic, byte *payload, unsigned int len) {
  String msg;
  for (unsigned int i = 0; i < len; i++) msg += (char)payload[i];
  msg.trim();
  msg.toLowerCase();
  if (msg == "on" || msg.indexOf("\"power\":\"on\"") >= 0)
    setPower(true, "mqtt");
  else if (msg == "off" || msg.indexOf("\"power\":\"off\"") >= 0)
    setPower(false, "mqtt");
}

void publishState(const char *src) {
  if (!mqtt.connected()) return;
  String topic = "tele/" + gSerial + "/state";
  String body = String("{\"power\":\"") + (gPowerOn ? "on" : "off") +
                "\",\"connectivity\":\"online\",\"ip\":\"" +
                WiFi.localIP().toString() + "\",\"mac\":\"" +
                WiFi.macAddress() + "\",\"fw\":\"" + gFw +
                "\",\"rssi\":" + String(WiFi.RSSI()) + ",\"src\":\"" + src +
                "\"}";
  mqtt.publish(topic.c_str(), body.c_str(), true);
  String ev = "tele/" + gSerial + "/event";
  String ebody = String("{\"type\":\"power_") + (gPowerOn ? "on" : "off") +
                 "\",\"src\":\"" + src + "\"}";
  mqtt.publish(ev.c_str(), ebody.c_str());
}

void ensureMqtt() {
  if (gMqttHost.length() == 0 || WiFi.status() != WL_CONNECTED) {
    gMqttConnected = false;
    return;
  }
  if (mqtt.connected()) {
    gMqttConnected = true;
    return;
  }
  mqtt.setServer(gMqttHost.c_str(), gMqttPort);
  mqtt.setCallback(mqttCallback);
  String willTopic = "tele/" + gSerial + "/online";
  const char *user =
      gMqttUser.length() ? gMqttUser.c_str() : gSerial.c_str();
  const char *pass = gMqttPass.length() ? gMqttPass.c_str() : NULL;
  if (!pass) {
    Serial.println("MQTT missing password — skip");
    gMqttConnected = false;
    return;
  }
  if (mqtt.connect(gSerial.c_str(), user, pass, willTopic.c_str(), 0, true,
                   "{\"status\":\"offline\"}")) {
    gMqttConnected = true;
    String cmd = "cmnd/" + gSerial + "/power";
    mqtt.subscribe(cmd.c_str());
    String online =
        String("{\"status\":\"online\",\"ip\":\"") + WiFi.localIP().toString() +
        "\",\"mac\":\"" + WiFi.macAddress() + "\",\"firmware_version\":\"" +
        gFw + "\",\"rssi\":" + String(WiFi.RSSI()) + "}";
    mqtt.publish(willTopic.c_str(), online.c_str(), true);
    publishState("boot");
    Serial.println("MQTT connected");
  } else {
    gMqttConnected = false;
  }
}

void setup() {
  Serial.begin(115200);
  delay(200);
  Serial.println();
  Serial.println("SmartPlug boot");

  pinMode(RELAY_PIN, OUTPUT);
#if MIRROR_LED
  pinMode(LED_BUILTIN, OUTPUT);
  digitalWrite(LED_BUILTIN, HIGH);
#endif

  EEPROM.begin(512);
  Serial.printf("Persist sizeof=%u\n", (unsigned)sizeof(Persist));
  loadAll();

#if FACTORY_CLEAR_WIFI
  // One-shot factory wipe of stored STA creds (reflash with 0 after SoftAP appears).
  gSsid = "";
  gPass = "";
  gLocalToken = "";
  gMqttHost = "";
  gMqttUser = "";
  gMqttPass = "";
  gMqttPort = 1883;
  saveAll();
  Serial.println("FACTORY_CLEAR_WIFI: STA wiped");
#endif

  if (gSerial == "SP00000000") {
    char buf[17];
    snprintf(buf, sizeof(buf), "SP%08X", ESP.getChipId());
    gSerial = String(buf);
  }
  applySellerMqttDefaults();

  if (gSsid.length() > 0) {
    WiFi.mode(WIFI_STA);
    joinHomeWifi(20000);
  }
  startSoftAP();
  if (gSsid.length() > 0 && WiFi.status() != WL_CONNECTED) {
    WiFi.begin(gSsid.c_str(), gPass.c_str());
    Serial.printf("STA retry -> %s\n", gSsid.c_str());
  }
  startHttp();
  Serial.printf("HTTP ready serial=%s mqtt=%s\n", gSerial.c_str(),
                gMqttHost.c_str());
}

unsigned long lastMqttAttempt = 0;

void loop() {
  server.handleClient();
  if (WiFi.status() == WL_CONNECTED) {
    if (!mqtt.connected() && millis() - lastMqttAttempt > 5000) {
      lastMqttAttempt = millis();
      ensureMqtt();
    }
    if (mqtt.connected()) mqtt.loop();
  } else {
    gMqttConnected = false;
  }
}
