import 'package:expense/screen/pref_keys.dart';
import 'package:expense/widgets/apptext.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool notificationsEnabled = true;
  String selectedLanguage = "English";
  String selectedTheme = "System Default";

  @override
  void initState() {
    super.initState();

    loadSettings();
  }

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      notificationsEnabled =
          prefs.getBool(PrefKeys.notificationsEnabled) ?? true;
      selectedLanguage = prefs.getString('language') ?? "English";
      selectedTheme = prefs.getString('theme') ?? "System Default";
    });
  }

  Future<void> toggleNotifications(bool value) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(PrefKeys.notificationsEnabled, value);

    // 🔥 SYNC ALL NOTIFICATION SYSTEMS
    await prefs.setBool("dailyReminder", value);
    await prefs.setBool("transactionAlert", value);
    await prefs.setBool("budgetAlert", value);

    if (!value) {
      await flutterLocalNotificationsPlugin.cancelAll();
    }

    setState(() {
      notificationsEnabled = value;
    });
  }

  Future<void> selectLanguage() async {
    final languages = ["English", "Malayalam", "Hindi", "Tamil"];
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text("Select Language"),
        children: languages
            .map(
              (lang) => SimpleDialogOption(
                child: Text(lang),
                onPressed: () => Navigator.pop(context, lang),
              ),
            )
            .toList(),
      ),
    );

    if (selected != null) {
      final prefs = await SharedPreferences.getInstance();
      prefs.setString('language', selected);
      setState(() {
        selectedLanguage = selected;
      });
    }
  }

  Future<void> selectTheme() async {
    final themes = ["Light", "Dark", "System Default"];
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text("Select Theme"),
        children: themes
            .map(
              (theme) => SimpleDialogOption(
                child: Text(theme),
                onPressed: () => Navigator.pop(context, theme),
              ),
            )
            .toList(),
      ),
    );

    if (selected != null) {
      final prefs = await SharedPreferences.getInstance();
      prefs.setString('theme', selected);
      setState(() {
        selectedTheme = selected;
      });
    }
  }

  void clearCache() {
    // Placeholder for cache clearing logic
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Cache cleared")));
  }

  void showAppInfo() {
    showAboutDialog(
      context: context,
      applicationName: "Expense Tracker",
      applicationVersion: "1.0.0",
      children: const [Text("Smart expense tracking app with modern UI.")],
    );
  }

  void showPrivacyPolicy() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Privacy Policy"),
        content: const Text(
          "This app respects your privacy. No data is shared without consent.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close"),
          ),
        ],
      ),
    );
  }

  void showTips() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Tips & Tutorials"),
        content: const Text(
          "1. Track your expenses daily.\n2. Set budgets for each category.\n3. Review monthly reports.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close"),
          ),
        ],
      ),
    );
  }

  void showMyQrCode() {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? "unknown";

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("My QR Code"),
        content: SizedBox(
          height: 250,
          width: 250,
          child: QrImageView(
            data: "expense_user:$uid",
            version: QrVersions.auto,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close"),
          ),
        ],
      ),
    );
  }

  Widget buildTile({
    required IconData icon,
    required String title,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue.withOpacity(0.1),
          child: Icon(icon, color: Colors.blue),
        ),
        title: AppText(name: title, size: 16, fontWeight: FontWeight.w600),
        trailing: trailing ?? const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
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

        title: const AppText(name: 'Settings', color: Colors.white, size: 20),

        backgroundColor: Colors.deepPurple,
        elevation: 5,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(25)),
        ),
      ),
      body: ListView(
        children: [
          const SizedBox(height: 10),

          // Notifications
          buildTile(
            icon: Icons.notifications,
            title: "Notifications",
            trailing: Switch(
              value: notificationsEnabled,
              onChanged: toggleNotifications,
            ),
          ),

          buildTile(
            icon: Icons.qr_code,
            title: "My QR Code",
            onTap: showMyQrCode,
          ),

          // Language Selection
          buildTile(
            icon: Icons.language,
            title: "Language",
            trailing: Text(selectedLanguage),
            onTap: selectLanguage,
          ),

          // Clear Cache
          buildTile(
            icon: Icons.cleaning_services,
            title: "Clear Cache",
            onTap: clearCache,
          ),

          // About App
          buildTile(icon: Icons.info, title: "About App", onTap: showAppInfo),

          // Privacy Policy
          buildTile(
            icon: Icons.lock,
            title: "Privacy Policy",
            onTap: showPrivacyPolicy,
          ),

          // Tips & Tutorials
          buildTile(
            icon: Icons.lightbulb,
            title: "Tips & Tutorials",
            onTap: showTips,
          ),
        ],
      ),
    );
  }
}
