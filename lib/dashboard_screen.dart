import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'live_graph_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();

  void logout() async {
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Garden'),
        centerTitle: true,
        backgroundColor: Colors.teal[100],
        actions: [
          IconButton(
            icon: const Icon(Icons.show_chart, color: Colors.teal),
            tooltip: "Lihat Graf",
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (c) => const LiveGraphScreen()));
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.red),
            onPressed: logout,
          )
        ],
      ),
      body: StreamBuilder(
        stream: _dbRef.onValue,
        builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Error DB'));
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
            return const Center(child: Text('Tiada Data. Pastikan ESP32 ON.'));
          }

          final data = Map<dynamic, dynamic>.from(snapshot.data!.snapshot.value as Map<dynamic, dynamic>);
          final controlData = data['Control'] ?? {};
          final sensorData = data['Sensor'] ?? {};
          final relayData = data['Relay'] ?? {};

          bool isAutoMode = controlData['autoMode'] ?? true;
          bool isRaining = sensorData['isRaining'] ?? false;
          String distance = (sensorData['distance'] ?? 0).toString();
          String soil = (sensorData['soilMoisture'] ?? 0).toString();
          String ph = (sensorData['phValue'] ?? 0.0).toStringAsFixed(2);
          bool r1Cmd = relayData['relay1'] ?? false;
          bool r2Cmd = relayData['relay2'] ?? false;
          bool r3Cmd = relayData['relay3'] ?? false;

          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              Text("Hi, ${user?.email?.split('@')[0]}",
                  style: TextStyle(color: Colors.grey[600], fontStyle: FontStyle.italic), textAlign: TextAlign.center),
              const SizedBox(height: 10),

              // Mode Card
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                color: isAutoMode ? Colors.green[100] : Colors.orange[100],
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Sistem Mode", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          Text(isAutoMode ? "AUTOMATIK" : "MANUAL",
                              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold,
                                  color: isAutoMode ? Colors.green[800] : Colors.deepOrange)),
                        ],
                      ),
                      Switch(
                        value: isAutoMode,
                        activeColor: Colors.green,
                        onChanged: (val) { _dbRef.child('Control/autoMode').set(val); },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Sensor Grid
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                children: [
                  _buildSensorCard("Cuaca", isRaining ? "Hujan" : "Cerah", isRaining ? Icons.cloudy_snowing : Icons.wb_sunny, isRaining ? Colors.blue : Colors.orangeAccent),
                  _buildSensorCard("Jarak Air", "$distance cm", Icons.water_drop, Colors.cyan),
                  _buildSensorCard("Kelembapan", "$soil %", Icons.grass, Colors.brown),
                  _buildSensorCard("pH Tanah", ph, Icons.science, Colors.purple),
                ],
              ),
              const SizedBox(height: 20),

              // Relay Controls
              if (isAutoMode)
                Container(
                  padding: const EdgeInsets.all(8),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(8)),
                  child: const Text("Tukar ke MANUAL untuk kawal relay.", style: TextStyle(fontSize: 12, color: Colors.grey), textAlign: TextAlign.center),
                ),
              _buildRelaySwitch(title: "Relay 1 (Atap)", value: r1Cmd, isAuto: isAutoMode, dbPath: 'Relay/relay1', icon: Icons.umbrella),
              _buildRelaySwitch(title: "Relay 2 (Pam pH)", value: r2Cmd, isAuto: isAutoMode, dbPath: 'Relay/relay2', icon: Icons.local_pharmacy),
              _buildRelaySwitch(title: "Relay 3 (Pam Tanah)", value: r3Cmd, isAuto: isAutoMode, dbPath: 'Relay/relay3', icon: Icons.water_drop_rounded),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSensorCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 35, color: color),
          const SizedBox(height: 8),
          Text(title, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildRelaySwitch({required String title, required bool value, required bool isAuto, required String dbPath, required IconData icon}) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: value ? Colors.green[100] : Colors.grey[200], child: Icon(icon, color: value ? Colors.green : Colors.grey)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        subtitle: Text(value ? "ON" : "OFF", style: TextStyle(color: value ? Colors.green : Colors.red, fontWeight: FontWeight.bold)),
        trailing: Switch(
          value: value,
          onChanged: isAuto ? null : (val) { _dbRef.child(dbPath).set(val); },
          activeColor: Colors.green,
        ),
      ),
    );
  }
}