import 'package:fiturai3/main.dart';
import 'package:fiturai3/screen/age.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math' as math;

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLogin = true;
  String _message = '';
  bool _isLoading = false;
  bool _obscurePassword = true;

  // Animation controllers
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _scaleController;
  late AnimationController _logoController;
  late AnimationController _formController;

  // Animations
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _logoAnimation;
  late Animation<double> _formAnimation;

  @override
  void initState() {
    super.initState();

    // Initialize animation controllers
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600), // Reduced from 800
      vsync: this,
    );

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 500), // Reduced from 600
      vsync: this,
    );

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 300), // Reduced from 400
      vsync: this,
    );

    _logoController = AnimationController(
      duration: const Duration(milliseconds: 800), // Reduced from 1200
      vsync: this,
    );

    _formController = AnimationController(
      duration: const Duration(milliseconds: 600), // Reduced from 800
      vsync: this,
    );

    // Setup animations
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    ));

    _logoAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _logoController,
      curve: Curves.elasticOut,
    ));

    _formAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _formController,
      curve: Curves.easeOutCubic,
    ));

    // Start animations
    _startAnimations();
  }

  void _startAnimations() async {
    await Future.delayed(const Duration(milliseconds: 100)); // Reduced delay
    _logoController.forward();

    await Future.delayed(const Duration(milliseconds: 150)); // Reduced delay
    _fadeController.forward();

    await Future.delayed(const Duration(milliseconds: 100)); // Reduced delay
    _slideController.forward();

    await Future.delayed(const Duration(milliseconds: 100)); // Reduced delay
    _formController.forward();

    await Future.delayed(const Duration(milliseconds: 100)); // Reduced delay
    _scaleController.forward();
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _message = '';
      });

      // Show loading state immediately
      _scaleController.reverse();
      await Future.delayed(
          const Duration(milliseconds: 50)); // Very short delay
      _scaleController.forward();

      try {
        // Quick network check
        try {
          await http.get(Uri.parse('https://www.google.com')).timeout(
                const Duration(seconds: 3),
              );
        } catch (e) {
          throw Exception('No internet connection. Please check your network.');
        }

        final url = _isLogin
            ? 'https://login-10-r5e6.onrender.com/login'
            : 'https://login-10-r5e6.onrender.com/register';

        final body = _isLogin
            ? {
                'phone': _phoneController.text.trim(),
                'password': _passwordController.text,
              }
            : {
                'name': _nameController.text.trim(),
                'phone': _phoneController.text.trim(),
                'password': _passwordController.text,
              };

        final response = await http
            .post(
          Uri.parse(url),
          headers: {'Content-Type': 'application/json'},
          body: json.encode(body),
        )
            .timeout(
          const Duration(seconds: 15), // Reduced timeout
          onTimeout: () {
            throw Exception('Request timeout. Please check your connection.');
          },
        );

        final responseData = json.decode(response.body);

        if (response.statusCode == 200) {
          final userId = responseData['user']['id'].toString();
          final email = '${_phoneController.text.trim()}@fiturai.com';
          final password = _passwordController.text;

          // Save user ID to local storage immediately
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('userId', userId);

          if (_isLogin) {
            // Login flow - optimized
            final hasExistingData = responseData['user']['hasProfile'] ?? false;

            if (mounted) {
              // Success animation before navigation
              _scaleController.forward();

              // Navigate immediately, Firebase auth can happen in background
              if (hasExistingData) {
                Navigator.pushReplacement(
                  context,
                  PageRouteBuilder(
                    pageBuilder: (context, animation, secondaryAnimation) =>
                        MainPage(
                      userId: userId,
                      nutritionData: null,
                      initialTabIndex: null,
                    ),
                    transitionsBuilder:
                        (context, animation, secondaryAnimation, child) {
                      return FadeTransition(opacity: animation, child: child);
                    },
                    transitionDuration:
                        const Duration(milliseconds: 300), // Faster transition
                  ),
                );
              } else {
                Navigator.pushReplacement(
                  context,
                  PageRouteBuilder(
                    pageBuilder: (context, animation, secondaryAnimation) =>
                        Age(userId: userId),
                    transitionsBuilder:
                        (context, animation, secondaryAnimation, child) {
                      return SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(1.0, 0.0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      );
                    },
                    transitionDuration:
                        const Duration(milliseconds: 300), // Faster transition
                  ),
                );
              }

              // Firebase auth in background (non-blocking)
              _handleFirebaseAuthInBackground(email, password);
            }
          } else {
            // Registration flow - optimized
            if (mounted) {
              // Success animation
              _scaleController.forward();

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.white),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Registration successful! Click on Login to continue.',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                  backgroundColor: Colors.green,
                  duration: const Duration(seconds: 3), // Reduced duration
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  margin: const EdgeInsets.all(16),
                  action: SnackBarAction(
                    label: 'Login',
                    textColor: Colors.white,
                    onPressed: () {},
                  ),
                ),
              );

              await Future.delayed(
                  const Duration(milliseconds: 300)); // Reduced delay

              Navigator.pushReplacement(
                context,
                PageRouteBuilder(
                  pageBuilder: (context, animation, secondaryAnimation) =>
                      const LoginPage(),
                  transitionsBuilder:
                      (context, animation, secondaryAnimation, child) {
                    return FadeTransition(opacity: animation, child: child);
                  },
                  transitionDuration:
                      const Duration(milliseconds: 300), // Faster transition
                ),
              );

              // Firebase auth in background (non-blocking)
              _handleFirebaseAuthInBackground(email, password);
            }
          }
        } else {
          setState(() {
            _message = responseData['message'] ??
                'An error occurred. Please try again.';
          });

          // Error shake animation
          _shakeAnimation();
        }
      } catch (e) {
        setState(() {
          if (e.toString().contains('timeout')) {
            _message =
                'Connection timeout. Please check your internet connection.';
          } else if (e.toString().contains('SocketException')) {
            _message = 'No internet connection. Please check your network.';
          } else {
            _message = 'Network error. Please try again later.';
          }
        });

        // Error shake animation
        _shakeAnimation();
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  // Handle Firebase auth in background to avoid blocking UI
  Future<void> _handleFirebaseAuthInBackground(
      String email, String password) async {
    try {
      if (_isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      }
      print("Firebase auth completed successfully");
    } catch (firebaseError) {
      print("Firebase auth failed: $firebaseError");
      // Don't show error to user as the main login was successful
    }
  }

  void _shakeAnimation() {
    _formController.reverse().then((_) {
      Future.delayed(const Duration(milliseconds: 100), () {
        // Reduced delay
        if (mounted) {
          _formController.forward();
        }
      });
    });
  }

  String? _validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your phone number';
    }

    final digitsOnly = value.replaceAll(RegExp(r'[^0-9]'), '');

    if (digitsOnly.length != 10) {
      return 'Phone number must be exactly 10 digits';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    if (!_isLogin && value.length > 50) {
      return 'Password must be less than 50 characters';
    }
    return null;
  }

  String? _validateName(String? value) {
    if (!_isLogin) {
      if (value == null || value.trim().isEmpty) {
        return 'Please enter your name';
      }
      if (value.trim().length < 2) {
        return 'Name must be at least 2 characters';
      }
      if (value.trim().length > 50) {
        return 'Name must be less than 50 characters';
      }
    }
    return null;
  }

  void _toggleMode() {
    setState(() {
      _isLogin = !_isLogin;
      _message = '';
      _nameController.clear();
      _phoneController.clear();
      _passwordController.clear();
    });

    // Toggle animation
    _formController.reverse().then((_) {
      _formController.forward();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white,
                Colors.grey[50]!,
                Colors.white,
              ],
            ),
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                children: [
                  const SizedBox(height: 40),

                  // Logo and Welcome Section
                  FadeTransition(
                    opacity: _logoAnimation,
                    child: ScaleTransition(
                      scale: _logoAnimation,
                      child: Column(
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.2),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Image.asset(
                                'assets/logo.png',
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),

                  // Welcome Text
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: Column(
                        children: [
                          Text(
                            _isLogin ? 'Welcome Back!' : 'Create Your Account',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey[800],
                                  fontSize: 28,
                                ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _isLogin
                                ? 'Sign in to continue your fitness journey'
                                : 'Join us to start your fitness journey',
                            style:
                                Theme.of(context).textTheme.bodyLarge?.copyWith(
                                      color: Colors.grey[600],
                                      fontSize: 16,
                                    ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Form Section
                  ScaleTransition(
                    scale: _formAnimation,
                    child: FadeTransition(
                      opacity: _formAnimation,
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.1),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              // Name field (only for registration)
                              if (!_isLogin) ...[
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  child: TextFormField(
                                    controller: _nameController,
                                    decoration: InputDecoration(
                                      labelText: 'Full Name',
                                      labelStyle:
                                          TextStyle(color: Colors.grey[600]),
                                      prefixIcon: Icon(Icons.person_outline,
                                          color: Colors.grey[600]),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                            color: Colors.grey[300]!),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                            color: Colors.grey[300]!),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                            color: Colors.blue[400]!, width: 2),
                                      ),
                                      filled: true,
                                      fillColor: Colors.grey[50],
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 16, vertical: 16),
                                    ),
                                    textCapitalization:
                                        TextCapitalization.words,
                                    validator: _validateName,
                                  ),
                                ),
                                const SizedBox(height: 20),
                              ],

                              // Phone field
                              TextFormField(
                                controller: _phoneController,
                                decoration: InputDecoration(
                                  labelText: 'Phone Number',
                                  labelStyle:
                                      TextStyle(color: Colors.grey[600]),
                                  prefixIcon: Icon(Icons.phone_outlined,
                                      color: Colors.grey[600]),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide:
                                        BorderSide(color: Colors.grey[300]!),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide:
                                        BorderSide(color: Colors.grey[300]!),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                        color: Colors.blue[400]!, width: 2),
                                  ),
                                  filled: true,
                                  fillColor: Colors.grey[50],
                                  hintText: '1234567890',
                                  hintStyle: TextStyle(color: Colors.grey[400]),
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 16),
                                ),
                                keyboardType: TextInputType.phone,
                                validator: _validatePhone,
                              ),

                              const SizedBox(height: 20),

                              // Password field
                              TextFormField(
                                controller: _passwordController,
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  labelStyle:
                                      TextStyle(color: Colors.grey[600]),
                                  prefixIcon: Icon(Icons.lock_outline,
                                      color: Colors.grey[600]),
                                  suffixIcon: IconButton(
                                    icon: AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      child: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_off
                                            : Icons.visibility,
                                        key: ValueKey(_obscurePassword),
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide:
                                        BorderSide(color: Colors.grey[300]!),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide:
                                        BorderSide(color: Colors.grey[300]!),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                        color: Colors.blue[400]!, width: 2),
                                  ),
                                  filled: true,
                                  fillColor: Colors.grey[50],
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 16),
                                ),
                                obscureText: _obscurePassword,
                                validator: _validatePassword,
                              ),

                              const SizedBox(height: 30),

                              // Submit button
                              ScaleTransition(
                                scale: _scaleAnimation,
                                child: SizedBox(
                                  width: double.infinity,
                                  height: 56,
                                  child: ElevatedButton(
                                    onPressed: _isLoading ? null : _submit,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blue[600],
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      shadowColor: Colors.blue.withOpacity(0.3),
                                    ),
                                    child: _isLoading
                                        ? const SizedBox(
                                            height: 24,
                                            width: 24,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : Text(
                                            _isLogin
                                                ? 'Sign In'
                                                : 'Create Account',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 24),

                              // Toggle button
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                child: TextButton(
                                  key: ValueKey(_isLogin),
                                  onPressed: _isLoading ? null : _toggleMode,
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.grey[600],
                                  ),
                                  child: Text.rich(
                                    TextSpan(
                                      text: _isLogin
                                          ? "Don't have an account? "
                                          : 'Already have an account? ',
                                      style: const TextStyle(fontSize: 14),
                                      children: [
                                        TextSpan(
                                          text:
                                              _isLogin ? 'Sign Up' : 'Sign In',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.blue[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Error/Success message
                  if (_message.isNotEmpty) ...[
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _message.toLowerCase().contains('error') ||
                                  _message.toLowerCase().contains('failed')
                              ? Colors.red[50]
                              : Colors.green[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _message.toLowerCase().contains('error') ||
                                    _message.toLowerCase().contains('failed')
                                ? Colors.red[200]!
                                : Colors.green[200]!,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _message.toLowerCase().contains('error') ||
                                      _message.toLowerCase().contains('failed')
                                  ? Icons.error_outline
                                  : Icons.check_circle_outline,
                              color: _message.toLowerCase().contains('error') ||
                                      _message.toLowerCase().contains('failed')
                                  ? Colors.red[600]
                                  : Colors.green[600],
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _message,
                                style: TextStyle(
                                  color: _message
                                              .toLowerCase()
                                              .contains('error') ||
                                          _message
                                              .toLowerCase()
                                              .contains('failed')
                                      ? Colors.red[700]
                                      : Colors.green[700],
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    _scaleController.dispose();
    _logoController.dispose();
    _formController.dispose();
    super.dispose();
  }
}
