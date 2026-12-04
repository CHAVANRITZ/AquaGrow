const { admin, initialized } = require("../config/firebase");
const DeviceToken = require("../models/deviceTokenModel");

// Ek device ke saare phones ko notification bhejo
async function sendToDevice(deviceId, title, body, data = {}) {
  if (!initialized) {
    console.log(`[NOTIF SKIPPED - Firebase not setup] ${deviceId}: ${title}`);
    return { success: false, reason: "firebase-not-initialized" };
  }
  try {
    const tokens = await DeviceToken.find({ deviceId }).distinct("fcmToken");
    if (!tokens.length) {
      console.log(`[NOTIF] No tokens for ${deviceId}`);
      return { success: false, reason: "no-tokens" };
    }

    const message = {
      notification: { title, body },
      data: { ...data, deviceId: String(deviceId), click_action: "FLUTTER_NOTIFICATION_CLICK" },
      tokens,
    };

    const res = await admin.messaging().sendEachForMulticast(message);
    console.log(`[NOTIF] ${title} -> ${res.successCount}/${tokens.length} sent`);

    // Dead tokens saaf karo
    if (res.failureCount > 0) {
      const dead = [];
      res.responses.forEach((r, i) => {
        if (!r.success && (r.error?.code === "messaging/registration-token-not-registered" || r.error?.code === "messaging/invalid-registration-token")) {
          dead.push(tokens[i]);
        }
      });
      if (dead.length) await DeviceToken.deleteMany({ fcmToken: { $in: dead } });
    }
    return { success: true, sent: res.successCount };
  } catch (err) {
    console.error("[NOTIF ERROR]", err.message);
    return { success: false, reason: err.message };
  }
}

// --- Ready-made alerts ---
const notifyPumpOn = (deviceId) => sendToDevice(deviceId, "💧 Pump ON", "Irrigation started", { type: "pump_on" });
const notifyPumpOff = (deviceId) => sendToDevice(deviceId, "✅ Pump OFF", "Irrigation completed", { type: "pump_off" });
const notifySoilDry = (deviceId, moisture) => sendToDevice(deviceId, "⚠️ Soil Dry!", `Soil moisture is ${moisture}% - watering needed`, { type: "soil_dry" });
const notifyTankLow = (deviceId, level) => sendToDevice(deviceId, "🪣 Tank Low!", `Water level is ${level}% - please refill`, { type: "tank_low" });
const notifyDeviceOffline = (deviceId) => sendToDevice(deviceId, "📴 Device Offline", "No data received for 30 minutes", { type: "offline" });
// Offline check - 30 min se koi reading nahi aayi
async function checkOfflineDevices() {
  if (!initialized) return;
  const SensorReading = require("../models/SensorReading"); // <-- apne sensor model ka naam check karna
  // NOTE: Agar model ka naam alag hai to bata de, main fix kar dunga
  const devices = await DeviceToken.distinct("deviceId");
  for (const deviceId of devices) {
    const last = await SensorReading.findOne({ deviceId }).sort({ createdAt: -1 });
    if (last && Date.now() - new Date(last.createdAt).getTime() > 30 * 60 * 1000) {
      if (shouldAlertOffline(deviceId)) await notifyDeviceOffline(deviceId);
    }
  }
}
const offlineAlerted = new Set();
function shouldAlertOffline(deviceId) {
  if (offlineAlerted.has(deviceId)) return false;
  offlineAlerted.add(deviceId);
  return true;
}module.exports = { sendToDevice, notifyPumpOn, notifyPumpOff, notifySoilDry, notifyTankLow, notifyDeviceOffline, checkOfflineDevices };