import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expense/screen/bottombar_screen.dart';
import 'package:expense/screen/forgot_screen.dart';
import 'package:expense/screen/signin_screen.dart';
import 'package:expense/widgets/apptext.dart';
import 'package:expense/widgets/textfieldcustom.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Loginscreen extends StatefulWidget {
  const Loginscreen({super.key});

  @override
  State<Loginscreen> createState() => _LoginscreenState();
}

class _LoginscreenState extends State<Loginscreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GlobalKey<FormState> _formkey = GlobalKey<FormState>();

  final loginController = TextEditingController();
  final passwordcontroller = TextEditingController();

  bool isChecked = false;
  bool obscureText = true;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSavedLogin();
  }

  ///  Load remembered login
  Future<void> _loadSavedLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLogin = prefs.getString('login') ?? '';

    if (!mounted) return;

    setState(() {
      loginController.text = savedLogin;
      isChecked = savedLogin.isNotEmpty;
    });
  }

  ///  Login Function
  Future<void> submit() async {
    if (!_formkey.currentState!.validate()) return;
    final prefs = await SharedPreferences.getInstance();
    prefs.setBool('isLoad', true); // ✅ NEW

    setState(() => isLoading = true);

    String input = loginController.text.trim();
    String emailToUse = '';

    try {
      final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
      final mobileRegex = RegExp(r'^(\+91)?\d{10}$');

      ///  Identify Email / Mobile
      if (emailRegex.hasMatch(input)) {
        emailToUse = input;
      } else if (mobileRegex.hasMatch(input)) {
        String mobileInput = input.startsWith('+91') ? input : '+91$input';

        final result = await FirebaseFirestore.instance
            .collection('users')
            .where('mobile', isEqualTo: mobileInput)
            .limit(1)
            .get();

        if (result.docs.isEmpty) {
          _showError("Mobile number not registered!");
          return;
        }

        emailToUse = result.docs.first.data()['email'] ?? '';
      } else {
        _showError("Enter valid email or mobile number");
        return;
      }

      ///  Firebase Login
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: emailToUse,
        password: passwordcontroller.text.trim(),
      );

      ///  Email verification
      if (!userCredential.user!.emailVerified) {
        await _auth.signOut();
        _showError("Please verify your email!");
        return;
      }

      ///  Get user data
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .get();

      final data = userDoc.data();

      final username = data?['username'] ?? 'User';
      final email = data?['email'] ?? '';

      ///  Save user-wise data
      final prefs = await SharedPreferences.getInstance();
      final uid = userCredential.user!.uid;

      await prefs.setString('username_$uid', username);
      await prefs.setString('email_$uid', email);

      /// Save current active user
      await prefs.setString('current_uid', uid);

      /// Remember login
      if (isChecked) {
        await prefs.setString('login', input);
      } else {
        await prefs.remove('login');
      }

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const BottombarScreen()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? "Login failed");
    } catch (e) {
      _showError("Something went wrong");
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> signInWithGoogle() async {
    try {
      setState(() => isLoading = true);

      final GoogleSignIn googleSignIn = GoogleSignIn();

      await googleSignIn.signOut(); // force account picker

      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser == null) return;

      final googleAuth = await googleUser.authentication;

      if (googleAuth.accessToken == null || googleAuth.idToken == null) {
        _showError("Google authentication failed");
        return;
      }

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithCredential(credential);

      final user = userCredential.user;

      if (user == null) {
        _showError("User not found");
        return;
      }

      /// ✅ Save user in Firestore
      final userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid);

      final doc = await userRef.get();

      if (!doc.exists) {
        await userRef.set({
          'username': user.displayName ?? 'User',
          'email': user.email ?? '',
          'mobile': user.phoneNumber ?? '',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

   
      /// ✅ Save locally (FIXED)
      final userDoc = await userRef.get();
      final data = userDoc.data();

      final username = data?['username'] ?? 'User';
      final email = data?['email'] ?? '';

      final prefs = await SharedPreferences.getInstance();

      await prefs.setBool('isLoad', true); // stay logged in

      await prefs.setString('username_${user.uid}', username);
      await prefs.setString('email_${user.uid}', email);
      await prefs.setString('current_uid', user.uid);

      /// ✅ Navigate
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const BottombarScreen()),
        (route) => false,
      );
    } catch (e) {
      print("GOOGLE ERROR: $e");
      _showError("Google Sign-In failed");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  @override
  void dispose() {
    loginController.dispose();
    passwordcontroller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 228, 228, 235),
      // backgroundColor: const Color(0xFFEEEEEE),
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            height: screenHeight * 0.68,
            width: screenWidth * 0.9,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Form(
              key: _formkey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const AppText(
                    name: "Log in",
                    size: 24,
                    fontWeight: FontWeight.bold,
                  ),
                  const SizedBox(height: 20),

                  Textfieldcustom(
                    controller: loginController,
                    title: 'Email',
                    fillColor: Colors.white,
                    filled: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Enter email';
                      }

                      if (value.contains(' ')) {
                        return 'Spaces are not allowed';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 12),

                  Textfieldcustom(
                    controller: passwordcontroller,
                    title: 'Password',
                    fillColor: Colors.white,
                    filled: true,
                    obscureText: obscureText,
                    suffixIcon: Icon(
                      obscureText ? Icons.visibility : Icons.visibility_off,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Enter password';
                      }

                      if (value.contains(' ')) {
                        return 'Spaces are not allowed';
                      }

                      final numberOnlyRegex = RegExp(r'^[0-9]+$');

                      if (!numberOnlyRegex.hasMatch(value)) {
                        return 'Password must contain numbers only';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 8),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            value: isChecked,
                            onChanged: (value) {
                              setState(() {
                                isChecked = value ?? false;
                              });
                            },
                          ),
                          const AppText(
                            name: 'Remember me',
                            color: Colors.grey,
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ForgotPasswordScreen(
                                email: loginController.text,
                              ),
                            ),
                          );
                        },
                        child: const AppText(
                          name: 'Forgot password?',
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue, // 👈 change color here
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors
                                    .white, // 👈 loader color (match contrast)
                              ),
                            )
                          : const AppText(
                              name: 'Submit',
                              color:
                                  Colors.white, // 👈 text color for visibility
                            ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  const Row(
                    children: [
                      Expanded(child: Divider()),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: AppText(name: 'or', color: Colors.grey),
                      ),
                      Expanded(child: Divider()),
                    ],
                  ),

                  const SizedBox(height: 10),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: isLoading ? null : signInWithGoogle,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        side: const BorderSide(color: Colors.grey),
                      ),
                      icon: Image.network(
                        'https://cdn-icons-png.flaticon.com/512/2991/2991148.png',
                        height: 22,
                      ),
                      label: const Text(
                        'Continue with Google',
                        style: TextStyle(color: Colors.black),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const AppText(
                        name: "Don't have an account?",
                        color: Colors.grey,
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SignUpScreen(),
                            ),
                          );
                        },
                        child: const AppText(
                          name: 'Sign Up',
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
