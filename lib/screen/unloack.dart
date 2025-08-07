import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'premium.dart';

class Unloack extends StatefulWidget {
  final String userId;
  const Unloack({super.key, required this.userId});

  @override
  State<Unloack> createState() => _UnloackState();
}

class _UnloackState extends State<Unloack> {
  bool isSubscribing = false;
  String? actualUserId;

  @override
  void initState() {
    super.initState();
    _getActualUserId();
  }

  Future<void> _getActualUserId() async {
    // Try to get Firebase Auth user first
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser != null) {
      setState(() {
        actualUserId = firebaseUser.uid;
      });
    } else {
      // Fallback to provided userId
      setState(() {
        actualUserId = widget.userId;
      });
    }
  }

  void _navigateToPremium() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Premium(userId: widget.userId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Unlock Premium"),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.red.withOpacity(0.3)),
                ),
                child:
                    const Icon(Icons.lock_outline, size: 80, color: Colors.red),
              ),
              const SizedBox(height: 20),
              const Text(
                "This feature is premium",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                "Choose from our flexible subscription plans to unlock full access!",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 30),

              // Plan highlights

              ElevatedButton(
                onPressed: _navigateToPremium,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                ),
                child: const Text(
                  "View All Plans",
                  style: TextStyle(fontSize: 18, color: Colors.white),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text(
                  "Maybe Later",
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
