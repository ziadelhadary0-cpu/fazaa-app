import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class DriverEarningsScreen extends StatefulWidget {
  final String token;
  const DriverEarningsScreen({super.key, required this.token});

  @override
  State<DriverEarningsScreen> createState() => _DriverEarningsScreenState();
}

class _DriverEarningsScreenState extends State<DriverEarningsScreen> {
  List<dynamic> completedOrders = [];
  bool isLoading = true;
  double totalEarnings = 0.0;

  @override
  void initState() {
    super.initState();
    fetchEarnings();
  }

  Future<void> fetchEarnings() async {
    try {
      final response = await http.get(
        Uri.parse('http://localhost:3000/providers/completed-orders'),
        headers: {'Authorization': 'Bearer ${widget.token}'},
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        double sum = 0.0;
        
        for (var order in data) {
          // لو الرقم مش فاضي، نجمعه
          if (order['driverEarnings'] != null) {
            sum += double.parse(order['driverEarnings'].toString());
          }
        }

        setState(() {
          completedOrders = data;
          totalEarnings = sum;
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0a192f),
      appBar: AppBar(
        title: const Text('My Earnings', style: TextStyle(color: Color(0xFF64ffda))),
        backgroundColor: const Color(0xFF172a45),
        iconTheme: const IconThemeData(color: Color(0xFF64ffda)),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF64ffda)))
          : Column(
              children: [
                Container(
                  margin: const EdgeInsets.all(20),
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: const Color(0xFF172a45),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 5))],
                  ),
                  child: Column(
                    children: [
                      const Text('Total Earnings', style: TextStyle(color: Colors.white70, fontSize: 18)),
                      const SizedBox(height: 10),
                      Text(
                        'QAR ${totalEarnings.toStringAsFixed(2)}',
                        style: const TextStyle(color: Color(0xFF64ffda), fontSize: 36, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Align(alignment: Alignment.centerLeft, child: Text('Completed Jobs', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
                ),
                Expanded(
                  child: completedOrders.isEmpty
                      ? const Center(child: Text('No completed jobs yet.', style: TextStyle(color: Colors.white54)))
                      : ListView.builder(
                          padding: const EdgeInsets.all(20),
                          itemCount: completedOrders.length,
                          itemBuilder: (context, index) {
                            final order = completedOrders[index];
                            
                            // هنا السر: لو الرقم null بنخليه 0.0 عشان ميكراشش
                            final earningValue = order['driverEarnings'] != null 
                                ? double.parse(order['driverEarnings'].toString()) 
                                : 0.0;
                            final earning = earningValue.toStringAsFixed(2);
                            
                            return Container(
                              margin: const EdgeInsets.only(bottom: 15),
                              padding: const EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                color: const Color(0xFF172a45),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(order['service']?['name'] ?? 'Service', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 5),
                                      Text('Date: ${order['createdAt'].toString().substring(0, 10)}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                    ],
                                  ),
                                  Text('+ QAR $earning', style: const TextStyle(color: Colors.green, fontSize: 18, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}