import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../main.dart';

class Gender extends StatefulWidget {
  final String userId;

  const Gender({super.key, required this.userId});

  @override
  State<Gender> createState() => _GenderState();
}

class _GenderState extends State<Gender> with TickerProviderStateMixin {
  String? _selectedGender;
  String _message = '';
  bool _isLoading = false;
  late AnimationController _fadeAnimationController;
  late AnimationController _buttonAnimationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _buttonScaleAnimation;
  late List<AnimationController> _cardAnimationControllers;
  late List<Animation<double>> _cardSlideAnimations;

  final List<Map<String, dynamic>> _genders = [
    {
      'title': 'Male',
      'icon': '👨',
      'color': const Color(0xFFF3F4F6),
      'iconColor': const Color(0xFF6B7280)
    },
    {
      'title': 'Female',
      'icon': '👩',
      'color': const Color(0xFFFDF2F8),
      'iconColor': const Color(0xFFEC4899),
      'selectedColor': const Color(0xFFEC4899)
    },
    {
      'title': 'Other',
      'icon': '🏳️‍🌈',
      'color': const Color(0xFFF3F4F6),
      'iconColor': const Color(0xFF6B7280)
    },
  ];

  @override
  void initState() {
    super.initState();

    _fadeAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _buttonAnimationController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeAnimationController,
      curve: Curves.easeOut,
    ));

    _buttonScaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _buttonAnimationController,
      curve: Curves.easeInOut,
    ));

    // Initialize card animations
    _cardAnimationControllers = List.generate(
      _genders.length,
      (index) => AnimationController(
        duration: Duration(milliseconds: 600 + (index * 100)),
        vsync: this,
      ),
    );

    _cardSlideAnimations = _cardAnimationControllers.map((controller) {
      return Tween<double>(
        begin: 50.0,
        end: 0.0,
      ).animate(CurvedAnimation(
        parent: controller,
        curve: Curves.easeOut,
      ));
    }).toList();

    _startAnimations();
  }

  void _startAnimations() async {
    _fadeAnimationController.forward();

    for (int i = 0; i < _cardAnimationControllers.length; i++) {
      await Future.delayed(Duration(milliseconds: 100 * i));
      _cardAnimationControllers[i].forward();
    }
  }

  @override
  void dispose() {
    _fadeAnimationController.dispose();
    _buttonAnimationController.dispose();
    for (var controller in _cardAnimationControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _updateGender() async {
    if (_selectedGender == null) {
      setState(() {
        _message = 'Please select a gender';
      });
      return;
    }

    HapticFeedback.lightImpact();

    setState(() {
      _isLoading = true;
      _message = '';
    });

    _buttonAnimationController.forward().then((_) {
      _buttonAnimationController.reverse();
    });

    final url = 'https://login-10-r5e6.onrender.com/update-gender';
    final body = {
      '_id': widget.userId,
      'gender': _selectedGender,
    };

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(body),
      );

      final responseData = json.decode(response.body);

      if (response.statusCode == 200) {
        setState(() {
          _message = responseData['message'];
          _isLoading = false;
        });
        print('Updated user data: ${responseData['user']}');

        await Future.delayed(const Duration(milliseconds: 500));

        if (mounted) {
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) => MainPage(
                userId: widget.userId,
                nutritionData: null,
                initialTabIndex: null,
              ),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(1.0, 0.0),
                      end: Offset.zero,
                    ).animate(CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeInOut,
                    )),
                    child: child,
                  ),
                );
              },
            ),
          );
        }
      } else {
        setState(() {
          _message = 'Error: ${responseData['message'] ?? 'Unknown error'}';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _message = 'Network error: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(),
              const SizedBox(height: 40),
              _buildTitle(),
              const SizedBox(height: 50),
              _buildGenderOptions(),
              const Spacer(),
              _buildMessage(),
              _buildContinueButton(),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.shade200,
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios,
                  color: Colors.black87, size: 20),
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.pop(context);
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [Color(0xFF2D5016), Color(0xFF4A7C23)],
                ).createShader(bounds),
                child: const Text(
                  'fiturai',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFB2E06B), Color(0xFF8BC34A)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFB2E06B).withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.eco,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFB2E06B), Color(0xFF8BC34A)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              '4 of 4',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitle() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 800),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'What is your\ngender?',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1F2937),
                  height: 1.2,
                  letterSpacing: -0.5,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGenderOptions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: _genders.asMap().entries.map((entry) {
          final index = entry.key;
          final gender = entry.value;
          final isSelected = _selectedGender == gender['title'];

          return AnimatedBuilder(
            animation: _cardSlideAnimations[index],
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, _cardSlideAnimations[index].value),
                child: Opacity(
                  opacity: 1 - (_cardSlideAnimations[index].value / 50),
                  child: _buildGenderCard(gender, isSelected, index),
                ),
              );
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildGenderCard(
      Map<String, dynamic> gender, bool isSelected, int index) {
    // Use different colors for different genders
    Color selectedColor;
    Color backgroundColor;

    switch (gender['title']) {
      case 'Male':
        selectedColor = const Color(0xFF3B82F6); // Blue
        backgroundColor = const Color(0xFFEFF6FF);
        break;
      case 'Female':
        selectedColor = const Color(0xFFEC4899); // Pink
        backgroundColor = const Color(0xFFFDF2F8);
        break;
      default:
        selectedColor = const Color(0xFF8B5CF6); // Purple
        backgroundColor = const Color(0xFFF5F3FF);
    }

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          _selectedGender = gender['title'];
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? backgroundColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? selectedColor : const Color(0xFFE5E7EB),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: selectedColor.withOpacity(0.15),
                blurRadius: 20,
                offset: const Offset(0, 8),
              )
            else
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isSelected
                    ? selectedColor.withOpacity(0.1)
                    : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  gender['icon'],
                  style: const TextStyle(fontSize: 28),
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Text(
                gender['title'],
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? const Color(0xFF1F2937)
                      : const Color(0xFF6B7280),
                  letterSpacing: -0.2,
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? selectedColor : Colors.transparent,
                border: Border.all(
                  color: isSelected ? selectedColor : const Color(0xFFD1D5DB),
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 14,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessage() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      height: _message.isNotEmpty ? 60 : 0,
      child: _message.isNotEmpty
          ? Container(
              margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: _message.contains('Error')
                    ? Colors.red.shade50
                    : Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _message.contains('Error')
                      ? Colors.red.shade200
                      : Colors.green.shade200,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _message.contains('Error')
                        ? Icons.error_outline
                        : Icons.check_circle_outline,
                    color: _message.contains('Error')
                        ? Colors.red.shade600
                        : Colors.green.shade600,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _message,
                      style: TextStyle(
                        color: _message.contains('Error')
                            ? Colors.red.shade700
                            : Colors.green.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  Widget _buildContinueButton() {
    return Container(
      width: double.infinity,
      height: 64,
      margin: const EdgeInsets.symmetric(horizontal: 24),
      child: ScaleTransition(
        scale: _buttonScaleAnimation,
        child: ElevatedButton(
          onPressed: !_isLoading ? _updateGender : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF10B981), // Green for final step
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(32),
            ),
            elevation: 8,
            shadowColor: const Color(0xFF10B981).withOpacity(0.3),
          ),
          child: _isLoading
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.white.withOpacity(0.8),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Completing...',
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
                    const Text(
                      'Complete Setup',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.check,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
