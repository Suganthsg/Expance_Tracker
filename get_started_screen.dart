import 'package:flutter/material.dart';
import 'package:expensifyproject/login_screen.dart';
import 'dart:math' as math;

class GetStartedScreen extends StatefulWidget {
  @override
  _GetStartedScreenState createState() => _GetStartedScreenState();
}

class _GetStartedScreenState extends State<GetStartedScreen>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late AnimationController _buttonTapController;
  late Animation<double> _logoScaleAnimation;
  late Animation<double> _logoRotationAnimation;
  late Animation<double> _textOpacityAnimation;
  late Animation<Offset> _textSlideAnimation;
  late Animation<double> _buttonScaleAnimation;
  late Animation<double> _backgroundColorAnimation;
  late Animation<double> _gradientPositionAnimation;

  @override
  void initState() {
    super.initState();

    // Setup main animations
    _controller = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    );

    // Setup button tap animation controller
    _buttonTapController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    // Logo animations
    _logoScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.0,
          end: 1.2,
        ).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 60.0,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.2,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 40.0,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    _logoRotationAnimation = Tween<double>(begin: 0.05, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(0.1, 0.5, curve: Curves.elasticOut),
      ),
    );

    // Text animations
    _textOpacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(0.4, 0.7, curve: Curves.easeIn),
      ),
    );

    _textSlideAnimation = Tween<Offset>(
      begin: Offset(0.0, 0.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(0.4, 0.7, curve: Curves.easeOutCubic),
      ),
    );

    // Button animation
    _buttonScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.0,
          end: 1.2,
        ).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 60.0,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.2,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 40.0,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(0.6, 0.9, curve: Curves.easeOut),
      ),
    );

    // Background animations
    _backgroundColorAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(0.0, 1.0, curve: Curves.easeInOut),
      ),
    );

    _gradientPositionAnimation = Tween<double>(begin: -0.5, end: 1.5).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(0.0, 1.0, curve: Curves.easeInOut),
      ),
    );

    // Start animations
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _buttonTapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(
                    Color(0xFF1565C0),
                    Color(0xFF0D47A1),
                    _backgroundColorAnimation.value,
                  )!,
                  Color.lerp(
                    Color(0xFF1976D2),
                    Color(0xFF2196F3),
                    _backgroundColorAnimation.value,
                  )!,
                ],
                stops: [
                  _gradientPositionAnimation.value - 0.5,
                  _gradientPositionAnimation.value,
                ],
              ),
            ),
            child: Stack(
              children: [
                // Animated background elements
                Positioned(
                  top: screenHeight * 0.1,
                  left: 20,
                  child: _buildAnimatedBubble(
                    40,
                    Colors.white.withOpacity(0.1),
                    -0.2,
                  ),
                ),
                Positioned(
                  top: screenHeight * 0.3,
                  right: 30,
                  child: _buildAnimatedBubble(
                    60,
                    Colors.white.withOpacity(0.07),
                    0.3,
                  ),
                ),
                Positioned(
                  bottom: screenHeight * 0.15,
                  left: 40,
                  child: _buildAnimatedBubble(
                    50,
                    Colors.white.withOpacity(0.05),
                    0.5,
                  ),
                ),
                Positioned(
                  bottom: screenHeight * 0.35,
                  right: 50,
                  child: _buildAnimatedBubble(
                    45,
                    Colors.white.withOpacity(0.08),
                    -0.4,
                  ),
                ),

                // Content
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 30.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Logo with scale and rotation animations
                        Transform.rotate(
                          angle: _logoRotationAnimation.value * math.pi,
                          child: Transform.scale(
                            scale: _logoScaleAnimation.value,
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 15,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                              child: CircleAvatar(
                                backgroundColor: Colors.white,
                                radius: 55,
                                child: Text(
                                  'E',
                                  style: TextStyle(
                                    fontSize: 70,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1565C0),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 30),

                        // Title with scale animation
                        Transform.scale(
                          scale: _logoScaleAnimation.value,
                          child: ShaderMask(
                            shaderCallback:
                                (bounds) => LinearGradient(
                                  colors: [Colors.white, Colors.white70],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ).createShader(bounds),
                            child: Text(
                              'EXPENSIFY',
                              style: TextStyle(
                                fontSize: 42,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 3,
                                shadows: [
                                  Shadow(
                                    color: Colors.black54,
                                    blurRadius: 4,
                                    offset: Offset(2, 2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 25),

                        // Description with fade and slide animation
                        FadeTransition(
                          opacity: _textOpacityAnimation,
                          child: SlideTransition(
                            position: _textSlideAnimation,
                            child: Text(
                              'Track your expenses and\nmanage your finances with ease.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 20,
                                color: Colors.white.withOpacity(0.9),
                                height: 1.5,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 70),

                        // Button with scale animation
                        Transform.scale(
                          scale: _buttonScaleAnimation.value,
                          child: _buildAnimatedButton(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAnimatedButton(BuildContext context) {
    return GestureDetector(
      onTap: () {
        // Add tap animation before navigation
        _animateButtonTapAndNavigate(context);
      },
      child: Container(
        height: 60,
        width: 220,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 15,
              spreadRadius: 0,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Get Started',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1565C0),
                ),
              ),
              SizedBox(width: 10),
              Icon(
                Icons.arrow_forward_rounded,
                color: Color(0xFF1565C0),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _animateButtonTapAndNavigate(BuildContext context) {
    // Reset and use the pre-created button tap controller
    _buttonTapController.reset();

    // Create button tap animation
    Animation<double> scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: 0.95,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 50.0,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.95,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 50.0,
      ),
    ]).animate(_buttonTapController);

    // Rebuild UI during animation
    void updateUI() {
      if (mounted) setState(() {});
    }

    _buttonTapController.addListener(updateUI);

    // Play animation and navigate after completion
    _buttonTapController.forward().then((_) {
      _buttonTapController.removeListener(updateUI);

      // Navigate with page transition
      Navigator.of(context).push(
        PageRouteBuilder(
          pageBuilder:
              (context, animation, secondaryAnimation) => LoginScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            var begin = Offset(1.0, 0.0);
            var end = Offset.zero;
            var curve = Curves.easeOutCubic;
            var tween = Tween(
              begin: begin,
              end: end,
            ).chain(CurveTween(curve: curve));
            var offsetAnimation = animation.drive(tween);

            return SlideTransition(
              position: offsetAnimation,
              child: FadeTransition(opacity: animation, child: child),
            );
          },
          transitionDuration: Duration(milliseconds: 800),
        ),
      );
    });
  }

  Widget _buildAnimatedBubble(
    double size,
    Color color,
    double animationOffset,
  ) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final bubbleAnimation = CurvedAnimation(
          parent: _controller,
          curve: Interval(0.2, 1.0, curve: Curves.easeInOut),
        );

        final yOffset =
            math.sin(_controller.value * 2 * math.pi + animationOffset) * 15;

        return Transform.translate(
          offset: Offset(0, yOffset),
          child: Opacity(
            opacity: bubbleAnimation.value,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
        );
      },
    );
  }
}
