const mongoose = require("mongoose");

const deviceTokenSchema = new mongoose.Schema({
  deviceId: { type: String, required: true, index: true },
  fcmToken: { type: String, required: true, unique: true },
  platform: { type: String, default: "android" },
  updatedAt: { type: Date, default: Date.now },
});

module.exports = mongoose.model("DeviceToken", deviceTokenSchema);