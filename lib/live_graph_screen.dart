import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:fl_chart/fl_chart.dart';

class LiveGraphScreen extends StatefulWidget {
  const LiveGraphScreen({super.key});

  @override
  State<LiveGraphScreen> createState() => _LiveGraphScreenState();
}

class _LiveGraphScreenState extends State<LiveGraphScreen> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref('Sensor');


  List<FlSpot> soilPoints = [];
  List<FlSpot> phPoints = [];
  double xValue = 0;

  @override
  void initState() {
    super.initState();
    _dbRef.onValue.listen((event) {
      if (mounted && event.snapshot.value != null) {
        final data = Map<dynamic, dynamic>.from(event.snapshot.value as Map);

        double soil = double.tryParse(data['soilMoisture'].toString()) ?? 0;
        double ph = double.tryParse(data['phValue'].toString()) ?? 0;

        setState(() {
          soilPoints.add(FlSpot(xValue, soil));
          phPoints.add(FlSpot(xValue, ph));
          xValue++;

          if (soilPoints.length > 20) {
            soilPoints.removeAt(0);
            phPoints.removeAt(0);
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Graf Masa Nyata"),
        backgroundColor: Colors.teal[100],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            const Text("Graf Kelembapan Tanah (%)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            _buildChartContainer(soilPoints, Colors.brown, 100),

            const SizedBox(height: 30),

            const Text("Graf pH Tanah", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            _buildChartContainer(phPoints, Colors.purple, 14),
          ],
        ),
      ),
    );
  }

  Widget _buildChartContainer(List<FlSpot> points, Color color, double maxY) {
    return Container(
      height: 250,
      padding: const EdgeInsets.only(right: 20, top: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.2), blurRadius: 5)],
      ),
      child: points.isEmpty
          ? const Center(child: Text("Menunggu data dari sensor..."))
          : LineChart(
        LineChartData(
          minY: 0,
          maxY: maxY,
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          titlesData: const FlTitlesData(
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40)),
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: true, border: Border.all(color: Colors.grey[300]!)),
          lineBarsData: [
            LineChartBarData(
              spots: points,
              isCurved: true,
              color: color,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(show: true, color: color.withOpacity(0.2)),
            ),
          ],
        ),
      ),
    );
  }
}