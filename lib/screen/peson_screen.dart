import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expense/main.dart';
import 'package:expense/screen/income_screen.dart';
import 'package:expense/screen/login_screen.dart';
import 'package:expense/screen/notification_screen.dart';
import 'package:expense/screen/qr_scanner_screen.dart';
import 'package:expense/screen/reports_screen.dart';
import 'package:expense/screen/settings.dart';
import 'package:expense/widgets/apptext.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PersonScreen extends StatefulWidget {
  const PersonScreen({super.key});

  @override
  State<PersonScreen> createState() => _PersonScreenState();
}

class _PersonScreenState extends State<PersonScreen> {
  String username = 'User';
  String email = 'user@example.com';
  String? profileImageUrl;

  // Controllers for Change Password dialog
  final TextEditingController currentPasswordController =
      TextEditingController();
  final TextEditingController newPasswordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> pickProfileImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile == null) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('profileImage_${user.uid}', pickedFile.path);

    setState(() {
      profileImageUrl = pickedFile.path;
    });
  }

  @override
  void dispose() {
    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  // Load per-user data from Firebase
  Future<void> loadData() async {
    try {
      // Get the currently logged-in Firebase user
      final user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        final prefs = await SharedPreferences.getInstance();

        // Load per-user data from SharedPreferences
        setState(() {
          username = prefs.getString('username_${user.uid}') ?? 'User';
          email = prefs.getString('email_${user.uid}') ?? 'user@example.com';

          profileImageUrl = prefs.getString('profileImage_${user.uid}');
        });

        // Optional: also fetch from Firestore if you want the latest data
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        setState(() {
          username = doc['username'] ?? username;
          email = doc['email'] ?? email;
        });
      }
    } catch (e) {
      print('Error loading user data: $e');
    }
  }

  // Toggle dark mode locally
  void toggleDarkMode(bool value) async {
    final pref = await SharedPreferences.getInstance();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      pref.setBool('darkMode_${user.uid}', value);
    }
    darkModeNotifier.value = value;
  }

  // Logout
  void logout() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const AppText(name: "Logout", size: 15),
        content: const AppText(name: "Are you sure you want to log out?"),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              final pref = await SharedPreferences.getInstance();
              await pref.setBool('isLoad', false);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const Loginscreen()),
              );
            },
            child: const AppText(name: "Logout", color: Colors.red),
          ),
        ],
      ),
    );
  }

  // Change password securely with Firebase
  void changePassword() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const AppText(name: "Change Password", size: 18),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: currentPasswordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: "Current Password",
                ),
              ),
              TextField(
                controller: newPasswordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: "New Password"),
              ),
              TextField(
                controller: confirmPasswordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: "Confirm New Password",
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              currentPasswordController.clear();
              newPasswordController.clear();
              confirmPasswordController.clear();
              Navigator.pop(context);
            },
            child: const AppText(name: "Cancel", color: Colors.grey),
          ),
          TextButton(
            onPressed: () async {
              final current = currentPasswordController.text.trim();
              final newPass = newPasswordController.text.trim();
              final confirm = confirmPasswordController.text.trim();

              if (newPass != confirm) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("New passwords do not match")),
                );
                return;
              }
              if (newPass.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Password cannot be empty")),
                );
                return;
              }

              try {
                // Reauthenticate first
                final cred = EmailAuthProvider.credential(
                  email: user.email!,
                  password: current,
                );
                await user.reauthenticateWithCredential(cred);

                // Update password
                await user.updatePassword(newPass);

                currentPasswordController.clear();
                newPasswordController.clear();
                confirmPasswordController.clear();

                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Password updated successfully"),
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Error: ${e.toString()}")),
                );
              }
            },
            child: const AppText(name: "Change", color: Colors.green),
          ),
        ],
      ),
    );
  }

  // Reusable card widget
  Widget buildCard({
    required Widget leading,
    required Widget title,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      elevation: 6,
      child: ListTile(
        onTap: onTap,
        leading: leading,
        title: title,
        trailing:
            trailing ??
            const Icon(Icons.arrow_forward_ios, size: 18, color: Colors.grey),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    print("PROFILE URL: $profileImageUrl");
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 228, 228, 235),
      body: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(), // 👈 force scroll
        padding: const EdgeInsets.only(
          bottom: 80,
        ), // 👈 avoid bottom nav overlap
        child: Column(
          children: [
            const SizedBox(height: 50),

            GestureDetector(
              onTap: pickProfileImage,
              child: CircleAvatar(
                key: ValueKey(profileImageUrl),
                radius: 50,
                backgroundColor: Colors.white.withOpacity(0.2),
                child: CircleAvatar(
                  radius: 45,
                  backgroundColor: Colors.grey[300],
                  backgroundImage:
                      (profileImageUrl != null && profileImageUrl!.isNotEmpty)
                      ? FileImage(File(profileImageUrl!))
                      : null,

                  child:
                      (profileImageUrl == null ||
                          profileImageUrl!.isEmpty ||
                          !File(profileImageUrl!).existsSync())
                      ? AppText(
                          name: username.isNotEmpty
                              ? username[0].toUpperCase()
                              : "U",
                          color: Colors.white,
                          size: 40,
                          fontWeight: FontWeight.bold,
                        )
                      : null,
                ),
              ),
            ),

            const SizedBox(height: 10),
            AppText(
              name: username,
              size: 22,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
            const SizedBox(height: 5),
            AppText(
              name: email,
              size: 16,
              fontWeight: FontWeight.normal,
              color: Colors.grey[700],
            ),
            const SizedBox(height: 30),

            buildCard(
              leading: const CircleAvatar(
                backgroundColor: Colors.amber,
                child: Icon(Icons.settings, size: 28, color: Colors.white),
              ),
              title: const AppText(
                name: 'Settings',
                size: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SettingsScreen(),
                  ),
                );
              },
            ),
            buildCard(
              leading: const CircleAvatar(
                backgroundColor: Colors.green,
                child: Icon(
                  Icons.account_balance_wallet,
                  size: 28,
                  color: Colors.white,
                ),
              ),
              title: const AppText(
                name: 'Income & Budgets',
                size: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const IncomeBudgetScreen(),
                  ),
                );
              },
            ),
            buildCard(
              leading: const CircleAvatar(
                backgroundColor: Colors.purple,
                child: Icon(Icons.bar_chart, size: 28, color: Colors.white),
              ),
              title: const AppText(
                name: 'Reports & Analytics',
                size: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ReportsScreen(),
                  ),
                );
              },
            ),
            buildCard(
              leading: const CircleAvatar(
                backgroundColor: Colors.orange,
                child: Icon(Icons.notifications, size: 28, color: Colors.white),
              ),
              title: const AppText(
                name: 'Notification Preferences',
                size: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const NotificationPreferencesScreen(),
                  ),
                );
              },
            ),
            buildCard(
              leading: const CircleAvatar(
                backgroundColor: Colors.teal,
                child: Icon(Icons.qr_code_scanner, color: Colors.white),
              ),
              title: const AppText(
                name: 'Scan QR',
                size: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const QrScannerScreen()),
                );
              },
            ),
            buildCard(
              leading: const CircleAvatar(
                backgroundColor: Colors.blue,
                child: Icon(Icons.lock, size: 28, color: Colors.white),
              ),
              title: const AppText(
                name: 'Change Password',
                size: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              onTap: changePassword,
            ),
            buildCard(
              leading: const CircleAvatar(
                backgroundColor: Colors.grey,
                child: Icon(Icons.dark_mode, size: 28, color: Colors.white),
              ),
              title: const AppText(
                name: 'Dark Mode',
                size: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              trailing: ValueListenableBuilder(
                valueListenable: darkModeNotifier,
                builder: (context, bool isDark, child) => Switch(
                  value: isDark,
                  onChanged: toggleDarkMode,
                  activeThumbColor: Colors.green,
                ),
              ),
            ),
            buildCard(
              leading: const CircleAvatar(
                backgroundColor: Colors.red,
                child: Icon(Icons.logout),
              ),
              title: const AppText(
                name: 'Logout',
                size: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              onTap: logout,
            ),
          ],
        ),
      ),
    );
  }
}
