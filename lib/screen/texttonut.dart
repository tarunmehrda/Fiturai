import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'premium.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NutritionAnalysisScreen extends StatefulWidget {
  final String userId;
  final Function(int, Map<String, dynamic>?) onTabTapped;

  const NutritionAnalysisScreen({
    super.key,
    required this.userId,
    required this.onTabTapped,
  });

  @override
  _NutritionAnalysisScreenState createState() =>
      _NutritionAnalysisScreenState();
}

class _NutritionAnalysisScreenState extends State<NutritionAnalysisScreen>
    with TickerProviderStateMixin {
  final TextEditingController _foodController = TextEditingController();
  Map<String, dynamic>? _nutritionData;
  bool _isLoading = false;
  bool _isAddingToCart = false;
  String _errorMessage = '';

  // Usage tracking
  int _usageCount = 0;
  bool _isPremium = false;
  bool _isLoadingUsage = true;

  // API call management
  Timer? _apiTimeoutTimer;
  bool _isRetrying = false;
  int _retryCount = 0;
  static const int _maxRetries = 0; // No retries for faster response
  static const Duration _apiTimeout =
      Duration(seconds: 5); // Reduced from 8 to 5 seconds
  static const Duration _networkTimeout =
      Duration(seconds: 1); // Reduced from 2 to 1 second

  // Performance optimizations
  static http.Client? _httpClient;
  static bool _isClientInitialized = false;

  // Cache for recent requests
  static final Map<String, Map<String, dynamic>> _requestCache = {};
  static const int _maxCacheSize = 50; // Increased from 20 for better caching

  // Animation controllers
  late AnimationController _slideController;
  late AnimationController _fadeController;
  late AnimationController _scaleController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  // Example foods for quick input
  final List<String> _exampleFoods = [
    '1 cup rice',
    '2 bananas',
    '200g chicken breast',
    '1 slice pizza',
    '1 apple',
    '1 cup yogurt',
    '1 egg',
    '1 cup milk',
    '1 orange',
    '100g salmon',
  ];

  // Initialize HTTP client for better performance
  static http.Client _getHttpClient() {
    if (!_isClientInitialized) {
      _httpClient = http.Client();
      _isClientInitialized = true;
    }
    return _httpClient!;
  }

  // Clean up HTTP client
  static void _disposeHttpClient() {
    _httpClient?.close();
    _httpClient = null;
    _isClientInitialized = false;
  }

  // Custom refresh indicator widget
  Widget _buildCustomRefreshIndicator() {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.green.shade400,
            Colors.green.shade600,
          ],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.refresh,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Refreshing...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadUsageData();
  }

  void _initializeAnimations() {
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 300), // Reduced from 500
      vsync: this,
    );
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 250), // Reduced from 400
      vsync: this,
    );
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 200), // Reduced from 300
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    ));

    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    ));

    // Start animations faster
    _fadeController.forward();
    Future.delayed(const Duration(milliseconds: 50), () {
      // Reduced from 100
      _slideController.forward();
    });
    Future.delayed(const Duration(milliseconds: 100), () {
      // Reduced from 200
      _scaleController.forward();
    });
  }

  Future<void> _loadUsageData() async {
    try {
      // Check premium status using the new PremiumHelper
      _isPremium = await PremiumHelper.checkUserPremiumStatus(widget.userId);

      // Load usage count from SharedPreferences using the user ID
      final prefs = await SharedPreferences.getInstance();
      _usageCount = prefs.getInt('nutrition_usage_${widget.userId}') ?? 0;

      if (mounted) {
        setState(() {
          _isLoadingUsage = false;
        });
      }
    } catch (e) {
      print('Error loading usage data: $e');
      if (mounted) {
        setState(() {
          _isLoadingUsage = false;
        });
      }
    }
  }

  Future<void> _incrementUsage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _usageCount++;
      await prefs.setInt('nutrition_usage_${widget.userId}', _usageCount);

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      print('Error incrementing usage: $e');
    }
  }

  Future<void> _checkUsageLimit() async {
    if (_isPremium) {
      return; // Premium users have unlimited access
    }

    if (_usageCount >= 2) {
      // Show unlock page when 2 credits are used
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => Premium(userId: widget.userId),
          ),
        );
      }
      return;
    }
  }

  Future<void> _analyzeNutrition() async {
    if (_foodController.text.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a food item';
      });
      return;
    }

    // Check if there's an ongoing request
    if (_isLoading) {
      return;
    }

    // Check usage limit before proceeding
    await _checkUsageLimit();
    if (_usageCount >= 2 && !_isPremium) {
      // Automatically open unlock page when limit is reached
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => Premium(userId: widget.userId),
          ),
        );
      }
      return; // User will be redirected to unlock page
    }

    // Reset retry count for new request
    _retryCount = 0;

    // Show loading state immediately
    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _nutritionData = null;
    });

    // Start API call immediately
    _makeApiCall();
  }

  Future<bool> _checkNetworkConnectivity() async {
    try {
      // Use a faster, more reliable endpoint
      final client = _getHttpClient();
      final result = await client
          .get(Uri.parse('https://httpbin.org/status/200'))
          .timeout(const Duration(milliseconds: 800)); // Reduced to 800ms
      return result.statusCode == 200;
    } catch (e) {
      // Try a backup check with even shorter timeout
      try {
        final fallbackClient = _getHttpClient();
        final result = await fallbackClient
            .get(Uri.parse('https://www.google.com/generate_204'))
            .timeout(const Duration(milliseconds: 500)); // Very short timeout
        return result.statusCode == 204;
      } catch (e) {
        return false;
      }
    }
  }

  Future<void> _makeApiCall() async {
    try {
      // Check cache first for faster response
      String cacheKey =
          '${widget.userId}_${_foodController.text.trim().toLowerCase()}';
      if (_requestCache.containsKey(cacheKey)) {
        print('📦 Using cached result for: ${_foodController.text}');
        if (mounted) {
          setState(() {
            _nutritionData = _requestCache[cacheKey];
            _isLoading = false;
            _isRetrying = false;
          });
        }
        // Increment usage for cached result
        await _incrementUsage();
        return;
      }

      // Quick network check with shorter timeout
      bool isConnected = await _checkNetworkConnectivity();
      if (!isConnected) {
        _handleApiError(
            'No internet connection. Please check your network and try again.');
        return;
      }

      // Set up timeout timer
      _apiTimeoutTimer = Timer(_apiTimeout, () {
        if (mounted && _isLoading) {
          _handleApiTimeout();
        }
      });

      final client = _getHttpClient();
      final response = await client
          .post(
            Uri.parse('https://health-ai-4.onrender.com/nutrition'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Connection': 'keep-alive',
              'Cache-Control': 'max-age=3600', // Enable caching
              'User-Agent': 'Fiturai/1.0',
              'Accept-Encoding': 'gzip, deflate', // Enable compression
              'Keep-Alive': 'timeout=5, max=1000', // Connection pooling
            },
            body: jsonEncode({
              'userId': widget.userId,
              'foodName': _foodController.text.trim(),
            }),
          )
          .timeout(_apiTimeout);

      // Cancel timeout timer since we got a response
      _apiTimeoutTimer?.cancel();

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        // Cache the successful response
        _addToCache(cacheKey, responseData);

        // Increment usage count on successful analysis
        await _incrementUsage();

        if (mounted) {
          setState(() {
            _nutritionData = responseData;
            _isLoading = false;
            _isRetrying = false;
          });
        }
      } else {
        _handleApiError('Server error: ${response.statusCode}');
      }
    } on TimeoutException {
      _apiTimeoutTimer?.cancel();
      _handleApiTimeout();
    } on http.ClientException catch (e) {
      _apiTimeoutTimer?.cancel();
      _handleApiError('Network error: ${e.message}');
    } catch (e) {
      _apiTimeoutTimer?.cancel();
      _handleApiError('Unexpected error: ${e.toString()}');
    }
  }

  void _addToCache(String key, Map<String, dynamic> data) {
    // Add to cache and maintain size limit
    _requestCache[key] = data;
    if (_requestCache.length > _maxCacheSize) {
      // Remove oldest entry
      String oldestKey = _requestCache.keys.first;
      _requestCache.remove(oldestKey);
    }
  }

  void _handleApiTimeout() {
    if (mounted) {
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Request timed out. Please check your connection and try again.';
      });
    }
  }

  void _handleApiError(String error) {
    if (_retryCount < _maxRetries && !_isRetrying) {
      _retryCount++;
      setState(() {
        _isRetrying = true;
        _errorMessage = 'Retrying... (${_retryCount}/$_maxRetries)';
      });

      // Faster retry with shorter delay
      Future.delayed(Duration(milliseconds: 200), () {
        // Reduced from 500 to 200ms
        if (mounted) {
          _makeApiCall();
        }
      });
    } else {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isRetrying = false;
          _errorMessage = error;
        });
      }
    }
  }

  Future<void> _retryApiCall() async {
    if (_isLoading) return;

    setState(() {
      _retryCount = 0;
      _isRetrying = false;
      _errorMessage = '';
    });

    await _makeApiCall();
  }

  Future<void> _addToCart() async {
    if (_nutritionData == null) return;

    setState(() {
      _isAddingToCart = true;
    });

    try {
      // Switch to Cart tab (index 1) instead of navigating to separate page
      widget.onTabTapped(1, _nutritionData);

      // Show success feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added to cart successfully!'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isAddingToCart = false;
        });
      }
    }
  }

  Future<void> _refreshData() async {
    // Cancel any ongoing API calls
    _apiTimeoutTimer?.cancel();

    // Clear cache for fresh data
    clearCache();

    // Reset all states
    setState(() {
      _isLoading = false;
      _isRetrying = false;
      _retryCount = 0;
      _errorMessage = '';
      _nutritionData = null;
    });

    // Reload usage data
    await _loadUsageData();

    // Show success feedback
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Page refreshed successfully'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _setExampleFood(String food) {
    _foodController.text = food;
    // Add a smaller delay to ensure UI updates before API call
    Future.delayed(Duration(milliseconds: 25), () {
      // Reduced from 50
      _analyzeNutrition();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingUsage) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // AI-Powered Nutrition Feature Card
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.green.withOpacity(0.3),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.auto_awesome,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'AI-Powered Nutrition',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Instant nutrition facts from food descriptions',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_isPremium)
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.green.shade700,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.verified,
                                    color: Colors.white, size: 14),
                                SizedBox(width: 4),
                                Text(
                                  'Premium',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: 12),
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _isPremium
                            ? 'Unlimited requests (Premium)'
                            : 'Limited to 2 requests',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 32),

              // Describe your food section
              Text(
                'Describe your food',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              SizedBox(height: 16),

              // Text input field
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _foodController,
                  enabled: !(_usageCount >= 2 && !_isPremium) && !_isLoading,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText:
                        'e.g., "2 slices of whole wheat bread with peanut butter"',
                    hintStyle: TextStyle(
                      color: Colors.grey.shade400,
                      fontSize: 14,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(16),
                    suffixIcon: _isLoading
                        ? Padding(
                            padding: EdgeInsets.all(16),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.green),
                              ),
                            ),
                          )
                        : Icon(
                            Icons.search,
                            color: Colors.grey.shade400,
                          ),
                  ),
                  onSubmitted: (_) => _analyzeNutrition(),
                  onChanged: (value) {
                    // Clear error message when user starts typing
                    if (_errorMessage.isNotEmpty) {
                      setState(() {
                        _errorMessage = '';
                      });
                    }
                  },
                ),
              ),
              SizedBox(height: 20),

              // Calculate Nutrition Button
              Container(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading
                      ? null
                      : (_usageCount >= 2 && !_isPremium)
                          ? () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      Premium(userId: widget.userId),
                                ),
                              );
                            }
                          : _analyzeNutrition,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            ),
                            SizedBox(width: 12),
                            Text(
                              _isRetrying ? 'Retrying...' : 'Analyzing...',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.calculate, size: 20),
                            SizedBox(width: 8),
                            Text(
                              _usageCount >= 2 && !_isPremium
                                  ? 'Upgrade to Continue'
                                  : 'Calculate Nutrition',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                ),
              ),

              if (_errorMessage.isNotEmpty)
                Container(
                  margin: EdgeInsets.only(top: 12),
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _errorMessage,
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                      if (!_isLoading && _errorMessage.contains('error') ||
                          _errorMessage.contains('timeout'))
                        Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: TextButton(
                            onPressed: _retryApiCall,
                            child: Text(
                              'Retry',
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

              // Nutrition Results
              if (_nutritionData != null) ...[
                SizedBox(height: 32),
                _buildNutritionResults(),
              ],

              // Try these examples section
              SizedBox(height: 32),
              Text(
                'Try these examples',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: _exampleFoods
                    .map((food) => GestureDetector(
                          onTap:
                              _isLoading ? null : () => _setExampleFood(food),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: _isLoading
                                  ? Colors.grey.shade100
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.grey.shade200),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              food,
                              style: TextStyle(
                                color: _isLoading
                                    ? Colors.grey.shade400
                                    : Colors.black87,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNutritionResults() {
    final data = _nutritionData!;
    final calculated = data['calculatedNutrition'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Nutrition Results Heading
        Text(
          'Nutrition Results',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 16),

        // Food Item Summary Card
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.green.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.restaurant,
                  color: Colors.green.shade700,
                  size: 20,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['foodName'] ?? 'Unknown Food',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade800,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Input: ${data['inputQuantity'] ?? ''}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    Text(
                      'Quantity: 1 pieces',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 16),

        // Nutrition Summary Cards (2x2 Grid)
        GridView.count(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.2,
          children: [
            _buildNutritionCard(
              'Calories',
              '${calculated['calories'] ?? '0'} ',
              Icons.local_fire_department,
              Colors.orange.shade700,
            ),
            _buildNutritionCard(
              'Protein',
              '${calculated['protein'] ?? '0'}',
              Icons.unfold_more,
              Colors.blue.shade700,
            ),
            _buildNutritionCard(
              'Carbs',
              '${calculated['carbohydrates'] ?? '0'} ',
              Icons.dashboard,
              Colors.amber.shade700,
            ),
            _buildNutritionCard(
              'Fat',
              '${calculated['fat'] ?? '0'} ',
              Icons.opacity,
              Colors.purple.shade700,
            ),
          ],
        ),
        SizedBox(height: 24),

        // Add to My Diet Button
        Container(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isAddingToCart ? null : _addToCart,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: _isAddingToCart
                ? SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.add, size: 16),
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Add to My Diet',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildNutritionCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              icon,
              color: color,
              size: 20,
            ),
          ),
          SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _foodController.dispose();
    _slideController.dispose();
    _fadeController.dispose();
    _scaleController.dispose();
    _apiTimeoutTimer?.cancel();
    super.dispose();
  }

  // Clear cache when needed
  static void clearCache() {
    _requestCache.clear();
  }

  // Dispose HTTP client when app is closing
  static void disposeHttpClient() {
    _disposeHttpClient();
  }
}
