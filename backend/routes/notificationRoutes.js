const express = require("express");
const router = express.Router();
const DeviceToken = require("../models/deviceTokenModel");

// Mobile se FCM token save karo
router.post("/register-token", async (req, res) => {
  try {
    const { deviceId, fcmToken, platform } = req.body;
    if (!deviceId || !fcmToken) return res.status(400).json({ success: false, message: "deviceId and fcmToken required" });

    await DeviceToken.findOneAndUpdate(
      { fcmToken },
      { deviceId, fcmToken, platform: platform || "android", updatedAt: new Date() },
      { upsert: true, new: true }
    );
    res.json({ success: true, message: "Token registered" });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

// Test notification bhejo - Postman se test karne ke liye
router.post("/test", async (req, res) => {
  const { sendToDevice } = require("../services/notificationService");
  const { deviceId } = req.body;
  const result = await sendToDevice(deviceId, "🌱 AquaGrow Test", "Push notifications are working!", { type: "test" });
  res.json({ success: true, result });
});

module.exports = router;