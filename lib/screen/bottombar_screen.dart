import 'package:expense/screen/Charts.dart';
import 'package:expense/screen/financialreport.dart';
import 'package:expense/screen/goal_screen.dart';
import 'package:expense/screen/home_screen.dart';
import 'package:expense/screen/peson_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';

class BottombarScreen extends StatefulWidget {
  const BottombarScreen({super.key});

  @override
  State<BottombarScreen> createState() => _BottombarScreenState();
}

class _BottombarScreenState extends State<BottombarScreen> {
  int selectedIndex = 0;

  final GlobalKey<HomeScreenState> homeKey = GlobalKey();

  List<StatefulWidget> get pages => [
    HomeScreen(key: homeKey),
    ExpenseDashboard(),
    Financialreport(),
    GoalSavingsScreen(),
    PersonScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,

      backgroundColor: Colors.white,

      body: pages[selectedIndex],

      floatingActionButton: selectedIndex == 0
          ? FloatingActionButton(
              backgroundColor: Colors.deepPurple,
              child: const Icon(Icons.chat, color: Colors.white),
              onPressed: () {
                homeKey.currentState?.openChatBox();
              },
            )
          : null,

      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

      bottomNavigationBar: Container(
        margin: const EdgeInsets.all(12), // space from screen edges
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30), // 👈 round shape
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 10,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: GNav(
          gap: 8,
          backgroundColor: Colors.transparent,
          color: Colors.grey[600],
          activeColor: Colors.white,
          tabBackgroundColor: Colors.deepPurple,
          padding: const EdgeInsets.all(12),
          selectedIndex: selectedIndex,
          rippleColor: Colors.deepPurpleAccent.withOpacity(0.2),
          hoverColor: Colors.deepPurple.withOpacity(0.1),
          tabBorderRadius: 20, // 👈 rounded tab buttons
          onTabChange: (index) {
            setState(() {
              selectedIndex = index;
            });
          },
          tabs: const [
            GButton(icon: Icons.home, text: 'Home'),
            GButton(icon: Icons.pie_chart, text: 'Graph'),
            GButton(icon: Icons.bar_chart, text: 'Chart'),
            GButton(icon: Icons.flag, text: 'Goals'),
            GButton(icon: Icons.person, text: 'Person'),
          ],
        ),
      ),
    );
  }
}
