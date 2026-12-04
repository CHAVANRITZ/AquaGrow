const admin = require("firebase-admin");
const path = require("path");

let initialized = false;

try {
  const serviceAccount = require("./firebase-service-account.json");
  admin.initializeApp({
    credential: admin.cert(serviceAccount),
  });
  initialized = true;
  console.log("✅ Firebase Admin initialized");
} catch (err) {
  console.warn("⚠️ Firebase Admin NOT initialized:", err.message);
  console.warn("Add backend/config/firebase-service-account.json to enable push notifications");
}

module.exports = { admin, initialized };