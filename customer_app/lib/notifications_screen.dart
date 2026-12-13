import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class NotificationsScreen extends StatefulWidget {
  final String token;
  const NotificationsScreen({super.key, required this.token});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<dynamic> notifications = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchNotifications();
  }

  Future<void> fetchNotifications() async {
    try {
      final res = await http.get(
        Uri.parse('http://localhost:3000/notifications'),
        headers: {'Authorization': 'Bearer ${widget.token}'},
      );
      if (res.statusCode == 200) {
        setState(() {
          notifications = jsonDecode(res.body);
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> markAsRead(String id) async {
    await http.patch(
      Uri.parse('http://localhost:3000/notifications/$id/read'),
      headers: {'Authorization': 'Bearer ${widget.token}'},
    );
    fetchNotifications();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0a192f),
      appBar: AppBar(
        title: const Text('Notifications', style: TextStyle(color: Color(0xFF64ffda))),
        backgroundColor: const Color(0xFF172a45),
        iconTheme: const IconThemeData(color: Color(0xFF64ffda)),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF64ffda)))
          : notifications.isEmpty
              ? const Center(child: Text('No notifications yet.', style: TextStyle(color: Colors.white70)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: notifications.length,
                  itemBuilder: (context, index) {
                    final notif = notifications[index];
                    final isUnread = !notif['isRead'];
                    
                    return GestureDetector(
                      onTap: () {
                        if (isUnread) markAsRead(notif['id']);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 15),
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: isUnread ? const Color(0xFF172a45) : const Color(0xFF0a192f),
                          borderRadius: BorderRadius.circular(10),
                          border: isUnread ? Border.all(color: const Color(0xFF64ffda)) : null,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  notif['title'],
                                  style: TextStyle(
                                    color: isUnread ? const Color(0xFF64ffda) : Colors.white70,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                if (isUnread) const Icon(Icons.circle, color: Colors.redAccent, size: 12),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(notif['message'], style: const TextStyle(color: Colors.white)),
                            const SizedBox(height: 8),
                            Text(
                              notif['createdAt'].toString().substring(0, 16).replaceAll('T', ' '),
                              style: const TextStyle(color: Colors.white54, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}