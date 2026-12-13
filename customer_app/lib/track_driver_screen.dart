import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class TrackDriverScreen extends StatefulWidget {
  final String token;
  final String orderId;
  final double pickupLat;
  final double pickupLng;

  const TrackDriverScreen({super.key, required this.token, required this.orderId, required this.pickupLat, required this.pickupLng});

  @override
  State<TrackDriverScreen> createState() => _TrackDriverScreenState();
}

class _TrackDriverScreenState extends State<TrackDriverScreen> {
  LatLng? _driverLocation;
  List<LatLng> _routePoints = [];
  Timer? _timer;

  String _etaText = 'Calculating...';
  String _distanceText = '--';

  @override
  void initState() {
    super.initState();
    _driverLocation = LatLng(widget.pickupLat, widget.pickupLng); 
    fetchDriverLocation(); 
    _timer = Timer.periodic(const Duration(seconds: 5), (timer) => fetchDriverLocation()); 
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> fetchDriverLocation() async {
    try {
      final response = await http.get(
        Uri.parse('http://localhost:3000/orders'), 
        headers: {'Authorization': 'Bearer ${widget.token}'},
      );
      if (response.statusCode == 200) {
        final orders = jsonDecode(response.body) as List;
        final order = orders.firstWhere((o) => o['id'] == widget.orderId, orElse: () => null);
        
        if (order != null && order['provider'] != null && order['provider']['currentLat'] != null) {
          final newLat = order['provider']['currentLat'];
          final newLng = order['provider']['currentLng'];
          
          setState(() {
            _driverLocation = LatLng(newLat, newLng);
          });

          getRoute(_driverLocation!, LatLng(widget.pickupLat, widget.pickupLng));
        }
      }
    } catch (e) {}
  }

  Future<void> getRoute(LatLng start, LatLng end) async {
    try {
      final url = 'http://router.project-osrm.org/route/v1/driving/${start.longitude},${start.latitude};${end.longitude},${end.latitude}?overview=full&geometries=geojson';
      
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        final coordinates = data['routes'][0]['geometry']['coordinates'] as List;
        List<LatLng> points = coordinates.map((coord) => LatLng(coord[1], coord[0])).toList();
        
        final double durationInSeconds = data['routes'][0]['duration'];
        final double distanceInMeters = data['routes'][0]['distance'];

        final int totalMinutes = (durationInSeconds / 60).ceil();
        final String km = (distanceInMeters / 1000).toStringAsFixed(1);

        // هنا السحر: تنسيق الوقت
        String formattedEta;
        if (totalMinutes < 60) {
          formattedEta = '$totalMinutes mins';
        } else {
          final int hours = totalMinutes ~/ 60;
          final int remainingMinutes = totalMinutes % 60;
          if (remainingMinutes == 0) {
            formattedEta = '$hours hr';
          } else {
            formattedEta = '$hours hr $remainingMinutes mins';
          }
        }
        
        setState(() {
          _routePoints = points;
          _etaText = formattedEta;
          _distanceText = '$km km';
        });
      }
    } catch (e) {
      print("Error loading route: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final LatLng pickup = LatLng(widget.pickupLat, widget.pickupLng);

    return Scaffold(
      backgroundColor: const Color(0xFF0a192f),
      appBar: AppBar(
        title: const Text('Track Driver', style: TextStyle(color: Color(0xFF64ffda))),
        backgroundColor: const Color(0xFF172a45),
        iconTheme: const IconThemeData(color: Color(0xFF64ffda)),
      ),
      body: _driverLocation == null
          ? const Center(child: Text('Waiting for driver location...', style: TextStyle(color: Colors.white)))
          : Stack(
              children: [
                FlutterMap(
                  options: MapOptions(
                    initialCenter: _driverLocation!,
                    initialZoom: 14.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.customer_app',
                    ),
                    
                    if (_routePoints.isNotEmpty)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: _routePoints,
                            strokeWidth: 5.0,
                            color: Colors.blueAccent, 
                          ),
                        ],
                      ),

                    MarkerLayer(
                      markers: [
                        Marker(
                          point: pickup,
                          width: 40,
                          height: 40,
                          child: const Icon(Icons.person_pin_circle, color: Colors.green, size: 40),
                        ),
                        Marker(
                          point: _driverLocation!,
                          width: 40,
                          height: 40,
                          child: const Icon(Icons.local_taxi, color: Colors.orangeAccent, size: 40),
                        ),
                      ],
                    ),
                  ],
                ),

                // كارت الوقت والمسافة
                Positioned(
                  top: 20,
                  left: 20,
                  right: 20,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF172a45).withOpacity(0.95),
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Driver arriving in', style: TextStyle(color: Colors.white70, fontSize: 14)),
                            Text(_etaText, style: const TextStyle(color: Color(0xFF64ffda), fontSize: 24, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        Container(
                          height: 40,
                          width: 1,
                          color: Colors.white24,
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Distance', style: TextStyle(color: Colors.white70, fontSize: 14)),
                            Text(_distanceText, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                          ],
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