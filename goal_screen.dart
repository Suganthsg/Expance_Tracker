import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math' as math;
import 'recurring_expense_screen.dart';

class GoalScreen extends StatefulWidget {
  final String userEmail; // Add user email parameter

  const GoalScreen({Key? key, required this.userEmail}) : super(key: key);

  @override
  _GoalScreenState createState() => _GoalScreenState();
}

class _GoalScreenState extends State<GoalScreen> with TickerProviderStateMixin {
  final TextEditingController _goalTitleController = TextEditingController();
  final TextEditingController _goalAmountController = TextEditingController();
  final TextEditingController _savedAmountController = TextEditingController();

  // Animation controllers
  late AnimationController _addButtonController;
  late AnimationController _goalCompletedController;

  // Map to track which goals have animations
  Map<String, AnimationController> _goalAnimations = {};

  List<Map<String, dynamic>> _goals = [];
  bool _isAdding = false;
  bool _isLoading = false;

  // Backend URL - change this to your server URL
  final String baseUrl = 'http://localhost:3000'; // Change to your server URL

  @override
  void initState() {
    super.initState();
    _addButtonController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _goalCompletedController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    // Load goals from backend when screen initializes
    _loadGoalsFromBackend();
  }

  @override
  void dispose() {
    _addButtonController.dispose();
    _goalCompletedController.dispose();
    _goalAnimations.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  // Load goals from backend
  Future<void> _loadGoalsFromBackend() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/goals/${widget.userEmail}'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> goalsData = json.decode(response.body);

        setState(() {
          _goals =
              goalsData
                  .map(
                    (goal) => {
                      'id': goal['_id'],
                      'title': goal['title'],
                      'goalAmount': goal['goalAmount'].toDouble(),
                      'savedAmount': goal['savedAmount'].toDouble(),
                      'isNew': false,
                      'createdAt': DateTime.parse(goal['createdAt']),
                      'lastUpdated': DateTime.parse(goal['updatedAt']),
                    },
                  )
                  .toList();
        });

        // Create animation controllers for existing goals
        for (int i = 0; i < _goals.length; i++) {
          final goalId = _goals[i]['id'];
          _goalAnimations[goalId] = AnimationController(
            duration: const Duration(milliseconds: 1500),
            vsync: this,
          );
        }
      } else {
        _showErrorSnackBar('Failed to load goals');
      }
    } catch (e) {
      _showErrorSnackBar('Network error: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Add goal to backend
  Future<void> _addGoalToBackend(
    String title,
    double goalAmount,
    double savedAmount,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/add-goal'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'title': title,
          'goalAmount': goalAmount,
          'savedAmount': savedAmount,
          'userEmail': widget.userEmail,
        }),
      );

      if (response.statusCode == 201) {
        final responseData = json.decode(response.body);
        final newGoal = responseData['goal'];

        setState(() {
          _goals.add({
            'id': newGoal['_id'],
            'title': newGoal['title'],
            'goalAmount': newGoal['goalAmount'].toDouble(),
            'savedAmount': newGoal['savedAmount'].toDouble(),
            'isNew': true,
            'createdAt': DateTime.parse(newGoal['createdAt']),
            'lastUpdated': DateTime.parse(newGoal['updatedAt']),
          });

          // Create animation controller for the new goal
          final goalId = newGoal['_id'];
          _goalAnimations[goalId] = AnimationController(
            duration: const Duration(milliseconds: 1500),
            vsync: this,
          )..forward();

          // Hide the form and reset fields
          _toggleAddGoalForm();

          // Set isNew to false after animation
          Future.delayed(Duration(seconds: 1), () {
            if (mounted) {
              final goalIndex = _goals.indexWhere((g) => g['id'] == goalId);
              if (goalIndex != -1) {
                setState(() {
                  _goals[goalIndex]['isNew'] = false;
                });
              }
            }
          });
        });
      } else {
        _showErrorSnackBar('Failed to add goal');
      }
    } catch (e) {
      _showErrorSnackBar('Network error: $e');
    }
  }

  // Update goal in backend
  Future<void> _updateGoalInBackend(
    String goalId,
    double newSavedAmount,
  ) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/update-goal/$goalId'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'savedAmount': newSavedAmount}),
      );

      if (response.statusCode != 200) {
        _showErrorSnackBar('Failed to update goal');
        // Revert local changes if backend update fails
        _loadGoalsFromBackend();
      }
    } catch (e) {
      _showErrorSnackBar('Network error: $e');
      // Revert local changes if network fails
      _loadGoalsFromBackend();
    }
  }

  // Delete goal from backend
  Future<void> _deleteGoalFromBackend(String goalId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/delete-goal/$goalId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode != 200) {
        _showErrorSnackBar('Failed to delete goal');
        // Reload goals if delete fails
        _loadGoalsFromBackend();
      }
    } catch (e) {
      _showErrorSnackBar('Network error: $e');
      // Reload goals if network fails
      _loadGoalsFromBackend();
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _toggleAddGoalForm() {
    setState(() {
      _isAdding = !_isAdding;
      if (_isAdding) {
        _addButtonController.forward();
      } else {
        _addButtonController.reverse();
        // Clear fields when hiding form
        _goalTitleController.clear();
        _goalAmountController.clear();
        _savedAmountController.clear();
      }
    });
  }

  void _addGoal() {
    String title = _goalTitleController.text.trim();
    double? goalAmount = double.tryParse(_goalAmountController.text);
    double? savedAmount = double.tryParse(_savedAmountController.text) ?? 0;

    if (title.isNotEmpty && goalAmount != null) {
      _addGoalToBackend(title, goalAmount, savedAmount);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Enter valid goal details!'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  void _updateSavedAmount(int index, double newAmount) {
    final goal = _goals[index];
    final goalId = goal['id'];

    setState(() {
      goal['savedAmount'] = newAmount;
      goal['lastUpdated'] = DateTime.now();

      // Check if goal was just completed
      if (newAmount >= goal['goalAmount'] &&
          _goalAnimations[goalId] != null &&
          !_goalAnimations[goalId]!.isAnimating) {
        _goalAnimations[goalId]!.forward(from: 0);
      }
    });

    // Update in backend
    _updateGoalInBackend(goalId, newAmount);
  }

  void _deleteGoal(int index) {
    final goal = _goals[index];
    final goalId = goal['id'];

    // Get the animation controller for this goal
    final controller = _goalAnimations[goalId];

    setState(() {
      // Remove the goal from the list
      _goals.removeAt(index);

      // Dispose the animation controller for this goal
      if (controller != null) {
        controller.dispose();
        _goalAnimations.remove(goalId);
      }
    });

    // Delete from backend
    _deleteGoalFromBackend(goalId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(
          'Goal Tracker',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadGoalsFromBackend,
            tooltip: 'Refresh Goals',
          ),

          // Replace the navigation code in your goal_screen.dart file
          // Find this section around line 331 and replace it:
          IconButton(
            icon: Icon(Icons.subscriptions),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (context) => RecurringExpenseScreen(
                        userEmail: widget.userEmail, // Add this line
                      ),
                ),
              );
            },
            tooltip: 'View Subscriptions',
          ),
        ],
      ),
      body: Stack(
        children: [
          // Top purple container with wave shape
          Container(
            height: 50,
            decoration: BoxDecoration(
              color: Colors.deepPurple,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
          ),

          // Loading indicator
          if (_isLoading)
            Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.deepPurple),
              ),
            ),

          // Main content
          if (!_isLoading)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Goals List
                  Expanded(
                    child:
                        _goals.isEmpty
                            ? _buildEmptyState()
                            : ListView.builder(
                              physics: BouncingScrollPhysics(),
                              itemCount: _goals.length,
                              itemBuilder: (context, index) {
                                return _buildGoalCard(index);
                              },
                            ),
                  ),

                  // Add Goal Form - shows only when adding
                  AnimatedSize(
                    duration: Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    child: _isAdding ? _buildAddGoalForm() : SizedBox.shrink(),
                  ),
                ],
              ),
            ),
        ],
      ),
      floatingActionButton: _buildFAB(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.flag_outlined, size: 80, color: Colors.grey[400]),
          SizedBox(height: 16),
          Text(
            'No goals yet',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Tap + to set your first financial goal',
            style: TextStyle(color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalCard(int index) {
    final goal = _goals[index];
    final goalId = goal['id'];
    double progress = (goal['savedAmount'] / goal['goalAmount']).clamp(
      0.0,
      1.0,
    );
    bool isCompleted = progress >= 1.0;

    // Create animation controller if it doesn't exist for this goal
    if (_goalAnimations[goalId] == null) {
      _goalAnimations[goalId] = AnimationController(
        duration: const Duration(milliseconds: 1500),
        vsync: this,
      );
    }

    // Create goal animation
    final goalAnimation = _goalAnimations[goalId];

    // Format date strings
    String createdDate = _formatDate(goal['createdAt'] ?? DateTime.now());
    String updatedDate = _formatDate(goal['lastUpdated'] ?? DateTime.now());

    return AnimatedContainer(
      duration: Duration(milliseconds: 500),
      curve: Curves.easeOutQuint,
      margin: EdgeInsets.only(
        top: 10,
        bottom: 10,
        left: goal['isNew'] ? 100 : 0,
        right: goal['isNew'] ? 100 : 0,
      ),
      child: Hero(
        tag: 'goal-$goalId',
        child: Card(
          elevation: isCompleted ? 4 : 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side:
                isCompleted
                    ? BorderSide(color: Colors.green, width: 2)
                    : BorderSide.none,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Material(
              child: InkWell(
                onTap: () => _showUpdateDialog(index),
                onLongPress: () => _showDeleteDialog(index),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              goal['title'],
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          AnimatedBuilder(
                            animation: goalAnimation!,
                            builder: (context, child) {
                              return Transform.rotate(
                                angle:
                                    isCompleted
                                        ? goalAnimation.value * 2 * math.pi
                                        : 0,
                                child: Icon(
                                  isCompleted ? Icons.emoji_events : Icons.flag,
                                  color:
                                      isCompleted
                                          ? Colors.amber
                                          : Colors.grey[400],
                                  size: isCompleted ? 28 : 24,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Saved: ₹${goal['savedAmount'].toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 15,
                              color: Colors.deepPurple,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            'Target: ₹${goal['goalAmount'].toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 15,
                              color: Colors.deepPurple[300],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12),
                      Stack(
                        children: [
                          // Background progress bar
                          Container(
                            height: 12,
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),

                          // Animated progress bar
                          TweenAnimationBuilder<double>(
                            duration: Duration(milliseconds: 1000),
                            curve: Curves.easeOutCubic,
                            tween: Tween<double>(begin: 0, end: progress),
                            builder: (context, value, child) {
                              return Container(
                                height: 12,
                                width:
                                    MediaQuery.of(context).size.width *
                                    value *
                                    0.8,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors:
                                        isCompleted
                                            ? [Colors.green, Colors.greenAccent]
                                            : [
                                              Colors.deepPurple,
                                              Colors.deepPurple[300]!,
                                            ],
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              );
                            },
                          ),

                          // Percentage indicator
                          Positioned(
                            right: 6,
                            top: -4,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.grey[300]!),
                              ),
                              child: Text(
                                '${(progress * 100).toInt()}%',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      isCompleted
                                          ? Colors.green
                                          : Colors.deepPurple,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Add date information
                      SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Created: $createdDate',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          Text(
                            'Updated: $updatedDate',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),

                      // Goal celebration animation
                      if (isCompleted)
                        AnimatedBuilder(
                          animation: goalAnimation!,
                          builder: (context, child) {
                            return Opacity(
                              opacity:
                                  math.sin(goalAnimation.value * math.pi) * 0.8,
                              child: Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(
                                  'Goal achieved! 🎉',
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Helper method to format dates
  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${_formatTime(date)}';
  }

  String _formatTime(DateTime date) {
    DateTime localTime = date.toLocal(); // Convert to local timezone
    String hour = localTime.hour.toString().padLeft(2, '0');
    String minute = localTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Widget _buildAddGoalForm() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Add New Goal',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.deepPurple,
            ),
          ),
          SizedBox(height: 16),
          TextField(
            controller: _goalTitleController,
            decoration: InputDecoration(
              labelText: 'Goal Title',
              prefixIcon: Icon(Icons.description),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _goalAmountController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Target Amount (₹)',
                    prefixIcon: Icon(Icons.attach_money),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _savedAmountController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Saved Amount (₹)',
                    prefixIcon: Icon(Icons.savings),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _toggleAddGoalForm,
                  child: Text('Cancel'),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    side: BorderSide(color: Colors.deepPurple),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _addGoal,
                  child: Text('Save Goal'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFAB() {
    return AnimatedBuilder(
      animation: _addButtonController,
      builder: (BuildContext context, Widget? child) {
        return FloatingActionButton(
          onPressed: _toggleAddGoalForm,
          child: Transform.rotate(
            angle: _addButtonController.value * math.pi * 0.25,
            child: Icon(_isAdding ? Icons.close : Icons.add),
          ),
          backgroundColor: Colors.deepPurple,
          foregroundColor: Colors.white,
          elevation: 4,
        );
      },
    );
  }

  void _showUpdateDialog(int index) {
    final goal = _goals[index];
    final TextEditingController savedController = TextEditingController(
      text: goal['savedAmount'].toString(),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              top: 20,
              left: 20,
              right: 20,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 5,
                  width: 40,
                  margin: EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Text(
                  'Update Progress for "${goal['title']}"',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 10),
                // Show date information
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Created: ${_formatDate(goal['createdAt'] ?? DateTime.now())}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    Text(
                      'Last updated: ${_formatDate(goal['lastUpdated'] ?? DateTime.now())}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
                SizedBox(height: 20),
                TextField(
                  controller: savedController,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'Saved Amount (₹)',
                    prefixIcon: Icon(Icons.savings),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _showDeleteDialog(index),
                        child: Text('Delete'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: BorderSide(color: Colors.red),
                          padding: EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          double? newAmount = double.tryParse(
                            savedController.text,
                          );
                          if (newAmount != null) {
                            _updateSavedAmount(index, newAmount);
                          }
                          Navigator.pop(context);
                        },
                        child: Text('Update'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
    );
  }

  void _showDeleteDialog(int index) {
    final goal = _goals[index];

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Delete Goal'),
          content: Text('Are you sure you want to delete "${goal['title']}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close dialog
                Navigator.of(context).pop(); // Close bottom sheet if open
                _deleteGoal(index);
              },
              child: Text('Delete'),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
            ),
          ],
        );
      },
    );
  }
}
