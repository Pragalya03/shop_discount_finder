import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import 'home_screen.dart';
import '../services/firestore_service.dart';

class SignupScreen extends StatefulWidget {
  @override
  _SignupScreenState createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController ownerNameController = TextEditingController();
  final TextEditingController shopNameController = TextEditingController();
  final TextEditingController latController = TextEditingController();
  final TextEditingController lonController = TextEditingController();
  final TextEditingController statusController = TextEditingController();
  final TextEditingController imageUrlController = TextEditingController();
  final FirestoreService firestoreService = FirestoreService();
  final ValueNotifier<String> userType = ValueNotifier<String>('customer');

  final Color primaryBlue = Color(0xFF1976D2);
  final Color accentGreen = Color(0xFF4CAF50);
  final Color backgroundColor = Color(0xFFFAFAFA);

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    ownerNameController.dispose();
    shopNameController.dispose();
    latController.dispose();
    lonController.dispose();
    statusController.dispose();
    imageUrlController.dispose();
    super.dispose();
  }

  Future<void> handleSignup() async {
  try {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    // Redirect to HomeScreen with selected userType after successful signup
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => HomeScreen(userType: userType.value),
      ),
    );
  } catch (e) {
    print('Signup error: $e');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Signup Failed: ${e.toString()}")),
    );
  }
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryBlue,
        title: Text('Sign Up', style: TextStyle(color: Colors.white)),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            width: 350,
            padding: EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.shade300,
                  blurRadius: 12,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ValueListenableBuilder<String>(
                  valueListenable: userType,
                  builder: (context, value, _) {
                    return DropdownButtonFormField<String>(
                      value: value,
                      decoration: InputDecoration(
                        labelText: "Select User Type",
                        border: OutlineInputBorder(),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: primaryBlue),
                        ),
                      ),
                      items: ['customer', 'shop_owner']
                          .map((e) => DropdownMenuItem(
                                value: e,
                                child: Text('Sign up as $e'),
                              ))
                          .toList(),
                      onChanged: (v) => userType.value = v!,
                    );
                  },
                ),
                SizedBox(height: 16),
                TextField(
                  controller: emailController,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: primaryBlue),
                    ),
                  ),
                ),
                SizedBox(height: 16),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    border: OutlineInputBorder(),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: primaryBlue),
                    ),
                  ),
                ),
                
                SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentGreen,
                    padding: EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: handleSignup,
                  child: Text("Sign Up", style: TextStyle(fontSize: 16)),
                ),
                SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
