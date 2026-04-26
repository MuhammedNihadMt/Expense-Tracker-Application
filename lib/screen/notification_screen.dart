import 'package:expense/widgets/apptext.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationPreferencesScreen extends StatefulWidget {
  const NotificationPreferencesScreen({super.key});

  @override
  State<NotificationPreferencesScreen> createState() =>
      _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState
    extends State<NotificationPreferencesScreen> {
  bool dailyReminder = false;
  bool transactionAlert = true;
  bool budgetAlert = true;

  @override
  void initState() {
    super.initState();
    loadPrefs();
  }

  Future<void> loadPrefs() async {
    final pref = await SharedPreferences.getInstance();
    setState(() {
      dailyReminder = pref.getBool('dailyReminder') ?? false;
      transactionAlert = pref.getBool('transactionAlert') ?? true;
      budgetAlert = pref.getBool('budgetAlert') ?? true;
    });
  }

  Future<void> savePref(String key, bool value) async {
    final pref = await SharedPreferences.getInstance();
    await pref.setBool(key, value);
  }

  Widget buildSwitchTile(String title, bool value, Function(bool) onChanged) {
    return SwitchListTile(
      title: Text(title),
      value: value,
      onChanged: (val) {
        onChanged(val);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 228, 228, 235),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: true,

        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);
          },
        ),

        title: const AppText(
          name: 'Notification Preferences',
          color: Colors.white,
          size: 20,
        ),

        backgroundColor: Colors.deepPurple,
        elevation: 5,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(25)),
        ),
      ),
      body: Column(
        children: [
          buildSwitchTile("Daily Reminder", dailyReminder, (val) async {
            final pref = await SharedPreferences.getInstance();

            setState(() {
              dailyReminder = val;
            });

            await pref.setBool('dailyReminder', val);
          }),

          buildSwitchTile("Transaction Alerts", transactionAlert, (val) async {
            setState(() => transactionAlert = val);

            final pref = await SharedPreferences.getInstance();
            await pref.setBool('transactionAlert', val);
          }),

          buildSwitchTile("Budget Alerts", budgetAlert, (val) {
            setState(() => budgetAlert = val);
            savePref('budgetAlert', val);
          }),
        ],
      ),
    );
  }
}
