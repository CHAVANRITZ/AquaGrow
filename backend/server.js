const app = require("./app");
const connectDB = require("./config/db");
const config = require("./config/env");

const startServer = async () => {
    try {
        await connectDB();
// 🔔 Offline check - har 5 min me check karo
const { checkOfflineDevices } = require("./services/notificationService");
setInterval(() => {
  checkOfflineDevices().catch(e => console.log("Offline check:", e.message));
}, 5 * 60 * 1000);
        app.listen(config.PORT, () => {
            console.log(
                `AquaGrow Server running on port ${config.PORT}`
            );
        });
    } catch (error) {
        console.error("Server startup failed:", error.message);
        process.exit(1);
    }
};

startServer();