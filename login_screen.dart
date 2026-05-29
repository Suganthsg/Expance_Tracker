import 'package:expensifyproject/Utils_/constants.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math' as math;

import 'package:expensifyproject/expense_screen.dart';
import 'package:expensifyproject/SignUpScreen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
//import 'package:provider/provider.dart';

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  // Controllers
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String? _errorMessage;
  bool _isLoading = false;
  bool _obscurePassword = true;

  // Animation controllers
  late AnimationController _pageLoadController;
  late AnimationController _buttonController;
  late AnimationController _errorAnimationController;
  late AnimationController _bubbleAnimationController;

  // Animations
  late Animation<double> _logoScaleAnimation;
  late Animation<double> _titleFadeAnimation;
  late Animation<double> _formElementsOpacityAnimation;
  late Animation<Offset> _formElementsSlideAnimation;
  late Animation<double> _buttonScaleAnimation;
  late Animation<double> _buttonLoadingAnimation;
  late Animation<double> _errorShakeAnimation;

  @override
  void initState() {
    super.initState();
    // System UI
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    // Page load animations
    _pageLoadController = AnimationController(
      duration: const Duration(milliseconds: 1800),
      vsync: this,
    );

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
        parent: _pageLoadController,
        curve: Interval(0.0, 0.4, curve: Curves.easeOut),
      ),
    );

    _titleFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _pageLoadController,
        curve: Interval(0.3, 0.5, curve: Curves.easeIn),
      ),
    );

    _formElementsOpacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _pageLoadController,
        curve: Interval(0.5, 0.7, curve: Curves.easeIn),
      ),
    );

    _formElementsSlideAnimation = Tween<Offset>(
      begin: Offset(0.0, 0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _pageLoadController,
        curve: Interval(0.5, 0.7, curve: Curves.easeOutCubic),
      ),
    );

    _buttonScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.0,
          end: 1.1,
        ).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 60.0,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.1,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 40.0,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _pageLoadController,
        curve: Interval(0.7, 0.9, curve: Curves.easeOut),
      ),
    );

    // Button loading animation
    _buttonController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _buttonLoadingAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(_buttonController);

    // Error animation
    _errorAnimationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _errorShakeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _errorAnimationController, curve: ShakeCurve()),
    );

    // Background bubbles animation
    _bubbleAnimationController = AnimationController(
      duration: const Duration(milliseconds: 15000),
      vsync: this,
    );
    _bubbleAnimationController.repeat();

    // Start initial animations
    _pageLoadController.forward();
  }

  @override
  void dispose() {
    _pageLoadController.dispose();
    _buttonController.dispose();
    _errorAnimationController.dispose();
    _bubbleAnimationController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _login() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      // Start button loading animation
      _buttonController.reset();
      _buttonController.repeat();

      final email = _emailController.text.trim();
      final password = _passwordController.text.trim();

      try {
        // Simulate network delay for better animation visibility
        await Future.delayed(Duration(milliseconds: 1500));

        final url = Uri.parse('${mainUrl}/login');
        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'email': email, 'password': password}),
        );

        // Stop loading animation
        _buttonController.stop();
        setState(() {
          _isLoading = false;
        });

        if (response.statusCode == 200) {
          // Success animation
          _playSuccessAnimation();

          // Store logged in email in SharedPreferences
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('loggedInEmail', email);

          // Navigate after a short delay to show success animation
          Future.delayed(Duration(milliseconds: 800), () {
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder:
                    (context, animation, secondaryAnimation) => ExpenseScreen(
                      userEmail: email,
                    ), // Fixed: Added userEmail parameter
                transitionsBuilder: (
                  context,
                  animation,
                  secondaryAnimation,
                  child,
                ) {
                  var begin = Offset(0.0, 1.0);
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
        } else {
          final errorData = jsonDecode(response.body);
          setState(() {
            _errorMessage = errorData['message'] ?? 'Login failed';
          });
          _errorAnimationController.reset();
          _errorAnimationController.forward();
        }
      } catch (e) {
        // Stop loading animation
        _buttonController.stop();
        setState(() {
          _isLoading = false;
          _errorMessage = 'Error: ${e.toString()}';
        });
        _errorAnimationController.reset();
        _errorAnimationController.forward();
      }
    }
  }

  void _playSuccessAnimation() {
    // Add success animation logic if needed
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    return Scaffold(
      body: Stack(
        children: [
          // Currency background image with animated overlay
          _buildAnimatedBackground(),

          // Main content
          SafeArea(
            child: SingleChildScrollView(
              child: Container(
                height:
                    screenSize.height -
                    MediaQuery.of(context).padding.top -
                    MediaQuery.of(context).padding.bottom,
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(height: screenSize.height * 0.05),

                      // Logo animation
                      ScaleTransition(
                        scale: _logoScaleAnimation,
                        child: _buildLogo(),
                      ),
                      SizedBox(height: 20),

                      // Welcome text animation
                      FadeTransition(
                        opacity: _titleFadeAnimation,
                        child: _buildWelcomeText(),
                      ),
                      SizedBox(height: 40),

                      // Error message with shake animation
                      if (_errorMessage != null)
                        AnimatedBuilder(
                          animation: _errorShakeAnimation,
                          builder: (context, child) {
                            return Transform.translate(
                              offset: Offset(
                                _errorShakeAnimation.value * 10,
                                0,
                              ),
                              child: child,
                            );
                          },
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  color: Colors.red.shade300,
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _errorMessage!,
                                    style: TextStyle(
                                      color: Colors.red.shade300,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (_errorMessage != null) SizedBox(height: 20),

                      // Form fields animations
                      FadeTransition(
                        opacity: _formElementsOpacityAnimation,
                        child: SlideTransition(
                          position: _formElementsSlideAnimation,
                          child: Column(
                            children: [
                              // Email field
                              _buildInputField(
                                controller: _emailController,
                                label: 'Email',
                                icon: Icons.email_rounded,
                                keyboardType: TextInputType.emailAddress,
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please enter your email';
                                  } else if (!RegExp(
                                    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
                                  ).hasMatch(value)) {
                                    return 'Enter a valid email';
                                  }
                                  return null;
                                },
                              ),
                              SizedBox(height: 20),

                              // Password field
                              _buildInputField(
                                controller: _passwordController,
                                label: 'Password',
                                icon: Icons.lock_rounded,
                                obscureText: _obscurePassword,
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                    color: Colors.grey.shade600,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please enter your password';
                                  }
                                  return null;
                                },
                              ),

                              SizedBox(height: 15),

                              // Forgot password
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () {
                                    // Show forgot password animation
                                    _showForgotPasswordDialog();
                                  },
                                  child: Text(
                                    'Forgot Password?',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.9),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      SizedBox(height: 30),

                      // Login button animation
                      ScaleTransition(
                        scale: _buttonScaleAnimation,
                        child: _buildLoginButton(),
                      ),

                      SizedBox(height: 30),

                      // Sign up text animation
                      FadeTransition(
                        opacity: _buttonScaleAnimation,
                        child: _buildSignUpPrompt(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedBackground() {
    final screenSize = MediaQuery.of(context).size;

    return Stack(
      children: [
        // Currency background image
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: NetworkImage(
                  'https://images.unsplash.com/photo-1580519542036-c47de6196ba5?ixlib=rb-4.0.3&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D&auto=format&fit=crop&w=2071&q=80',
                ), // Currency image URL
                fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(
                  Colors.black.withOpacity(
                    0.4,
                  ), // Reduced from 0.7 to 0.4 to make image bolder
                  BlendMode.darken,
                ),
              ),
            ),
          ),
        ),

        // Gradient overlay for better readability
        Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF1A237E).withOpacity(0.6), // Reduced from 0.8 to 0.6
                Color(0xFF283593).withOpacity(0.5), // Reduced from 0.7 to 0.5
                Color(0xFF303F9F).withOpacity(0.4), // Reduced from 0.6 to 0.4
                Color(0xFF3949AB).withOpacity(0.3), // Reduced from 0.5 to 0.3
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),

        // Animated circles (reduced opacity to work with background image)
        ..._buildAnimatedCircles(),

        // Additional overlay gradient for text readability
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.black.withOpacity(0.2), // Reduced from 0.4 to 0.2
                  Colors.black.withOpacity(0.1), // Reduced from 0.2 to 0.1
                  Colors.black.withOpacity(0.05), // Reduced from 0.1 to 0.05
                  Colors.transparent,
                ],
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildAnimatedCircles() {
    return List.generate(10, (index) {
      // Reduced number from 15 to 10
      final random = math.Random(index);
      final size = random.nextDouble() * 150 + 30; // Reduced size
      final initialX = random.nextDouble() * MediaQuery.of(context).size.width;
      final initialY = random.nextDouble() * MediaQuery.of(context).size.height;
      final opacity = (random.nextDouble() * 0.1) + 0.05; // Reduced opacity
      final duration = random.nextInt(30000) + 15000;

      return AnimatedBuilder(
        animation: _bubbleAnimationController,
        builder: (context, child) {
          final periodicValue = math.sin(
            (_bubbleAnimationController.value * 2 * math.pi) + index,
          );
          final xOffset = periodicValue * 20; // Reduced movement
          final yOffset =
              math.cos(
                (_bubbleAnimationController.value * 2 * math.pi) + index + 1,
              ) *
              20; // Reduced movement

          return Positioned(
            left: initialX + xOffset,
            top: initialY + yOffset,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(opacity),
                boxShadow: [
                  BoxShadow(
                    color: Colors.white.withOpacity(opacity * 0.2),
                    blurRadius: 15,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          );
        },
      );
    });
  }

  Widget _buildLogo() {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.white.withOpacity(0.3),
            blurRadius: 20,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Center(
        child: Icon(
          Icons.account_balance_wallet_rounded,
          size: 70,
          color: Color(0xFF1A237E),
        ),
      ),
    );
  }

  Widget _buildWelcomeText() {
    return Column(
      children: [
        Text(
          'Welcome Dudes!',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            shadows: [
              Shadow(
                color: Colors.black54,
                blurRadius: 4,
                offset: Offset(2, 2),
              ),
            ],
          ),
        ),
        SizedBox(height: 10),
        Text(
          'Login to manage your expenses',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            color: Colors.white.withOpacity(0.9),
            shadows: [
              Shadow(
                color: Colors.black54,
                blurRadius: 2,
                offset: Offset(1, 1),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: Colors.blue.shade700),
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: Colors.white.withOpacity(0.95),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide(color: Colors.blue.shade700, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide(color: Colors.red.shade300, width: 2),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide(color: Colors.red.shade300, width: 2),
          ),
          contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        ),
        obscureText: obscureText,
        keyboardType: keyboardType,
        validator: validator,
        style: TextStyle(fontSize: 16),
      ),
    );
  }

  Widget _buildLoginButton() {
    return AnimatedBuilder(
      animation: _buttonLoadingAnimation,
      builder: (context, child) {
        final buttonWidth =
            _isLoading ? 60.0 : MediaQuery.of(context).size.width;

        return AnimatedContainer(
          duration: Duration(milliseconds: 300),
          width: buttonWidth,
          height: 55,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_isLoading ? 50 : 15),
            gradient: LinearGradient(
              colors: [
                Color(0xFF4FC3F7), // Light blue
                Color(0xFF2196F3), // Blue
                Color(0xFF1E88E5), // Darker blue
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0xFF1976D2).withOpacity(0.5),
                blurRadius: 10,
                spreadRadius: 0,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(_isLoading ? 50 : 15),
              onTap: _isLoading ? null : _login,
              child: Center(
                child:
                    _isLoading
                        ? _buildLoadingIndicator()
                        : Text(
                          'LOGIN',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoadingIndicator() {
    return AnimatedBuilder(
      animation: _buttonLoadingAnimation,
      builder: (context, child) {
        return Transform.rotate(
          angle: _buttonLoadingAnimation.value * 2 * math.pi,
          child: Container(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              value: null,
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSignUpPrompt() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Don't have an account? ",
          style: TextStyle(
            color: Colors.white.withOpacity(0.9),
            fontSize: 16,
            shadows: [
              Shadow(
                color: Colors.black54,
                blurRadius: 2,
                offset: Offset(1, 1),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () {
            Navigator.push(
              context,
              PageRouteBuilder(
                pageBuilder:
                    (context, animation, secondaryAnimation) => SignUpScreen(),
                transitionsBuilder: (
                  context,
                  animation,
                  secondaryAnimation,
                  child,
                ) {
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
                    child: FadeTransition(
                      opacity: animation.drive(
                        CurveTween(curve: Curves.easeIn),
                      ),
                      child: child,
                    ),
                  );
                },
                transitionDuration: Duration(milliseconds: 800),
              ),
            ).then((_) {
              setState(() {
                _errorMessage = null;
              });
            });
          },
          child: Text(
            'Sign Up',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.lightBlueAccent,
              fontSize: 16,
              decoration: TextDecoration.underline,
              shadows: [
                Shadow(
                  color: Colors.black54,
                  blurRadius: 2,
                  offset: Offset(1, 1),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showForgotPasswordDialog() {
    void _showForgotPasswordDialog() {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController otpController = TextEditingController();
  final TextEditingController newPasswordController = TextEditingController();

  bool otpSent = false;

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              otpSent ? 'Reset Password' : 'Forgot Password',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // EMAIL
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email),
                  ),
                ),

                if (otpSent) ...[
                  SizedBox(height: 15),

                  // OTP
                  TextField(
                    controller: otpController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'OTP',
                      prefixIcon: Icon(Icons.lock),
                    ),
                  ),

                  SizedBox(height: 15),

                  // NEW PASSWORD
                  TextField(
                    controller: newPasswordController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'New Password',
                      prefixIcon: Icon(Icons.password),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (!otpSent) {
                    // 🔹 SEND OTP
                    final response = await http.post(
                      Uri.parse('${mainUrl}/forgot-password'),
                      headers: {'Content-Type': 'application/json'},
                      body: jsonEncode({
                        'email': emailController.text.trim(),
                      }),
                    );

                    if (response.statusCode == 200) {
                      setStateDialog(() {
                        otpSent = true;
                      });

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('OTP sent to email')),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to send OTP')),
                      );
                    }
                  } else {
                    // 🔹 RESET PASSWORD
                    final response = await http.post(
                      Uri.parse('${mainUrl}/reset-password'),
                      headers: {'Content-Type': 'application/json'},
                      body: jsonEncode({
                        'email': emailController.text.trim(),
                        'otp': otpController.text.trim(),
                        'newPassword': newPasswordController.text.trim(),
                      }),
                    );

                    if (response.statusCode == 200) {
                      Navigator.pop(context);

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Password reset successful'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Invalid OTP or expired'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                child: Text(otpSent ? 'Reset Password' : 'Send OTP'),
              ),
            ],
          );
        },
      );
    },
  );
}

    // Animation controller for the dialog
    AnimationController dialogAnimationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    Animation<double> scaleAnimation = CurvedAnimation(
      parent: dialogAnimationController,
      curve: Curves.easeOutBack,
    );

    showDialog(
      context: context,
      builder: (BuildContext context) {
        // Start the animation when dialog shows
        dialogAnimationController.forward();

        return ScaleTransition(
          scale: scaleAnimation,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              'Reset Password',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade800,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Enter your email address to receive a password reset link',
                  style: TextStyle(fontSize: 14),
                ),
                SizedBox(height: 20),
                TextFormField(
                  decoration: InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email, color: Colors.blue),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  // Run reverse animation and then close dialog
                  dialogAnimationController.reverse().then((_) {
                    Navigator.of(context).pop();
                  });
                },
                child: Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  // Add password reset logic here
                  dialogAnimationController.reverse().then((_) {
                    Navigator.of(context).pop();

                    // Show success snackbar with animation
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            Icon(Icons.check_circle, color: Colors.white),
                            SizedBox(width: 10),
                            Text('Password reset email sent!'),
                          ],
                        ),
                        backgroundColor: Colors.green,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        margin: EdgeInsets.all(10),
                        duration: Duration(seconds: 3),
                      ),
                    );
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text('Send'),
              ),
            ],
          ),
        );
      },
    ).then((_) {
      // Dispose the animation controller when dialog closes
      dialogAnimationController.dispose();
    });
  }
}

// Custom curve for shake animation
class ShakeCurve extends Curve {
  @override
  double transform(double t) {
    return math.sin(t * math.pi * 8);
  }
}
