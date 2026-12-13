import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart'; // ضفنا مكتبة الـ GPS
import 'driver_map_screen.dart';
import 'driver_earnings_screen.dart';

class DriverScreen extends StatefulWidget {
  final String token;
  const DriverScreen({super.key, required this.token});

  @override
  State<DriverScreen> createState() => _DriverScreenState();
}

class _DriverScreenState extends State<DriverScreen> {
  List<dynamic> pendingOrders = [];
  List<dynamic> activeOrders = [];
  bool isLoading = true;
  bool isOnline = true;

  // متغيرات التتبع الحقيقي
  Timer? _locationTimer;
  bool _isTracking = false;

  @override
  void initState() {
    super.initState();
    fetchAllOrders();
  }

  @override
  void dispose() {
    _locationTimer?.cancel(); // بنوقف المؤقت لما نقفل الشاشة
    super.dispose();
  }

  Future<void> fetchAllOrders() async {
    setState(() => isLoading = true);
    try {
      final pendingRes = await http.get(Uri.parse('http://localhost:3000/providers/pending-orders'), headers: {'Authorization': 'Bearer ${widget.token}'});
      final activeRes = await http.get(Uri.parse('http://localhost:3000/providers/active-orders'), headers: {'Authorization': 'Bearer ${widget.token}'});

      if (pendingRes.statusCode == 200 && activeRes.statusCode == 200) {
        setState(() {
          pendingOrders = jsonDecode(pendingRes.body);
          activeOrders = jsonDecode(activeRes.body);
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> acceptOrder(String orderId) async {
    try {
      final response = await http.patch(Uri.parse('http://localhost:3000/providers/accept/$orderId'), headers: {'Authorization': 'Bearer ${widget.token}'});
      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Order Accepted!'), backgroundColor: Colors.blue));
        fetchAllOrders();
      }
    } catch (e) {}
  }

  Future<void> completeOrder(String orderId) async {
    _locationTimer?.cancel(); // بنوقف التتبع لما نخلص
    _isTracking = false;
    
    try {
      final response = await http.patch(Uri.parse('http://localhost:3000/providers/complete/$orderId'), headers: {'Authorization': 'Bearer ${widget.token}'});
      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Job Completed!'), backgroundColor: Colors.green));
        fetchAllOrders();
      }
    } catch (e) {}
  }

  // دالة بتقرأ الـ GPS الحقيقي وتبعته للسيرفر
  Future<void> _sendLocationToServer() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      if (permission == LocationPermission.deniedForever) return;

      Position position = await Geolocator.getCurrentPosition();
      
      await http.patch(
        Uri.parse('http://localhost:3000/providers/location'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer ${widget.token}'},
        body: jsonEncode({'lat': position.latitude, 'lng': position.longitude}),
      );
    } catch (e) {
      print('Error getting location: $e');
    }
  }

  // تشغيل التتبع المباشر
  void startTrip() {
    setState(() => _isTracking = true);
    _sendLocationToServer(); // بنبعت أول إحداثية فوراً
    // بنبعت الإحداثيات كل 5 ثواني
    _locationTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      _sendLocationToServer();
    });
    
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Live Tracking Started! Location updating every 5s.'), backgroundColor: Colors.orange));
  }

  Widget buildOrderCard(dynamic order, bool isActive) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(color: const Color(0xFF172a45), borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: isActive ? Colors.green.withOpacity(0.2) : Colors.orangeAccent.withOpacity(0.2), borderRadius: BorderRadius.circular(15)), child: Icon(Icons.location_on, color: isActive ? Colors.green : Colors.orangeAccent, size: 30)),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order['service']?['name'] ?? 'Service', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 5),
                      Text('Customer: ${order['customer']?['name']}', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                      const SizedBox(height: 5),
                      Text('Price: QAR ${order['totalPrice'] != null ? double.parse(order['totalPrice'].toString()).toStringAsFixed(2) : '0.00'}', style: const TextStyle(color: Color(0xFF64ffda), fontSize: 16, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                IconButton(icon: const Icon(Icons.map, color: Color(0xFF64ffda), size: 30), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => DriverMapScreen(pickupLat: order['pickupLat'], pickupLng: order['pickupLng'], customerName: order['customer']?['name'] ?? 'Customer')))),
              ],
            ),
          ),
          Row(
            children: [
              if (isActive)
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isTracking ? Colors.grey : Colors.orange, // بيبقى رمادي لو شغال
                      padding: const EdgeInsets.symmetric(vertical: 15), 
                      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.only(bottomLeft: Radius.circular(20)))
                    ),
                    onPressed: _isTracking ? null : startTrip,
                    child: Text(_isTracking ? 'Tracking Active...' : 'Start Trip', style: const TextStyle(color: Color(0xFF0a192f), fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: isActive ? Colors.green : const Color(0xFF64ffda), padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.only(bottomRight: Radius.circular(20), bottomLeft: Radius.circular(isActive ? 0 : 20)))),
                  onPressed: () => isActive ? completeOrder(order['id']) : acceptOrder(order['id']),
                  child: Text(isActive ? 'Complete Job' : 'Accept Order', style: const TextStyle(color: Color(0xFF0a192f), fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFF0a192f),
        appBar: AppBar(
          title: const Text('Driver Dashboard', style: TextStyle(color: Color(0xFF64ffda), fontWeight: FontWeight.bold)),
          backgroundColor: const Color(0xFF172a45),
          iconTheme: const IconThemeData(color: Color(0xFF64ffda)),
          actions: [
            Row(children: [Text(isOnline ? 'Online' : 'Offline', style: TextStyle(color: isOnline ? Colors.green : Colors.redAccent, fontWeight: FontWeight.bold)), Switch(value: isOnline, activeColor: Colors.green, inactiveThumbColor: Colors.redAccent, onChanged: (val) => setState(() => isOnline = val))]),
          ],
          bottom: const TabBar(indicatorColor: Color(0xFF64ffda), labelColor: Color(0xFF64ffda), unselectedLabelColor: Colors.white54, tabs: [Tab(text: 'Available'), Tab(text: 'My Jobs'), Tab(text: 'Earnings')]),
        ),
        body: !isOnline 
            ? const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.pause_circle_filled, size: 80, color: Colors.redAccent), SizedBox(height: 20), Text('You are currently offline.', style: TextStyle(color: Colors.white, fontSize: 18)), Text('Turn on the switch to receive orders.', style: TextStyle(color: Colors.white54))]))
            : isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF64ffda)))
                : TabBarView(
                    children: [
                      pendingOrders.isEmpty ? const Center(child: Text('No pending orders.', style: TextStyle(color: Colors.white70))) : ListView.builder(padding: const EdgeInsets.all(16), itemCount: pendingOrders.length, itemBuilder: (context, index) => buildOrderCard(pendingOrders[index], false)),
                      activeOrders.isEmpty ? const Center(child: Text('No active jobs.', style: TextStyle(color: Colors.white70))) : ListView.builder(padding: const EdgeInsets.all(16), itemCount: activeOrders.length, itemBuilder: (context, index) => buildOrderCard(activeOrders[index], true)),
                      DriverEarningsScreen(token: widget.token),
                    ],
                  ),
      ),
    );
  }
}