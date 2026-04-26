import 'dart:async';
import 'package:expense/screen/bottombar_screen.dart';
import 'package:expense/screen/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    checkData();
  }

  Future<void> checkData() async {
    final SharedPreferences pref = await SharedPreferences.getInstance();
    final isLoad = pref.getBool('isLoad') ?? false;
    await Future.delayed(const Duration(seconds: 3));

    if (isLoad) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const BottombarScreen()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const Loginscreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Image(
          image: AssetImage('assets/image/images.webp'),
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
