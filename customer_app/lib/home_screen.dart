import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'order_screen.dart';
import 'my_orders_screen.dart';
import 'driver_screen.dart';
import 'profile_screen.dart';
import 'notifications_screen.dart'; // ضفنا شاشة الإشعارات هنا

class HomeScreen extends StatefulWidget {
  final String token;
  final String role;
  final String name; 
  const HomeScreen({super.key, required this.token, required this.role, required this.name});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0; 
  List<dynamic> services = [];
  bool isLoading = true;
  String errorMsg = '';

  @override
  void initState() {
    super.initState();
    fetchServices();
  }

  Future<void> fetchServices() async {
    setState(() {
      isLoading = true;
      errorMsg = '';
    });

    try {
      final response = await http.get(Uri.parse('http://localhost:3000/services'));
      if (response.statusCode == 200) {
        setState(() {
          services = jsonDecode(response.body);
          isLoading = false;
        });
      } else {
        setState(() {
          errorMsg = 'Failed to load services';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMsg = 'Cannot connect to the server.';
        isLoading = false;
      });
    }
  }

  IconData getIconForService(String code) {
    switch (code) {
      case 'COVERED_BREAKDOWN': return Icons.local_shipping;
      case 'BREAKDOWN': return Icons.car_repair;
      case 'BIKE_TRANSPORTATION': return Icons.two_wheeler;
      case 'CANAM_TRANSPORTATION': return Icons.directions_car;
      case 'CHARGE_BATTERY': return Icons.battery_charging_full;
      case 'CHANGE_WHEELS': return Icons.tire_repair;
      case 'PETROL_FUEL': return Icons.local_gas_station;
      case 'CAR_CARE_SHOPS': return Icons.cleaning_services;
      case 'LISTED_GARAGES': return Icons.garage;
      case 'VEHICLE_INSPECTION': return Icons.fact_check;
      case 'CHANGE_PLATES': return Icons.branding_watermark;
      default: return Icons.car_crash;
    }
  }

  // الشاشة الأولى: الخدمات
  Widget _buildServicesTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(20.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Hello,', style: TextStyle(color: Colors.white70, fontSize: 16)),
                  Text(widget.name, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                ],
              ),
              Row(
                children: [
                  // زرار الإشعارات (الجرس)
                  IconButton(
                    icon: const Icon(Icons.notifications, color: Colors.white, size: 30),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => NotificationsScreen(token: widget.token)),
                      );
                    },
                  ),
                  // زرار وضع السائق
                  if (widget.role == 'DRIVER')
                    IconButton(
                      icon: const Icon(Icons.directions_car, color: Colors.orangeAccent, size: 30),
                      onPressed: () {
                        Navigator.push(context, MaterialPageRoute(builder: (context) => DriverScreen(token: widget.token)));
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: isLoading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF64ffda)))
              : errorMsg.isNotEmpty
                  ? Center(child: Text(errorMsg, style: const TextStyle(color: Colors.red)))
                  : GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 15,
                        mainAxisSpacing: 15,
                        childAspectRatio: 1.1,
                      ),
                      itemCount: services.length,
                      itemBuilder: (context, index) {
                        final service = services[index];
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => OrderScreen(
                                  token: widget.token,
                                  serviceId: service['id'],
                                  serviceName: service['name'],
                                ),
                              ),
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF172a45),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(color: const Color(0xFF64ffda).withOpacity(0.1), shape: BoxShape.circle),
                                  child: Icon(getIconForService(service['code']), size: 35, color: const Color(0xFF64ffda)),
                                ),
                                const SizedBox(height: 12),
                                Text(service['name'], textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> _pages = [
      _buildServicesTab(),
      MyOrdersScreen(token: widget.token),
      ProfileScreen(name: widget.name, role: widget.role, token: widget.token),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF0a192f),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0a192f), Color(0xFF112240)],
          ),
        ),
        child: SafeArea(
          child: IndexedStack(
            index: _currentIndex,
            children: _pages,
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF172a45),
        selectedItemColor: const Color(0xFF64ffda),
        unselectedItemColor: Colors.white54,
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'Orders'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}