import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:math' as math;

// Import your existing screens
import 'package:fiturai3/screen/profile.dart';
import 'package:fiturai3/screen/login.dart';
import 'package:fiturai3/screen/texttonut.dart' as texttonut;
import 'package:fiturai3/screen/streak.dart';
import 'package:fiturai3/screen/addtocart.dart' as addtocart;
import 'package:fiturai3/screen/chatbot.dart';
import 'package:fiturai3/screen/premium.dart';
import 'package:fiturai3/screen/about.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fiturai',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.green,
        fontFamily: 'Roboto',
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _scaleController;
  late AnimationController _slideController;
  late AnimationController _rotationController;
  late AnimationController _pulseController;

  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _rotationAnimation;
  late Animation<double> _pulseAnimation;

  // Custom logo widget
  Widget _buildLogo() {
    return Image.asset(
      'assets/logo.png',
      width: 80,
      height: 80,
      fit: BoxFit.contain,
    );
  }

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startSplashTimer();
  }

  void _initializeAnimations() {
    // Main animations
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1800),
      vsync: this,
    );
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _rotationController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    // Animation configurations
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _scaleAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic));

    _rotationAnimation = Tween<double>(begin: 0.0, end: 0.1).animate(
      CurvedAnimation(parent: _rotationController, curve: Curves.easeInOut),
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Start animations with staggered timing
    Future.delayed(const Duration(milliseconds: 200), () {
      _fadeController.forward();
    });

    Future.delayed(const Duration(milliseconds: 400), () {
      _scaleController.forward();
    });

    Future.delayed(const Duration(milliseconds: 600), () {
      _slideController.forward();
    });

    Future.delayed(const Duration(milliseconds: 800), () {
      _rotationController.forward();
    });

    Future.delayed(const Duration(milliseconds: 1000), () {
      _pulseController.repeat(reverse: true);
    });
  }

  void _startSplashTimer() {
    Timer(const Duration(seconds: 4), () async {
      await _initializeApp();
      if (mounted) {
        await _checkUserAndNavigate();
      }
    });
  }

  Future<void> _initializeApp() async {
    // Add your app initialization logic here
  }

  Future<void> _checkUserAndNavigate() async {
    final prefs = await SharedPreferences.getInstance();
    final String? userId = prefs.getString('userId');

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => userId == null
            ? const LoginPage()
            : MainPage(
                userId: userId,
                nutritionData: null,
                initialTabIndex: null,
              ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _scaleController.dispose();
    _slideController.dispose();
    _rotationController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // App Icon with animations
              FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: AnimatedBuilder(
                    animation: _rotationAnimation,
                    builder: (context, child) {
                      return Transform.rotate(
                        angle: _rotationAnimation.value * math.pi * 2,
                        child: AnimatedBuilder(
                          animation: _pulseAnimation,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _pulseAnimation.value,
                              child: Container(
                                width: 140,
                                height: 140,
                                decoration: BoxDecoration(
                                  color: Colors
                                      .white, // Changed from green to white
                                  borderRadius: BorderRadius.circular(
                                      25), // Rounded square
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.1),
                                      blurRadius: 10,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                                child: _buildLogo(),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // App Name and Tagline
              SlideTransition(
                position: _slideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    children: [
                      // App Name
                      RichText(
                        text: const TextSpan(
                          style: TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'Roboto',
                          ),
                          children: [
                            TextSpan(
                              text: 'Fitu',
                              style: TextStyle(
                                color: Color(0xFF2E7D32), // Dark green
                              ),
                            ),
                            TextSpan(
                              text: 'rai',
                              style: TextStyle(
                                color: Color(0xFF4CAF50), // Medium green
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Tagline
                      Text(
                        'Complete Nutrition Tracking',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w400,
                          color: Colors.grey[600],
                          letterSpacing: 0.5,
                        ),
                      ),

                      const SizedBox(height: 40),

                      // Loading indicator
                      SizedBox(
                        width: 60,
                        child: LinearProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                            const Color(0xFF4CAF50),
                          ),
                          backgroundColor: Colors.grey[300],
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
    );
  }
}

class MainPage extends StatefulWidget {
  final String userId;
  final Map<String, dynamic>? nutritionData;
  final int? initialTabIndex;

  const MainPage({
    super.key,
    required this.userId,
    this.nutritionData,
    this.initialTabIndex,
  });

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  int _selectedIndex = 0;
  late List<Widget> _pages;
  late AnimationController _appBarController;
  late Animation<double> _appBarAnimation;
  Map<String, dynamic>? _currentNutritionData;

  // Add subscription status tracking
  bool _isPremium = false;
  bool _isLoadingPremiumStatus = true;

  void _onTabTapped(int index, [Map<String, dynamic>? nutritionData]) {
    if (nutritionData != null) {
      _updateNutritionData(nutritionData);
    }
    setState(() {
      _selectedIndex = index;
    });
  }

  void _handleTabTap(int index) {
    // If navigating to ChatBot tab (index 2), refresh subscription status
    if (index == 2) {
      _checkPremiumStatus();
    }
    _onTabTapped(index);
  }

  void _updateNutritionData(Map<String, dynamic> nutritionData) {
    setState(() {
      _currentNutritionData = nutritionData;
      // Recreate the pages with updated nutrition data
      _pages = [
        texttonut.NutritionAnalysisScreen(
            userId: widget.userId, onTabTapped: _onTabTapped),
        addtocart.AddToCartPage(
            nutritionData: _currentNutritionData ??
                {
                  'foodName': '',
                  'inputQuantity': '',
                  'calculatedNutrition': {
                    'calories': '0 kcal',
                    'protein': '0 g',
                    'fat': '0 g',
                    'carbohydrates': '0 g',
                  }
                }),
        ChatBotPage(userId: widget.userId),
        StreakPage(userId: widget.userId),
        Premium(userId: widget.userId),
      ];
    });
  }

  // Add method to check premium status
  Future<void> _checkPremiumStatus() async {
    try {
      print('🔍 MainPage: Checking premium status for user: ${widget.userId}');

      // Use the PremiumHelper to check premium status
      bool isPremium =
          await PremiumHelper.checkUserPremiumStatus(widget.userId);

      if (mounted) {
        setState(() {
          _isPremium = isPremium;
          _isLoadingPremiumStatus = false;
        });
        print('✅ MainPage: Premium status updated - isPremium: $_isPremium');
      }
    } catch (e) {
      print('❌ MainPage: Error checking premium status: $e');
      if (mounted) {
        setState(() {
          _isPremium = false;
          _isLoadingPremiumStatus = false;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();

    // Register observer for app lifecycle changes
    WidgetsBinding.instance.addObserver(this);

    // Initialize app bar animation
    _appBarController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _appBarAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _appBarController, curve: Curves.easeInOut),
    );
    _appBarController.forward();

    // Set initial tab index
    if (widget.initialTabIndex != null) {
      _selectedIndex = widget.initialTabIndex!;
    } else if (widget.nutritionData != null &&
        widget.nutritionData!['foodName']?.isNotEmpty == true) {
      _selectedIndex = 1;
    }

    // Initialize nutrition data
    _currentNutritionData = widget.nutritionData;

    // Initialize pages
    _pages = [
      texttonut.NutritionAnalysisScreen(
          userId: widget.userId, onTabTapped: _onTabTapped),
      addtocart.AddToCartPage(
          nutritionData: _currentNutritionData ??
              {
                'foodName': '',
                'inputQuantity': '',
                'calculatedNutrition': {
                  'calories': '0 kcal',
                  'protein': '0 g',
                  'fat': '0 g',
                  'carbohydrates': '0 g',
                }
              }),
      ChatBotPage(userId: widget.userId),
      StreakPage(userId: widget.userId),
      Premium(userId: widget.userId),
    ];

    // Check premium status when app starts
    _checkPremiumStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    print('🔄 App lifecycle state changed: $state');

    if (state == AppLifecycleState.resumed) {
      print('📱 App resumed');
    } else if (state == AppLifecycleState.paused) {
      print('📱 App paused');
    } else if (state == AppLifecycleState.inactive) {
      print('📱 App inactive');
    } else if (state == AppLifecycleState.detached) {
      print('📱 App detached');
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userId');
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
  }

  @override
  void dispose() {
    // Remove observer
    WidgetsBinding.instance.removeObserver(this);
    _appBarController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: AnimatedBuilder(
          animation: _appBarAnimation,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(0, -50 * (1 - _appBarAnimation.value)),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: AppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  title: Row(
                    children: [
                      Container(
                        width: 35,
                        height: 35,
                        decoration: BoxDecoration(
                          color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.restaurant_menu,
                          color: Color(0xFF4CAF50),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Fiturai',
                        style: TextStyle(
                          color: Colors.black87,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  leading: Builder(
                    builder: (context) => Container(
                      margin: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.menu, color: Color(0xFF4CAF50)),
                        onPressed: () {
                          Scaffold.of(context).openDrawer();
                        },
                      ),
                    ),
                  ),
                  actions: [
                    Container(
                      margin: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        icon:
                            const Icon(Icons.person, color: Color(0xFF4CAF50)),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  Profile(userId: widget.userId),
                            ),
                          );
                        },
                        tooltip: 'Profile',
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      drawer: Container(
        width: 280,
        child: Drawer(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 20,
                  offset: const Offset(5, 0),
                ),
              ],
            ),
            child: Column(
              children: [
                // Header with gradient background
                Container(
                  height: 180, // Reduced from 200 to fix overflow
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFF4CAF50), // Light green
                        const Color(0xFF66BB6A), // Lighter green
                      ],
                    ),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(30),
                      bottomRight: Radius.circular(30),
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding:
                          const EdgeInsets.only(left: 20, right: 20, top: 0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // App Icon with animation
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                                width: 1,
                              ),
                            ),
                            child: Image.asset(
                              'assets/logo.png',
                              width: 32,
                              height: 32,
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(height: 0),
                          // App Name
                          const Text(
                            'Fiturai',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Tagline
                          Text(
                            'Complete Nutrition Tracking',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Menu Items
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                        vertical: 16), // Reduced from 20
                    children: [
                      _buildAnimatedDrawerItem(
                        Icons.smart_toy,
                        'Nutrition Analysis',
                        'Analyze your food nutrition',
                        0,
                      ),
                      _buildAnimatedDrawerItem(
                        Icons.shopping_cart,
                        'Cart',
                        'View your nutrition cart',
                        1,
                      ),
                      _buildAnimatedDrawerItem(
                        Icons.chat,
                        'AI Chat',
                        'Get nutrition advice',
                        2,
                      ),
                      _buildAnimatedDrawerItem(
                        Icons.local_fire_department,
                        'Streak',
                        'Track your progress',
                        3,
                      ),
                      _buildAnimatedDrawerItem(
                        Icons.star,
                        'Premium',
                        'Unlock premium features',
                        4,
                      ),

                      const SizedBox(height: 16), // Reduced from 20

                      // Divider with gradient
                      Container(
                        height: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.grey.shade200,
                              Colors.grey.shade300,
                              Colors.grey.shade200,
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16), // Reduced from 20

                      // About Section
                      _buildAnimatedDrawerItem(
                        Icons.info_outline,
                        'About',
                        'Learn more about Fiturai',
                        -1,
                        isSpecial: true,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.of(context).push(
                            PageRouteBuilder(
                              pageBuilder:
                                  (context, animation, secondaryAnimation) =>
                                      const AboutPage(),
                              transitionsBuilder: (context, animation,
                                  secondaryAnimation, child) {
                                return SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(1.0, 0.0),
                                    end: Offset.zero,
                                  ).animate(CurvedAnimation(
                                    parent: animation,
                                    curve: Curves.easeInOut,
                                  )),
                                  child: child,
                                );
                              },
                              transitionDuration:
                                  const Duration(milliseconds: 300),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 16), // Reduced from 20

                      // Logout Section
                      _buildAnimatedDrawerItem(
                        Icons.logout,
                        'Logout',
                        'Sign out of your account',
                        -1,
                        isSpecial: true,
                        isLogout: true,
                        onTap: _logout,
                      ),

                      // Add bottom padding to prevent overflow
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _pages[_selectedIndex],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(25),
            topRight: Radius.circular(25),
          ),
          child: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: _handleTabTap,
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            selectedItemColor: const Color(0xFF4CAF50),
            unselectedItemColor: Colors.grey[400],
            selectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w400,
              fontSize: 11,
            ),
            items: [
              _buildBottomNavItem(Icons.smart_toy, 'Nutrition', 0),
              _buildBottomNavItem(Icons.shopping_cart_outlined, 'Cart', 1),
              _buildBottomNavItem(Icons.chat_bubble_outline, 'Chat', 2),
              _buildBottomNavItem(
                  Icons.local_fire_department_outlined, 'Streak', 3),
              _buildBottomNavItem(Icons.star_outline, 'Premium', 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerItem(IconData icon, String title, int index) {
    final isSelected = _selectedIndex == index;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isSelected
                ? Colors.white.withValues(alpha: 0.2)
                : Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: Colors.white,
            size: 22,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: Colors.white,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        onTap: () {
          Navigator.pop(context);
          _handleTabTap(index);
        },
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        tileColor: isSelected
            ? Colors.white.withValues(alpha: 0.1)
            : Colors.transparent,
      ),
    );
  }

  BottomNavigationBarItem _buildBottomNavItem(
      IconData icon, String label, int index) {
    final isSelected = _selectedIndex == index;
    return BottomNavigationBarItem(
      icon: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF4CAF50).withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          size: isSelected ? 26 : 24,
        ),
      ),
      label: label,
    );
  }

  Widget _buildAnimatedDrawerItem(
      IconData icon, String title, String subtitle, int index,
      {bool isSpecial = false, bool isLogout = false, VoidCallback? onTap}) {
    final isSelected = _selectedIndex == index;

    // Define colors based on item type
    Color iconColor;
    Color backgroundColor;
    Color textColor;

    if (isLogout) {
      iconColor = const Color(0xFFEF4444); // Red for logout
      backgroundColor = const Color(0xFFFEF2F2); // Light red background
      textColor = const Color(0xFFDC2626); // Dark red text
    } else if (isSpecial) {
      iconColor = const Color(0xFF4CAF50); // Green for special items
      backgroundColor = const Color(0xFFF0F9F0); // Light green background
      textColor = const Color(0xFF2E7D32); // Dark green text
    } else {
      iconColor =
          isSelected ? const Color(0xFF4CAF50) : const Color(0xFF6B7280);
      backgroundColor =
          isSelected ? const Color(0xFFF0F9F0) : Colors.transparent;
      textColor =
          isSelected ? const Color(0xFF2E7D32) : const Color(0xFF1F2937);
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.symmetric(
          horizontal: 16, vertical: 4), // Reduced vertical margin
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected
              ? const Color(0xFF4CAF50).withValues(alpha: 0.3)
              : Colors.transparent,
          width: 1,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap ??
              () {
                Navigator.pop(context);
                _handleTabTap(index);
              },
          child: Padding(
            padding: const EdgeInsets.all(14), // Reduced padding
            child: Row(
              children: [
                // Icon Container
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.all(10), // Reduced padding
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF4CAF50).withValues(alpha: 0.1)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor,
                    size: 22, // Slightly smaller icon
                  ),
                ),
                const SizedBox(width: 14), // Reduced spacing

                // Text Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: textColor,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w500,
                          fontSize: 15, // Slightly smaller font
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 11, // Smaller subtitle
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),

                // Selection Indicator
                if (isSelected && !isSpecial)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50),
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
