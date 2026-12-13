import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

class OrderScreen extends StatefulWidget {
  final String token;
  final String serviceId;
  final String serviceName;

  const OrderScreen({
    super.key,
    required this.token,
    required this.serviceId,
    required this.serviceName,
  });

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  bool _isLoading = false;
  bool _isEstimating = false;
  
  LatLng _pickupLocation = const LatLng(25.2854, 51.5310); // البداية في الدوحة
  LatLng? _dropLocation; 
  bool _isSelectingPickup = true; 

  String _estimatedPrice = '';
  String _estimatedDistance = '';

  // متغيرات البحث
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _searchResults = [];
  bool _isSearching = false;

  // دالة البحث عن المكان (Nominatim)
  Future<void> _searchLocation(String query) async {
    if (query.isEmpty) {
      setState(() => _searchResults = []);
      return;
    }

    setState(() => _isSearching = true);
    try {
      final url = 'https://nominatim.openstreetmap.org/search?q=$query&format=json&limit=5';
      final response = await http.get(Uri.parse(url), headers: {'User-Agent': 'FazaaApp'});
      
      if (response.statusCode == 200) {
        setState(() {
          _searchResults = jsonDecode(response.body);
        });
      }
    } catch (e) {
      print("Search Error: $e");
    } finally {
      setState(() => _isSearching = false);
    }
  }

  // دالة بتجيب موقع العميل الحالي
  Future<void> _getCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      
      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        Position position = await Geolocator.getCurrentPosition();
        setState(() {
          _pickupLocation = LatLng(position.latitude, position.longitude);
          _isSelectingPickup = false; // بننقله تلقائي لتحديد الوجهة
        });
        if (_dropLocation != null) _getEstimate(_dropLocation!);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission denied'), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enable GPS'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _getEstimate(LatLng dropLocation) async {
    setState(() {
      _isEstimating = true;
      _estimatedPrice = '';
      _estimatedDistance = '';
    });

    try {
      final response = await http.post(
        Uri.parse('http://localhost:3000/orders/estimate'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({
          'serviceId': widget.serviceId,
          'pickupLat': _pickupLocation.latitude,
          'pickupLng': _pickupLocation.longitude,
          'dropLat': dropLocation.latitude,
          'dropLng': dropLocation.longitude,
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _estimatedPrice = data['totalPrice'];
          _estimatedDistance = data['distance'];
        });
      }
    } catch (e) {
      // ignore
    } finally {
      setState(() => _isEstimating = false);
    }
  }

  Future<void> _confirmOrder() async {
    if (_dropLocation == null) return;

    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('http://localhost:3000/orders'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({
          'serviceId': widget.serviceId,
          'pickupLat': _pickupLocation.latitude,
          'pickupLng': _pickupLocation.longitude,
          'dropLat': _dropLocation!.latitude,
          'dropLng': _dropLocation!.longitude,
        }),
      );

      if (response.statusCode == 201) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Order Placed Successfully!'), backgroundColor: Colors.green),
          );
          Navigator.pop(context);
        }
      } else {
        throw Exception('Failed');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error placing order'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0a192f),
      appBar: AppBar(
        title: Text(widget.serviceName, style: const TextStyle(color: Color(0xFF64ffda))),
        backgroundColor: const Color(0xFF172a45),
        iconTheme: const IconThemeData(color: Color(0xFF64ffda)),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // شريط أزرار التحديد
              Container(
                color: const Color(0xFF172a45),
                padding: const EdgeInsets.all(10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: _isSelectingPickup ? Colors.green : Colors.grey),
                      onPressed: () => setState(() => _isSelectingPickup = true),
                      icon: const Icon(Icons.location_on, color: Colors.white),
                      label: const Text('Pickup', style: TextStyle(color: Colors.white)),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: !_isSelectingPickup ? Colors.red : Colors.grey),
                      onPressed: () => setState(() => _isSelectingPickup = false),
                      icon: const Icon(Icons.flag, color: Colors.white),
                      label: const Text('Drop-off', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
              
              Expanded(
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: _pickupLocation,
                    initialZoom: 11.0,
                    onTap: (tapPosition, point) {
                      setState(() {
                        if (_isSelectingPickup) {
                          _pickupLocation = point; 
                          _isSelectingPickup = false; 
                          _estimatedPrice = '';
                          _estimatedDistance = '';
                        } else {
                          _dropLocation = point; 
                          _getEstimate(point); 
                        }
                      });
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.customer_app',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _pickupLocation,
                          width: 40,
                          height: 40,
                          child: const Icon(Icons.location_on, color: Colors.green, size: 40),
                        ),
                        if (_dropLocation != null)
                          Marker(
                            point: _dropLocation!,
                            width: 40,
                            height: 40,
                            child: const Icon(Icons.flag, color: Colors.red, size: 40),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // كارت السعر والتأكيد
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFF172a45),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  children: [
                    if (_isEstimating)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 15),
                        child: Text('Calculating price...', style: TextStyle(color: Colors.orangeAccent, fontSize: 16)),
                      )
                    else if (_estimatedPrice.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 15),
                        child: Column(
                          children: [
                            Text('Distance: $_estimatedDistance KM', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                            const SizedBox(height: 5),
                            Text('Estimated Price: QAR $_estimatedPrice', style: const TextStyle(color: Color(0xFF64ffda), fontSize: 22, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: _isLoading || _isEstimating
                          ? const Center(child: CircularProgressIndicator(color: Color(0xFF64ffda)))
                          : ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _estimatedPrice.isEmpty ? Colors.grey : const Color(0xFF64ffda),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: _estimatedPrice.isEmpty ? null : _confirmOrder,
                              child: const Text('Confirm Request', style: TextStyle(fontSize: 18, color: Color(0xFF0a192f), fontWeight: FontWeight.bold)),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // شريط البحث العايم فوق الخريطة (زي أوبر)
          Positioned(
            top: 80, // تحت شريط الأزرار
            left: 15,
            right: 15,
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 5))],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _searchLocation,
                    decoration: InputDecoration(
                      hintText: 'Search for a place...',
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.my_location, color: Colors.blue),
                        onPressed: _getCurrentLocation, // زرار تحديد الموقع الحالي
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ),
                // قائمة نتائج البحث
                if (_searchResults.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 5),
                    constraints: const BoxConstraints(maxHeight: 200),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _searchResults.length,
                      itemBuilder: (context, index) {
                        final result = _searchResults[index];
                        return ListTile(
                          leading: const Icon(Icons.location_city, color: Colors.grey),
                          title: Text(result['display_name'], maxLines: 2, overflow: TextOverflow.ellipsis),
                          onTap: () {
                            final lat = double.parse(result['lat']);
                            final lon = double.parse(result['lon']);
                            setState(() {
                              if (_isSelectingPickup) {
                                _pickupLocation = LatLng(lat, lon);
                                _isSelectingPickup = false;
                              } else {
                                _dropLocation = LatLng(lat, lon);
                                _getEstimate(_dropLocation!);
                              }
                              _searchResults = [];
                              _searchController.clear();
                              FocusScope.of(context).unfocus();
                            });
                          },
                        );
                      },
                    ),
                  ),
                if (_isSearching)
                  const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: CircularProgressIndicator(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}