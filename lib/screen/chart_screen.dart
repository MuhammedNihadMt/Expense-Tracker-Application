import 'package:expense/widgets/apptext.dart';
import 'package:flutter/material.dart';

class chartscreen extends StatefulWidget {
  const chartscreen({super.key});

  @override
  State<chartscreen> createState() => _chartscreenState();
}

class _chartscreenState extends State<chartscreen> {

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: true,
        title: const AppText(
          name: 'Graph Report',
          color: Colors.white,
          size: 20,
        ),
        backgroundColor: Colors.deepPurple,
        elevation: 5,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(25)),
        ),
      ),
    
    );
}
}

