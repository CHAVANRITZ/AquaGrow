import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class WifiSetupScreen extends StatefulWidget {
  const WifiSetupScreen({super.key});
  @override State<WifiSetupScreen> createState() => _WifiSetupScreenState();
}

class _WifiSetupScreenState extends State<WifiSetupScreen> {
  List<String> networks = [];
  String? selectedSsid;
  final passCtrl = TextEditingController();
  bool isScanning = false;
  bool isSending = false;
  bool showPass = false;
  bool manualEntry = false;
  final manualCtrl = TextEditingController();
  String? statusMsg;

  Future<void> scanWifi() async {
    setState(() { isScanning = true; statusMsg = null; });
    try {
      final res = await http.get(Uri.parse('http://192.168.4.1/scan')).timeout(const Duration(seconds: 10));
      final data = jsonDecode(res.body);
      final list = (data['networks'] as List).map((e) => e['ssid'].toString()).where((s) => s.isNotEmpty).toSet().toList();
      setState(() { networks = list; isScanning = false; });
      if (list.isEmpty) setState(() => statusMsg = 'No networks found. Move ESP32 closer to router and try again.');
    } catch (e) {
      setState(() { isScanning = false; statusMsg = 'Could not reach ESP32. Make sure you are connected to AquaGrow-AG-002 WiFi.'; });
    }
  }

  Future<void> sendWifi() async {
    final ssid = manualEntry ? manualCtrl.text.trim() : (selectedSsid ?? '');
    if (ssid.isEmpty) { setState(() => statusMsg = 'Please select or enter a WiFi network.'); return; }
    setState(() { isSending = true; statusMsg = null; });
    try {
      final res = await http.post(Uri.parse('http://192.168.4.1/config'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'ssid': ssid, 'password': passCtrl.text})).timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (res.statusCode == 200) {
        setState(() => statusMsg = 'SUCCESS: WiFi saved! ESP32 is restarting and will connect to $ssid. Reconnect your phone to your normal WiFi.');
      } else {
        setState(() => statusMsg = 'Failed (${res.statusCode}). Try again.');
      }
    } catch (e) {
      setState(() => statusMsg = 'Could not reach ESP32. Are you connected to AquaGrow-AG-002?');
    } finally { if (mounted) setState(() => isSending = false); }
  }

  Widget stepCard(int n, String title, String desc, {Widget? child}) {
    return Card(
      elevation: 0,
      color: Colors.grey.shade50,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(radius: 14, backgroundColor: const Color(0xFF1B5E20), child: Text('$n', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))),
            const SizedBox(width: 10),
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
          ]),
          const SizedBox(height: 8),
          Text(desc, style: TextStyle(color: Colors.grey.shade700, fontSize: 13, height: 1.4)),
          if (child != null) ...[const SizedBox(height: 12), child],
        ]),
      ),
    );
  }

  @override Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ESP32 WiFi Setup'), backgroundColor: const Color(0xFF1B5E20), foregroundColor: Colors.white),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(12)),
            child: const Row(children: [Icon(Icons.wifi, color: Color(0xFF1B5E20), size: 32), SizedBox(width: 12), Expanded(child: Text('Connect your ESP32 to any WiFi network', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)))]),
          ),
          const SizedBox(height: 16),
          stepCard(1, 'Put ESP32 in Setup Mode', 'Press and hold the BOOT button on ESP32 for 5 seconds until the LED starts blinking. The ESP32 will create its own WiFi hotspot.'),
          const SizedBox(height: 12),
          stepCard(2, 'Connect phone to ESP32 Hotspot', 'Go to Phone Settings > WiFi and connect to:\n\nNetwork:  AquaGrow-AG-002\nPassword:  12345678'),
          const SizedBox(height: 12),
          stepCard(3, 'Choose your WiFi network', 'Scan for nearby networks and select the one you want ESP32 to connect to.', child: Column(children: [
            SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: isScanning ? null : scanWifi, icon: const Icon(Icons.search, size: 18), label: Text(isScanning ? 'Scanning...' : 'Scan for WiFi Networks'))),
            const SizedBox(height: 12),
            if (networks.isNotEmpty)
              DropdownButtonFormField<String>(
                value: selectedSsid, isExpanded: true,
                decoration: const InputDecoration(border: OutlineInputBorder(), prefixIcon: Icon(Icons.wifi), labelText: 'Select WiFi Network'),
                items: networks.map((s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis))).toList(),
                onChanged: (v) => setState(() { selectedSsid = v; manualEntry = false; }),
              ),
            if (networks.isNotEmpty) const SizedBox(height: 8),
            TextButton(onPressed: () => setState(() => manualEntry = !manualEntry), child: Text(manualEntry ? 'Use scanned list instead' : 'WiFi not showing? Enter manually')),
            if (manualEntry)
              TextField(controller: manualCtrl, decoration: const InputDecoration(labelText: 'WiFi Name (SSID)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.wifi))),
            const SizedBox(height: 12),
            TextField(controller: passCtrl, obscureText: !showPass, decoration: InputDecoration(labelText: 'WiFi Password', border: const OutlineInputBorder(), prefixIcon: const Icon(Icons.lock), suffixIcon: IconButton(icon: Icon(showPass ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => showPass = !showPass)))),
            const SizedBox(height: 14),
            SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: isSending ? null : sendWifi, icon: const Icon(Icons.send), label: Text(isSending ? 'Sending...' : 'Send WiFi to ESP32'), style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade800, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)))),
          ])),
          if (statusMsg != null) ...[
            const SizedBox(height: 16),
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: statusMsg!.startsWith('SUCCESS') ? Colors.green.shade50 : Colors.orange.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: statusMsg!.startsWith('SUCCESS') ? Colors.green.shade200 : Colors.orange.shade200)), child: Text(statusMsg!, style: TextStyle(fontSize: 13, color: statusMsg!.startsWith('SUCCESS') ? Colors.green.shade900 : Colors.brown))),
          ],
          const SizedBox(height: 16),
          const Text('After sending, ESP32 will restart and connect to your WiFi. Reconnect your phone to your normal WiFi, then go back and select the device.', style: TextStyle(color: Colors.grey, fontSize: 12, height: 1.4)),
        ]),
      ),
    );
  }
}
