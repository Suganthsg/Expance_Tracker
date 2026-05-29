import 'package:expensifyproject/Utils_/constants.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lottie/lottie.dart';

class SignUpScreen extends StatefulWidget {
  @override
  _SignUpScreenState createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _otpFormKey = GlobalKey<FormState>();
  String? _errorMessage;

  late AnimationController _animationController;
  bool _isLoading = false;
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _isOtpSent = false;

  PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1500),
    );

    // Start the entry animations
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _animationController.forward();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _sendOtp() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final name = _nameController.text.trim();
      final email = _emailController.text.trim();

      try {
        final url = Uri.parse('${mainUrl}/send-otp');
        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'name': name, 'email': email}),
        );

        setState(() {
          _isLoading = false;
        });

        if (response.statusCode == 200) {
          setState(() {
            _isOtpSent = true;
          });

          // Move to second slide
          _pageController.animateToPage(
            1,
            duration: Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('OTP sent to your email'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        } else {
          final errorData = jsonDecode(response.body);
          setState(() {
            _errorMessage = errorData['message'] ?? 'Failed to send OTP';
          });
          _showErrorAnimation();
        }
      } catch (e) {
        setState(() {
          _errorMessage = 'Error: ${e.toString()}';
          _isLoading = false;
        });
        _showErrorAnimation();
      }
    }
  }

  void _signUp() async {
    if (_otpFormKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final email = _emailController.text.trim();
      final name = _nameController.text.trim();
      final otp = _otpController.text.trim();
      final password = _passwordController.text.trim();
      final confirmPassword = _confirmPasswordController.text.trim();

      if (password != confirmPassword) {
        setState(() {
          _errorMessage = 'Passwords do not match';
          _isLoading = false;
        });
        _showErrorAnimation();
        return;
      }

      try {
        final url = Uri.parse('${mainUrl}/signup');
        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'name': name,
            'email': email,
            'otp': otp,
            'password': password,
          }),
        );

        setState(() {
          _isLoading = false;
        });

        if (response.statusCode == 201) {
          _showSuccessAnimation().then((_) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Account created successfully! Please login'),
                backgroundColor: Colors.green,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
            Navigator.pop(context);
          });
        } else {
          final errorData = jsonDecode(response.body);
          setState(() {
            _errorMessage = errorData['message'] ?? 'Signup failed';
          });
          _showErrorAnimation();
        }
      } catch (e) {
        setState(() {
          _errorMessage = 'Error: ${e.toString()}';
          _isLoading = false;
        });
        _showErrorAnimation();
      }
    }
  }

  Future<void> _showSuccessAnimation() async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            height: 200,
            child: Lottie.network(
              'https://assets5.lottiefiles.com/private_files/lf30_nsqfzxxx.json',
              repeat: false,
              onLoaded: (composition) {
                Future.delayed(composition.duration, () {
                  Navigator.of(context).pop();
                });
              },
            ),
          ),
        );
      },
    );
  }

  void _showErrorAnimation() {
    // Shake animation for error
    _animationController.reset();
    _animationController.forward();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.blue.shade50, Colors.blue.shade100],
              ),
            ),
          ),

          // Top wave decoration
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipPath(
                  clipper: WaveClipper(),
                  child: Container(
                    height: screenHeight * 0.25,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1565C0), Color(0xFF26A69A)],
                      ),
                    ),
                  ),
                )
                .animate()
                .fadeIn(duration: 800.ms)
                .slideY(
                  begin: -0.2,
                  end: 0,
                  duration: 1200.ms,
                  curve: Curves.easeOutQuad,
                ),
          ),

          SafeArea(
            child: PageView(
              controller: _pageController,
              physics: NeverScrollableScrollPhysics(),
              children: [
                // First slide - Name and Email with Get OTP button
                _buildFirstSlide(screenHeight),

                // Second slide - OTP, Password, Confirm Password with Sign Up button
                _buildSecondSlide(screenHeight),
              ],
            ),
          ),

          // Back button
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: IconButton(
                icon: Icon(Icons.arrow_back_ios_new, color: Colors.white),
                onPressed: () {
                  if (_isOtpSent) {
                    // Return to first slide
                    _pageController.animateToPage(
                      0,
                      duration: Duration(milliseconds: 500),
                      curve: Curves.easeInOut,
                    );
                    setState(() {
                      _isOtpSent = false;
                    });
                  } else {
                    Navigator.pop(context);
                  }
                },
              ),
            ).animate().fadeIn(delay: 200.ms, duration: 600.ms),
          ),
        ],
      ),
    );
  }

  Widget _buildFirstSlide(double screenHeight) {
    return SingleChildScrollView(
      physics: BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: screenHeight * 0.1),

              // Brand logo
              Center(
                    child: Container(
                      height: 100,
                      width: 100,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 15,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.account_balance_wallet,
                        size: 60,
                        color: Color(0xFF1565C0),
                      ),
                    ),
                  )
                  .animate()
                  .fadeIn(delay: 200.ms, duration: 800.ms)
                  .scale(
                    delay: 200.ms,
                    duration: 800.ms,
                    begin: Offset(0.5, 0.5),
                    end: Offset(1, 1),
                    curve: Curves.elasticOut,
                  ),

              SizedBox(height: 32),

              // Title
              Text(
                    "Create Account",
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade800,
                    ),
                    textAlign: TextAlign.center,
                  )
                  .animate()
                  .fadeIn(delay: 400.ms, duration: 600.ms)
                  .slideX(
                    delay: 400.ms,
                    duration: 600.ms,
                    begin: -0.2,
                    end: 0,
                    curve: Curves.easeOutQuad,
                  ),

              SizedBox(height: 8),

              // Subtitle
              Text(
                    "Let's start with your information",
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                    textAlign: TextAlign.center,
                  )
                  .animate()
                  .fadeIn(delay: 600.ms, duration: 600.ms)
                  .slideX(
                    delay: 600.ms,
                    duration: 600.ms,
                    begin: 0.2,
                    end: 0,
                    curve: Curves.easeOutQuad,
                  ),

              SizedBox(height: 40),

              // Error message
              if (_errorMessage != null)
                Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline, color: Colors.red),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(color: Colors.red.shade800),
                            ),
                          ),
                        ],
                      ),
                    )
                    .animate(controller: _animationController, autoPlay: false)
                    .shake(duration: 400.ms, offset: Offset(10, 0)),

              if (_errorMessage != null) SizedBox(height: 20),

              // Name field
              _buildAnimatedFormField(
                controller: _nameController,
                label: "Full Name",
                icon: Icons.person_outline,
                delay: 800,
                validator: (value) {
                  if (value == null || value.isEmpty)
                    return 'Please enter your name';
                  return null;
                },
              ),

              SizedBox(height: 20),

              // Email field
              _buildAnimatedFormField(
                controller: _emailController,
                label: "Email",
                icon: Icons.email_outlined,
                delay: 1000,
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty)
                    return 'Please enter your email';
                  if (!RegExp(
                    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
                  ).hasMatch(value))
                    return 'Please enter a valid email address';
                  return null;
                },
              ),

              SizedBox(height: 40),

              // Get OTP button
              ElevatedButton(
                    onPressed: _isLoading ? null : _sendOtp,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child:
                          _isLoading
                              ? SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                              : Text(
                                "GET OTP",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                    ),
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      backgroundColor: Color(0xFF1565C0),
                      foregroundColor: Colors.white,
                      elevation: 5,
                      shadowColor: Colors.blue.withOpacity(0.5),
                    ),
                  )
                  .animate()
                  .fadeIn(delay: 1200.ms, duration: 600.ms)
                  .scale(
                    delay: 1200.ms,
                    duration: 600.ms,
                    begin: Offset(0.95, 0.95),
                    end: Offset(1, 1),
                  ),

              SizedBox(height: 20),

              // Login text
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text("Already have an account?"),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      "Log In",
                      style: TextStyle(
                        color: Colors.blue.shade800,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      splashFactory: InkRipple.splashFactory,
                    ),
                  ),
                ],
              ).animate().fadeIn(delay: 1400.ms, duration: 600.ms),

              SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSecondSlide(double screenHeight) {
    return SingleChildScrollView(
      physics: BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Form(
          key: _otpFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: screenHeight * 0.1),

              // Title
              Text(
                    "Verify and Secure",
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade800,
                    ),
                    textAlign: TextAlign.center,
                  )
                  .animate()
                  .fadeIn(delay: 200.ms, duration: 600.ms)
                  .slideX(
                    delay: 200.ms,
                    duration: 600.ms,
                    begin: -0.2,
                    end: 0,
                    curve: Curves.easeOutQuad,
                  ),

              SizedBox(height: 8),

              // Subtitle
              Text(
                    "Enter the OTP sent to your email",
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                    textAlign: TextAlign.center,
                  )
                  .animate()
                  .fadeIn(delay: 400.ms, duration: 600.ms)
                  .slideX(
                    delay: 400.ms,
                    duration: 600.ms,
                    begin: 0.2,
                    end: 0,
                    curve: Curves.easeOutQuad,
                  ),

              SizedBox(height: 40),

              // Error message
              if (_errorMessage != null)
                Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline, color: Colors.red),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(color: Colors.red.shade800),
                            ),
                          ),
                        ],
                      ),
                    )
                    .animate(controller: _animationController, autoPlay: false)
                    .shake(duration: 400.ms, offset: Offset(10, 0)),

              if (_errorMessage != null) SizedBox(height: 20),

              // OTP field
              _buildAnimatedFormField(
                controller: _otpController,
                label: "OTP",
                icon: Icons.lock_clock,
                delay: 600,
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty)
                    return 'Please enter the OTP';
                  if (value.length < 4) return 'Please enter a valid OTP';
                  return null;
                },
              ),

              SizedBox(height: 20),

              // Password field
              _buildAnimatedFormField(
                controller: _passwordController,
                label: "Password",
                icon: Icons.lock_outline,
                delay: 800,
                obscureText: !_isPasswordVisible,
                validator: (value) {
                  if (value == null || value.isEmpty)
                    return 'Please enter your password';
                  if (value.length < 6)
                    return 'Password must be at least 6 characters';
                  return null;
                },
                suffixIcon: IconButton(
                  icon: Icon(
                    _isPasswordVisible
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: Colors.grey,
                  ),
                  onPressed: () {
                    setState(() {
                      _isPasswordVisible = !_isPasswordVisible;
                    });
                  },
                ),
              ),

              SizedBox(height: 20),

              // Confirm password field
              _buildAnimatedFormField(
                controller: _confirmPasswordController,
                label: "Confirm Password",
                icon: Icons.lock_outline,
                delay: 1000,
                obscureText: !_isConfirmPasswordVisible,
                validator: (value) {
                  if (value == null || value.isEmpty)
                    return 'Please confirm your password';
                  if (value != _passwordController.text)
                    return 'Passwords do not match';
                  return null;
                },
                suffixIcon: IconButton(
                  icon: Icon(
                    _isConfirmPasswordVisible
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: Colors.grey,
                  ),
                  onPressed: () {
                    setState(() {
                      _isConfirmPasswordVisible = !_isConfirmPasswordVisible;
                    });
                  },
                ),
              ),

              SizedBox(height: 40),

              // Sign up button
              ElevatedButton(
                    onPressed: _isLoading ? null : _signUp,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child:
                          _isLoading
                              ? SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                              : Text(
                                "SIGN UP",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                    ),
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      backgroundColor: Color(0xFF1565C0),
                      foregroundColor: Colors.white,
                      elevation: 5,
                      shadowColor: Colors.blue.withOpacity(0.5),
                    ),
                  )
                  .animate()
                  .fadeIn(delay: 1200.ms, duration: 600.ms)
                  .scale(
                    delay: 1200.ms,
                    duration: 600.ms,
                    begin: Offset(0.95, 0.95),
                    end: Offset(1, 1),
                  ),

              SizedBox(height: 20),

              // Resend OTP
              Center(
                child: TextButton(
                  onPressed: _isLoading ? null : _sendOtp,
                  child: Text(
                    "Resend OTP",
                    style: TextStyle(
                      color: Colors.blue.shade800,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ).animate().fadeIn(delay: 1400.ms, duration: 600.ms),

              SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedFormField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required int delay,
    bool obscureText = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    Widget? suffixIcon,
  }) {
    return TextFormField(
          controller: controller,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon, color: Color(0xFF1565C0)),
            suffixIcon: suffixIcon,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide.none,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            floatingLabelBehavior: FloatingLabelBehavior.never,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide(color: Color(0xFF1565C0), width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide(color: Colors.red, width: 1),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide(color: Colors.red, width: 2),
            ),
            errorStyle: TextStyle(color: Colors.red.shade700),
            hintText: label,
            hintStyle: TextStyle(color: Colors.grey.shade400),
            isDense: true,
          ),
          style: TextStyle(fontSize: 16),
          obscureText: obscureText,
          keyboardType: keyboardType,
          validator: validator,
        )
        .animate()
        .fadeIn(delay: delay.ms, duration: 600.ms)
        .slideY(
          delay: delay.ms,
          duration: 600.ms,
          begin: 0.3,
          end: 0,
          curve: Curves.easeOutQuad,
        );
  }
}

// Custom wave clipper for the top decoration
class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height * 0.8);

    var firstControlPoint = Offset(size.width * 0.25, size.height);
    var firstEndPoint = Offset(size.width * 0.5, size.height * 0.8);
    path.quadraticBezierTo(
      firstControlPoint.dx,
      firstControlPoint.dy,
      firstEndPoint.dx,
      firstEndPoint.dy,
    );

    var secondControlPoint = Offset(size.width * 0.75, size.height * 0.6);
    var secondEndPoint = Offset(size.width, size.height * 0.8);
    path.quadraticBezierTo(
      secondControlPoint.dx,
      secondControlPoint.dy,
      secondEndPoint.dx,
      secondEndPoint.dy,
    );

    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
