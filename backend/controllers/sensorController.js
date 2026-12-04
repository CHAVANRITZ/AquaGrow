const sensorService = require("../services/sensorService");
const { notifySoilDry, notifyTankLow } = require("../services/notificationService");

// ⚠️ Spam rokne ke liye - ek hi alert 1 ghante me ek baar
const lastAlert = new Map(); // key = deviceId + type
const COOLDOWN_MS = 60 * 60 * 1000; // 1 hour

function shouldAlert(deviceId, type) {
  const key = `${deviceId}:${type}`;
  const last = lastAlert.get(key);
  const now = Date.now();
  if (last && now - last < COOLDOWN_MS) return false;
  lastAlert.set(key, now);
  return true;
}

// Save sensor readings
const saveSensorReading = async (req, res) => {
  try {
    const { deviceId } = req.params;
    const { soilMoisture, temperature, humidity, waterLevel } = req.body;

    if (soilMoisture === undefined || temperature === undefined || humidity === undefined || waterLevel === undefined) {
      return res.status(400).json({ success: false, message: "All sensor readings are required" });
    }

    const reading = await sensorService.saveSensorReading(deviceId, { soilMoisture, temperature, humidity, waterLevel });

    // 🔔 ALERTS - sensor data aane ke baad check karo
    // Soil dry - 30% se kam
    if (soilMoisture < 30 && shouldAlert(deviceId, "soil_dry")) {
      notifySoilDry(deviceId, soilMoisture).catch(() => {});
    }
    // Tank low - 20% se kam
    if (waterLevel < 20 && shouldAlert(deviceId, "tank_low")) {
      notifyTankLow(deviceId, waterLevel).catch(() => {});
    }
    // Normal hone pe cooldown reset - taaki dobara dry hone pe turant alert aaye
    if (soilMoisture >= 30) lastAlert.delete(`${deviceId}:soil_dry`);
    if (waterLevel >= 20) lastAlert.delete(`${deviceId}:tank_low`);

    return res.status(201).json({ success: true, message: "Sensor readings saved successfully", data: reading });

  } catch (error) {
    console.error("Save Sensor Reading Error:", error.message);
    if (error.message === "Device not found") return res.status(404).json({ success: false, message: "Device not found" });
    return res.status(500).json({ success: false, message: "Failed to save sensor readings" });
  }
};

// Get latest sensor reading
const getLatestReading = async (req, res) => {
  try {
    const { deviceId } = req.params;
    const reading = await sensorService.getLatestReading(deviceId);
    if (!reading) return res.status(404).json({ success: false, message: "No sensor readings found" });
    return res.status(200).json({ success: true, data: reading });
  } catch (error) {
    console.error("Get Latest Reading Error:", error.message);
    return res.status(500).json({ success: false, message: "Failed to fetch latest reading" });
  }
};

// Get sensor reading history
const getReadingHistory = async (req, res) => {
  try {
    const { deviceId } = req.params;
    const readings = await sensorService.getReadingHistory(deviceId);
    return res.status(200).json({ success: true, count: readings.length, data: readings });
  } catch (error) {
    return res.status(500).json({ success: false, message: "Failed to fetch sensor history" });
  }
};

module.exports = { saveSensorReading, getLatestReading, getReadingHistory };