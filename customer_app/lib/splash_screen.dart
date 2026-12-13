import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    checkLoginStatus();
  }

  Future<void> checkLoginStatus() async {
    // بنستنى ثانيتين عشان الشاشة تبان (شكل جمالي)
    await Future.delayed(const Duration(seconds: 2));
    
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final role = prefs.getString('role');
    final name = prefs.getString('name');

    if (token != null && role != null && name != null) {
      // لو فيه توكن محفوظ، بندخله على طول
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => HomeScreen(token: token, role: role, name: name)),
        );
      }
    } else {
      // لو مفيش توكن، بنروح لشاشة اللوجين
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF0a192f),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.electric_car, size: 100, color: Color(0xFF64ffda)),
            SizedBox(height: 20),
            Text('FAZAA', style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Color(0xFF64ffda), letterSpacing: 2)),
            SizedBox(height: 20),
            CircularProgressIndicator(color: Color(0xFF64ffda)),
          ],
        ),
      ),
    );
  }
}