import 'package:expensifyproject/Utils_/constants.dart';
import 'package:flutter/material.dart';
import 'package:expensifyproject/spending_insights.dart';
import 'package:expensifyproject/goal_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:expensifyproject/login_screen.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lottie/lottie.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';


//class ExpenseScreen extends StatefulWidget {

// In your expense_screen.dart file, modify the ExpenseScreen class:

class ExpenseScreen extends StatefulWidget {
  final String userEmail; // Add this line

  const ExpenseScreen({Key? key, required this.userEmail})
    : super(key: key); // Add required userEmail parameter

  @override
  _ExpenseScreenState createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _expenseController = TextEditingController();
  String? _selectedCategory;
  String? _loggedInEmail;
  bool _isLoading = true;
  bool _showAddExpenseForm = false;
  late AnimationController _animationController;

  final List<Map<String, dynamic>> _expenses = [];
  final List<Color> _categoryColors = [
    Colors.red.shade400,
    Colors.blue.shade400,
    Colors.purple.shade400,
    Colors.orange.shade400,
    Colors.teal.shade400,
    Colors.amber.shade600,
  ];

  final Map<String, IconData> _categoryIcons = {
    'Food': Icons.restaurant,
    'Transport': Icons.directions_car,
    'Shopping': Icons.shopping_bag,
    'Entertainment': Icons.movie,
    'Utilities': Icons.bolt,
    'Others': Icons.category,
  };

  final List<String> _categories = [
    'Food',
    'Transport',
    'Shopping',
    'Entertainment',
    'Utilities',
    'Others',
  ];

  // Track if an expense is being deleted
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 300),
    );
    _loadLoggedInEmail();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _expenseController.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    _showLogoutAnimation();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('loggedInEmail');

    // Delay navigation to allow animation to complete
    Future.delayed(Duration(seconds: 2), () {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => LoginScreen()),
        (route) => false,
      );
    });
  }

  Future<void> _loadLoggedInEmail() async {
    setState(() {
      _isLoading = true;
    });

    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString('loggedInEmail');

    setState(() {
      _loggedInEmail = email;
    });

    if (email != null) {
      await _fetchExpenses(email);
    }

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _fetchExpenses(String email) async {
    final url = Uri.parse('${mainUrl}/expenses/$email');

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);

        setState(() {
          _expenses.clear();
          _expenses.addAll(
            data.map(
              (e) => {
                'expense': e['amount'].toString(),
                'category': e['category'],
                'date': e['date'],
              },
            ),
          );

          // Sort expenses by date (newest first)
          _expenses.sort((a, b) {
            final dateA = DateTime.tryParse(a['date'] ?? '') ?? DateTime(1900);
            final dateB = DateTime.tryParse(b['date'] ?? '') ?? DateTime(1900);
            return dateB.compareTo(dateA);
          });
        });
      } else {
        _showErrorSnackBar('Failed to load expenses: ${response.body}');
      }
    } catch (e) {
      _showErrorSnackBar('Error fetching expenses: $e');
    }
  }

  void _addExpense() async {
    final expenseText = _expenseController.text.trim();
    if (expenseText.isNotEmpty &&
        _selectedCategory != null &&
        _loggedInEmail != null) {
      setState(() {
        _isLoading = true;
      });

      final url = Uri.parse('${mainUrl}/add-expense');

      try {
        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'amount': double.parse(expenseText),
            'category': _selectedCategory,
            'userEmail': _loggedInEmail,
          }),
        );

        if (response.statusCode == 201) {
          final now = DateTime.now().toIso8601String();

          setState(() {
            _expenses.insert(0, {
              'expense': expenseText,
              'category': _selectedCategory!,
              'date': now,
            });
            _expenseController.clear();
            _selectedCategory = null;
            _showAddExpenseForm = false;
            _isLoading = false;
          });

          _showSuccessAlert('Expense added successfully!');
        } else {
          setState(() {
            _isLoading = false;
          });
          _showErrorSnackBar('Failed to add expense: ${response.body}');
        }
      } catch (e) {
        setState(() {
          _isLoading = false;
        });
        _showErrorSnackBar('Error: $e');
      }
    } else {
      _showErrorSnackBar(
        'Please enter an expense, select a category, and ensure you are logged in.',
      );
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.white),
            SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: EdgeInsets.all(10),
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _showSuccessAlert(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              SizedBox(width: 10),
              Text('Success'),
            ],
          ),
          content: Lottie.network(
            'https://assets10.lottiefiles.com/packages/lf20_uu0x8lqv.json',
            width: 100,
            height: 100,
            repeat: false,
          ),
          actions: [
            TextButton(
              child: Text('OK'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteExpense(String date, int index) async {
    if (_loggedInEmail == null) return;

    setState(() {
      _isDeleting = true;
    });

    final url = Uri.parse('${mainUrl}/delete-expense');

    try {
      final response = await http.delete(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'userEmail': _loggedInEmail, 'date': date}),
      );

      if (response.statusCode == 200) {
        setState(() {
          _expenses.removeAt(index);
          _isDeleting = false;
        });

        Navigator.of(context).pop(); // Close the details modal

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 10),
                Text('Expense deleted successfully'),
              ],
            ),
            backgroundColor: Colors.green.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            margin: EdgeInsets.all(10),
          ),
        );
      } else {
        setState(() {
          _isDeleting = false;
        });
        _showErrorSnackBar('Failed to delete expense: ${response.body}');
      }
    } catch (e) {
      setState(() {
        _isDeleting = false;
      });
      _showErrorSnackBar('Error: $e');
    }
  }

  void _showExpenseDetails(Map<String, dynamic> expense, int index) {
    final category = expense['category'];
    final amount = double.tryParse(expense['expense'].toString()) ?? 0.0;
    final categoryIcon = _getCategoryIcon(category);
    final categoryColor = _getCategoryColor(category);
    final formattedDate = _formatDate(expense['date'] ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.6,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(30),
              topRight: Radius.circular(30),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 15,
                offset: Offset(0, -5),
              ),
            ],
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: EdgeInsets.symmetric(vertical: 15),
                height: 5,
                width: 40,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              // Expense Amount
              Hero(
                tag: 'category_icon_$index',
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: categoryColor,
                  child: Icon(categoryIcon, color: Colors.white, size: 40),
                ),
              ).animate().scale(duration: 400.ms, curve: Curves.elasticOut),
              SizedBox(height: 20),
              Text(
                '₹${amount.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.purple.shade800,
                ),
              ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.5, end: 0),
              SizedBox(height: 10),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                decoration: BoxDecoration(
                  color: categoryColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  category,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: categoryColor,
                  ),
                ),
              ).animate().fadeIn(delay: 300.ms).scale(),
              SizedBox(height: 30),
              // Date and Time
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          color: Colors.purple.shade700,
                        ),
                        SizedBox(width: 15),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Date & Time',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              formattedDate,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ).animate().fadeIn(delay: 400.ms).slideX(),
              SizedBox(height: 15),
              // Notes (if any)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.category, color: Colors.purple.shade700),
                        SizedBox(width: 15),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Category Details',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'This expense  $category category',
                              style: TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ).animate().fadeIn(delay: 500.ms).slideX(),
            ],
          ),
        ).animate().fadeIn().slideY(
          begin: 0.3,
          end: 0,
          duration: 500.ms,
          curve: Curves.easeOutQuint,
        );
      },
    );
  }

  void _showLogoutAnimation() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          content: Center(
            child: Lottie.network(
              'https://assets6.lottiefiles.com/private_files/lf30_1vzp9ief.json',
              width: 150,
              height: 150,
              repeat: false,
            ),
          ),
        );
      },
    );

    Future.delayed(Duration(seconds: 2), () {
      Navigator.pop(context);
    });
  }

  String _formatDate(String dateString) {
    final dateTime = DateTime.tryParse(dateString);
    if (dateTime == null) return dateString;
    return DateFormat('MMM dd, yyyy - HH:mm').format(dateTime.toLocal());
  }

  Color _getCategoryColor(String category) {
    final index = _categories.indexOf(category);
    if (index == -1) return Colors.grey;
    return _categoryColors[index];
  }

  IconData _getCategoryIcon(String category) {
    return _categoryIcons[category] ?? Icons.attach_money;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.purple.shade700, Colors.blue.shade700],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(25),
              bottomRight: Radius.circular(25),
            ),
          ),
        ),
        title: Text(
          'My Expenses',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.logout, color: Colors.white),
            tooltip: 'Logout',
            onPressed: _logout,
          ).animate().fadeIn(duration: 500.ms).slideX(),
        ],
      ),
      body:
          _isLoading
              ? Center(
                child: Lottie.network(
                  'https://assets3.lottiefiles.com/private_files/lf30_p9tst80x.json',
                  width: 200,
                  height: 200,
                ),
              )
              : Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue.shade50, Colors.purple.shade50],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Column(
                  children: [
                    SizedBox(height: kToolbarHeight * 1.5),
                    if (_showAddExpenseForm)
                      _buildExpenseForm().animate().fadeIn().slide(
                        duration: 400.ms,
                        begin: Offset(0, -0.1),
                        curve: Curves.easeOut,
                      ),
                    Expanded(
                      child:
                          _expenses.isEmpty
                              ? _buildEmptyState()
                              : _buildExpensesList(),
                    ),
                    _buildBottomButtons(),
                  ],
                ),
              ),
      floatingActionButton:
          _showAddExpenseForm
              ? null
              : FloatingActionButton(
                onPressed: () {
                  setState(() {
                    _showAddExpenseForm = true;
                  });
                },
                child: Icon(Icons.add),
                backgroundColor: Colors.purple.shade700,
              ).animate().scale(duration: 300.ms, curve: Curves.easeOut),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.network(
            'https://assets9.lottiefiles.com/packages/lf20_qm8eqzse.json',
            width: 200,
            height: 200,
          ),
          Text(
            'No expenses yet',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade700,
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Add your first expense by pressing the + button',
            style: TextStyle(color: Colors.grey.shade600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseForm() {
    return Container(
      margin: EdgeInsets.all(16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 15,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Add New Expense',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.purple.shade700,
                ),
              ),
              IconButton(
                icon: Icon(Icons.close, color: Colors.grey),
                onPressed: () {
                  setState(() {
                    _showAddExpenseForm = false;
                  });
                },
              ),
            ],
          ),
          SizedBox(height: 10),
          TextField(
  controller: _expenseController,
  keyboardType: TextInputType.number,
  inputFormatters: [
    FilteringTextInputFormatter.digitsOnly, // ✅ ALLOWS ONLY INTEGERS
  ],
  decoration: InputDecoration(
    labelText: 'Expense Amount',
    prefixIcon: Icon(
      Icons.currency_rupee,
      color: Colors.purple.shade700,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: BorderSide(color: Colors.purple.shade200),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: BorderSide(color: Colors.purple.shade700, width: 2),
    ),
    fillColor: Colors.purple.shade50,
    filled: true,
  ),
),
          SizedBox(height: 15),
          DropdownButtonFormField<String>(
            value: _selectedCategory,
            hint: Text('Select Category'),
            items:
                _categories.map((category) {
                  return DropdownMenuItem(
                    value: category,
                    child: Row(
                      children: [
                        Icon(
                          _categoryIcons[category],
                          color: _getCategoryColor(category),
                        ),
                        SizedBox(width: 10),
                        Text(category),
                      ],
                    ),
                  );
                }).toList(),
            onChanged: (value) => setState(() => _selectedCategory = value),
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: Colors.purple.shade200),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: Colors.purple.shade700, width: 2),
              ),
              fillColor: Colors.purple.shade50,
              filled: true,
              prefixIcon: Icon(Icons.category, color: Colors.purple.shade700),
            ),
          ),
          SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _addExpense,
              child: Text(
                'Add Expense',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(255, 123, 31, 162),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                elevation: 5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpensesList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Text(
              'Your Expenses',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.purple.shade700,
              ),
            ).animate().fadeIn(delay: 200.ms).slideX(begin: -0.2, end: 0),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _expenses.length,
              itemBuilder: (context, index) {
                final expense = _expenses[index];
                final category = expense['category'];

                return Card(
                  elevation: 4,
                  margin: EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    leading: Hero(
                      tag: 'category_icon_${index}',
                      child: CircleAvatar(
                        backgroundColor: _getCategoryColor(category),
                        child: Icon(
                          _getCategoryIcon(category),
                          color: Colors.white,
                        ),
                      ),
                    ),
                    title: Row(
                      children: [
                        Text(
                          '₹${expense['expense']}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        SizedBox(width: 8),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _getCategoryColor(category).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            category,
                            style: TextStyle(
                              fontSize: 12,
                              color: _getCategoryColor(category),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 5.0),
                      child: Text(
                        _formatDate(expense['date'] ?? ''),
                        style: TextStyle(
                          fontStyle: FontStyle.italic,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                    trailing: IconButton(
                      icon: Icon(Icons.info_outline, color: Colors.blue),
                      onPressed: () {
                        _showExpenseDetails(expense, index);
                      },
                    ),
                  ),
                ).animate(delay: (50 * index).ms).fadeIn().slideX();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButtons() {
    return Container(
      padding: EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              icon: Icon(Icons.insights),
              label: Text('View Insights'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade700,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  PageRouteBuilder(
                    pageBuilder:
                        (context, animation, secondaryAnimation) =>
                            SpendingInsightsScreen(
                              expenses:
                                  _expenses
                                      .map(
                                        (e) => {
                                          'expense': e['expense'].toString(),
                                          'category': e['category'].toString(),
                                        },
                                      )
                                      .toList(),
                            ),
                    transitionsBuilder: (
                      context,
                      animation,
                      secondaryAnimation,
                      child,
                    ) {
                      return FadeTransition(opacity: animation, child: child);
                    },
                  ),
                );
              },
            ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.3, end: 0),
          ),
          SizedBox(width: 16),
          Expanded(
            child: ElevatedButton.icon(
              icon: Icon(Icons.flag),
              label: Text('View Goals'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade700,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  PageRouteBuilder(
                    pageBuilder:
                        (context, animation, secondaryAnimation) =>
                            GoalScreen(userEmail: widget.userEmail),
                    transitionsBuilder: (
                      context,
                      animation,
                      secondaryAnimation,
                      child,
                    ) {
                      final tween = Tween(
                        begin: Offset(1, 0),
                        end: Offset.zero,
                      );
                      final curvedAnimation = CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeInOut,
                      );
                      return SlideTransition(
                        position: tween.animate(curvedAnimation),
                        child: child,
                      );
                    },
                  ),
                );
              },
            ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.3, end: 0),
          ),
        ],
      ),
    );
  }
}
