// Absolute minimal SoftAP + page (avoid WIFI_OFF / fancy setup)
#include <ESP8266WiFi.h>
#include <ESP8266WebServer.h>

ESP8266WebServer server(80);
bool powerOn = false;

void setup() {
  Serial.begin(115200);
  delay(1000);
  pinMode(LED_BUILTIN, OUTPUT);
  digitalWrite(LED_BUILTIN, HIGH);

  char ssid[24];
  snprintf(ssid, sizeof(ssid), "SmartPlug-%04X", ESP.getChipId() & 0xFFFF);

  WiFi.mode(WIFI_AP);
  WiFi.softAP(ssid);
  delay(500);

  Serial.print("SSID=");
  Serial.println(ssid);
  Serial.print("IP=");
  Serial.println(WiFi.softAPIP());

  server.on("/", []() {
    String p = powerOn ? "ON" : "OFF";
    String html = "<html><body style='text-align:center;font-family:sans-serif;padding:40px'>";
    html += "<h1>SmartPlug " + p + "</h1>";
    html += "<p><a href='/on'><button style='font-size:28px;padding:20px'>ON</button></a> ";
    html += "<a href='/off'><button style='font-size:28px;padding:20px'>OFF</button></a></p>";
    html += "<p><a href='/v1/info'>/v1/info</a></p></body></html>";
    server.send(200, "text/html", html);
  });

  server.on("/on", []() {
    powerOn = true;
    digitalWrite(LED_BUILTIN, LOW);
    server.sendHeader("Location", "/");
    server.send(302, "text/plain", "");
  });

  server.on("/off", []() {
    powerOn = false;
    digitalWrite(LED_BUILTIN, HIGH);
    server.sendHeader("Location", "/");
    server.send(302, "text/plain", "");
  });

  server.on("/v1/info", []() {
    char b[140];
    snprintf(b, sizeof(b),
             "{\"serial\":\"SP%08X\",\"fw\":\"min\",\"mode\":\"ap\",\"power\":\"%s\",\"ip\":\"%s\"}",
             ESP.getChipId(), powerOn ? "on" : "off",
             WiFi.softAPIP().toString().c_str());
    server.send(200, "application/json", b);
  });

  server.on("/v1/power", HTTP_POST, []() {
    String body = server.arg("plain");
    if (body.indexOf("\"on\"") >= 0) {
      powerOn = true;
      digitalWrite(LED_BUILTIN, LOW);
    }
    if (body.indexOf("\"off\"") >= 0) {
      powerOn = false;
      digitalWrite(LED_BUILTIN, HIGH);
    }
    server.send(200, "application/json",
                powerOn ? "{\"ok\":true,\"power\":\"on\"}" : "{\"ok\":true,\"power\":\"off\"}");
  });

  server.begin();
  Serial.println("HTTP OK");
}

void loop() {
  server.handleClient();
  delay(1);
}
