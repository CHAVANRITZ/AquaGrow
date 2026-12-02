import pathlib
p = pathlib.Path("src/main.cpp")
t = p.read_text(encoding="utf-8")

# 1. LED pin define add karo (top pe)
if "#define LED_PIN 2" not in t:
    t = t.replace("#define DHTTYPE DHT11", "#define DHTTYPE DHT11\n#define LED_PIN 2 // Built-in blue LED")

# 2. setup() me LED pin init
if "pinMode(LED_PIN" not in t:
    t = t.replace("pinMode(RESET_BTN, INPUT_PULLUP);", "pinMode(RESET_BTN, INPUT_PULLUP);\n  pinMode(LED_PIN, OUTPUT);\n  digitalWrite(LED_PIN, LOW);")

# 3. startAPMode me LED blink 5 times
old_ap = "void startAPMode() {\n  apMode = true;\n  WiFi.mode(WIFI_AP);\n  WiFi.softAP(AP_NAME, AP_PASS);"
new_ap = "void startAPMode() {\n  apMode = true;\n  WiFi.mode(WIFI_AP);\n  WiFi.softAP(AP_NAME, AP_PASS);\n  // Blink blue LED 5 times to show AP mode\n  for(int i=0;i<5;i++){ digitalWrite(LED_PIN,HIGH); delay(200); digitalWrite(LED_PIN,LOW); delay(200); }\n  digitalWrite(LED_PIN, HIGH); // Keep ON in AP mode"
if old_ap in t:
    t = t.replace(old_ap, new_ap)

# 4. loop me button press pe LED feedback + serial print
old_btn = '    if (millis() - btnPressStart > 5000) {\n      Serial.println("Resetting WiFi...");'
new_btn = '    if (millis() - btnPressStart > 5000) {\n      Serial.println("Resetting WiFi...");\n      for(int i=0;i<10;i++){ digitalWrite(LED_PIN,HIGH); delay(100); digitalWrite(LED_PIN,LOW); delay(100); }'
if old_btn in t:
    t = t.replace(old_btn, new_btn)

# 5. loop me button dabate waqt serial dot print karo taaki pata chale detect ho raha hai
old_check = "  if (digitalRead(RESET_BTN) == LOW) {\n    if (btnPressStart == 0) btnPressStart = millis();"
new_check = "  if (digitalRead(RESET_BTN) == LOW) {\n    if (btnPressStart == 0) { btnPressStart = millis(); Serial.println(\"Button pressed, hold 5 sec...\"); }"
if old_check in t:
    t = t.replace(old_check, new_check)

p.write_text(t, encoding="utf-8")
print("DONE - LED feedback added")
