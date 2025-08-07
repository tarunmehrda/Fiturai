import 'package:fiturai3/screen/goal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math' as math;

class Weight extends StatefulWidget {
  final String userId;
  const Weight({super.key, required this.userId});

  @override
  State<Weight> createState() => _WeightState();
}

class _WeightState extends State<Weight> with TickerProviderStateMixin {
  bool isKg = true;
  double _currentWeight = 76.0;
  String _message = '';

  late AnimationController _controller;
  late AnimationController _pulseController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rulerAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _numberAnimation;

  @override
  void initState() {
    super.initState();

    // Main animation controller
    _controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    // Pulse animation for weight display
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    // Slide animation for smooth transitions
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.0, 0.6, curve: Curves.easeOutExpo)),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.8), end: Offset.zero).animate(
      CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.2, 0.8, curve: Curves.easeOutCirc)),
    );

    _scaleAnimation = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.3, 0.9, curve: Curves.elasticOut)),
    );

    _rulerAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.5, 1.0, curve: Curves.easeOutExpo)),
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _numberAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOutCirc),
    );

    _controller.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _pulseController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  void _onWeightChanged(double weight) {
    setState(() {
      _currentWeight = weight;
    });
    HapticFeedback.selectionClick();

    // Trigger pulse animation
    _pulseController.reset();
    _pulseController.forward();
  }

  void _onUnitChanged(bool isKgUnit) {
    setState(() {
      isKg = isKgUnit;
      if (isKgUnit) {
        _currentWeight = _currentWeight / 2.20462;
      } else {
        _currentWeight = _currentWeight * 2.20462;
      }
    });
    HapticFeedback.mediumImpact();

    // Animate number change
    _slideController.reset();
    _slideController.forward();
  }

  Future<void> _updateWeight() async {
    HapticFeedback.heavyImpact();

    final url = 'https://login-10-r5e6.onrender.com/update-weight';
    final body = {
      '_id': widget.userId,
      'weight': _currentWeight.round(),
      'unit': isKg ? 'kg' : 'lbs',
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
        });
        Navigator.push(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                Goal(userId: widget.userId),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(1.0, 0.0),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCirc,
                )),
                child: child,
              );
            },
            transitionDuration: const Duration(milliseconds: 500),
          ),
        );
      } else {
        setState(() {
          _message = 'Error: ${responseData['message'] ?? 'Unknown error'}';
        });
      }
    } catch (e) {
      setState(() {
        _message = 'Network error: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF84C840),
      body: SafeArea(
        child: Stack(
          children: [
            // Background gradient for depth
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF84C840),
                    const Color(0xFF6BA82F),
                  ],
                ),
              ),
            ),

            SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 100),
              child: Column(
                children: [
                  // Header with enhanced animation
                  _buildHeader(),

                  const SizedBox(height: 50),

                  // Title with staggered animation
                  _buildTitle(),

                  const SizedBox(height: 60),

                  // Unit Toggle with smooth transition
                  _buildUnitToggle(),

                  const SizedBox(height: 80),

                  // Weight Display with pulse effect
                  _buildWeightDisplay(),

                  const SizedBox(height: 60),

                  // Enhanced Weight Ruler
                  _buildWeightRuler(),

                  const SizedBox(height: 40),

                  // Error message with fade
                  _buildErrorMessage(),

                  const SizedBox(height: 80),
                ],
              ),
            ),

            // Continue Button with enhanced styling
            _buildContinueButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -0.5),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.0, 0.4, curve: Curves.easeOutExpo),
        )),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
              const Text(
                'Fiturai',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Text(
                  '2 of 4',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTitle() {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: const Text(
            "What's your current\nweight right now?",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              height: 1.2,
              letterSpacing: -0.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnitToggle() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          width: 200,
          height: 55,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: Colors.white.withOpacity(0.1),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _onUnitChanged(true),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOutCirc,
                    margin: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: isKg ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: isKg
                          ? [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 300),
                        style: TextStyle(
                          color: isKg ? const Color(0xFF84C840) : Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                        child: const Text('Kg'),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => _onUnitChanged(false),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOutCirc,
                    margin: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: !isKg ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: !isKg
                          ? [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 300),
                        style: TextStyle(
                          color: !isKg ? const Color(0xFF84C840) : Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                        child: const Text('Lbs'),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWeightDisplay() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _pulseAnimation.value,
              child: AnimatedBuilder(
                animation: _numberAnimation,
                builder: (context, child) {
                  return TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 300),
                    tween: Tween(begin: _currentWeight, end: _currentWeight),
                    curve: Curves.easeOutCirc,
                    builder: (context, value, child) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 30, vertical: 15),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(25),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          '${value.toInt()} ${isKg ? "Kg" : "Lbs"}',
                          style: const TextStyle(
                            fontSize: 52,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: -1,
                            height: 1,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildWeightRuler() {
    final double min = isKg ? 30 : 66;
    final double max = isKg ? 150 : 330;

    return AnimatedBuilder(
      animation: _rulerAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _rulerAnimation.value,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                // Enhanced ruler with precise indicator
                SizedBox(
                  height: 120,
                  child: CustomPaint(
                    painter: EnhancedRulerPainter(
                      selectedWeight: _currentWeight,
                      minWeight: min,
                      maxWeight: max,
                      isKg: isKg,
                      animation: _rulerAnimation.value,
                    ),
                    size: Size(MediaQuery.of(context).size.width - 40, 120),
                  ),
                ),
                const SizedBox(height: 30),

                // Custom slider with enhanced styling
                Container(
                  height: 60,
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 8,
                      thumbShape: CustomSliderThumb(radius: 18),
                      overlayShape:
                          const RoundSliderOverlayShape(overlayRadius: 35),
                      activeTrackColor: Colors.white,
                      inactiveTrackColor: Colors.white.withOpacity(0.3),
                      thumbColor: Colors.white,
                      overlayColor: Colors.white.withOpacity(0.2),
                    ),
                    child: Slider(
                      value: _currentWeight.clamp(min, max),
                      min: min,
                      max: max,
                      onChanged: _onWeightChanged,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildErrorMessage() {
    if (_message.isEmpty) return const SizedBox.shrink();

    return AnimatedOpacity(
      opacity: _message.isNotEmpty ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 300),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: _message.contains('Error')
              ? Colors.red.withOpacity(0.1)
              : Colors.green.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Text(
          _message,
          style: TextStyle(
            color: _message.contains('Error')
                ? Colors.red[300]
                : Colors.green[300],
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildContinueButton() {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF84C840).withOpacity(0.0),
              const Color(0xFF84C840).withOpacity(0.9),
              const Color(0xFF84C840),
            ],
          ),
        ),
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Container(
              width: double.infinity,
              height: 65,
              child: ElevatedButton(
                onPressed: _updateWeight,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF84C840),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(35),
                  ),
                  elevation: 12,
                  shadowColor: Colors.black.withOpacity(0.3),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Continue',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF84C840),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.arrow_forward_ios,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Enhanced Custom Slider Thumb
class CustomSliderThumb extends SliderComponentShape {
  final double radius;

  CustomSliderThumb({required this.radius});

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) {
    return Size(radius * 2, radius * 2);
  }

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final Canvas canvas = context.canvas;

    // Shadow
    final shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(center + const Offset(0, 2), radius, shadowPaint);

    // Main thumb
    final thumbPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, thumbPaint);

    // Inner dot
    final innerPaint = Paint()
      ..color = const Color(0xFF84C840)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 0.4, innerPaint);
  }
}

// Enhanced Custom Painter for Ruler
class EnhancedRulerPainter extends CustomPainter {
  final double selectedWeight;
  final double minWeight;
  final double maxWeight;
  final bool isKg;
  final double animation;

  EnhancedRulerPainter({
    required this.selectedWeight,
    required this.minWeight,
    required this.maxWeight,
    required this.isKg,
    required this.animation,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.8)
      ..strokeWidth = 2;

    final highlightPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3;

    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
    );

    double range = maxWeight - minWeight;
    double indicatorX = (selectedWeight - minWeight) / range * size.width;

    // Draw animated indicator line
    final indicatorPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(indicatorX, 0),
      Offset(indicatorX, 70 * animation),
      indicatorPaint,
    );

    // Draw ruler ticks and numbers
    for (double i = minWeight; i <= maxWeight; i += 5) {
      double x = (i - minWeight) / range * size.width;
      bool isMainLine = i % 10 == 0;
      bool isHighlighted = (selectedWeight - i).abs() <= 5;

      double lineHeight = isMainLine ? 30 : 15;
      double opacity = animation;

      if (isHighlighted) {
        opacity *= 1.0;
      } else {
        opacity *= 0.6;
      }

      final linePaint = Paint()
        ..color = (isHighlighted ? Colors.white : Colors.white.withOpacity(0.7))
        ..strokeWidth = isMainLine ? 2.5 : 1.5
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        Offset(x, 70),
        Offset(x, 70 + lineHeight * animation),
        linePaint,
      );

      if (isMainLine) {
        textPainter.text = TextSpan(
          text: i.toInt().toString(),
          style: TextStyle(
            color: Colors.white.withOpacity(opacity),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        );
        textPainter.layout();
        textPainter.paint(
          canvas,
          Offset(x - textPainter.width / 2, 70 + lineHeight * animation + 10),
        );
      }
    }

    // Draw selection highlight circle
    final highlightCirclePaint = Paint()
      ..color = Colors.white.withOpacity(0.3)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
        Offset(indicatorX, 35), 25 * animation, highlightCirclePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
