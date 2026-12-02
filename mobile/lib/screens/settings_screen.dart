import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../services/api_service.dart';
import 'wifi_setup_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _serverCtrl = TextEditingController();
  List<Map<String, dynamic>> devices = [];
  String? selectedDeviceId;
  bool isLoadingDevices = true;
  String? devicesError;

  @override void initState() {
    super.initState();
    _serverCtrl.text = ApiConfig.baseUrl;
    selectedDeviceId = ApiConfig.deviceId;
    loadDevices();
  }

  Future<void> loadDevices() async {
    setState(() { isLoadingDevices = true; devicesError = null; });
    try {
      final list = await ApiService.getDevices();
      setState(() {
        devices = list;
        isLoadingDevices = false;
        if (selectedDeviceId != null && !list.any((d) => d['deviceId'] == selectedDeviceId)) {
          devices.insert(0, {'deviceId': selectedDeviceId, 'name': selectedDeviceId, 'status': 'unknown', 'location': ''});
        }
      });
    } catch (e) {
      setState(() { isLoadingDevices = false; devicesError = e.toString(); });
    }
  }

  @override Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Connection Settings'), backgroundColor: const Color(0xFF1B5E20), foregroundColor: Colors.white),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Server URL', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextField(controller: _serverCtrl, decoration: const InputDecoration(hintText: 'http://10.0.2.2:5000', border: OutlineInputBorder())),
          const SizedBox(height: 6),
          const Text('Emulator: 10.0.2.2  |  Real Phone: Laptop IP (run ipconfig)', style: TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 24),
          Row(children: [
            const Expanded(child: Text('Select Device', style: TextStyle(fontWeight: FontWeight.bold))),
            IconButton(onPressed: loadDevices, icon: const Icon(Icons.refresh, size: 20), tooltip: 'Refresh devices'),
          ]),
          const SizedBox(height: 8),
          if (isLoadingDevices)
            const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
          else if (devicesError != null)
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8)), child: Text('Could not load devices: $devicesError', style: const TextStyle(color: Colors.red, fontSize: 12)))
          else
            DropdownButtonFormField<String>(
              value: selectedDeviceId, isExpanded: true,
              decoration: const InputDecoration(border: OutlineInputBorder(), prefixIcon: Icon(Icons.devices)),
              hint: const Text('Select a device'),
              items: devices.map((d) {
                final id = d['deviceId'].toString();
                final name = (d['name'] ?? id).toString();
                final loc = (d['location'] ?? '').toString();
                final online = d['status'] == 'online';
                return DropdownMenuItem<String>(value: id, child: Row(children: [Icon(Icons.circle, size: 10, color: online ? Colors.green : Colors.grey), const SizedBox(width: 8), Expanded(child: Text('$name ($id)${loc.isNotEmpty ? ' - $loc' : ''}', overflow: TextOverflow.ellipsis))]));
              }).toList(),
              onChanged: (v) => setState(() => selectedDeviceId = v),
            ),
          const SizedBox(height: 8),
          Text('${devices.length} device(s) found', style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: selectedDeviceId == null ? null : () async {
            await ApiConfig.save(serverUrl: _serverCtrl.text, deviceId: selectedDeviceId!);
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Connected to $selectedDeviceId')));
            Navigator.pop(context, true);
          }, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B5E20), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)), child: const Text('Connect'))),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 12),
          Card(
            elevation: 0, color: Colors.orange.shade50,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.orange.shade200)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [Icon(Icons.wifi, color: Colors.orange), SizedBox(width: 8), Text('ESP32 WiFi Setup', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15))]),
                const SizedBox(height: 8),
                const Text('Connect your ESP32 to a new WiFi network.', style: TextStyle(color: Colors.grey, fontSize: 13)),
                const SizedBox(height: 12),
                SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WifiSetupScreen())), icon: const Icon(Icons.arrow_forward), label: const Text('Setup ESP32 WiFi'))),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
