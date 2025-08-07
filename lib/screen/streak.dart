import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'dart:convert';

class StreakPage extends StatefulWidget {
  final String userId;
  const StreakPage({super.key, required this.userId});

  @override
  State<StreakPage> createState() => _StreakPageState();
}

class _StreakPageState extends State<StreakPage> with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _scaleController;
  late AnimationController _chartController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _chartAnimation;

  int currentStreak = 0;
  int bestStreak = 0;
  DateTime? lastLoggedDate;
  Map<String, dynamic> todayNutrition = {};
  List<Map<String, dynamic>> todayFoods = [];
  bool isLoading = true;
  DateTime selectedDate = DateTime.now();
  Map<String, bool> activityDays = {};
  Map<String, bool> oldStreakDays = {};
  String? firebaseError;
  String? actualUserId;
  String username = "User";

  // Badge system variables
  Map<String, bool> earnedBadges = {};
  List<int> badgeMilestones = [1, 7, 30, 50, 60, 80, 100];
  bool showingBadgeAnimation = false;
  String? latestEarnedBadge;

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> _fetchUsername() async {
    try {
      final url = 'https://login-10-r5e6.onrender.com/profile/${widget.userId}';
      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (mounted) {
          setState(() {
            username = data['user']?['name'] ?? 'User';
          });
        }
      }
    } catch (e) {
      print('Error fetching username: $e');
      if (mounted) {
        setState(() {
          username = 'User';
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _getActualUserId();
    _fetchUsername();
    _loadData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Check if we need to refresh data when dependencies change
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !isLoading) {
        _checkForUpdates();
      }
    });
  }

  Future<void> _checkForUpdates() async {
    // Check if it's a new day and we need to update streak
    final today = DateTime.now();
    final todayStr = _formatDate(today);

    if (lastLoggedDate != null) {
      final lastDate = DateTime.parse(lastLoggedDate.toString());
      final lastDateStr = _formatDate(lastDate);

      // If it's a new day, refresh the data
      if (todayStr != lastDateStr) {
        await refreshStreakData();
      }
    }
  }

  void _initializeAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _chartController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic));

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut),
    );

    _chartAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _chartController, curve: Curves.easeInOutCubic),
    );

    // Start animations in sequence
    _fadeController.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        _slideController.forward();
      }
    });
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) {
        _scaleController.forward();
      }
    });
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) {
        _chartController.forward();
      }
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _scaleController.dispose();
    _chartController.dispose();
    super.dispose();
  }

  Future<void> loadActivityData() async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0);

    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('userNutrition')
          .doc(actualUserId)
          .collection('daily')
          .where('lastUpdated',
              isGreaterThanOrEqualTo: startOfMonth.toIso8601String())
          .where('lastUpdated',
              isLessThanOrEqualTo: endOfMonth.toIso8601String())
          .get();

      final Map<String, bool> newActivityDays = {};
      Map<String, bool> oldStreakDays = {};

      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        if (data['foods'] != null && (data['foods'] as List).isNotEmpty) {
          final dateStr = doc.id;
          final date = DateTime.parse(dateStr);
          final today = DateTime.now();
          final daysDifference = today.difference(date).inDays;

          if (daysDifference == 0) {
            newActivityDays[dateStr] = true;
          } else if (daysDifference <= 7) {
            newActivityDays[dateStr] = true;
          } else {
            oldStreakDays[dateStr] = true;
          }
        }
      }

      setState(() {
        activityDays = newActivityDays;
        this.oldStreakDays = oldStreakDays;
      });
    } catch (e) {
      print('Error loading activity data: $e');
      setState(() {
        activityDays = {};
        oldStreakDays = {};
      });
    }
  }

  Future<void> loadTodayNutrition() async {
    final today = DateTime.now();
    final todayStr = _formatDate(today);

    try {
      final docRef = FirebaseFirestore.instance
          .collection('userNutrition')
          .doc(actualUserId)
          .collection('daily')
          .doc(todayStr);
      final doc = await docRef.get();
      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          todayNutrition = data['nutrition'] ?? {};
          todayFoods = List<Map<String, dynamic>>.from(data['foods'] ?? []);
        });
      } else {
        setState(() {
          todayNutrition = {
            'totalCalories': 0,
            'totalProtein': 0,
            'totalFat': 0,
            'totalCarbs': 0,
          };
          todayFoods = [];
        });
      }
    } catch (e) {
      print('Error loading nutrition data: $e');
      setState(() {
        todayNutrition = {
          'totalCalories': 0,
          'totalProtein': 0,
          'totalFat': 0,
          'totalCarbs': 0,
        };
        todayFoods = [];
      });
    }
  }

  Future<void> updateStreak() async {
    final today = DateTime.now();
    final todayStr = _formatDate(today);

    try {
      final docRef =
          FirebaseFirestore.instance.collection('streaks').doc(actualUserId);
      final doc = await docRef.get();

      int previousStreak = 0;
      bool streakChanged = false;

      if (doc.exists) {
        final data = doc.data()!;
        final lastDateStr = data['lastLoggedDate'];
        lastLoggedDate = DateTime.parse(lastDateStr);
        final diff = today.difference(lastLoggedDate!).inDays;

        previousStreak = data['currentStreak'] ?? 0;

        // Check if user has logged food today
        final todayDocRef = FirebaseFirestore.instance
            .collection('userNutrition')
            .doc(actualUserId)
            .collection('daily')
            .doc(todayStr);
        final todayDoc = await todayDocRef.get();
        final hasLoggedToday = todayDoc.exists &&
            (todayDoc.data()?['foods'] as List?)?.isNotEmpty == true;

        if (hasLoggedToday) {
          // User logged food today
          if (diff == 0) {
            // Same day - keep current streak (user logged multiple times today)
            currentStreak = previousStreak;
          } else if (diff == 1) {
            // Consecutive day - increment streak
            currentStreak = previousStreak + 1;
            streakChanged = true;
          } else if (diff <= 3) {
            // Missed 1-3 days - keep streak but don't increment
            currentStreak = previousStreak;
          } else {
            // Missed more than 3 days - reset streak to 1
            currentStreak = 1;
            streakChanged = previousStreak != 1;
          }
        } else {
          // User hasn't logged food today
          if (diff == 0) {
            // Same day but no food logged - keep previous streak
            currentStreak = previousStreak;
          } else if (diff == 1) {
            // Yesterday was logged but not today - keep streak (3-day grace period)
            currentStreak = previousStreak;
          } else if (diff <= 3) {
            // Within grace period - keep streak
            currentStreak = previousStreak;
          } else {
            // Beyond grace period - reset streak to 0
            currentStreak = 0;
            streakChanged = previousStreak != 0;
          }
        }

        bestStreak = data['bestStreak'] ?? currentStreak;
        if (currentStreak > bestStreak) {
          bestStreak = currentStreak;
        }

        // Update Firebase with current data
        await docRef.update({
          'currentStreak': currentStreak,
          'bestStreak': bestStreak,
          'lastLoggedDate': hasLoggedToday ? todayStr : lastDateStr,
        });

        // Only check for badge achievements if streak actually changed
        if (streakChanged) {
          await checkAndAwardBadges(currentStreak);
        }
      } else {
        // New user - check if they logged food today
        final todayDocRef = FirebaseFirestore.instance
            .collection('userNutrition')
            .doc(actualUserId)
            .collection('daily')
            .doc(todayStr);
        final todayDoc = await todayDocRef.get();
        final hasLoggedToday = todayDoc.exists &&
            (todayDoc.data()?['foods'] as List?)?.isNotEmpty == true;

        if (hasLoggedToday) {
          currentStreak = 1;
          bestStreak = 1;
          streakChanged = true;
          await docRef.set({
            'currentStreak': 1,
            'bestStreak': 1,
            'lastLoggedDate': todayStr,
          });

          // Check for badge achievements for new users
          await checkAndAwardBadges(currentStreak);
        } else {
          currentStreak = 0;
          bestStreak = 0;
        }
      }
      setState(() {});
    } catch (e) {
      print('Error updating streak: $e');
      setState(() {
        currentStreak = 0;
        bestStreak = 0;
        lastLoggedDate = null;
      });
    }
  }

  Future<void> _getActualUserId() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser != null) {
      setState(() {
        actualUserId = firebaseUser.uid;
      });
    } else {
      setState(() {
        actualUserId = widget.userId;
      });
    }
  }

  Future<void> _loadData() async {
    setState(() {
      isLoading = true;
      firebaseError = null;
    });

    if (actualUserId == null || actualUserId!.isEmpty) {
      print('Error: userId is empty');
      setState(() {
        isLoading = false;
        firebaseError = 'User ID is missing. Please log in again.';
        currentStreak = 0;
        bestStreak = 0;
        lastLoggedDate = null;
        todayNutrition = {
          'totalCalories': 0,
          'totalProtein': 0,
          'totalFat': 0,
          'totalCarbs': 0,
        };
        todayFoods = [];
        activityDays = {};
        oldStreakDays = {};
        earnedBadges = {};
      });
      return;
    }

    try {
      await updateStreak();
    } catch (e) {
      print('Error updating streak: $e');
      setState(() {
        firebaseError =
            'Unable to load streak data. Please check your connection.';
        currentStreak = 0;
        bestStreak = 0;
        lastLoggedDate = null;
      });
    }

    try {
      await loadTodayNutrition();
    } catch (e) {
      print('Error loading nutrition data: $e');
      setState(() {
        firebaseError =
            'Unable to load nutrition data. Please check your connection.';
        todayNutrition = {
          'totalCalories': 0,
          'totalProtein': 0,
          'totalFat': 0,
          'totalCarbs': 0,
        };
        todayFoods = [];
      });
    }

    try {
      await loadActivityData();
    } catch (e) {
      print('Error loading activity data: $e');
      setState(() {
        firebaseError =
            'Unable to load activity data. Please check your connection.';
        activityDays = {};
        oldStreakDays = {};
      });
    }

    try {
      await loadBadges();
    } catch (e) {
      print('Error loading badges: $e');
      setState(() {
        earnedBadges = {};
      });
    }

    setState(() {
      isLoading = false;
    });
  }

  Future<void> loadBadges() async {
    try {
      final docRef =
          FirebaseFirestore.instance.collection('userBadges').doc(actualUserId);
      final doc = await docRef.get();

      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          earnedBadges = Map<String, bool>.from(data['badges'] ?? {});
        });
      } else {
        // Initialize badges document if it doesn't exist
        final initialBadges = <String, bool>{};
        for (int milestone in badgeMilestones) {
          initialBadges['${milestone}_days'] = false;
        }

        await docRef.set({
          'badges': initialBadges,
          'lastUpdated': FieldValue.serverTimestamp(),
        });

        setState(() {
          earnedBadges = initialBadges;
        });
      }
    } catch (e) {
      print('Error loading badges: $e');
      setState(() {
        earnedBadges = {};
      });
    }
  }

  Future<void> checkAndAwardBadges(int streak) async {
    try {
      bool hasNewBadge = false;
      String? newBadgeKey;

      for (int milestone in badgeMilestones) {
        final badgeKey = '${milestone}_days';

        // Check if user has reached this milestone and hasn't earned the badge yet
        if (streak >= milestone && !(earnedBadges[badgeKey] ?? false)) {
          earnedBadges[badgeKey] = true;
          hasNewBadge = true;
          newBadgeKey = badgeKey;

          // Update Firebase
          await FirebaseFirestore.instance
              .collection('userBadges')
              .doc(actualUserId)
              .update({
            'badges.$badgeKey': true,
            'lastUpdated': FieldValue.serverTimestamp(),
          });

          print('🎉 Badge earned: $badgeKey for $milestone day streak!');
        }
      }

      // Only show animation if a new badge was actually earned
      if (hasNewBadge && newBadgeKey != null) {
        setState(() {
          latestEarnedBadge = newBadgeKey;
          showingBadgeAnimation = true;
        });

        // Show badge animation
        _showBadgeAnimation(newBadgeKey!);

        // Hide animation after 3 seconds
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) {
            setState(() {
              showingBadgeAnimation = false;
              latestEarnedBadge = null;
            });
          }
        });
      }
    } catch (e) {
      print('Error checking badges: $e');
    }
  }

  void _showBadgeAnimation(String badgeKey) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return PopScope(
          canPop: false,
          child: Dialog(
            backgroundColor: Colors.transparent,
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 1000),
              tween: Tween(begin: 0.0, end: 1.0),
              curve: Curves.elasticOut,
              builder: (context, value, child) {
                return Transform.scale(
                  scale: value,
                  child: Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.orange[400]!,
                          Colors.orange[600]!,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.orange.withOpacity(0.4),
                          blurRadius: 30,
                          offset: const Offset(0, 15),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Badge icon
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            _getBadgeIcon(badgeKey),
                            color: Colors.white,
                            size: 48,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Badge title
                        Text(
                          _getBadgeTitle(badgeKey),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),

                        // Badge description
                        Text(
                          _getBadgeDescription(badgeKey),
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 16,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),

                        // Close button
                        ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.orange[600],
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Awesome!',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  IconData _getBadgeIcon(String badgeKey) {
    switch (badgeKey) {
      case '1_days':
        return Icons.star;
      case '7_days':
        return Icons.local_fire_department;
      case '30_days':
        return Icons.emoji_events;
      case '50_days':
        return Icons.diamond;
      case '60_days':
        return Icons.workspace_premium;
      case '80_days':
        return Icons.auto_awesome;
      case '100_days':
        return Icons.celebration;
      default:
        return Icons.star;
    }
  }

  String _getBadgeTitle(String badgeKey) {
    switch (badgeKey) {
      case '1_days':
        return 'First Step! 🎯';
      case '7_days':
        return 'Week Warrior! 🔥';
      case '30_days':
        return 'Monthly Master! 🏆';
      case '50_days':
        return 'Diamond Dedication! 💎';
      case '60_days':
        return 'Premium Persistence! ⭐';
      case '80_days':
        return 'Awesome Achievement! ✨';
      case '100_days':
        return 'Century Champion! 🎉';
      default:
        return 'Achievement Unlocked!';
    }
  }

  String _getBadgeDescription(String badgeKey) {
    switch (badgeKey) {
      case '1_days':
        return 'You\'ve started your nutrition journey!';
      case '7_days':
        return 'A full week of healthy eating!';
      case '30_days':
        return 'A month of consistent nutrition tracking!';
      case '50_days':
        return '50 days of dedication to your health!';
      case '60_days':
        return 'Two months of premium nutrition habits!';
      case '80_days':
        return '80 days of amazing consistency!';
      case '100_days':
        return '100 days! You\'re a nutrition champion!';
      default:
        return 'Congratulations on your achievement!';
    }
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 20),
      child: Row(
        children: [
          // Profile Avatar with bounce animation
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 800),
            curve: Curves.bounceOut,
            builder: (context, value, child) {
              return Transform.scale(
                scale: value,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      color: Colors.orange.shade100,
                      child: const Icon(
                        Icons.person,
                        color: Colors.orange,
                        size: 24,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 16),
          // Welcome text with slide animation
          Expanded(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 1000),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) {
                return Transform.translate(
                  offset: Offset(30 * (1 - value), 0),
                  child: Opacity(
                    opacity: value,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          username,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // Notification icon with pulse animation
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    final totalCalories = todayNutrition['totalCalories'] ?? 1783;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title with typewriter effect and avocado
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TweenAnimationBuilder<int>(
                      tween: IntTween(
                          begin: 0, end: 'Track your diet\njourney'.length),
                      duration: const Duration(milliseconds: 1000),
                      builder: (context, value, child) {
                        final text =
                            'Track your diet\njourney'.substring(0, value);
                        return Text(
                          text,
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1F2937),
                            height: 1.2,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    // Today calories with number animation
                    TweenAnimationBuilder<int>(
                      tween: IntTween(begin: 0, end: totalCalories.toInt()),
                      duration: const Duration(milliseconds: 1500),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) {
                        return RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: 'Today Calorie: ',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              TextSpan(
                                text: '$value',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.orange[600],
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    // Streak information
                    _buildStreakInfo(),
                  ],
                ),
              ),
              // Avocado with floating animation
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 1200),
                curve: Curves.elasticOut,
                builder: (context, value, child) {
                  return Transform.scale(
                    scale: value,
                    child: AnimatedBuilder(
                      animation: _fadeController,
                      builder: (context, child) {
                        return Transform.translate(
                          offset: Offset(
                              0,
                              5 *
                                  math.sin(
                                      _fadeController.value * 2 * math.pi)),
                          child: Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.green.shade100,
                                  Colors.green.shade200,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(60),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.green.withOpacity(0.2),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: const Center(
                              child: Text(
                                '🥑',
                                style: TextStyle(fontSize: 48),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildStreakInfo() {
    final todayHasFood = todayFoods.isNotEmpty;
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    final yesterdayStr = _formatDate(yesterday);
    final yesterdayHasFood = activityDays[yesterdayStr] ?? false;

    // Calculate days since last logged food
    int daysSinceLastFood = 0;
    if (lastLoggedDate != null) {
      daysSinceLastFood = today.difference(lastLoggedDate!).inDays;
    }

    String streakStatusMessage = '';
    MaterialColor statusColor = Colors.orange;

    if (todayHasFood) {
      streakStatusMessage = '🎉 Great! You\'ve logged food today!';
      statusColor = Colors.blue;
    } else if (daysSinceLastFood == 0) {
      streakStatusMessage = '💪 Log food today to start your streak!';
      statusColor = Colors.orange;
    } else if (daysSinceLastFood == 1) {
      streakStatusMessage = '💪 Log food today to keep your streak alive!';
      statusColor = Colors.orange;
    } else if (daysSinceLastFood <= 3) {
      streakStatusMessage =
          '⏰ ${daysSinceLastFood} day${daysSinceLastFood > 1 ? 's' : ''} since last log. Log today to keep your streak!';
      statusColor = Colors.orange;
    } else {
      streakStatusMessage =
          '🔥 Streak broken! Log food today to start a new streak!';
      statusColor = Colors.red;
    }

    return Column(
      children: [
        Row(
          children: [
            // Current streak
            Expanded(
              child: TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: currentStreak),
                duration: const Duration(milliseconds: 1200),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) {
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.local_fire_department,
                          color: Colors.green.shade600,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$value day${value != 1 ? 's' : ''}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.green.shade700,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            // Longest streak
            Expanded(
              child: TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: bestStreak),
                duration: const Duration(milliseconds: 1400),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) {
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.emoji_events,
                          color: Colors.orange.shade600,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Best: $value',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.orange.shade700,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Streak status message
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: statusColor.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: statusColor.shade200),
          ),
          child: Text(
            streakStatusMessage,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: statusColor.shade700,
            ),
          ),
        ),
      ],
    );
  }

  // Updated nutrition trends to match the image exactly
  Widget _buildNutritionTrends() {
    final calories = (todayNutrition['totalCalories'] ?? 0).toInt();
    final protein = (todayNutrition['totalProtein'] ?? 0).toInt();
    final carbs = (todayNutrition['totalCarbs'] ?? 0).toInt();
    final fat = (todayNutrition['totalFat'] ?? 0).toInt();

    final calorieProgress = (calories / 2000).clamp(0.0, 1.0);
    final proteinProgress = (protein / 150).clamp(0.0, 1.0);
    final carbsProgress = (carbs / 250).clamp(0.0, 1.0);
    final fatProgress = (fat / 65).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.all(24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          const Text(
            'Today\'s Nutrition Trends',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 20),

          // Main content row
          Row(
            children: [
              // Left side - Circular progress for calories
              SizedBox(
                width: 140,
                height: 140,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Background circle
                    SizedBox(
                      width: 140,
                      height: 140,
                      child: CircularProgressIndicator(
                        value: 1.0,
                        strokeWidth: 12,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.grey.shade200,
                        ),
                      ),
                    ),
                    // Progress circle
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0.0, end: calorieProgress),
                      duration: const Duration(milliseconds: 1500),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) {
                        return SizedBox(
                          width: 140,
                          height: 140,
                          child: CircularProgressIndicator(
                            value: value,
                            strokeWidth: 12,
                            backgroundColor: Colors.transparent,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFFFF9500), // Orange color like in image
                            ),
                            strokeCap: StrokeCap.round,
                          ),
                        );
                      },
                    ),
                    // Center text
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TweenAnimationBuilder<int>(
                          tween: IntTween(begin: 0, end: calories),
                          duration: const Duration(milliseconds: 1200),
                          builder: (context, value, child) {
                            return Text(
                              '$value Kcal',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFFF9500),
                              ),
                            );
                          },
                        ),
                        Text(
                          'of 2000 cal',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 24),

              // Right side - Linear progress bars
              Expanded(
                child: Column(
                  children: [
                    _buildProgressBar(
                      'Calories',
                      calories,
                      2000,
                      '',
                      const Color(0xFFFF9500),
                      calorieProgress,
                    ),
                    const SizedBox(height: 12),
                    _buildProgressBar(
                      'Protein',
                      protein,
                      150,
                      'g',
                      const Color(0xFF34C759),
                      proteinProgress,
                    ),
                    const SizedBox(height: 12),
                    _buildProgressBar(
                      'Carbs',
                      carbs,
                      250,
                      'g',
                      Colors.grey.shade400,
                      carbsProgress,
                    ),
                    const SizedBox(height: 12),
                    _buildProgressBar(
                      'Fat',
                      fat,
                      65,
                      'g',
                      const Color(0xFF8E44AD),
                      fatProgress,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar(
    String label,
    int current,
    int total,
    String unit,
    Color color,
    double progress,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // Color dot
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),

            // Label
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF1F2937),
                ),
              ),
            ),

            // Value
            Text(
              '$current / $total$unit',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        // Progress bar
        Container(
          height: 6,
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(3),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: progress,
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyCalendar() {
    final now = DateTime.now();
    final recentWeek = <Map<String, dynamic>>[];

    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dateStr = _formatDate(date);
      final isToday = i == 0;
      final hasFood = activityDays[dateStr] ?? false;

      recentWeek.add({
        'date': date.toIso8601String(),
        'isToday': isToday,
        'logged': hasFood,
        'calories': hasFood ? 1500 + (i * 100) : 0,
        'foodCount': hasFood ? 2 + i : 0,
      });
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Weekly Progress',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: recentWeek.asMap().entries.map<Widget>((entry) {
              final index = entry.key;
              final dayData = entry.value;
              final date = DateTime.parse(dayData['date']);
              final dayNames = [
                'Sun',
                'Mon',
                'Tue',
                'Wed',
                'Thu',
                'Fri',
                'Sat'
              ];
              final dayName = dayNames[date.weekday % 7];
              final isToday = dayData['isToday'] ?? false;
              final logged = dayData['logged'] ?? false;
              final foodCount = dayData['foodCount'] ?? 0;

              return TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.0, end: 1.0),
                duration: Duration(milliseconds: (600 + (index * 100)).toInt()),
                curve: Curves.elasticOut,
                builder: (context, value, child) {
                  return Transform.scale(
                    scale: value,
                    child: Column(
                      children: [
                        Text(
                          dayName,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 12),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: isToday
                                ? Colors.orange[500]
                                : logged
                                    ? Colors.green[400]
                                    : Colors.grey[200],
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: isToday
                                ? [
                                    BoxShadow(
                                      color: Colors.orange.withOpacity(0.4),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : logged
                                    ? [
                                        BoxShadow(
                                          color: Colors.green.withOpacity(0.3),
                                          blurRadius: 6,
                                          offset: const Offset(0, 3),
                                        ),
                                      ]
                                    : [],
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '${date.day}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: isToday || logged
                                        ? Colors.white
                                        : Colors.grey[600],
                                  ),
                                ),
                                if (logged && foodCount > 0)
                                  Text(
                                    '$foodCount',
                                    style: TextStyle(
                                      fontSize: 8,
                                      fontWeight: FontWeight.w500,
                                      color: (isToday || logged)
                                          ? Colors.white.withOpacity(0.8)
                                          : Colors.grey[500],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          logged ? '✓' : '○',
                          style: TextStyle(
                            fontSize: 12,
                            color:
                                logged ? Colors.green[600] : Colors.grey[400],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFoodList() {
    if (todayFoods.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.restaurant_menu,
                size: 48,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 12),
              Text(
                'No foods logged today',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Add food to cart to start your streak!',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Today\'s Foods (${todayFoods.length})',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 16),
          ...todayFoods.asMap().entries.map<Widget>((entry) {
            final index = entry.key;
            final item = entry.value;
            final nutrition = item['calculatedNutrition'] ?? {};
            final calories = nutrition['calories'] ?? '0 kcal';
            final protein = nutrition['protein'] ?? '0g';
            final carbs = nutrition['carbohydrates'] ?? '0g';
            final fat = nutrition['fat'] ?? '0g';

            return TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: Duration(milliseconds: 800 + (index * 200)),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) {
                return Transform.translate(
                  offset: Offset(0, 50 * (1 - value)),
                  child: Opacity(
                    opacity: value,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.green.shade400,
                            Colors.green.shade500,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.green.withOpacity(0.3),
                            blurRadius: 15,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item['foodName'] ?? 'Unknown Food',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '✓ Logged',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (item['inputQuantity'] != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                item['inputQuantity'],
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.white.withOpacity(0.8),
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                calories,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                'Protein: $protein',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                'Carbs: $carbs',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                'Fat: $fat',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildBadgesSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section title
          Row(
            children: [
              Icon(
                Icons.emoji_events,
                color: Colors.orange[600],
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                'Achievement Badges',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Badges grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.8,
            ),
            itemCount: badgeMilestones.length,
            itemBuilder: (context, index) {
              final milestone = badgeMilestones[index];
              final badgeKey = '${milestone}_days';
              final isEarned = earnedBadges[badgeKey] ?? false;

              return TweenAnimationBuilder<double>(
                duration: Duration(milliseconds: 600 + (index * 100)),
                tween: Tween(begin: 0.0, end: 1.0),
                curve: Curves.elasticOut,
                builder: (context, value, child) {
                  return Transform.scale(
                    scale: value,
                    child: Container(
                      decoration: BoxDecoration(
                        color: isEarned ? Colors.orange[50] : Colors.grey[100],
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isEarned
                              ? Colors.orange[300]!
                              : Colors.grey[300]!,
                          width: 2,
                        ),
                        boxShadow: isEarned
                            ? [
                                BoxShadow(
                                  color: Colors.orange.withOpacity(0.2),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Badge icon
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isEarned
                                  ? Colors.orange[100]
                                  : Colors.grey[200],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              _getBadgeIcon(badgeKey),
                              color: isEarned
                                  ? Colors.orange[600]
                                  : Colors.grey[400],
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Badge title
                          Text(
                            _getBadgeTitle(badgeKey).split('!')[0],
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isEarned
                                  ? Colors.orange[700]
                                  : Colors.grey[500],
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),

                          // Days required
                          Text(
                            '$milestone days',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: isEarned
                                  ? Colors.orange[600]
                                  : Colors.grey[400],
                            ),
                          ),

                          // Earned indicator
                          if (isEarned)
                            Container(
                              margin: const EdgeInsets.only(top: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green[100],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '✓ Earned',
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green[700],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),

          // Progress indicator
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue[200]!),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Colors.blue[600],
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Keep logging food daily to earn more badges!',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blue[700],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        body: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 1000),
            builder: (context, value, child) {
              return Transform.scale(
                scale: 0.8 + (0.2 * value),
                child: CircularProgressIndicator(
                  valueColor:
                      AlwaysStoppedAnimation<Color>(Colors.orange.shade400),
                  strokeWidth: 3,
                ),
              );
            },
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        color: Colors.orange,
        backgroundColor: Colors.white,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _buildHeader()),
              SliverToBoxAdapter(
                child: SlideTransition(
                  position: _slideAnimation,
                  child: _buildMainContent(),
                ),
              ),
              SliverToBoxAdapter(
                child: AnimatedBuilder(
                  animation: _chartAnimation,
                  builder: (context, child) => _buildNutritionTrends(),
                ),
              ),
              SliverToBoxAdapter(
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: _buildWeeklyCalendar(),
                ),
              ),
              SliverToBoxAdapter(child: _buildFoodList()),
              SliverToBoxAdapter(child: _buildBadgesSection()),
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ),
      ),
    );
  }

  // Public method to refresh streak data when food is logged
  Future<void> refreshStreakData() async {
    if (actualUserId != null && actualUserId!.isNotEmpty) {
      setState(() {
        isLoading = true;
      });

      try {
        await updateStreak();
        await loadTodayNutrition();
        await loadActivityData();
        await loadBadges();
      } catch (e) {
        print('Error refreshing streak data: $e');
      }

      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _onRefresh() async {
    await refreshStreakData();
  }
}
