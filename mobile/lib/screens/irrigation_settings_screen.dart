import 'package:flutter/material.dart';
// import '../config/api_config.dart';
import '../services/api_service.dart';

class IrrigationSettingsScreen extends StatefulWidget {
  final Map<String, dynamic>? initialSettings;
  const IrrigationSettingsScreen({super.key, this.initialSettings});
  @override State<IrrigationSettingsScreen> createState() => _IrrigationSettingsScreenState();
}

class _IrrigationSettingsScreenState extends State<IrrigationSettingsScreen> {
  double threshold = 30;
  double duration = 10;
  double interval = 5;
  bool autoMode = true;
  bool isSaving = false;

  @override void initState() {
    super.initState();
    final s = widget.initialSettings;
    if (s != null) {
      threshold = (s['soilMoistureThreshold'] ?? 30).toDouble();
      duration = (s['pumpDurationSeconds'] ?? s['pumpDuration'] ?? 10).toDouble();
      interval = (s['wateringIntervalMinutes'] ?? s['wateringInterval'] ?? 5).toDouble();
      autoMode = s['autoMode'] ?? true;
    }
  }

  Widget sliderCard({required IconData icon, required String title, required String subtitle, required double value, required double min, required double max, required String unit, required ValueChanged<double> onChanged, required Color color}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 22)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)), Text(subtitle, style: TextStyle(color: Colors.grey.shade600, fontSize: 12))])),
          Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(20)), child: Text('${value.toInt()} $unit', style: TextStyle(fontWeight: FontWeight.bold, color: color))),
        ]),
        const SizedBox(height: 8),
        Slider(value: value, min: min, max: max, divisions: (max - min).toInt(), activeColor: color, onChanged: onChanged),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('${min.toInt()} $unit', style: TextStyle(color: Colors.grey.shade500, fontSize: 11)), Text('${max.toInt()} $unit', style: TextStyle(color: Colors.grey.shade500, fontSize: 11))]),
      ]),
    );
  }

  Future<void> save() async {
    setState(() => isSaving = true);
    try {
      await ApiService.updateSettings(
        soilMoistureThreshold: threshold.toInt(),
        pumpDurationSeconds: duration.toInt(),
        wateringIntervalMinutes: interval.toInt(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Irrigation settings saved!')));
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save: $e')));
    } finally { if (mounted) setState(() => isSaving = false); }
  }

  @override Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F6),
      appBar: AppBar(title: const Text('Irrigation Settings'), backgroundColor: const Color(0xFF1B5E20), foregroundColor: Colors.white, elevation: 0),
      body: SingleChildScrollView(
        child: Column(children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            decoration: const BoxDecoration(color: Color(0xFF1B5E20), borderRadius: BorderRadius.only(bottomLeft: Radius.circular(24), bottomRight: Radius.circular(24))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Expanded(child: Text('Smart Watering', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold))),
                Switch(value: autoMode, activeColor: Colors.white, activeTrackColor: Colors.green.shade300, inactiveThumbColor: Colors.white70, onChanged: (v) => setState(() => autoMode = v)),
              ]),
              Text(autoMode ? 'Automatic Mode - Pump runs automatically when soil is dry' : 'Manual Mode - You control the pump yourself', style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 13)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              sliderCard(icon: Icons.water_drop, title: 'Moisture Threshold', subtitle: 'Pump turns ON below this soil moisture', value: threshold, min: 10, max: 80, unit: '%', color: Colors.blue.shade700, onChanged: (v) => setState(() => threshold = v)),
              const SizedBox(height: 14),
              sliderCard(icon: Icons.timer, title: 'Pump Duration', subtitle: 'How long pump runs in one cycle', value: duration, min: 5, max: 60, unit: 'sec', color: Colors.orange.shade800, onChanged: (v) => setState(() => duration = v)),
              const SizedBox(height: 14),
              sliderCard(icon: Icons.schedule, title: 'Watering Interval', subtitle: 'Wait time between watering cycles', value: interval, min: 1, max: 60, unit: 'min', color: Colors.teal.shade700, onChanged: (v) => setState(() => interval = v)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blue.shade100)),
                child: Row(children: [Icon(Icons.info_outline, color: Colors.blue.shade700, size: 20), const SizedBox(width: 10), Expanded(child: Text('Example: Soil below ${threshold.toInt()}% - Pump ON for ${duration.toInt()} sec - Wait ${interval.toInt()} min - Check again.', style: TextStyle(fontSize: 12, color: Colors.blue.shade900, height: 1.4)))]),
              ),
              const SizedBox(height: 20),
              SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: isSaving ? null : save, icon: const Icon(Icons.save), label: Text(isSaving ? 'Saving...' : 'Save Settings'), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B5E20), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))))),
              const SizedBox(height: 10),
              TextButton(onPressed: () => setState(() { threshold = 30; duration = 10; interval = 5; autoMode = true; }), child: const Text('Reset to Defaults')),
            ]),
          ),
        ]),
      ),
    );
  }
}