import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'streak.dart';
import '../main.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class AddToCartPage extends StatefulWidget {
  final Map<String, dynamic> nutritionData;

  const AddToCartPage({super.key, required this.nutritionData});

  @override
  State<AddToCartPage> createState() => _AddToCartPageState();
}

class _AddToCartPageState extends State<AddToCartPage>
    with TickerProviderStateMixin {
  bool isAddingToCart = false;
  bool isLoading = true;
  String? userId;
  List<Map<String, dynamic>> cartItems = [];
  Map<String, dynamic> todayNutrition = {};

  late AnimationController _slideController;
  late AnimationController _fadeController;
  late AnimationController _scaleController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _initializeData();
  }

  void _initializeAnimations() {
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 400),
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
  }

  @override
  void dispose() {
    _slideController.dispose();
    _fadeController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  Future<void> _initializeData() async {
    await _getUserId();
    await _loadCartData();
    setState(() {
      isLoading = false;
    });

    // Start animations
    _fadeController.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      _slideController.forward();
    });
    Future.delayed(const Duration(milliseconds: 400), () {
      _scaleController.forward();
    });
  }

  Future<void> _getUserId() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser != null) {
      setState(() {
        userId = firebaseUser.uid;
      });
    } else {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        userId = prefs.getString('userId');
      });
    }
  }

  Future<void> _loadCartData() async {
    if (userId == null) return;

    final today = DateTime.now();
    final todayStr = _formatDate(today);

    try {
      final docRef = FirebaseFirestore.instance
          .collection('userNutrition')
          .doc(userId)
          .collection('daily')
          .doc(todayStr);

      final doc = await docRef.get();

      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          todayNutrition = data['nutrition'] ?? {};
          cartItems = List<Map<String, dynamic>>.from(data['foods'] ?? []);
        });
      } else {
        setState(() {
          todayNutrition = {
            'totalCalories': 0,
            'totalProtein': 0,
            'totalFat': 0,
            'totalCarbs': 0,
          };
          cartItems = [];
        });
      }
    } catch (e) {
      print('Error loading cart data: $e');
      setState(() {
        todayNutrition = {
          'totalCalories': 0,
          'totalProtein': 0,
          'totalFat': 0,
          'totalCarbs': 0,
        };
        cartItems = [];
      });
    }
  }

  Future<void> _addToCartAndUpdateStreak() async {
    if (userId == null) {
      _showSnackBar('User not authenticated', Colors.red);
      return;
    }

    setState(() {
      isAddingToCart = true;
    });

    try {
      final today = DateTime.now();
      final todayStr = _formatDate(today);

      final nutrition = widget.nutritionData['calculatedNutrition'];
      final calories =
          double.tryParse(nutrition['calories'].replaceAll(' kcal', '')) ?? 0;
      final protein =
          double.tryParse(nutrition['protein'].replaceAll(' g', '')) ?? 0;
      final fat = double.tryParse(nutrition['fat'].replaceAll(' g', '')) ?? 0;
      final carbs =
          double.tryParse(nutrition['carbohydrates'].replaceAll(' g', '')) ?? 0;

      final docRef = FirebaseFirestore.instance
          .collection('userNutrition')
          .doc(userId)
          .collection('daily')
          .doc(todayStr);

      final doc = await docRef.get();

      if (doc.exists) {
        final data = doc.data()!;
        final existingNutrition = data['nutrition'] ?? {};
        final existingFoods =
            List<Map<String, dynamic>>.from(data['foods'] ?? []);

        final updatedNutrition = {
          'totalCalories': (existingNutrition['totalCalories'] ?? 0) + calories,
          'totalProtein': (existingNutrition['totalProtein'] ?? 0) + protein,
          'totalFat': (existingNutrition['totalFat'] ?? 0) + fat,
          'totalCarbs': (existingNutrition['totalCarbs'] ?? 0) + carbs,
        };

        final newFood = {
          ...widget.nutritionData,
          'addedAt': DateTime.now().toIso8601String(),
        };
        existingFoods.add(newFood);

        await docRef.update({
          'nutrition': updatedNutrition,
          'foods': existingFoods,
          'lastUpdated': DateTime.now().toIso8601String(),
        });
      } else {
        final newFood = {
          ...widget.nutritionData,
          'addedAt': DateTime.now().toIso8601String(),
        };

        await docRef.set({
          'nutrition': {
            'totalCalories': calories,
            'totalProtein': protein,
            'totalFat': fat,
            'totalCarbs': carbs,
          },
          'foods': [newFood],
          'lastUpdated': DateTime.now().toIso8601String(),
        });
      }

      await _updateStreak();
      await _loadCartData();

      if (mounted) {
        _showSnackBar(
          '${widget.nutritionData['foodName']} added to cart!',
          Colors.green,
        );
      }
    } catch (e) {
      print('Error adding to cart: $e');
      if (mounted) {
        _showSnackBar('Error adding to cart: $e', Colors.red);
      }
    } finally {
      setState(() {
        isAddingToCart = false;
      });
    }
  }

  Future<void> _updateStreak() async {
    if (userId == null) return;

    final today = DateTime.now();
    final todayStr = _formatDate(today);

    final docRef = FirebaseFirestore.instance.collection('streaks').doc(userId);
    final doc = await docRef.get();

    int newStreak = 1;

    if (doc.exists) {
      final data = doc.data()!;
      final lastDateStr = data['lastLoggedDate'];
      final lastLoggedDate = DateTime.parse(lastDateStr);

      final diff = today.difference(lastLoggedDate).inDays;

      if (diff == 1) {
        newStreak = data['currentStreak'] + 1;
        await docRef.update({
          'currentStreak': newStreak,
          'lastLoggedDate': todayStr,
        });
      } else if (diff > 1) {
        newStreak = 1;
        await docRef.update({
          'currentStreak': newStreak,
          'lastLoggedDate': todayStr,
        });
      } else {
        newStreak = data['currentStreak'];
        await docRef.update({
          'lastLoggedDate': todayStr,
        });
      }
    } else {
      newStreak = 1;
      await docRef.set({
        'currentStreak': newStreak,
        'lastLoggedDate': todayStr,
      });
    }

    // Check for badge achievements
    await _checkAndAwardBadges(newStreak);
  }

  Future<void> _checkAndAwardBadges(int streak) async {
    try {
      final badgeMilestones = [1, 7, 30, 50, 60, 80, 100];

      // Load current badges
      final badgeDocRef =
          FirebaseFirestore.instance.collection('userBadges').doc(userId);
      final badgeDoc = await badgeDocRef.get();

      Map<String, bool> earnedBadges = {};
      if (badgeDoc.exists) {
        final data = badgeDoc.data()!;
        earnedBadges = Map<String, bool>.from(data['badges'] ?? {});
      } else {
        // Initialize badges document if it doesn't exist
        final initialBadges = <String, bool>{};
        for (int milestone in badgeMilestones) {
          initialBadges['${milestone}_days'] = false;
        }

        await badgeDocRef.set({
          'badges': initialBadges,
          'lastUpdated': FieldValue.serverTimestamp(),
        });

        earnedBadges = initialBadges;
      }

      // Check for new badges
      for (int milestone in badgeMilestones) {
        final badgeKey = '${milestone}_days';

        // Check if user has reached this milestone and hasn't earned the badge yet
        if (streak >= milestone && !(earnedBadges[badgeKey] ?? false)) {
          earnedBadges[badgeKey] = true;

          // Update Firebase
          await badgeDocRef.update({
            'badges.$badgeKey': true,
            'lastUpdated': FieldValue.serverTimestamp(),
          });

          print('🎉 Badge earned: $badgeKey for $milestone day streak!');

          // Show badge notification only for newly earned badges
          if (mounted) {
            _showBadgeNotification(milestone);
          }
        }
      }
    } catch (e) {
      print('Error checking badges: $e');
    }
  }

  void _showBadgeNotification(int milestone) {
    String badgeTitle = '';
    String badgeDescription = '';

    switch (milestone) {
      case 1:
        badgeTitle = 'First Step! 🎯';
        badgeDescription = 'You\'ve started your nutrition journey!';
        break;
      case 7:
        badgeTitle = 'Week Warrior! 🔥';
        badgeDescription = 'A full week of healthy eating!';
        break;
      case 30:
        badgeTitle = 'Monthly Master! 🏆';
        badgeDescription = 'A month of consistent nutrition tracking!';
        break;
      case 50:
        badgeTitle = 'Diamond Dedication! 💎';
        badgeDescription = '50 days of dedication to your health!';
        break;
      case 60:
        badgeTitle = 'Premium Persistence! ⭐';
        badgeDescription = 'Two months of premium nutrition habits!';
        break;
      case 80:
        badgeTitle = 'Awesome Achievement! ✨';
        badgeDescription = '80 days of amazing consistency!';
        break;
      case 100:
        badgeTitle = 'Century Champion! 🎉';
        badgeDescription = '100 days! You\'re a nutrition champion!';
        break;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.emoji_events, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    badgeTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    badgeDescription,
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Colors.orange[600],
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Future<void> _removeFromCart(int index) async {
    if (userId == null) {
      _showSnackBar('User not authenticated', Colors.red);
      return;
    }

    try {
      final today = DateTime.now();
      final todayStr = _formatDate(today);

      final itemToRemove = cartItems[index];
      final nutrition = itemToRemove['calculatedNutrition'];

      final calories =
          double.tryParse(nutrition['calories'].replaceAll(' kcal', '')) ?? 0;
      final protein =
          double.tryParse(nutrition['protein'].replaceAll(' g', '')) ?? 0;
      final fat = double.tryParse(nutrition['fat'].replaceAll(' g', '')) ?? 0;
      final carbs =
          double.tryParse(nutrition['carbohydrates'].replaceAll(' g', '')) ?? 0;

      final docRef = FirebaseFirestore.instance
          .collection('userNutrition')
          .doc(userId)
          .collection('daily')
          .doc(todayStr);

      final doc = await docRef.get();

      if (doc.exists) {
        final data = doc.data()!;
        final existingNutrition = data['nutrition'] ?? {};
        final existingFoods =
            List<Map<String, dynamic>>.from(data['foods'] ?? []);

        existingFoods.removeAt(index);

        final updatedNutrition = {
          'totalCalories':
              ((existingNutrition['totalCalories'] ?? 0) - calories)
                  .clamp(0.0, double.infinity),
          'totalProtein': ((existingNutrition['totalProtein'] ?? 0) - protein)
              .clamp(0.0, double.infinity),
          'totalFat': ((existingNutrition['totalFat'] ?? 0) - fat)
              .clamp(0.0, double.infinity),
          'totalCarbs': ((existingNutrition['totalCarbs'] ?? 0) - carbs)
              .clamp(0.0, double.infinity),
        };

        await docRef.update({
          'nutrition': updatedNutrition,
          'foods': existingFoods,
          'lastUpdated': DateTime.now().toIso8601String(),
        });

        await _loadCartData();

        if (mounted) {
          _showSnackBar(
            '${itemToRemove['foodName']} removed from cart!',
            Colors.orange,
          );
        }
      }
    } catch (e) {
      print('Error removing from cart: $e');
      if (mounted) {
        _showSnackBar('Error removing from cart: $e', Colors.red);
      }
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Widget _buildAnimatedCard({
    required Widget child,
    required int index,
    double delay = 0,
  }) {
    return AnimatedBuilder(
      animation: _slideController,
      builder: (context, _) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: Offset(0, 0.5 + (index * 0.1)),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: _slideController,
            curve: Interval(
              delay,
              1.0,
              curve: Curves.easeOutCubic,
            ),
          )),
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: child,
          ),
        );
      },
    );
  }

  Widget _buildNewItemCard() {
    final data = widget.nutritionData;
    final nutrition = data['calculatedNutrition'];

    return _buildAnimatedCard(
      index: 0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [Colors.green.shade50, Colors.green.shade100],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.green.withOpacity(0.2),
              spreadRadius: 2,
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.add_circle,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'New Item to Add',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                data['foodName'],
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.green.shade200,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Quantity: ${data['inputQuantity']}',
                  style: const TextStyle(
                    color: Colors.green,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      spreadRadius: 1,
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildNutritionRow('Calories', nutrition['calories'],
                        Icons.local_fire_department, Colors.red),
                    const Divider(height: 20),
                    _buildNutritionRow('Protein', nutrition['protein'],
                        Icons.fitness_center, Colors.blue),
                    const Divider(height: 20),
                    _buildNutritionRow('Fat', nutrition['fat'],
                        Icons.water_drop, Colors.purple),
                    const Divider(height: 20),
                    _buildNutritionRow('Carbs', nutrition['carbohydrates'],
                        Icons.grain, Colors.orange),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: isAddingToCart ? null : _addToCartAndUpdateStreak,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    elevation: 8,
                    shadowColor: Colors.green.withOpacity(0.3),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: isAddingToCart
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_shopping_cart, size: 24),
                            SizedBox(width: 8),
                            Text(
                              'Add to Cart & Update Streak',
                              style: TextStyle(
                                fontSize: 16,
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
    );
  }

  Widget _buildNutritionRow(
      String label, String value, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildNutritionChip(
      String label, String value, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: textColor.withOpacity(0.7),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalNutrition() {
    return _buildAnimatedCard(
      index: 1,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              spreadRadius: 2,
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.today,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Today\'s Total Nutrition',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Nutrition breakdown
              Row(
                children: [
                  Expanded(
                    child: _buildNutritionBreakdownItem(
                      'Calories',
                      '${todayNutrition['totalCalories']?.toStringAsFixed(0) ?? '0'}',
                      'kcal',
                      Colors.red,
                      Icons.local_fire_department,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildNutritionBreakdownItem(
                      'Protein',
                      '${todayNutrition['totalProtein']?.toStringAsFixed(1) ?? '0'}',
                      'g',
                      Colors.blue,
                      Icons.fitness_center,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildNutritionBreakdownItem(
                      'Fat',
                      '${todayNutrition['totalFat']?.toStringAsFixed(1) ?? '0'}',
                      'g',
                      Colors.purple,
                      Icons.water_drop,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildNutritionBreakdownItem(
                      'Carbs',
                      '${todayNutrition['totalCarbs']?.toStringAsFixed(1) ?? '0'}',
                      'g',
                      Colors.orange,
                      Icons.grain,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNutritionBreakdownItem(
      String label, String value, String unit, Color color, IconData icon) {
    // Calculate percentage based on typical daily values
    double percentage = 0;
    switch (label.toLowerCase()) {
      case 'calories':
        percentage =
            (double.tryParse(value) ?? 0) / 2000 * 100; // 2000 kcal daily goal
        break;
      case 'protein':
        percentage = (double.tryParse(value) ?? 0) / 50 * 100; // 50g daily goal
        break;
      case 'carbs':
        percentage =
            (double.tryParse(value) ?? 0) / 250 * 100; // 250g daily goal
        break;
      case 'fat':
        percentage = (double.tryParse(value) ?? 0) / 65 * 100; // 65g daily goal
        break;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row with icon and percentage

          const SizedBox(height: 8),
          // Label
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          // Value
          Text(
            '$value $unit',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          // Progress bar
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(3),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: (percentage / 100).clamp(0.0, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightItem(
      String title, String description, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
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
    );
  }

  Widget _buildWeeklyItem(String day, String calories, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            day,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          Text(
            calories,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _refreshCartData() async {
    // Show a more prominent refresh animation
    await Future.delayed(const Duration(milliseconds: 2500));

    // Reload cart data
    await _loadCartData();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                'Loading your nutrition data...',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final data = widget.nutritionData;
    final hasNewItem = data['foodName']?.isNotEmpty == true;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasNewItem) _buildNewItemCard(),
              _buildTotalNutrition(),
              const SizedBox(height: 24),
              _buildAnimatedCard(
                index: 2,
                child: NutritionPieChart(nutritionData: todayNutrition),
              ),
              const SizedBox(height: 24),

              // Today's Meals Section
              _buildAnimatedCard(
                index: 3,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        spreadRadius: 2,
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header with title and item count
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Today\'s Meals',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.green.shade100,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${cartItems.length} items',
                                style: TextStyle(
                                  color: Colors.green.shade700,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Meal items
                        if (cartItems.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(40),
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade100,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.restaurant_outlined,
                                    size: 48,
                                    color: Colors.grey.shade400,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No meals added today',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Add your first meal to start tracking',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey.shade500,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        else
                          ...cartItems.asMap().entries.map((entry) {
                            final item = entry.value;
                            final index = entry.key;

                            return Column(
                              children: [
                                if (index > 0) const SizedBox(height: 16),
                                _buildMealItem(item, index),
                              ],
                            );
                          }).toList(),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Additional content to make screen longer
              SizedBox(height: 30),

              // Nutrition insights section
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMealItem(Map<String, dynamic> item, int index) {
    final nutrition = item['calculatedNutrition'];

    return Row(
      children: [
        // Meal icon
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.purple.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.restaurant,
            color: Colors.purple,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),

        // Meal details
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Meal name
              Text(
                item['foodName'],
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              // Nutrition details
              Text(
                '${nutrition['calories']} • ${nutrition['protein']} protein',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),

        // Carbs badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.orange.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${nutrition['carbohydrates']} carbs',
            style: TextStyle(
              fontSize: 12,
              color: Colors.orange.shade700,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        // Delete button
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
          onPressed: () => _showDeleteConfirmation(index, item['foodName']),
          style: IconButton.styleFrom(
            backgroundColor: Colors.red.shade50,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(8),
          ),
        ),
      ],
    );
  }

  void _showDeleteConfirmation(int index, String foodName) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Remove Item'),
          content: Text(
              'Are you sure you want to remove "$foodName" from your cart?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _removeFromCart(index);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );
  }
}

class NutritionPieChart extends StatefulWidget {
  final Map<String, dynamic> nutritionData;

  const NutritionPieChart({super.key, required this.nutritionData});

  @override
  State<NutritionPieChart> createState() => _NutritionPieChartState();
}

class _NutritionPieChartState extends State<NutritionPieChart>
    with TickerProviderStateMixin {
  late AnimationController _chartController;
  late Animation<double> _chartAnimation;

  @override
  void initState() {
    super.initState();
    _chartController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    );
    _chartAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _chartController,
      curve: Curves.easeOutCubic,
    ));

    Future.delayed(const Duration(milliseconds: 600), () {
      _chartController.forward();
    });
  }

  @override
  void dispose() {
    _chartController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Calculate nutrition data for the pie chart
    final nutrition = widget.nutritionData;
    final calories = (nutrition['totalCalories'] ?? 0.0).toDouble();
    final protein = (nutrition['totalProtein'] ?? 0.0).toDouble();
    final carbs = (nutrition['totalCarbs'] ?? 0.0).toDouble();
    final fat = (nutrition['totalFat'] ?? 0.0).toDouble();

    // Create data for pie chart with enhanced colors
    List<NutritionData> chartData = [
      NutritionData('Calories', calories, const Color(0xffD95AF3)),
      NutritionData('Protein', protein, const Color(0xff3EE094)),
      NutritionData('Carbs', carbs, const Color(0xff3398F6)),
      NutritionData('Fat', fat, const Color(0xffFA4A42)),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            spreadRadius: 2,
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.purple,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.pie_chart,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Nutrition Breakdown',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Center(
              child: AnimatedBuilder(
                animation: _chartAnimation,
                builder: (context, child) {
                  return SizedBox(
                    height: 300,
                    child: SfCircularChart(
                      title: ChartTitle(
                        text: 'Nutrition',
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      legend: Legend(
                        isVisible: true,
                        position: LegendPosition.bottom,
                        orientation: LegendItemOrientation.horizontal,
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      series: <CircularSeries>[
                        PieSeries<NutritionData, String>(
                          dataSource: chartData,
                          pointColorMapper: (NutritionData data, _) =>
                              data.color,
                          xValueMapper: (NutritionData data, _) =>
                              data.nutrition,
                          yValueMapper: (NutritionData data, _) =>
                              data.value * _chartAnimation.value,
                          dataLabelSettings: const DataLabelSettings(
                            isVisible: true,
                            labelPosition: ChartDataLabelPosition.outside,
                            textStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          animationDuration: 3000,
                          animationDelay: 100,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NutritionData {
  NutritionData(this.nutrition, this.value, this.color);
  final String nutrition;
  final double value;
  final Color color;
}
