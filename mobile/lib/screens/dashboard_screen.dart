import 'dart:async';

import 'package:flutter/material.dart';
import 'settings_screen.dart';
import '../services/api_service.dart';
import 'sensor_history_screen.dart';
import 'pump_history_screen.dart';
import 'irrigation_settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? dashboard;
  bool isLoading = true;
  bool isUpdating = false;
  String? errorMessage;
  Timer? refreshTimer;

  @override
  void initState() {
    super.initState();
    fetchDashboard();
    refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (timer) {
        if (mounted && !isUpdating) {
          fetchDashboard();
        }
      },
    );
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchDashboard() async {
    try {
      final result = await ApiService.getDashboard();
      if (!mounted) return;
      setState(() {
        dashboard = result;
        errorMessage = null;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = error.toString();
        isLoading = false;
      });
    }
  }

  Future<void> refreshDashboard() async {
    await fetchDashboard();
  }

  double getNumber(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return 0;
  }

  void showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> controlPump(String action) async {
    if (isUpdating) return;
    setState(() {
      isUpdating = true;
    });
    try {
      await ApiService.controlPump(action);
      await fetchDashboard();
      if (!mounted) return;
      if (errorMessage == null) {
        showMessage('Pump switched $action successfully');
      } else {
        showMessage(
          'Pump command sent, but dashboard refresh failed.',
          isError: true,
        );
      }
    } catch (error) {
      showMessage(
        'Pump control failed: $error',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          isUpdating = false;
        });
      }
    }
  }

  Future<void> updatePumpMode(bool autoMode) async {
    if (isUpdating) return;
    setState(() {
      isUpdating = true;
    });
    try {
      await ApiService.updateMode(autoMode);
      await fetchDashboard();
      if (!mounted) return;
      if (errorMessage == null) {
        showMessage(
          autoMode ? 'Automatic mode enabled' : 'Manual mode enabled',
        );
      } else {
        showMessage(
          'Mode updated, but dashboard refresh failed.',
          isError: true,
        );
      }
    } catch (error) {
      showMessage(
        'Mode update failed: $error',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          isUpdating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final device = dashboard?['device'] as Map<String, dynamic>? ?? {};
    final reading = dashboard?['latestReading'] as Map<String, dynamic>? ?? {};
    final settings = dashboard?['settings'] as Map<String, dynamic>? ?? {};
    final soil = getNumber(reading['soilMoisture']);
    final temperature = getNumber(reading['temperature']);
    final humidity = getNumber(reading['humidity']);
    final waterLevel = getNumber(reading['waterLevel']);
    final pumpStatus = dashboard?['pumpStatus'] ?? 'OFF';
    final autoMode = settings['autoMode'] == true;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F4),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B5E20),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.eco, size: 27),
            SizedBox(width: 10),
            Text(
              'AquaGrow',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () async {
              final changed = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
              if (changed == true) fetchDashboard();
            },
            icon: const Icon(Icons.settings),
            tooltip: 'Connection Settings',
          ),
          IconButton(
            onPressed: isUpdating ? null : fetchDashboard,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh dashboard',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: refreshDashboard,
        child: isLoading
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 250),
                  Center(child: CircularProgressIndicator()),
                  SizedBox(height: 15),
                  Center(child: Text('Loading AquaGrow data...')),
                ],
              )
            : errorMessage != null
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 130),
                      const Icon(Icons.cloud_off, size: 65, color: Colors.redAccent),
                      const SizedBox(height: 15),
                      const Text(
                        'Unable to load dashboard',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: ElevatedButton.icon(
                          onPressed: fetchDashboard,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try Again'),
                        ),
                      ),
                    ],
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildWelcomeCard(device),
                      const SizedBox(height: 20),
                      const Text(
                        'Sensor Overview',
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Color(0xFF26332A)),
                      ),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final cardWidth = (constraints.maxWidth - 12) / 2;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              SizedBox(width: cardWidth, child: _sensorCard('Soil Moisture', soil, '%', Icons.grass, const Color(0xFF2E7D32))),
                              SizedBox(width: cardWidth, child: _sensorCard('Temperature', temperature, '°C', Icons.thermostat, const Color(0xFFEF6C00))),
                              SizedBox(width: cardWidth, child: _sensorCard('Humidity', humidity, '%', Icons.water_drop, const Color(0xFF0288D1))),
                              SizedBox(width: cardWidth, child: _sensorCard('Water Level', waterLevel, '%', Icons.opacity, const Color(0xFF00838F))),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => const SensorHistoryScreen()));
                          },
                          icon: const Icon(Icons.show_chart),
                          label: const Text('View Sensor History'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF1B5E20),
                            side: const BorderSide(color: Color(0xFF1B5E20)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => const PumpHistoryScreen()));
                          },
                          icon: const Icon(Icons.history),
                          label: const Text('View Pump History'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF1B5E20),
                            side: const BorderSide(color: Color(0xFF1B5E20)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Irrigation Status',
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Color(0xFF26332A)),
                      ),
                      const SizedBox(height: 12),
                      _buildPumpCard(pumpStatus.toString(), autoMode),
                      const SizedBox(height: 20),
                      _buildSettingsCard(settings),
                      const SizedBox(height: 20),
                      const Center(
                        child: Text('AquaGrow IoT • Smart Irrigation System', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      ),
                      const SizedBox(height: 15),
                    ],
                  ),
      ),
    );
  }

  Widget _buildWelcomeCard(Map<String, dynamic> device) {
    final name = device['name'] ?? 'AquaGrow Device';
    final deviceId = device['deviceId'] ?? 'Unknown';
    final location = device['location'] ?? 'Unknown location';
    final isOnline = device['status'] == 'online';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: const Color(0xFF1B5E20), borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Welcome to', style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 4),
          Text(name.toString(), style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('$deviceId • $location', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.circle, size: 11, color: isOnline ? Colors.lightGreenAccent : Colors.redAccent),
              const SizedBox(width: 7),
              Text(isOnline ? 'Device Online' : 'Device Offline', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sensorCard(String title, double value, String unit, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(radius: 20, backgroundColor: color.withValues(alpha: 0.12), child: Icon(icon, color: color, size: 22)),
          const SizedBox(height: 15),
          Text('$value$unit', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold, color: Color(0xFF26332A))),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildPumpCard(String status, bool autoMode) {
    final isOn = status == 'ON';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 27,
                backgroundColor: isOn ? Colors.green.withValues(alpha: 0.12) : Colors.grey.withValues(alpha: 0.12),
                child: Icon(Icons.water, color: isOn ? Colors.green : Colors.grey, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Water Pump', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 5),
                    Text(isOn ? 'Currently Running' : 'Currently Stopped', style: const TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
              Text(status, style: TextStyle(color: isOn ? Colors.green : Colors.grey, fontWeight: FontWeight.bold, fontSize: 17)),
            ],
          ),
          const Divider(height: 28),
          Row(
            children: [
              const Expanded(child: Text('Automatic Mode', style: TextStyle(fontWeight: FontWeight.w600))),
              Switch(value: autoMode, activeThumbColor: const Color(0xFF1B5E20), onChanged: isUpdating ? null : updatePumpMode),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isUpdating || autoMode ? null : () => controlPump('ON'),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Pump ON'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isUpdating || autoMode ? null : () => controlPump('OFF'),
                  icon: const Icon(Icons.stop),
                  label: const Text('Pump OFF'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                ),
              ),
            ],
          ),
          if (autoMode)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text('Switch to Manual mode to control the pump.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12)),
            ),
          if (isUpdating)
            const Padding(padding: EdgeInsets.only(top: 12), child: CircularProgressIndicator()),
        ],
      ),
    );
  }

  // NEW - Professional Irrigation Settings Summary Card - Opens Separate Screen
  Widget _buildSettingsCard(Map<String, dynamic> settings) {
    final threshold = settings['soilMoistureThreshold'] ?? '--';
    final duration = settings['pumpDurationSeconds'] ?? '--';
    final interval = settings['wateringIntervalMinutes'] ?? '--';
    final autoMode = settings['autoMode'] == true;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFF1B5E20).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.tune, color: Color(0xFF1B5E20), size: 22),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Irrigation Settings', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    Text('Smart watering configuration', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: autoMode ? Colors.green.withValues(alpha: 0.1) : Colors.orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                child: Text(autoMode ? 'AUTO' : 'MANUAL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: autoMode ? Colors.green : Colors.orange)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _miniStat(Icons.water_drop, '$threshold%', 'Threshold', Colors.blue)),
              const SizedBox(width: 10),
              Expanded(child: _miniStat(Icons.timer, '${duration}s', 'Duration', Colors.orange)),
              const SizedBox(width: 10),
              Expanded(child: _miniStat(Icons.schedule, '${interval}m', 'Interval', Colors.teal)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                final changed = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => IrrigationSettingsScreen(initialSettings: settings)),
                );
                if (changed == true) fetchDashboard();
              },
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Open Irrigation Settings'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1B5E20),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(IconData icon, String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        ],
      ),
    );
  }
}