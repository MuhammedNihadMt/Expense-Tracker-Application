import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expense/screen/login_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

class UsernameInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.startsWith(' ')) {
      return oldValue;
    }
    return newValue;
  }
}

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  PhoneAuthCredential? phoneCredential;

  final emailController = TextEditingController();
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final phoneController = TextEditingController();
  final otpController = TextEditingController();

  bool obscure1 = true;
  bool obscure2 = true;
  String? verificationId;
  bool isPhoneVerified = false;
  bool isOTPSent = false;
  int resendSeconds = 30;
  bool canResend = false;
  Timer? timer;
  String? emailError;
  String? passwordError;
  String? confirmPasswordError;

  bool validateForm() {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();

    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');

    bool isValid = true;

    setState(() {
      // EMAIL validation
      if (email.isEmpty) {
        emailError = "Email cannot be empty";
        isValid = false;
      } else if (!emailRegex.hasMatch(email)) {
        emailError = "Invalid email format";
        isValid = false;
      } else {
        emailError = null;
      }

      // PASSWORD validation
      if (password.isEmpty) {
        passwordError = "Password cannot be empty";
        isValid = false;
      } else {
        passwordError = null;
      }

      // CONFIRM PASSWORD validation
      if (confirmPassword != password) {
        confirmPasswordError = "Passwords do not match";
        isValid = false;
      } else {
        confirmPasswordError = null;
      }
    });

    return isValid;
  }

  Future<void> sendOTP() async {
    final phone = phoneController.text.trim();

    if (phone.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Enter phone number")));
      return;
    }

    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(phone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Enter valid 10-digit phone number")),
      );
      return;
    }

    // Prepend +91 automatically for Firebase
    final fullPhone = phone.startsWith('+91') ? phone : '+91$phone';

    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: fullPhone,

      verificationCompleted: (PhoneAuthCredential credential) async {
        phoneCredential = credential;

        setState(() {
          isPhoneVerified = true;
        });

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Auto Verified ✅")));
      },

      verificationFailed: (FirebaseAuthException e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? "Verification failed")),
        );
      },
      codeSent: (String verId, int? resendToken) {
        setState(() {
          verificationId = verId;
          isOTPSent = true;
          canResend = false;
          resendSeconds = 30;
        });

        startTimer();

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("OTP Sent")));
      },
      codeAutoRetrievalTimeout: (String verId) {
        verificationId = verId;
      },
    );
  }

  Future<void> signUpAndSendVerification() async {
    try {
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(
            email: emailController.text.trim(),
            password: passwordController.text.trim(),
          );

      await userCredential.user!.sendEmailVerification();

      String phone = phoneController.text.trim();
      if (!phone.startsWith('+91')) {
        phone = '+91$phone';
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({
            'email': emailController.text.trim(),
            'username': usernameController.text.trim(),
            'mobile': phone,
            'uid': userCredential.user!.uid,
          });

      //  SAVE USER DATA
      final uid = userCredential.user!.uid;
      final pref = await SharedPreferences.getInstance();
      await pref.setString('username_$uid', usernameController.text.trim());
      await pref.setString('email_$uid', emailController.text.trim());

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verification email sent! Check your inbox.'),
        ),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const Loginscreen()),
      );
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message ?? 'Signup failed')));
    }
  }

  void handleSignUp() async {
    //  Validation
    if (emailController.text.isEmpty ||
        passwordController.text.isEmpty ||
        confirmPasswordController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please fill all fields")));
      return;
    }

    // Username validation
    if (!RegExp(r'^[a-zA-Z]+$').hasMatch(usernameController.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Username must contain only letters")),
      );
      return;
    }

    // Password validation
    if (!RegExp(r'^[0-9]+$').hasMatch(passwordController.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Password must contain only numbers")),
      );
      return;
    }

    //  Password match check
    if (passwordController.text != confirmPasswordController.text) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Passwords do not match")));
      return;
    }

    if (!isPhoneVerified) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please verify phone number first")),
      );
      return;
    }

    await signUpAndSendVerification();
  }

  void startTimer() {
    timer?.cancel();

    timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (resendSeconds == 0) {
        setState(() {
          canResend = true;
          timer.cancel();
        });
      } else {
        setState(() {
          resendSeconds--;
        });
      }
    });
  }

  Future<void> verifyOTP() async {
    final otp = otpController.text.trim();

    if (otp.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Enter OTP")));
      return;
    }

    if (verificationId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("No OTP sent yet")));
      return;
    }

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId!,
        smsCode: otp,
      );

      // This is the REAL verification step
      await FirebaseAuth.instance.signInWithCredential(credential);

      setState(() {
        phoneCredential = credential;
        isPhoneVerified = true;
        isOTPSent = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Phone Verified ✅")));
    } catch (e) {
      setState(() {
        isPhoneVerified = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Invalid OTP ❌")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 228, 228, 235),
      // backgroundColor: const Color(0xFFF2F2F2),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Sign Up",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                ),

                const SizedBox(height: 25),

                /// Email
                /// Email
                TextField(
                  controller: emailController,
                  inputFormatters: [
                    FilteringTextInputFormatter.deny(
                      RegExp(r'\s'),
                    ), // ❌ no spaces
                  ],
                  decoration: InputDecoration(
                    hintText: "Email",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.all(15),
                    errorText: emailError,
                  ),
                ),

                const SizedBox(height: 15),

                /// Username
                TextField(
                  controller: usernameController,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'[a-zA-Z ]'), // allow letters and space
                    ),
                    UsernameInputFormatter(), // custom formatter to prevent starting space
                  ],
                  decoration: InputDecoration(
                    hintText: "Username",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.all(15),
                  ),
                ),

                const SizedBox(height: 15),

                /// Password
                TextField(
                  controller: passwordController,
                  obscureText: obscure1,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly, // only numbers
                  ],
                  decoration: InputDecoration(
                    hintText: "Password",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.all(15),
                    errorText: passwordError,
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscure1 ? Icons.visibility : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() {
                          obscure1 = !obscure1;
                        });
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                /// Confirm Password
                TextField(
                  controller: confirmPasswordController,
                  obscureText: obscure2,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    hintText: "Re-enter Password",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.all(15),
                    errorText: confirmPasswordError,
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscure2 ? Icons.visibility : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() {
                          obscure2 = !obscure2;
                        });
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10), // max 10 digits
                  ],
                  enabled: !isPhoneVerified,
                  onChanged: (value) {
                    timer?.cancel();
                    setState(() {
                      isOTPSent = false;
                      verificationId = null;
                      isPhoneVerified = false;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: "Phone Number",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.all(15),
                  ),
                ),

                const SizedBox(height: 15),

                // Send OTP button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (isOTPSent || isPhoneVerified) ? null : sendOTP,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      isPhoneVerified
                          ? "Verified ✅"
                          : (isOTPSent ? "OTP Sent" : "Send OTP"),
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                if (isOTPSent) ...[
                  TextField(
                    controller: otpController,
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      setState(() {});
                    },
                    decoration: InputDecoration(
                      hintText: "Enter OTP",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.all(15),
                    ),
                  ),

                  const SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        canResend
                            ? "Didn't receive OTP?"
                            : "Resend in $resendSeconds s",
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(width: 10),
                      TextButton(
                        onPressed: canResend ? sendOTP : null,
                        child: const Text("Resend"),
                      ),
                    ],
                  ),

                  // ✅ Verify OTP Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: otpController.text.isEmpty ? null : verifyOTP,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text("Verify OTP"),
                    ),
                  ),
                ],

                const SizedBox(height: 10),

                if (isPhoneVerified) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (!validateForm()) return;

                        try {
                          // 1. Create email/password user
                          UserCredential userCredential = await FirebaseAuth
                              .instance
                              .createUserWithEmailAndPassword(
                                email: emailController.text.trim(),
                                password: passwordController.text.trim(),
                              );

                          User? user = userCredential.user;
                          if (user == null) {
                            throw Exception("User creation failed");
                          }

                          // 2. Link phone credential (ONLY if available)
                          if (phoneCredential != null) {
                            try {
                              await user.linkWithCredential(phoneCredential!);

                              await user.reload();
                              user = FirebaseAuth.instance.currentUser;

                              print("PHONE IN AUTH: ${user?.phoneNumber}");
                            } catch (e) {
                              // if linking fails, still continue signup
                              print("Phone linking error: $e");
                            }
                          }

                          // 3. Send email verification
                          await user?.sendEmailVerification();

                          // 4. Save to Firestore (your original logic kept)
                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(user?.uid)
                              .set({
                                'uid': user?.uid,
                                'username': usernameController.text,
                                'email': emailController.text.trim(),
                                'mobile': phoneController.text.trim(),
                                'createdAt': DateTime.now(),
                              });

                          if (!mounted) return;

                          showDialog(
                            context: context,
                            barrierDismissible: false,
                            builder: (context) {
                              return AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                title: const Text("Verify Your Email"),
                                content: const Text(
                                  "A verification link has been sent to your email. Please check your inbox and verify your account before logging in.",
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pop(context); // close dialog
                                      Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const Loginscreen(),
                                        ),
                                      );
                                    },
                                    child: const Text("OK"),
                                  ),
                                ],
                              );
                            },
                          );
                        } on FirebaseAuthException catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(e.message ?? 'Signup failed'),
                            ),
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text('Error: $e')));
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text("Sign Up"),
                    ),
                  ),
                ] else ...[
                  const Text(
                    "Verify OTP to enable Sign Up",
                    style: TextStyle(color: Colors.red),
                  ),
                ],

                const SizedBox(height: 10),

                /// Login redirect
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Already have an account? "),
                    TextButton(
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const Loginscreen(),
                          ),
                        );
                      },
                      child: const Text("Sign In"),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    emailController.dispose();
    usernameController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    phoneController.dispose();
    otpController.dispose();
    super.dispose();
  }
}
