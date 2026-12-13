import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'track_driver_screen.dart';

class MyOrdersScreen extends StatefulWidget {
  final String token;
  const MyOrdersScreen({super.key, required this.token});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  List<dynamic> orders = [];
  bool isLoading = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    fetchMyOrders(); 
    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted) fetchMyOrders(); 
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); 
    super.dispose();
  }

  Future<void> fetchMyOrders() async {
    try {
      final response = await http.get(
        Uri.parse('http://localhost:3000/orders'),
        headers: {'Authorization': 'Bearer ${widget.token}'},
      );
      if (response.statusCode == 200) {
        if (mounted) {
          setState(() {
            orders = jsonDecode(response.body);
            isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> cancelOrder(String orderId) async {
    try {
      await http.patch(
        Uri.parse('http://localhost:3000/orders/cancel/$orderId'),
        headers: {'Authorization': 'Bearer ${widget.token}'},
      );
      fetchMyOrders();
    } catch (e) {}
  }

  void _showRatingDialog(String orderId) {
    int selectedRating = 5;
    TextEditingController reviewController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF172a45),
              title: const Text('Rate your driver', style: TextStyle(color: Colors.white)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      return IconButton(
                        icon: Icon(
                          index < selectedRating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 35,
                        ),
                        onPressed: () {
                          setDialogState(() => selectedRating = index + 1);
                        },
                      );
                    }),
                  ),
                  TextField(
                    controller: reviewController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: 'Leave a comment (optional)',
                      hintStyle: TextStyle(color: Colors.white54),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF64ffda)),
                  onPressed: () async {
                    await http.patch(
                      Uri.parse('http://localhost:3000/orders/rate/$orderId'),
                      headers: {
                        'Content-Type': 'application/json',
                        'Authorization': 'Bearer ${widget.token}',
                      },
                      body: jsonEncode({
                        'rating': selectedRating,
                        'review': reviewController.text,
                      }),
                    );
                    if (context.mounted) Navigator.pop(context);
                    fetchMyOrders();
                  },
                  child: const Text('Submit', style: TextStyle(color: Color(0xFF0a192f))),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Color getStatusColor(String status) {
    if (status == 'COMPLETED') return Colors.green;
    if (status == 'ACCEPTED') return Colors.blueAccent;
    if (status == 'CANCELLED') return Colors.redAccent;
    return Colors.orangeAccent; 
  }

  String getStatusText(String status) {
    if (status == 'COMPLETED') return 'Completed';
    if (status == 'ACCEPTED') return 'Driver on the way';
    if (status == 'CANCELLED') return 'Cancelled';
    return 'Searching for driver...';
  }

  @override
  Widget build(BuildContext context) {
    return isLoading
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF64ffda)))
        : orders.isEmpty
            ? const Center(child: Text('No orders yet.', style: TextStyle(color: Colors.white)))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: orders.length,
                itemBuilder: (context, index) {
                  final order = orders[index];
                  final provider = order['provider'];
                  
                  final price = order['totalPrice'] != null 
                      ? double.parse(order['totalPrice'].toString()).toStringAsFixed(2) 
                      : '0.00';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF172a45),
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 4))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              order['service']?['name'] ?? 'Unknown Service',
                              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: getStatusColor(order['status']).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: getStatusColor(order['status'])),
                              ),
                              child: Text(
                                getStatusText(order['status']),
                                style: TextStyle(color: getStatusColor(order['status']), fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Price: QAR $price',
                          style: const TextStyle(color: Color(0xFF64ffda), fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        
                        if (order['rating'] != null) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Text('Your Rating: ', style: TextStyle(color: Colors.white70, fontSize: 14)),
                              ...List.generate(5, (i) => Icon(
                                i < order['rating'] ? Icons.star : Icons.star_border,
                                color: Colors.amber,
                                size: 16,
                              )),
                            ],
                          ),
                        ],

                        if (provider != null && order['status'] != 'CANCELLED') ...[
                          const Divider(color: Colors.white24, height: 30),
                          const Text('Driver Details:', style: TextStyle(color: Color(0xFF64ffda), fontSize: 14, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.person, color: Colors.white70, size: 20),
                              const SizedBox(width: 8),
                              Text(provider['user']?['name'] ?? 'Driver', style: const TextStyle(color: Colors.white, fontSize: 14)),
                            ],
                          ),
                        ],

                        // زرار التتبع
                        if (order['status'] == 'ACCEPTED') ...[
                          const SizedBox(height: 15),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blueAccent,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              icon: const Icon(Icons.map, color: Colors.white),
                              label: const Text('Track Driver', style: TextStyle(color: Colors.white)),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => TrackDriverScreen(
                                      token: widget.token,
                                      orderId: order['id'],
                                      pickupLat: order['pickupLat'],
                                      pickupLng: order['pickupLng'],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],

                        if (order['status'] == 'COMPLETED' && order['rating'] == null) ...[
                          const SizedBox(height: 15),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.amber,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              icon: const Icon(Icons.star, color: Color(0xFF0a192f)),
                              label: const Text('Rate Driver', style: TextStyle(color: Color(0xFF0a192f), fontWeight: FontWeight.bold)),
                              onPressed: () => _showRatingDialog(order['id']),
                            ),
                          ),
                        ],

                        if (order['status'] == 'PENDING') ...[
                          const SizedBox(height: 15),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.redAccent),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => cancelOrder(order['id']),
                              child: const Text('Cancel Order', style: TextStyle(color: Colors.redAccent)),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              );
  }
}