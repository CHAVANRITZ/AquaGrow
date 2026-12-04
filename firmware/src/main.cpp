// #include <Arduino.h>
// #include <WiFi.h>
// #include <HTTPClient.h>
// #include <ArduinoJson.h>
// #include <DHT.h>
// #include <Preferences.h>
// #include <WebServer.h>

//     // ======= AquaGrow - NO HARDCODED WIFI =======
//     String SERVER_URL = "http://192.168.1.8:5000"; // Can be changed from portal
// String DEVICE_ID = "AG-002";
// const char *AP_NAME = "AquaGrow-AG-002";
// const char *AP_PASS = "12345678"; // To connect to ESP32 AP from mobile
// // ============================================

// #define DHT_PIN 4
// #define SOIL_PIN 34
// #define WATER_PIN 35
// #define RELAY_PIN 23
// #define RESET_BTN 0 // BOOT button - Hold 5 sec to reset WiFi
// #define DHTTYPE DHT11
// #define LED_PIN 2 // Built-in blue LED
// DHT dht(DHT_PIN, DHTTYPE);

// Preferences prefs;
// WebServer server(80);

// bool pumpState = false;
// int threshold = 30;
// bool autoMode = true;
// float lastTemp = 0, lastHum = 0;
// int lastSoil = 0, lastWater = 0;
// unsigned long btnPressStart = 0;
// bool apMode = false;

// void saveConfig()
// {
//   prefs.begin("aquagrow", false);
//   prefs.putString("server", SERVER_URL);
//   prefs.putString("device", DEVICE_ID);
//   prefs.end();
// }

// void loadConfig()
// {
//   prefs.begin("aquagrow", true);
//   SERVER_URL = prefs.getString("server", SERVER_URL);
//   DEVICE_ID = prefs.getString("device", DEVICE_ID);
//   prefs.end();
// }

// // ---- Connect to saved WiFi, if fails -> Start AP Mode ----
// void connectToSavedWiFi()
// {
//   prefs.begin("aquagrow", true);
//   String ssid = prefs.getString("wifi_ssid", "");
//   String pass = prefs.getString("wifi_pass", "");
//   prefs.end();

//   if (ssid == "")
//   {
//     apMode = true;
//     return;
//   }

//   WiFi.mode(WIFI_STA);
//   WiFi.begin(ssid.c_str(), pass.c_str());
//   Serial.printf("Connecting to WiFi: %s ...\n", ssid.c_str());
//   int tries = 0;
//   while (WiFi.status() != WL_CONNECTED && tries < 30)
//   {
//     delay(500);
//     Serial.print(".");
//     tries++;
//   }
//   if (WiFi.status() == WL_CONNECTED)
//   {
//     apMode = false;
//     Serial.println("\nWiFi Connected! IP: " + WiFi.localIP().toString());
//   }
//   else
//   {
//     Serial.println("\nWiFi Failed - Starting AP Mode");
//     apMode = true;
//   }
// }

// void startAPMode()
// {
//   apMode = true;
//   WiFi.mode(WIFI_AP);
//   WiFi.softAP(AP_NAME, AP_PASS);
//   Serial.println("AP Mode: Connect to " + String(AP_NAME));
//   Serial.println("AP IP: " + WiFi.softAPIP().toString());
// }

// // ---- API for App: GET /scan -> List of nearby WiFi networks ----
// void handleScan()
// {
//   server.sendHeader("Access-Control-Allow-Origin", "*");
//   int n = WiFi.scanNetworks();
//   String json = "{\"success\":true,\"networks\":[";
//   for (int i = 0; i < n; i++)
//   {
//     if (i > 0)
//       json += ",";
//     json += "{\"ssid\":\"" + WiFi.SSID(i) + "\",\"rssi\":" + String(WiFi.RSSI(i)) + "}";
//   }
//   json += "]}";
//   server.send(200, "application/json", json);
// }

// // ---- API for App: POST /config -> Save WiFi from App ----
// void handleConfig()
// {
//   server.sendHeader("Access-Control-Allow-Origin", "*");
//   String ssid = server.arg("ssid");
//   String pass = server.arg("password");
//   // Also support JSON body
//   if (ssid == "" && server.hasArg("plain"))
//   {
//     JsonDocument doc;
//     deserializeJson(doc, server.arg("plain"));
//     ssid = doc["ssid"] | "";
//     pass = doc["password"] | "";
//   }
//   if (ssid == "")
//   {
//     server.send(400, "application/json", "{\"success\":false,\"message\":\"SSID required\"}");
//     return;
//   }

//   prefs.begin("aquagrow", false);
//   prefs.putString("wifi_ssid", ssid);
//   prefs.putString("wifi_pass", pass);
//   prefs.end();

//   Serial.printf("WiFi Saved from App: %s\n", ssid.c_str());
//   server.send(200, "application/json", "{\"success\":true,\"message\":\"WiFi saved. Restarting...\"}");
//   delay(1000);
//   ESP.restart();
// }

// void handleRoot()
// {
//   String html = "<h1>AquaGrow " + DEVICE_ID + "</h1>";
//   html += "<p>Soil: " + String(lastSoil) + "% | Temp: " + String(lastTemp) + "C | Hum: " + String(lastHum) + "% | Water: " + String(lastWater) + "%</p>";
//   html += "<p>Pump: " + String(pumpState ? "ON" : "OFF") + " | Mode: " + String(autoMode ? "AUTO" : "MANUAL") + "</p>";
//   html += "<p>WiFi: " + WiFi.SSID() + " | IP: " + WiFi.localIP().toString() + "</p>";
//   html += "<p>Server: " + SERVER_URL + "</p>";
//   html += "<a href='/resetwifi'><button>Change WiFi</button></a>";
//   html += "<p><small>To change WiFi, hold BOOT button for 5 seconds</small></p>";
//   server.send(200, "text/html", html);
// }

// void handleResetWifi()
// {
//   server.send(200, "text/html", "<h1>WiFi Reset... Connect to AquaGrow-AG-002</h1>");
//   delay(1000);
//   prefs.begin("aquagrow", false);
//   prefs.remove("wifi_ssid");
//   prefs.remove("wifi_pass");
//   prefs.end();
//   ESP.restart();
// }

// void setPump(bool on, const char *reason)
// {
//   if (pumpState == on)
//     return;
//   pumpState = on;
//   digitalWrite(RELAY_PIN, on ? LOW : HIGH);
//   if (WiFi.status() != WL_CONNECTED)
//     return;
//   HTTPClient http;
//   http.begin(SERVER_URL + "/api/v1/devices/" + DEVICE_ID + "/pump");
//   http.addHeader("Content-Type", "application/json");
//   JsonDocument doc;
//   doc["action"] = on ? "ON" : "OFF";
//   doc["mode"] = autoMode ? "AUTOMATIC" : "MANUAL";
//   doc["reason"] = reason;
//   String body;
//   serializeJson(doc, body);
//   int code = http.POST(body);
//   Serial.printf("Pump Report: %s -> HTTP %d\n", on ? "ON" : "OFF", code);
//   http.end();
// }

// void setup()
// {
//   Serial.begin(115200);
//   dht.begin();
//   pinMode(RELAY_PIN, OUTPUT);
//   digitalWrite(RELAY_PIN, HIGH);
//   pinMode(RESET_BTN, INPUT_PULLUP);
//   pinMode(LED_PIN, OUTPUT);
//   digitalWrite(LED_PIN, LOW);
//   loadConfig();
//   connectToSavedWiFi();
//   if (apMode)
//     startAPMode();

//   server.on("/", handleRoot);
//   server.on("/resetwifi", handleResetWifi);
//   server.on("/scan", HTTP_GET, handleScan);
//   server.on("/config", HTTP_POST, handleConfig);
//   server.on("/config", HTTP_OPTIONS, []()
//             { server.sendHeader("Access-Control-Allow-Origin","*"); server.send(200,"text/plain",""); });
//   server.begin();
//   Serial.println("Web Server Started");
// }

// void loop()
// {
//   server.handleClient();

//   // BOOT button 5 sec -> WiFi reset
//   if (digitalRead(RESET_BTN) == LOW)
//   {
//     if (btnPressStart == 0)
//       btnPressStart = millis();
//     if (millis() - btnPressStart > 5000)
//     {
//       Serial.println("Resetting WiFi...");
//       prefs.begin("aquagrow", false);
//       prefs.remove("wifi_ssid");
//       prefs.remove("wifi_pass");
//       prefs.end();
//       ESP.restart();
//     }
//   }
//   else
//     btnPressStart = 0;

//   if (apMode || WiFi.status() != WL_CONNECTED)
//   {
//     delay(500);
//     return;
//   }

//   float temp = dht.readTemperature();
//   float hum = dht.readHumidity();
//   int soilRaw = analogRead(SOIL_PIN);
//   int soil = constrain(map(soilRaw, 4095, 1400, 0, 100), 0, 100);
//   int waterRaw = analogRead(WATER_PIN);
//   int water = constrain(map(waterRaw, 0, 2500, 0, 100), 0, 100);
//   if (isnan(temp) || isnan(hum))
//   {
//     Serial.println("DHT Fail!");
//     delay(2000);
//     return;
//   }

//   lastTemp = temp;
//   lastHum = hum;
//   lastSoil = soil;
//   lastWater = water;

//   {
//     HTTPClient http;
//     http.begin(SERVER_URL + "/api/v1/devices/" + DEVICE_ID + "/readings");
//     http.addHeader("Content-Type", "application/json");
//     JsonDocument doc;
//     doc["soilMoisture"] = soil;
//     doc["temperature"] = temp;
//     doc["humidity"] = hum;
//     doc["waterLevel"] = water;
//     String body;
//     serializeJson(doc, body);
//     int code = http.POST(body);
//     Serial.printf("Sensor POST: %d | Soil:%d%% Temp:%.1f Hum:%.1f Water:%d%%\n", code, soil, temp, hum, water);
//     http.end();
//   }
//   {
//     HTTPClient http;
//     http.begin(SERVER_URL + "/api/v1/devices/" + DEVICE_ID + "/settings");
//     int code = http.GET();
//     if (code == 200)
//     {
//       JsonDocument doc;
//       deserializeJson(doc, http.getString());
//       autoMode = doc["data"]["autoMode"] | true;
//       threshold = doc["data"]["soilMoistureThreshold"] | 30;
//     }
//     http.end();
//   }
//   if (autoMode)
//   {
//     if (soil < threshold && water > 10)
//       setPump(true, "Soil dry - Auto");
//     else if (soil >= threshold || water <= 10)
//       setPump(false, "Soil wet / Tank empty - Auto");
//   }
//   else
//   {
//     HTTPClient http;
//     http.begin(SERVER_URL + "/api/v1/devices/" + DEVICE_ID + "/pump");
//     int code = http.GET();
//     if (code == 200)
//     {
//       JsonDocument doc;
//       deserializeJson(doc, http.getString());
//       String status = doc["data"]["pumpStatus"] | "OFF";
//       setPump(status == "ON", "Manual from App");
//     }
//     http.end();
//   }
//   delay(5000);
// }
#include <Arduino.h>
#include <WiFi.h>
#include <HTTPClient.h>
#include <ArduinoJson.h>
#include <DHT.h>
#include <WebServer.h>

// ======= AquaGrow - HARDCODED WIFI =======
const char *WIFI_SSID = "Airtel_Exilance Software";
const char *WIFI_PASS = "Exilance@7890$";

String SERVER_URL = "http://192.168.1.8:5000";
String DEVICE_ID = "AG-002";
// =========================================

#define DHT_PIN 4
#define SOIL_PIN 34
#define WATER_PIN 35
#define RELAY_PIN 25
#define DHTTYPE DHT11
#define LED_PIN 2 // Built-in blue LED
DHT dht(DHT_PIN, DHTTYPE);

WebServer server(80);

bool pumpState = false;
int threshold = 30;
bool autoMode = true;
float lastTemp = 0, lastHum = 0;
int lastSoil = 0, lastWater = 0;

void connectToWiFi()
{
  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASS);
  Serial.printf("Connecting to WiFi: %s ", WIFI_SSID);

  while (WiFi.status() != WL_CONNECTED)
  {
    delay(500);
    Serial.print(".");
  }

  digitalWrite(LED_PIN, HIGH);
  Serial.println("\nWiFi Connected! IP: " + WiFi.localIP().toString());
}

void handleRoot()
{
  String html = "<h1>AquaGrow " + DEVICE_ID + "</h1>";
  html += "<p>Soil: " + String(lastSoil) + "% | Temp: " + String(lastTemp) + "C | Hum: " + String(lastHum) + "% | Water: " + String(lastWater) + "%</p>";
  html += "<p>Pump: " + String(pumpState ? "ON" : "OFF") + " | Mode: " + String(autoMode ? "AUTO" : "MANUAL") + "</p>";
  html += "<p>WiFi: " + WiFi.SSID() + " | IP: " + WiFi.localIP().toString() + "</p>";
  html += "<p>Server: " + SERVER_URL + "</p>";
  server.send(200, "text/html", html);
}

void setPump(bool on, const char *reason)
{
  if (pumpState == on)
    return;
  pumpState = on;
  digitalWrite(RELAY_PIN, on ? LOW : HIGH);

  if (WiFi.status() != WL_CONNECTED)
    return;

  HTTPClient http;
  http.begin(SERVER_URL + "/api/v1/devices/" + DEVICE_ID + "/pump");
  http.addHeader("Content-Type", "application/json");

  JsonDocument doc;
  doc["action"] = on ? "ON" : "OFF";
  doc["mode"] = autoMode ? "AUTOMATIC" : "MANUAL";
  doc["reason"] = reason;

  String body;
  serializeJson(doc, body);
  int code = http.POST(body);
  Serial.printf("Pump Report: %s -> HTTP %d\n", on ? "ON" : "OFF", code);
  http.end();
}

void setup()
{
  Serial.begin(115200);
  dht.begin();

  pinMode(RELAY_PIN, OUTPUT);
  digitalWrite(RELAY_PIN, HIGH); // Relay OFF (Active-LOW)

  pinMode(LED_PIN, OUTPUT);
  digitalWrite(LED_PIN, LOW);

  connectToWiFi();

  server.on("/", handleRoot);
  server.begin();
  Serial.println("Web Server Started");
}

void loop()
{
  server.handleClient();

  if (WiFi.status() != WL_CONNECTED)
  {
    digitalWrite(LED_PIN, LOW);
    Serial.println("WiFi disconnected. Reconnecting...");
    connectToWiFi();
  }

  float temp = dht.readTemperature();
  float hum = dht.readHumidity();

  int soilRaw = analogRead(SOIL_PIN);
  // Note: For resistive HW-080 sensor, swap 4095 and 1400 if dry/wet percentages are inverted
  int soil = constrain(map(soilRaw, 4095, 1400, 0, 100), 0, 100);

  int waterRaw = analogRead(WATER_PIN);
  int water = constrain(map(waterRaw, 0, 2500, 0, 100), 0, 100);

  if (isnan(temp) || isnan(hum))
  {
    Serial.println("DHT Fail!");
    delay(2000);
    return;
  }

  lastTemp = temp;
  lastHum = hum;
  lastSoil = soil;
  lastWater = water;

  {
    HTTPClient http;
    http.begin(SERVER_URL + "/api/v1/devices/" + DEVICE_ID + "/readings");
    http.addHeader("Content-Type", "application/json");

    JsonDocument doc;
    doc["soilMoisture"] = soil;
    doc["temperature"] = temp;
    doc["humidity"] = hum;
    doc["waterLevel"] = water;

    String body;
    serializeJson(doc, body);
    int code = http.POST(body);
    Serial.printf("Sensor POST: %d | Soil:%d%% Temp:%.1f Hum:%.1f Water:%d%%\n", code, soil, temp, hum, water);
    http.end();
  }

  {
    HTTPClient http;
    http.begin(SERVER_URL + "/api/v1/devices/" + DEVICE_ID + "/settings");
    int code = http.GET();
    if (code == 200)
    {
      JsonDocument doc;
      deserializeJson(doc, http.getString());
      autoMode = doc["data"]["autoMode"] | true;
      threshold = doc["data"]["soilMoistureThreshold"] | 30;
    }
    http.end();
  }

  if (autoMode)
  {
    if (soil < threshold && water > 10)
      setPump(true, "Soil dry - Auto");
    else if (soil >= threshold || water <= 10)
      setPump(false, "Soil wet / Tank empty - Auto");
  }
  else
  {
    HTTPClient http;
    http.begin(SERVER_URL + "/api/v1/devices/" + DEVICE_ID + "/pump");
    int code = http.GET();
    if (code == 200)
    {
      JsonDocument doc;
      deserializeJson(doc, http.getString());
      String status = doc["data"]["pumpStatus"] | "OFF";
      setPump(status == "ON", "Manual from App");
    }
    http.end();
  }

  delay(5000);
}