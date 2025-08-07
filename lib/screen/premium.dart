import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'active_plan.dart';

// PremiumHelper class for checking premium status
class PremiumHelper {
  static Future<bool> checkUserPremiumStatus(String userId) async {
    try {
      print('🔍 Checking premium status for user: $userId');

      // Fetch user profile to get phone number
      final profileResponse = await http.get(
        Uri.parse('https://login-10-r5e6.onrender.com/profile/$userId'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      print('📡 Profile response status: ${profileResponse.statusCode}');

      if (profileResponse.statusCode == 200) {
        final data = jsonDecode(profileResponse.body);
        final userData = data['user'];

        if (userData != null) {
          final phoneNumber =
              userData['phone'] ?? userData['phoneNumber'] ?? '';

          print('📱 User phone number: $phoneNumber');

          if (phoneNumber.isEmpty) {
            print('⚠️ No phone number found for user');
            return false;
          }

          // Check subscription status via new API
          final subscriptionResponse = await http
              .get(
                Uri.parse(
                    'https://qr-code-1-rvgf.onrender.com/subscription-status/$phoneNumber'),
              )
              .timeout(const Duration(seconds: 10));

          print(
              '📡 Subscription response status: ${subscriptionResponse.statusCode}');
          print('📡 Subscription response body: ${subscriptionResponse.body}');

          if (subscriptionResponse.statusCode == 200) {
            final subscriptionData = jsonDecode(subscriptionResponse.body);
            final isActive =
                subscriptionData['subscription']?['status'] == 'active' ||
                    false;

            print('✅ Premium status check completed: $isActive');
            return isActive;
          } else {
            print(
                '❌ Subscription status check failed: ${subscriptionResponse.statusCode}');
            return false;
          }
        } else {
          print('❌ No user data found in profile response');
          return false;
        }
      } else {
        print('❌ Profile fetch failed: ${profileResponse.statusCode}');
        return false;
      }
    } catch (e) {
      print('❌ Error checking premium status: $e');
      return false;
    }
  }
}

class Premium extends StatefulWidget {
  final String userId;

  const Premium({super.key, required this.userId});

  @override
  State<Premium> createState() => _PremiumState();
}

class _PremiumState extends State<Premium> with TickerProviderStateMixin {
  String? _userName;
  String? _phoneNumber;
  bool _isLoading = true;
  String _selectedPlan = 'weekly';
  bool _isGeneratingPayment = false;
  String? _paymentSessionId;
  String? _upiLink;
  String? _qrCodeData;
  List<String> _instructions = [];
  Map<String, dynamic>? _upiDetails;
  String? _transactionId;
  bool _isVerifying = false;
  String _message = '';
  bool _isSuccess = false;
  bool _isUpiSystemActive = true;
  String _upiStatusMessage = '';

  // Subscription status
  bool _isPremium = false;
  Map<String, dynamic>? _currentSubscription;
  bool _isLoadingSubscription = true;

  // Track used transaction IDs to prevent reuse
  Set<String> _usedTransactionIds = {};

  // Enhanced animation controllers
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _scaleController;
  late AnimationController _bounceController;
  late AnimationController _pulseController;

  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _bounceAnimation;
  late Animation<double> _pulseAnimation;

  // Modern color scheme
  final Color _primaryColor = Color(0xFF6366F1); // Indigo
  final Color _secondaryColor = Color(0xFF8B5CF6); // Purple
  final Color _accentColor = Color(0xFF06B6D4); // Cyan
  final Color _successColor = Color(0xFF10B981); // Emerald
  final Color _warningColor = Color(0xFFF59E0B); // Amber
  final Color _errorColor = Color(0xFFEF4444); // Red
  final Color _backgroundColor = Color(0xFFFAFAFA);
  final Color _surfaceColor = Colors.white;
  final Color _textPrimary = Color(0xFF1F2937);
  final Color _textSecondary = Color(0xFF6B7280);

  final Map<String, Map<String, dynamic>> _plans = {
    'weekly': {
      'price': '49',
      'duration': '1 Week',
      'color': Color(0xFF6366F1),
      'gradient': [Color(0xFF6366F1), Color(0xFF8B5CF6)],
      'icon': Icons.weekend,
      'isPopular': false,
    },
    'monthly': {
      'price': '149',
      'duration': '1 Month',
      'color': Color(0xFF10B981),
      'gradient': [Color(0xFF10B981), Color(0xFF059669)],
      'icon': Icons.calendar_month,
      'isPopular': true,
    },
    'lifetime': {
      'price': '499',
      'duration': 'Lifetime',
      'color': Color(0xFF8B5CF6),
      'gradient': [Color(0xFF8B5CF6), Color(0xFF7C3AED)],
      'icon': Icons.all_inclusive,
      'isPopular': false,
    },
  };

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _fetchUserData();
    _checkUpiStatus();
    _loadUsedTransactionIds();
  }

  void _initAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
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

    _bounceAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _bounceController,
      curve: Curves.bounceOut,
    ));

    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    // Staggered animation sequence
    _fadeController.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      _slideController.forward();
    });
    Future.delayed(const Duration(milliseconds: 400), () {
      _scaleController.forward();
    });
    Future.delayed(const Duration(milliseconds: 600), () {
      _bounceController.forward();
    });

    // Start pulse animation
    _pulseController.repeat(reverse: true);
  }

  Future<void> _fetchUserData() async {
    try {
      print('🔍 Fetching user data for userId: ${widget.userId}');

      final response = await http.get(
        Uri.parse(
            'https://login-10-r5e6.onrender.com/profile/${widget.userId}'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      print('📡 Profile response status: ${response.statusCode}');
      print('📡 Profile response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final userData = data['user'];

        if (userData != null) {
          final userName = userData['name'] ?? 'User';
          final phoneNumber =
              userData['phone'] ?? userData['phoneNumber'] ?? '';

          print('✅ User data fetched successfully');
          print('Name: $userName');
          print('Phone: $phoneNumber');

          setState(() {
            _userName = userName;
            _phoneNumber = phoneNumber;
            _isLoading = false;
          });

          // Check UPI status and subscription status after user data is loaded
          _checkUpiStatus();
          _checkCurrentSubscription();
        } else {
          print('❌ No user data found in response');
          setState(() {
            _userName = 'User';
            _phoneNumber = '';
            _isLoading = false;
            _message = 'Could not load user profile data.';
          });
        }
      } else {
        print('❌ Profile fetch failed: ${response.statusCode}');
        setState(() {
          _userName = 'User';
          _phoneNumber = '';
          _isLoading = false;
          _message = 'Failed to load user profile. Please try again.';
        });
      }
    } catch (e) {
      print('❌ Error fetching user data: $e');
      setState(() {
        _userName = 'User';
        _phoneNumber = '';
        _isLoading = false;
        _message = 'Network error: Could not load user profile.';
      });
    }
  }

  Future<void> _generatePayment() async {
    if (_isGeneratingPayment) return;

    // Check if user already has an active subscription
    if (_isPremium && _currentSubscription != null) {
      final currentPlanType =
          _currentSubscription!['planType']?.toString().toLowerCase();
      final selectedPlanType = _selectedPlan.toLowerCase();

      // If user already has the same plan active, prevent duplicate transaction
      if (currentPlanType == selectedPlanType) {
        setState(() {
          _message =
              'You already have an active ${_getPlanDisplayName(_selectedPlan)} plan. Please wait for it to expire or choose a different plan.';
        });
        return;
      }

      // If user has a higher tier plan active, show warning
      if (_isHigherTierPlan(currentPlanType, selectedPlanType)) {
        setState(() {
          _message =
              'You already have a higher tier plan (${_getPlanDisplayName(currentPlanType ?? 'Unknown')}) active. Consider upgrading instead.';
        });
        return;
      }
    }

    setState(() {
      _isGeneratingPayment = true;
      _message = '';
    });

    try {
      // Validate required data
      if (_userName == null || _userName!.isEmpty) {
        setState(() {
          _message = 'User name is required. Please try again.';
          _isGeneratingPayment = false;
        });
        return;
      }

      if (_phoneNumber == null || _phoneNumber!.isEmpty) {
        setState(() {
          _message = 'Phone number is required. Please try again.';
          _isGeneratingPayment = false;
        });
        return;
      }

      final requestBody = {
        'name': _userName!,
        'amount': _plans[_selectedPlan]!['price'],
        'planType': _selectedPlan,
        'phoneNumber': _phoneNumber!,
      };

      print('🚀 Generating payment with data: $requestBody');

      final response = await http
          .post(
            Uri.parse('https://qr-code-1-rvgf.onrender.com/generate-upi'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 30));

      print('📡 Payment generation response status: ${response.statusCode}');
      print('📡 Payment generation response body: ${response.body}');

      if (response.statusCode == 200) {
        final paymentData = jsonDecode(response.body);

        // Validate response data
        if (paymentData['paymentSessionId'] == null) {
          setState(() {
            _message = 'Invalid payment response: Missing payment session ID.';
            _isGeneratingPayment = false;
          });
          return;
        }

        setState(() {
          _paymentSessionId = paymentData['paymentSessionId'];
          _upiLink = paymentData['upiLink'];
          _qrCodeData = paymentData['qrCode'];
          _instructions = List<String>.from(paymentData['instructions'] ?? []);
          _upiDetails = paymentData['upiDetails'];
          _isGeneratingPayment = false;
          _message = 'Payment generated successfully!';
        });

        // Clear used transaction IDs for new payment session
        _clearUsedTransactionIdsForNewSession();

        print('✅ Payment generated successfully');
        print('Payment Session ID: $_paymentSessionId');
        print('UPI Link: $_upiLink');
        print('QR Code available: ${_qrCodeData != null}');
        print('Instructions count: ${_instructions.length}');
        print('UPI Details: $_upiDetails');
      } else {
        String errorMessage = 'Failed to generate payment.';
        try {
          final errorData = jsonDecode(response.body);
          errorMessage =
              errorData['message'] ?? errorData['error'] ?? errorMessage;
        } catch (e) {
          errorMessage = 'Server error: ${response.statusCode}';
        }

        setState(() {
          _message = errorMessage;
          _isGeneratingPayment = false;
        });

        print('❌ Payment generation failed: $errorMessage');
      }
    } catch (e) {
      print('❌ Payment generation error: $e');
      setState(() {
        _message = 'Network error: ${e.toString()}';
        _isGeneratingPayment = false;
      });
    }
  }

  // Helper function to check if current plan is higher tier than selected plan
  bool _isHigherTierPlan(String? currentPlan, String selectedPlan) {
    final planHierarchy = {
      'weekly': 1,
      'monthly': 2,
      'lifetime': 3,
    };

    final currentTier = planHierarchy[currentPlan] ?? 0;
    final selectedTier = planHierarchy[selectedPlan] ?? 0;

    return currentTier > selectedTier;
  }

  // Helper function to check if selected plan is disabled
  bool _isPlanDisabled() {
    if (_isPremium && _currentSubscription != null) {
      final currentPlanType =
          _currentSubscription!['planType']?.toString().toLowerCase();
      final selectedPlanType = _selectedPlan.toLowerCase();

      if (currentPlanType == selectedPlanType) {
        return true;
      }
      if (_isHigherTierPlan(currentPlanType, selectedPlanType)) {
        return true;
      }
    }
    return false;
  }

  // Method to validate transaction ID format
  bool _isValidTransactionId(String transactionId) {
    // Check if transaction ID is not empty and has minimum length
    if (transactionId.isEmpty || transactionId.length < 10) {
      return false;
    }

    // Check if transaction ID contains only alphanumeric characters and common UPI formats
    // UPI transaction IDs typically start with letters like T, U, etc. followed by numbers
    final RegExp validFormat = RegExp(r'^[A-Z][A-Z0-9]{9,}$');
    return validFormat.hasMatch(transactionId);
  }

  // Method to check if transaction ID looks suspicious
  bool _isSuspiciousTransactionId(String transactionId) {
    // Check if transaction ID is too short or doesn't match common UPI patterns
    if (transactionId.length < 15) {
      return true;
    }

    // Check if it doesn't start with common UPI prefixes
    final commonPrefixes = ['T', 'U', 'UTR', 'UPI'];
    bool hasCommonPrefix = commonPrefixes
        .any((prefix) => transactionId.toUpperCase().startsWith(prefix));

    return !hasCommonPrefix;
  }

  Future<void> _verifyPayment() async {
    if (_transactionId == null || _transactionId!.isEmpty) {
      setState(() {
        _message = 'Please enter a transaction ID.';
      });
      return;
    }

    // Validate transaction ID format
    if (!_isValidTransactionId(_transactionId!)) {
      setState(() {
        _message = 'Invalid transaction ID format. Please enter a valid UTR.';
      });
      return;
    }

    // Check if transaction ID looks suspicious
    if (_isSuspiciousTransactionId(_transactionId!)) {
      setState(() {
        _message =
            'Warning: This transaction ID format looks unusual. Please double-check before proceeding.';
      });
      return;
    }

    // Check if transaction ID has already been used locally
    if (_usedTransactionIds.contains(_transactionId)) {
      setState(() {
        _message =
            'This transaction ID has already been used. Please enter a different transaction ID.';
      });
      return;
    }

    if (_paymentSessionId == null) {
      setState(() {
        _message = 'Payment session not found. Please generate payment first.';
      });
      return;
    }

    setState(() {
      _isVerifying = true;
      _message = '';
    });

    try {
      // First, check if this transaction ID has already been used on the server
      final checkResponse = await http
          .get(
            Uri.parse(
                'https://qr-code-1-rvgf.onrender.com/check-transaction/$_transactionId'),
          )
          .timeout(const Duration(seconds: 10));

      print(
          '📡 Transaction ID check response status: ${checkResponse.statusCode}');
      print('📡 Transaction ID check response body: ${checkResponse.body}');

      if (checkResponse.statusCode == 200) {
        final checkData = jsonDecode(checkResponse.body);
        if (checkData['used'] == true) {
          setState(() {
            _message =
                'This transaction ID has already been used for another payment. Please use a different transaction ID.';
            _isVerifying = false;
          });
          return;
        }
      } else if (checkResponse.statusCode == 404) {
        // Transaction ID not found on server, proceed with verification
        print(
            'ℹ️ Transaction ID not found on server, proceeding with verification');
      } else {
        // Server error, proceed with verification but log the issue
        print(
            '⚠️ Server error checking transaction ID, proceeding with verification');
      }

      final requestBody = {
        'paymentSessionId': _paymentSessionId,
        'transactionId': _transactionId,
      };

      print('🔍 Verifying payment with data: $requestBody');

      final response = await http
          .post(
            Uri.parse('https://qr-code-1-rvgf.onrender.com/verify-transaction'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 30));

      print('📡 Payment verification response status: ${response.statusCode}');
      print('📡 Payment verification response body: ${response.body}');

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        if (result['success'] == true) {
          setState(() {
            _isSuccess = true;
            _isVerifying = false;
            // Add transaction ID to used set to prevent reuse
            _usedTransactionIds.add(_transactionId!);
          });

          // Save used transaction IDs
          _saveUsedTransactionIds();

          print('✅ Payment verified successfully');
          print('Subscription details: ${result['subscription']}');

          // Refresh subscription status
          _checkCurrentSubscription();

          // Show success dialog with subscription details
          _showSuccessDialog(result['subscription']);

          // Clear transaction ID field
          _clearTransactionId();

          // Show a snackbar with additional information
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '🎉 Premium activated! You now have unlimited access to all features.',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 4),
              action: SnackBarAction(
                label: 'OK',
                textColor: Colors.white,
                onPressed: () {},
              ),
            ),
          );
        } else {
          String errorMessage =
              result['message'] ?? 'Payment verification failed.';
          setState(() {
            _message = errorMessage;
            _isVerifying = false;
          });
          print('❌ Payment verification failed: $errorMessage');
        }
      } else {
        String errorMessage = 'Verification failed. Please try again.';
        try {
          final errorData = jsonDecode(response.body);
          errorMessage =
              errorData['message'] ?? errorData['error'] ?? errorMessage;
        } catch (e) {
          errorMessage = 'Server error: ${response.statusCode}';
        }

        setState(() {
          _message = errorMessage;
          _isVerifying = false;
        });
        print('❌ Payment verification error: $errorMessage');
      }
    } catch (e) {
      print('❌ Payment verification error: $e');
      setState(() {
        _message = 'Network error during verification: ${e.toString()}';
        _isVerifying = false;
      });
    }
  }

  // Method to clear transaction ID and reset payment state
  void _clearTransactionId() {
    setState(() {
      _transactionId = null;
      _paymentSessionId = null;
      _upiLink = null;
      _qrCodeData = null;
      _instructions = [];
      _upiDetails = null;
      _isSuccess = false;
    });
  }

  // Method to save used transaction IDs
  Future<void> _saveUsedTransactionIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
          'used_transaction_ids', _usedTransactionIds.toList());
      print('✅ Used transaction IDs saved: ${_usedTransactionIds.length} IDs');
    } catch (e) {
      print('❌ Error saving used transaction IDs: $e');
    }
  }

  // Method to load used transaction IDs
  Future<void> _loadUsedTransactionIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedIds = prefs.getStringList('used_transaction_ids') ?? [];
      setState(() {
        _usedTransactionIds = savedIds.toSet();
      });
      print('✅ Loaded ${_usedTransactionIds.length} used transaction IDs');
    } catch (e) {
      print('❌ Error loading used transaction IDs: $e');
    }
  }

  // Method to clear all used transaction IDs (for testing)
  Future<void> _clearAllUsedTransactionIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('used_transaction_ids');
      setState(() {
        _usedTransactionIds.clear();
      });
      print('✅ Cleared all used transaction IDs');
    } catch (e) {
      print('❌ Error clearing used transaction IDs: $e');
    }
  }

  // Method to clear used transaction IDs for a new payment session
  void _clearUsedTransactionIdsForNewSession() {
    _usedTransactionIds.clear();
    print('✅ Cleared used transaction IDs for new payment session.');
  }

  Future<void> _checkUpiStatus() async {
    try {
      print('🔍 Checking UPI system status...');

      final response = await http
          .get(
            Uri.parse('https://qr-code-1-rvgf.onrender.com/upi-status'),
          )
          .timeout(const Duration(seconds: 10));

      print('📡 UPI status response: ${response.statusCode}');
      print('📡 UPI status body: ${response.body}');

      if (response.statusCode == 200) {
        final statusData = jsonDecode(response.body);
        if (statusData['status'] != 'active') {
          setState(() {
            _isUpiSystemActive = false;
            _upiStatusMessage = statusData['troubleshooting']?.isNotEmpty
                ? statusData['troubleshooting'][0]
                : 'UPI payment system is currently unavailable. Please try again later.';
          });
          print('⚠️ UPI system is not active: ${statusData['status']}');
        } else {
          setState(() {
            _isUpiSystemActive = true;
            _upiStatusMessage = '';
          });
          print('✅ UPI system is active');
        }
      } else {
        setState(() {
          _isUpiSystemActive = false;
          _upiStatusMessage =
              'Could not check UPI system status. Payments may fail.';
        });
        print('❌ Failed to check UPI status: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _isUpiSystemActive = false;
        _upiStatusMessage = 'Network error. Could not check UPI system status.';
      });
      print('❌ UPI status check error: $e');
    }
  }

  Future<void> _checkCurrentSubscription() async {
    try {
      print('🔍 Checking current subscription for phone: $_phoneNumber');

      if (_phoneNumber != null && _phoneNumber!.isNotEmpty) {
        final response = await http
            .get(
              Uri.parse(
                  'https://qr-code-1-rvgf.onrender.com/subscription-status/$_phoneNumber'),
            )
            .timeout(const Duration(seconds: 15));

        print('📡 Subscription check response status: ${response.statusCode}');
        print('📡 Subscription check response body: ${response.body}');

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final subscription = data['subscription'];

          if (subscription != null && subscription['status'] == 'active') {
            setState(() {
              _isPremium = true;
              _currentSubscription = subscription;
              _isLoadingSubscription = false;
            });
            print('✅ Active subscription found: ${subscription['planType']}');
          } else {
            setState(() {
              _isPremium = false;
              _currentSubscription = null;
              _isLoadingSubscription = false;
            });
            print('ℹ️ No active subscription found');
          }
        } else {
          print(
              '❌ Subscription check failed with status: ${response.statusCode}');
          setState(() {
            _isPremium = false;
            _currentSubscription = null;
            _isLoadingSubscription = false;
          });
        }
      } else {
        print('⚠️ No phone number available for subscription check');
        setState(() {
          _isPremium = false;
          _currentSubscription = null;
          _isLoadingSubscription = false;
        });
      }
    } catch (e) {
      print('❌ Error checking current subscription: $e');
      setState(() {
        _isPremium = false;
        _currentSubscription = null;
        _isLoadingSubscription = false;
      });
    }
  }

  void _showSuccessDialog(Map<String, dynamic>? subscription) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green, size: 28),
              SizedBox(width: 8),
              Text('Payment Successful!'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your premium subscription has been activated successfully!',
                style: TextStyle(fontSize: 16),
              ),
              SizedBox(height: 8),
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Text(
                  '🎉 You now have unlimited access to AI Chatbot and Nutrition Analysis!',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.blue.shade700,
                  ),
                ),
              ),
              if (subscription != null) ...[
                SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Subscription Details:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade700,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                          'Plan: ${_getPlanDisplayName(subscription['planType']?.toString() ?? 'Unknown')}'),
                      Text('Amount: ₹${subscription['amount'] ?? 'Unknown'}'),
                      Text('Status: ${subscription['status'] ?? 'Unknown'}'),
                      if (subscription['activatedAt'] != null) ...[
                        SizedBox(height: 4),
                        Text(
                          'Started: ${_formatDate(subscription['activatedAt'])}',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ],
                      if (subscription['expiresAt'] != null) ...[
                        Text(
                          'Expires: ${_formatDate(subscription['expiresAt'])}',
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: Colors.orange.shade700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'Features Unlocked:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade700,
                  ),
                ),
                SizedBox(height: 8),
                ...(subscription['features'] as List<dynamic>? ?? [])
                    .map((feature) => Padding(
                          padding: EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              Icon(Icons.check_circle,
                                  color: Colors.green, size: 16),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  feature,
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        )),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop(); // Go back to previous screen
              },
              child: Text(
                'Continue',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close dialog
                Navigator.of(context).pop(); // Go back to previous screen
                // Navigate to ActivePlan page
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => ActivePlan(
                      userId: widget.userId,
                      phoneNumber: _phoneNumber ?? '',
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              child: Text('View Active Plan'),
            ),
          ],
        );
      },
    );
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateString;
    }
  }

  // Add method to check if subscription is about to expire
  bool _isSubscriptionExpiringSoon() {
    if (_currentSubscription == null ||
        _currentSubscription!['expiresAt'] == null) {
      return false;
    }

    try {
      final expiryDate = DateTime.parse(_currentSubscription!['expiresAt']);
      final now = DateTime.now();
      final difference = expiryDate.difference(now).inDays;

      // Return true if subscription expires within 3 days
      return difference <= 3 && difference >= 0;
    } catch (e) {
      return false;
    }
  }

  // Add method to get days remaining
  String _getDaysRemaining() {
    if (_currentSubscription == null ||
        _currentSubscription!['expiresAt'] == null) {
      return 'Unknown';
    }

    try {
      final expiryDate = DateTime.parse(_currentSubscription!['expiresAt']);
      final now = DateTime.now();
      final difference = expiryDate.difference(now).inDays;

      if (difference < 0) {
        return 'Expired';
      } else if (difference == 0) {
        return 'Expires today';
      } else if (difference == 1) {
        return '1 day remaining';
      } else {
        return '$difference days remaining';
      }
    } catch (e) {
      return 'Unknown';
    }
  }

  String _getPlanDisplayName(String planType) {
    switch (planType.toLowerCase()) {
      case 'weekly':
        return 'Weekly';
      case 'monthly':
        return 'Monthly';
      case 'lifetime':
        return 'Lifetime';
      default:
        return planType.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: _backgroundColor,
        appBar: AppBar(
          title: Text(
            'Premium Plans',
            style: TextStyle(
              color: _textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 20,
            ),
          ),
          backgroundColor: _surfaceColor,
          elevation: 0,
          iconTheme: IconThemeData(color: _textPrimary),
          centerTitle: true,
        ),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_backgroundColor, _surfaceColor],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _surfaceColor,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 20,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(_primaryColor),
                    strokeWidth: 3,
                  ),
                ),
                SizedBox(height: 20),
                Text(
                  'Loading Premium Plans...',
                  style: TextStyle(
                    color: _textSecondary,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: Text(
          'Premium Plans',
          style: TextStyle(
            color: _textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 22,
          ),
        ),
        backgroundColor: _surfaceColor,
        elevation: 0,
        iconTheme: IconThemeData(color: _textPrimary),
        centerTitle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(20),
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_backgroundColor, _surfaceColor],
          ),
        ),
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16), // Reduced from 24
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Welcome Section with enhanced design
                  ScaleTransition(
                    scale: _scaleAnimation,
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(20), // Reduced from 28
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: _plans[_selectedPlan]!['gradient'],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius:
                            BorderRadius.circular(20), // Reduced from 24
                        boxShadow: [
                          BoxShadow(
                            color: _plans[_selectedPlan]!['color']
                                .withOpacity(0.3),
                            blurRadius: 15, // Reduced from 20
                            offset: Offset(0, 8), // Reduced from 10
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(10), // Reduced from 12
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(
                                      12), // Reduced from 16
                                ),
                                child: Icon(
                                  Icons.star,
                                  color: Colors.white,
                                  size: 24, // Reduced from 28
                                ),
                              ),
                              SizedBox(width: 12), // Reduced from 16
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Welcome back,',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.9),
                                        fontSize: 14, // Reduced from 16
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      _userName ?? 'User',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 24, // Reduced from 28
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 16), // Reduced from 20
                          Container(
                            padding: EdgeInsets.all(12), // Reduced from 16
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius:
                                  BorderRadius.circular(12), // Reduced from 16
                              border: Border.all(
                                color: Colors.white.withOpacity(0.2),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.rocket_launch,
                                  color: Colors.white,
                                  size: 20, // Reduced from 24
                                ),
                                SizedBox(width: 10), // Reduced from 12
                                Expanded(
                                  child: Text(
                                    'Unlock unlimited access to premium features',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 14, // Reduced from 16
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 24), // Reduced from 32

                  // Warning for expiring subscription with enhanced design
                  if (_isPremium &&
                      _currentSubscription != null &&
                      _isSubscriptionExpiringSoon())
                    SlideTransition(
                      position: _slideAnimation,
                      child: Container(
                        width: double.infinity,
                        margin: EdgeInsets.only(bottom: 16), // Reduced from 24
                        padding: EdgeInsets.all(16), // Reduced from 20
                        decoration: BoxDecoration(
                          color: _warningColor.withOpacity(0.1),
                          borderRadius:
                              BorderRadius.circular(16), // Reduced from 20
                          border: Border.all(
                            color: _warningColor.withOpacity(0.3),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _warningColor.withOpacity(0.1),
                              blurRadius: 8, // Reduced from 10
                              offset: Offset(0, 4), // Reduced from 5
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(6), // Reduced from 8
                                  decoration: BoxDecoration(
                                    color: _warningColor,
                                    borderRadius: BorderRadius.circular(
                                        10), // Reduced from 12
                                  ),
                                  child: Icon(
                                    Icons.warning_amber_rounded,
                                    color: Colors.white,
                                    size: 18, // Reduced from 20
                                  ),
                                ),
                                SizedBox(width: 10), // Reduced from 12
                                Text(
                                  'Subscription Expiring Soon',
                                  style: TextStyle(
                                    fontSize: 16, // Reduced from 18
                                    fontWeight: FontWeight.bold,
                                    color: _warningColor,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 10), // Reduced from 12
                            Text(
                              'Your ${_getPlanDisplayName(_currentSubscription!['planType']?.toString() ?? 'Unknown')} plan expires in ${_getDaysRemaining()}. Consider renewing to maintain uninterrupted access.',
                              style: TextStyle(
                                fontSize: 14, // Reduced from 15
                                color: _textSecondary,
                                height: 1.4, // Reduced from 1.5
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Current Subscription Status with enhanced design
                  if (!_isLoadingSubscription &&
                      _isPremium &&
                      _currentSubscription != null)
                    SlideTransition(
                      position: _slideAnimation,
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(20), // Reduced from 24
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [_successColor, Color(0xFF059669)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius:
                              BorderRadius.circular(20), // Reduced from 24
                          boxShadow: [
                            BoxShadow(
                              color: _successColor.withOpacity(0.3),
                              blurRadius: 15, // Reduced from 20
                              offset: Offset(0, 8), // Reduced from 10
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding:
                                      EdgeInsets.all(10), // Reduced from 12
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(
                                        12), // Reduced from 16
                                  ),
                                  child: Icon(
                                    Icons.verified,
                                    color: Colors.white,
                                    size: 20, // Reduced from 24
                                  ),
                                ),
                                SizedBox(width: 12), // Reduced from 16
                                Text(
                                  'Active Premium Plan',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18, // Reduced from 20
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 16), // Reduced from 20
                            Container(
                              padding: EdgeInsets.all(16), // Reduced from 20
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(
                                    12), // Reduced from 16
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.2),
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        _plans[_currentSubscription!['planType']
                                                ?.toString()
                                                .toLowerCase()]?['icon'] ??
                                            Icons.star,
                                        color: Colors.white,
                                        size: 18, // Reduced from 20
                                      ),
                                      SizedBox(width: 6), // Reduced from 8
                                      Text(
                                        '${_getPlanDisplayName(_currentSubscription!['planType']?.toString() ?? 'Unknown')} Plan',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16, // Reduced from 18
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 10), // Reduced from 12
                                  if (_currentSubscription!['activatedAt'] !=
                                      null)
                                    _buildInfoRow(
                                      Icons.play_circle_outline,
                                      'Started: ${_formatDate(_currentSubscription!['activatedAt'])}',
                                    ),
                                  if (_currentSubscription!['expiresAt'] !=
                                      null)
                                    _buildInfoRow(
                                      Icons.schedule,
                                      'Expires: ${_formatDate(_currentSubscription!['expiresAt'])}',
                                      isExpiry: true,
                                    ),
                                ],
                              ),
                            ),
                            SizedBox(height: 16), // Reduced from 20
                            Container(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (context) => ActivePlan(
                                        userId: widget.userId,
                                        phoneNumber: _phoneNumber ?? '',
                                      ),
                                    ),
                                  );
                                },
                                icon: Icon(Icons.visibility,
                                    color: _successColor),
                                label: Text(
                                  'View Active Plan Details',
                                  style: TextStyle(
                                    color: _successColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14, // Reduced from 16
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: _successColor,
                                  padding: EdgeInsets.symmetric(
                                      vertical: 12), // Reduced from 16
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                        12), // Reduced from 16
                                  ),
                                  elevation: 0,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  SizedBox(height: 16), // Reduced from 20
                  // Warning for active subscription with enhanced design
                  if (_isPremium && _currentSubscription != null)
                    SlideTransition(
                      position: _slideAnimation,
                      child: Container(
                        width: double.infinity,
                        margin: EdgeInsets.only(bottom: 16), // Reduced from 24
                        padding: EdgeInsets.all(16), // Reduced from 20
                        decoration: BoxDecoration(
                          color: _primaryColor.withOpacity(0.1),
                          borderRadius:
                              BorderRadius.circular(16), // Reduced from 20
                          border: Border.all(
                            color: _primaryColor.withOpacity(0.3),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _primaryColor.withOpacity(0.1),
                              blurRadius: 8, // Reduced from 10
                              offset: Offset(0, 4), // Reduced from 5
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(6), // Reduced from 8
                                  decoration: BoxDecoration(
                                    color: _primaryColor,
                                    borderRadius: BorderRadius.circular(
                                        10), // Reduced from 12
                                  ),
                                  child: Icon(
                                    Icons.info_outline,
                                    color: Colors.white,
                                    size: 18, // Reduced from 20
                                  ),
                                ),
                                SizedBox(width: 10), // Reduced from 12
                                Text(
                                  'Active Subscription',
                                  style: TextStyle(
                                    fontSize: 16, // Reduced from 18
                                    fontWeight: FontWeight.bold,
                                    color: _primaryColor,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 10), // Reduced from 12
                            Text(
                              'You currently have an active ${_getPlanDisplayName(_currentSubscription!['planType']?.toString() ?? 'Unknown')} plan. '
                              'You can only upgrade to a higher tier plan or wait for your current plan to expire.',
                              style: TextStyle(
                                fontSize: 14, // Reduced from 15
                                color: _textSecondary,
                                height: 1.4, // Reduced from 1.5
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Plan Selection with enhanced design
                  SlideTransition(
                    position: _slideAnimation,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Choose Your Plan',
                          style: TextStyle(
                            fontSize: 22, // Reduced from 24
                            fontWeight: FontWeight.bold,
                            color: _textPrimary,
                          ),
                        ),
                        SizedBox(height: 6), // Reduced from 8
                        Text(
                          'Select the perfect plan for your needs',
                          style: TextStyle(
                            fontSize: 15, // Reduced from 16
                            color: _textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: 20), // Reduced from 24
                      ],
                    ),
                  ),

                  // Enhanced Plan Cards
                  ..._plans.entries.map((entry) {
                    final planName = entry.key;
                    final planData = entry.value;
                    final isSelected = _selectedPlan == planName;
                    final isPopular = planData['isPopular'] == true;

                    // Check if plan should be disabled
                    bool isDisabled = false;
                    String disabledReason = '';

                    if (_isPremium && _currentSubscription != null) {
                      final currentPlanType = _currentSubscription!['planType']
                          ?.toString()
                          .toLowerCase();
                      final planType = planName.toLowerCase();

                      if (currentPlanType == planType) {
                        isDisabled = true;
                        disabledReason = 'Already Active';
                      } else if (_isHigherTierPlan(currentPlanType, planType)) {
                        isDisabled = true;
                        disabledReason = 'Lower Tier';
                      }
                    }

                    return SlideTransition(
                      position: _slideAnimation,
                      child: Container(
                        margin: EdgeInsets.only(bottom: 16), // Reduced from 20
                        child: Stack(
                          children: [
                            // Popular Badge
                            if (isPopular && !isDisabled)
                              Positioned(
                                top: 0,
                                right: 16, // Reduced from 20
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12, // Reduced from 16
                                    vertical: 6, // Reduced from 8
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Color(0xFFFF6B35),
                                        Color(0xFFFF8E53),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(
                                        16), // Reduced from 20
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            Color(0xFFFF6B35).withOpacity(0.3),
                                        blurRadius: 6, // Reduced from 8
                                        offset: Offset(0, 3), // Reduced from 4
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.star,
                                        color: Colors.white,
                                        size: 14, // Reduced from 16
                                      ),
                                      SizedBox(width: 3),
                                      // Reduced from 4
                                      Text(
                                        'MOST POPULAR',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10, // Reduced from 12
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            // Main Plan Card
                            GestureDetector(
                              onTap: isDisabled
                                  ? null
                                  : () {
                                      setState(() {
                                        _selectedPlan = planName;
                                      });
                                    },
                              child: AnimatedContainer(
                                duration: Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                                padding: EdgeInsets.all(20), // Reduced from 24
                                margin: EdgeInsets.only(
                                  top: isPopular && !isDisabled
                                      ? 20
                                      : 0, // Increased from 16 to 20 to give more space for badge
                                ),
                                decoration: BoxDecoration(
                                  color: _surfaceColor,
                                  borderRadius: BorderRadius.circular(
                                      20), // Reduced from 24
                                  border: Border.all(
                                    color: isSelected
                                        ? planData['color']
                                        : isPopular && !isDisabled
                                            ? Color(0xFFFF6B35)
                                            : isDisabled
                                                ? Colors.grey.shade200
                                                : Colors.grey.shade100,
                                    width: isSelected
                                        ? 3
                                        : isPopular && !isDisabled
                                            ? 2
                                            : 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: isSelected
                                          ? planData['color'].withOpacity(0.2)
                                          : isPopular && !isDisabled
                                              ? Color(0xFFFF6B35)
                                                  .withOpacity(0.15)
                                              : Colors.black.withOpacity(0.05),
                                      blurRadius: isSelected
                                          ? 15 // Reduced from 20
                                          : isPopular && !isDisabled
                                              ? 12 // Reduced from 15
                                              : 8, // Reduced from 10
                                      offset: Offset(
                                        0,
                                        isSelected
                                            ? 6 // Reduced from 8
                                            : isPopular && !isDisabled
                                                ? 5 // Reduced from 6
                                                : 3, // Reduced from 4
                                      ),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding:
                                          EdgeInsets.all(12), // Reduced from 16
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: isSelected
                                              ? planData['gradient']
                                              : isPopular && !isDisabled
                                                  ? [
                                                      Color(0xFFFF6B35),
                                                      Color(0xFFFF8E53),
                                                    ]
                                                  : [
                                                      Colors.grey.shade200,
                                                      Colors.grey.shade300
                                                    ],
                                        ),
                                        borderRadius: BorderRadius.circular(
                                            12), // Reduced from 16
                                      ),
                                      child: Icon(
                                        planData['icon'],
                                        color: isSelected ||
                                                (isPopular && !isDisabled)
                                            ? Colors.white
                                            : Colors.grey.shade600,
                                        size: 24, // Reduced from 28
                                      ),
                                    ),
                                    SizedBox(width: 16), // Reduced from 20
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  _getPlanDisplayName(planName),
                                                  style: TextStyle(
                                                    fontSize:
                                                        18, // Reduced from 20
                                                    fontWeight: FontWeight.bold,
                                                    color: isDisabled
                                                        ? _textSecondary
                                                        : _textPrimary,
                                                  ),
                                                ),
                                              ),
                                              if (isDisabled)
                                                Container(
                                                  padding: EdgeInsets.symmetric(
                                                      horizontal:
                                                          10, // Reduced from 12
                                                      vertical:
                                                          4), // Reduced from 6
                                                  decoration: BoxDecoration(
                                                    color: Colors.grey.shade200,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            16), // Reduced from 20
                                                  ),
                                                  child: Text(
                                                    disabledReason,
                                                    style: TextStyle(
                                                      fontSize:
                                                          10, // Reduced from 12
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color:
                                                          Colors.grey.shade600,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          SizedBox(height: 6), // Reduced from 8
                                          Row(
                                            children: [
                                              Text(
                                                '₹${planData['price']}',
                                                style: TextStyle(
                                                  fontSize:
                                                      22, // Reduced from 24
                                                  color: isDisabled
                                                      ? _textSecondary
                                                      : isPopular && !isDisabled
                                                          ? Color(0xFFFF6B35)
                                                          : planData['color'],
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              SizedBox(
                                                  width: 6), // Reduced from 8
                                              Text(
                                                '/ ${planData['duration']}',
                                                style: TextStyle(
                                                  fontSize:
                                                      15, // Reduced from 16
                                                  color: isDisabled
                                                      ? _textSecondary
                                                      : _textSecondary,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              if (isPopular && !isDisabled) ...[
                                                SizedBox(
                                                    width:
                                                        10), // Reduced from 12
                                                Container(
                                                  padding: EdgeInsets.symmetric(
                                                      horizontal:
                                                          6, // Reduced from 8
                                                      vertical:
                                                          3), // Reduced from 4
                                                  decoration: BoxDecoration(
                                                    color: Color(0xFFFF6B35)
                                                        .withOpacity(0.1),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10), // Reduced from 12
                                                    border: Border.all(
                                                      color: Color(0xFFFF6B35)
                                                          .withOpacity(0.3),
                                                      width: 1,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    'BEST VALUE',
                                                    style: TextStyle(
                                                      fontSize:
                                                          9, // Reduced from 10
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Color(0xFFFF6B35),
                                                      letterSpacing: 0.5,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          SizedBox(height: 6), // Reduced from 8
                                          Text(
                                            _getPlanDescription(planName),
                                            style: TextStyle(
                                              fontSize: 13, // Reduced from 14
                                              color: _textSecondary,
                                              height: 1.3, // Reduced from 1.4
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      width: 20, // Reduced from 24
                                      height: 20, // Reduced from 24
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? planData['color']
                                            : isPopular && !isDisabled
                                                ? Color(0xFFFF6B35)
                                                : isDisabled
                                                    ? Colors.grey.shade200
                                                    : Colors.grey.shade100,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isSelected
                                              ? planData['color']
                                              : isPopular && !isDisabled
                                                  ? Color(0xFFFF6B35)
                                                  : Colors.grey.shade300,
                                          width: 2,
                                        ),
                                      ),
                                      child: isSelected
                                          ? Icon(Icons.check,
                                              color: Colors.white,
                                              size: 14) // Reduced from 16
                                          : isDisabled
                                              ? Icon(Icons.block,
                                                  color: Colors.grey.shade600,
                                                  size: 14) // Reduced from 16
                                              : null,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),

                  SizedBox(height: 24), // Reduced from 32

                  // UPI Status Warning with enhanced design
                  if (!_isUpiSystemActive)
                    SlideTransition(
                      position: _slideAnimation,
                      child: Container(
                        width: double.infinity,
                        margin: EdgeInsets.only(bottom: 24),
                        padding: EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: _errorColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _errorColor.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _errorColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.error_outline,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _upiStatusMessage,
                                style: TextStyle(
                                  color: _errorColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Enhanced Payment Section
                  if (_paymentSessionId == null) ...[
                    SlideTransition(
                      position: _slideAnimation,
                      child: Container(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isGeneratingPayment || !_isUpiSystemActive
                              ? null
                              : _generatePayment,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryColor,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(vertical: 20),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            elevation: 0,
                            shadowColor: _primaryColor.withOpacity(0.3),
                          ),
                          child: _isGeneratingPayment
                              ? Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    ),
                                    SizedBox(width: 16),
                                    Text(
                                      'Generating Payment...',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.payment,
                                      size: 24,
                                      color: Colors.white,
                                    ),
                                    SizedBox(width: 12),
                                    Text(
                                      'Generate Payment - ₹${_plans[_selectedPlan]!['price']}',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ] else ...[
                    // Enhanced QR Code and Payment Details
                    SlideTransition(
                      position: _slideAnimation,
                      child: Container(
                        padding: EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: _surfaceColor,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 20,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: _primaryColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Icon(
                                    Icons.qr_code_scanner,
                                    color: _primaryColor,
                                    size: 28,
                                  ),
                                ),
                                SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    'Scan QR Code or Click to Pay',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: _textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 24),

                            // Enhanced QR Code
                            Container(
                              padding: EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: _backgroundColor,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.grey.shade200,
                                  width: 1,
                                ),
                              ),
                              child: _qrCodeData != null &&
                                      _qrCodeData!
                                          .startsWith('data:image/png;base64,')
                                  ? Image.memory(
                                      base64Decode(_qrCodeData!.split(',')[1]),
                                      width: 220,
                                      height: 220,
                                    )
                                  : _upiLink != null
                                      ? QrImageView(
                                          data: _upiLink!,
                                          version: QrVersions.auto,
                                          size: 220.0,
                                          backgroundColor: Colors.white,
                                        )
                                      : Container(
                                          width: 220,
                                          height: 220,
                                          decoration: BoxDecoration(
                                            color: Colors.grey.shade100,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Icon(
                                            Icons.qr_code,
                                            size: 80,
                                            color: Colors.grey.shade400,
                                          ),
                                        ),
                            ),

                            SizedBox(height: 24),

                            // Enhanced UPI Details
                            if (_upiDetails != null) ...[
                              Container(
                                padding: EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: _accentColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: _accentColor.withOpacity(0.3),
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.account_balance_wallet,
                                          color: _accentColor,
                                          size: 24,
                                        ),
                                        SizedBox(width: 12),
                                        Text(
                                          'UPI Details',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: _accentColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 16),
                                    _buildDetailRow('UPI ID',
                                        _upiDetails!['upiId'] ?? 'N/A'),
                                    _buildDetailRow('Amount',
                                        '₹${_upiDetails!['amount'] ?? 'N/A'}'),
                                    _buildDetailRow('Description',
                                        _upiDetails!['description'] ?? 'N/A'),
                                  ],
                                ),
                              ),
                              SizedBox(height: 20),
                            ],

                            // Enhanced Copy UPI ID Button
                            Container(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  if (_upiDetails != null &&
                                      _upiDetails!['upiId'] != null) {
                                    Clipboard.setData(ClipboardData(
                                        text: _upiDetails!['upiId']));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Row(
                                          children: [
                                            Icon(Icons.check_circle,
                                                color: Colors.white),
                                            SizedBox(width: 12),
                                            Expanded(
                                              child: Text(
                                                'UPI ID copied to clipboard: ${_upiDetails!['upiId']}',
                                                style: TextStyle(
                                                    fontWeight:
                                                        FontWeight.w600),
                                              ),
                                            ),
                                          ],
                                        ),
                                        backgroundColor: _successColor,
                                        duration: Duration(seconds: 3),
                                        behavior: SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                    );
                                  }
                                },
                                icon: Icon(Icons.copy, color: Colors.white),
                                label: Text(
                                  'Copy UPI ID',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _accentColor,
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  elevation: 0,
                                ),
                              ),
                            ),
                            SizedBox(height: 28),

                            // Enhanced Instructions
                            if (_instructions.isNotEmpty) ...[
                              Container(
                                padding: EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: _warningColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: _warningColor.withOpacity(0.3),
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.help_outline,
                                          color: _warningColor,
                                          size: 24,
                                        ),
                                        SizedBox(width: 12),
                                        Text(
                                          'Instructions',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: _warningColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 16),
                                    ..._instructions
                                        .asMap()
                                        .entries
                                        .map((entry) {
                                      final index = entry.key;
                                      final instruction = entry.value;
                                      return Padding(
                                        padding: EdgeInsets.only(bottom: 8),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 24,
                                              height: 24,
                                              decoration: BoxDecoration(
                                                color: _warningColor,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Center(
                                                child: Text(
                                                  '${index + 1}',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            SizedBox(width: 12),
                                            Expanded(
                                              child: Text(
                                                instruction,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  color: _textSecondary,
                                                  height: 1.4,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                              SizedBox(height: 24),
                            ],

                            // Enhanced Transaction ID Input
                            Container(
                              decoration: BoxDecoration(
                                color: _backgroundColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.grey.shade200,
                                  width: 1,
                                ),
                              ),
                              child: TextField(
                                decoration: InputDecoration(
                                  labelText: 'Enter Transaction ID',
                                  hintText: 'e.g., UTR882345XYZ',
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.all(20),
                                  labelStyle: TextStyle(
                                    color: _textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  hintStyle: TextStyle(
                                    color: _textSecondary.withOpacity(0.6),
                                  ),
                                  errorText: _transactionId != null &&
                                          _transactionId!.isNotEmpty &&
                                          _usedTransactionIds
                                              .contains(_transactionId)
                                      ? 'This transaction ID has already been used'
                                      : null,
                                  helperText: _usedTransactionIds.isNotEmpty
                                      ? 'Used ${_usedTransactionIds.length} transaction ID(s) in this session'
                                      : null,
                                  helperStyle: TextStyle(
                                    color: _textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                                onChanged: (value) {
                                  _transactionId = value;
                                  if (_message.contains(
                                      'transaction ID has already been used')) {
                                    setState(() {
                                      _message = '';
                                    });
                                  }
                                },
                              ),
                            ),
                            SizedBox(height: 24),

                            // Enhanced Verify Payment Button
                            Container(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _isVerifying ? null : _verifyPayment,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _successColor,
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.symmetric(vertical: 20),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  elevation: 0,
                                  shadowColor: _successColor.withOpacity(0.3),
                                ),
                                child: _isVerifying
                                    ? Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2,
                                            ),
                                          ),
                                          SizedBox(width: 16),
                                          Text(
                                            'Verifying...',
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      )
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.verified,
                                            size: 24,
                                            color: Colors.white,
                                          ),
                                          SizedBox(width: 12),
                                          Text(
                                            'Verify Payment',
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Enhanced Message Display
                  if (_message.isNotEmpty)
                    SlideTransition(
                      position: _slideAnimation,
                      child: Container(
                        margin: EdgeInsets.only(top: 24),
                        padding: EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: _message.contains('error') ||
                                  _message.contains('failed')
                              ? _errorColor.withOpacity(0.1)
                              : _successColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _message.contains('error') ||
                                    _message.contains('failed')
                                ? _errorColor.withOpacity(0.3)
                                : _successColor.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _message.contains('error') ||
                                      _message.contains('failed')
                                  ? Icons.error_outline
                                  : Icons.check_circle_outline,
                              color: _message.contains('error') ||
                                      _message.contains('failed')
                                  ? _errorColor
                                  : _successColor,
                              size: 24,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _message,
                                style: TextStyle(
                                  color: _message.contains('error') ||
                                          _message.contains('failed')
                                      ? _errorColor
                                      : _successColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Helper method to build info rows
  Widget _buildInfoRow(IconData icon, String text, {bool isExpiry = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            icon,
            color: isExpiry
                ? Colors.orange.shade300
                : Colors.white.withOpacity(0.8),
            size: 18,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: isExpiry
                    ? Colors.orange.shade300
                    : Colors.white.withOpacity(0.9),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to build detail rows
  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: TextStyle(
                color: _textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: _textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to get plan description
  String _getPlanDescription(String planType) {
    switch (planType.toLowerCase()) {
      case 'weekly':
        return 'Perfect for trying out premium features';
      case 'monthly':
        return 'Most popular choice! Best balance of value and flexibility';
      case 'lifetime':
        return 'Best value for long-term commitment';
      default:
        return 'Premium features included';
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _scaleController.dispose();
    _bounceController.dispose();
    _pulseController.dispose();
    super.dispose();
  }
}
