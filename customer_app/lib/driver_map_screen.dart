import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class DriverMapScreen extends StatefulWidget {
  final double pickupLat;
  final double pickupLng;
  final String customerName;

  const DriverMapScreen({
    super.key,
    required this.pickupLat,
    required this.pickupLng,
    required this.customerName,
  });

  @override
  State<DriverMapScreen> createState() => _DriverMapScreenState();
}

class _DriverMapScreenState extends State<DriverMapScreen> {
  // هنبدأ من نقطة قريبة من العميل عشان نحاكي السائق
  late LatLng _driverLocation;
  late LatLng _customerLocation;
  List<LatLng> _routePoints = [];
  String _etaText = '--';
  String _distanceText = '--';
  
  Timer? _simulationTimer;
  bool _isSimulating = false;

  @override
  void initState() {
    super.initState();
    _customerLocation = LatLng(widget.pickupLat, widget.pickupLng);
    // بنخلي السائق يبدأ بعيد عن العميل شوية عشان يبان الخط
    _driverLocation = LatLng(widget.pickupLat - 0.01, widget.pickupLng - 0.01);
    
    _getRoute();
  }

  @override
  void dispose() {
    _simulationTimer?.cancel();
    super.dispose();
  }

  // جلب الخط والبيانات من OSRM
  Future<void> _getRoute() async {
    try {
      final url = 'http://router.project-osrm.org/route/v1/driving/${_driverLocation.longitude},${_driverLocation.latitude};${_customerLocation.longitude},${_customerLocation.latitude}?overview=full&geometries=geojson';
      final response = await http.get(Uri.parse(url));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final coordinates = data['routes'][0]['geometry']['coordinates'] as List;
        List<LatLng> points = coordinates.map((coord) => LatLng(coord[1], coord[0])).toList();
        
        final double durationInSeconds = data['routes'][0]['duration'];
        final double distanceInMeters = data['routes'][0]['distance'];

        final int mins = (durationInSeconds / 60).ceil();
        final String km = (distanceInMeters / 1000).toStringAsFixed(1);

        setState(() {
          _routePoints = points;
          _etaText = '$mins mins';
          _distanceText = '$km km';
        });
      }
    } catch (e) {
      print("Error loading route: $e");
    }
  }

  // محاكاة حركة السائق (عشان تشوف العربية ماشية على الخط)
  void _startSimulation() {
    if (_routePoints.isEmpty) return;
    
    setState(() => _isSimulating = true);
    int currentIndex = 0;

    _simulationTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (currentIndex < _routePoints.length - 1) {
        currentIndex++;
        setState(() {
          _driverLocation = _routePoints[currentIndex]; // بنحرك العربية
        });
      } else {
        // وصلنا للعميل
        timer.cancel();
        setState(() => _isSimulating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Arrived at customer location!'), backgroundColor: Colors.green),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0a192f),
      appBar: AppBar(
        title: Text('Navigate to ${widget.customerName}', style: const TextStyle(color: Color(0xFF64ffda))),
        backgroundColor: const Color(0xFF172a45),
        iconTheme: const IconThemeData(color: Color(0xFF64ffda)),
      ),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: _driverLocation,
              initialZoom: 14.5,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.customer_app',
              ),
              
              // الخط الأزرق (مسار السير)
              if (_routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      strokeWidth: 6.0,
                      color: Colors.blueAccent, 
                    ),
                  ],
                ),

              MarkerLayer(
                markers: [
                  // دبوس العميل (الوجهة)
                  Marker(
                    point: _customerLocation,
                    width: 40,
                    height: 40,
                    child: const Icon(Icons.person_pin_circle, color: Colors.green, size: 40),
                  ),
                  // دبوس السائق (العربية اللي بتتحرك)
                  Marker(
                    point: _driverLocation,
                    width: 50,
                    height: 50,
                    child: const Icon(Icons.local_taxi, color: Colors.orangeAccent, size: 50),
                  ),
                ],
              ),
            ],
          ),

          // كارت الملاحة السفلي (زي جوجل ماب)
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF172a45),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 15, offset: const Offset(0, -5))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          const Text('Time', style: TextStyle(color: Colors.white70, fontSize: 14)),
                          Text(_etaText, style: const TextStyle(color: Color(0xFF64ffda), fontSize: 22, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      Container(height: 40, width: 1, color: Colors.white24),
                      Column(
                        children: [
                          const Text('Distance', style: TextStyle(color: Colors.white70, fontSize: 14)),
                          Text(_distanceText, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  
                  // زرار المحاكاة عشان تشوف العربية ماشية
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isSimulating ? Colors.grey : Colors.green,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: _isSimulating ? null : _startSimulation,
                      icon: Icon(_isSimulating ? Icons.hourglass_top : Icons.navigation, color: Colors.white),
                      label: Text(
                        _isSimulating ? 'Driving to Customer...' : 'Start Navigation (Simulate)', 
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}