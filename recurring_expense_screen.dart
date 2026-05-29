import 'dart:convert';
import 'package:expensifyproject/Utils_/constants.dart';
//import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class RecurringExpenseScreen extends StatefulWidget {
  final String userEmail; // Pass user email from login

  const RecurringExpenseScreen({Key? key, required this.userEmail})
    : super(key: key);

  @override
  _RecurringExpenseScreenState createState() => _RecurringExpenseScreenState();
}

class _RecurringExpenseScreenState extends State<RecurringExpenseScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  List<Map<String, dynamic>> _subscriptions = [];
  bool _isLoading = false;
  int? _editingIndex;

  // Base URL - Update this with your actual backend URL
  final String baseUrl = 'http://localhost:3000'; // Change to your server URL

  List<String> recommendations = [
    'Netflix',
    'Spotify',
    'Amazon Prime',
    'Disney+',
    'YouTube Premium',
    'Adobe Creative Cloud',
  ];
  String? selectedRecommendation;

  // Frequency options
  List<String> frequencies = ['Monthly', 'Quarterly', 'Yearly'];
  String selectedFrequency = 'Monthly';

  @override
  void initState() {
    super.initState();
    _emailController.text = widget.userEmail; // Pre-fill with user's email
    _loadSubscriptions();
  }

  // Load subscriptions from backend
  Future<void> _loadSubscriptions() async {
    setState(() => _isLoading = true);

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/subscriptions/${widget.userEmail}'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _subscriptions =
              data.map((item) => Map<String, dynamic>.from(item)).toList();
        });
      } else {
        _showErrorSnackBar('Failed to load subscriptions');
      }
    } catch (e) {
      _showErrorSnackBar('Error loading subscriptions: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Add or update subscription
  Future<void> _addOrUpdateSubscription() async {
    if (!_validateInputs()) return;

    setState(() => _isLoading = true);

    final subscriptionData = {
      'username': _usernameController.text.trim(),
      'name': _nameController.text.trim(),
      'amount': double.parse(_amountController.text),
      'date': _dateController.text.trim(),
      'phone': _phoneController.text.trim(),
      'email': _emailController.text.trim(),
      'userEmail': widget.userEmail,
      'frequency': selectedFrequency,
    };

    try {
      http.Response response;

      if (_editingIndex != null) {
        // Update existing subscription
        final subscriptionId = _subscriptions[_editingIndex!]['_id'];
        response = await http.put(
          Uri.parse('$baseUrl/update-subscription/$subscriptionId'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(subscriptionData),
        );
      } else {
        // Add new subscription
        response = await http.post(
          Uri.parse('$baseUrl/add-subscription'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(subscriptionData),
        );
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        _showSuccessSnackBar(
          _editingIndex != null
              ? 'Subscription updated successfully!'
              : 'Subscription added successfully!',
        );
        _clearForm();
        _loadSubscriptions(); // Reload subscriptions to show updated list

        // Send SMS notification
        await _sendSmsNotification(subscriptionData);

        // Send payment request email
        await _sendPaymentRequestEmail(subscriptionData);
      } else {
        final errorData = jsonDecode(response.body);
        _showErrorSnackBar(
          errorData['message'] ?? 'Failed to save subscription',
        );
      }
    } catch (e) {
      _showErrorSnackBar('Error saving subscription: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Validate form inputs
  bool _validateInputs() {
    if (_usernameController.text.trim().isEmpty ||
        _nameController.text.trim().isEmpty ||
        _amountController.text.trim().isEmpty ||
        _dateController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty ||
        _emailController.text.trim().isEmpty) {
      _showErrorSnackBar('Please fill all fields');
      return false;
    }

    if (double.tryParse(_amountController.text) == null) {
      _showErrorSnackBar('Please enter a valid amount');
      return false;
    }

    if (_phoneController.text.trim().length != 10) {
      _showErrorSnackBar('Phone number must be 10 digits');
      return false;
    }

    if (!_isValidEmail(_emailController.text.trim())) {
      _showErrorSnackBar('Please enter a valid email address');
      return false;
    }

    return true;
  }

  // Email validation
  bool _isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  // Send SMS notification
  Future<void> _sendSmsNotification(Map<String, dynamic> data) async {
    try {
      await http.post(
        Uri.parse('$baseUrl/send-sms'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phone': data['phone'],
          'message':
              "Hi ${data['username']}, your ${data['frequency'].toLowerCase()} subscription '${data['name']}' of ₹${data['amount']} has been added successfully!",
        }),
      );
    } catch (e) {
      print('SMS sending failed: $e');
    }
  }

  // Send payment request email
  Future<void> _sendPaymentRequestEmail(Map<String, dynamic> data) async {
    try {
      await http.post(
        Uri.parse('$baseUrl/send-payment-email'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': data['email'],
          'username': data['username'],
          'subscriptionName': data['name'],
          'amount': data['amount'],
          'frequency': data['frequency'],
        }),
      );
    } catch (e) {
      print('Email sending failed: $e');
    }
  }

  // Delete subscription
  Future<void> _deleteSubscription(int index) async {
    final subscriptionId = _subscriptions[index]['_id'];

    setState(() => _isLoading = true);

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/delete-subscription/$subscriptionId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        _showSuccessSnackBar('Subscription deleted successfully');
        _loadSubscriptions();
      } else {
        _showErrorSnackBar('Failed to delete subscription');
      }
    } catch (e) {
      _showErrorSnackBar('Error deleting subscription: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Edit subscription
  void _editSubscription(int index) {
    final sub = _subscriptions[index];
    setState(() {
      _editingIndex = index;
      _usernameController.text = sub['username'] ?? '';
      _nameController.text = sub['name'] ?? '';
      _amountController.text = sub['amount'].toString();
      _dateController.text = sub['date'] ?? '';
      _phoneController.text = sub['phone'] ?? '';
      _emailController.text = sub['email'] ?? '';
      selectedFrequency = sub['frequency'] ?? 'Monthly';
    });
  }

  // Clear form
  void _clearForm() {
    _usernameController.clear();
    _nameController.clear();
    _amountController.clear();
    _dateController.clear();
    _phoneController.clear();
    _emailController.text = widget.userEmail; // Keep user's email
    selectedRecommendation = null;
    selectedFrequency = 'Monthly';
    _editingIndex = null;
  }

  // Show error snackbar
  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Show success snackbar
  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Recurring Expenses'),
        backgroundColor: Colors.blue,
        elevation: 0,
        actions: [
          IconButton(icon: Icon(Icons.refresh), onPressed: _loadSubscriptions),
        ],
      ),
      body:
          _isLoading
              ? Center(child: CircularProgressIndicator())
              : Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // Form Section
                    Expanded(
                      flex: 3,
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            // Username input
                            TextField(
                              controller: _usernameController,
                              decoration: InputDecoration(
                                labelText: 'Username',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.person),
                              ),
                            ),
                            SizedBox(height: 10),

                            // Email input
                            TextField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(
                                labelText: 'Email Address',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.email),
                                hintText: 'user@example.com',
                              ),
                            ),
                            SizedBox(height: 10),

                            // Dropdown for recommendations
                            DropdownButtonFormField<String>(
                              value: selectedRecommendation,
                              decoration: InputDecoration(
                                labelText: 'Choose Recommendation',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.recommend),
                              ),
                              items:
                                  recommendations.map((String value) {
                                    return DropdownMenuItem<String>(
                                      value: value,
                                      child: Text(value),
                                    );
                                  }).toList(),
                              onChanged: (val) {
                                setState(() {
                                  selectedRecommendation = val;
                                  _nameController.text = val ?? '';
                                });
                              },
                            ),
                            SizedBox(height: 10),

                            // Subscription Name
                            TextField(
                              controller: _nameController,
                              decoration: InputDecoration(
                                labelText: 'Subscription Name',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.subscriptions),
                              ),
                            ),
                            SizedBox(height: 10),

                            // Amount
                            TextField(
                              controller: _amountController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'Amount (₹)',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.currency_rupee),
                              ),
                            ),
                            SizedBox(height: 10),

                            // Frequency Dropdown
                            DropdownButtonFormField<String>(
                              value: selectedFrequency,
                              decoration: InputDecoration(
                                labelText: 'Payment Frequency',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.schedule),
                              ),
                              items:
                                  frequencies.map((String value) {
                                    return DropdownMenuItem<String>(
                                      value: value,
                                      child: Text(value),
                                    );
                                  }).toList(),
                              onChanged: (val) {
                                setState(() {
                                  selectedFrequency = val!;
                                });
                              },
                            ),
                            SizedBox(height: 10),

                            // Date
                            TextField(
                              controller: _dateController,
                              decoration: InputDecoration(
                                labelText: 'Payment Date (ex: 5th)',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.date_range),
                              ),
                            ),
                            SizedBox(height: 10),

                            // Phone Number
                            TextField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              maxLength: 10,
                              decoration: InputDecoration(
                                labelText: 'Phone Number',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.phone),
                                counterText: '',
                              ),
                            ),
                            SizedBox(height: 15),

                            // Action Buttons
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: _addOrUpdateSubscription,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blue,
                                      padding: EdgeInsets.symmetric(
                                        vertical: 15,
                                      ),
                                    ),
                                    child: Text(
                                      _editingIndex != null
                                          ? 'Update Subscription'
                                          : 'Add Subscription',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                if (_editingIndex != null) ...[
                                  SizedBox(width: 10),
                                  ElevatedButton(
                                    onPressed: _clearForm,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.grey,
                                      padding: EdgeInsets.symmetric(
                                        vertical: 15,
                                        horizontal: 20,
                                      ),
                                    ),
                                    child: Text(
                                      'Cancel',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    SizedBox(height: 20),

                    // Subscriptions List
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your Subscriptions (${_subscriptions.length})',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 10),
                          Expanded(
                            child:
                                _subscriptions.isEmpty
                                    ? Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.subscriptions_outlined,
                                            size: 64,
                                            color: Colors.grey,
                                          ),
                                          SizedBox(height: 16),
                                          Text(
                                            'No subscriptions added yet',
                                            style: TextStyle(
                                              fontSize: 16,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                    : ListView.builder(
                                      itemCount: _subscriptions.length,
                                      itemBuilder: (context, index) {
                                        final sub = _subscriptions[index];
                                        return Card(
                                          margin: EdgeInsets.symmetric(
                                            vertical: 4,
                                          ),
                                          elevation: 3,
                                          child: ListTile(
                                            leading: CircleAvatar(
                                              backgroundColor:
                                                  _editingIndex == index
                                                      ? Colors.orange
                                                      : Colors.blue,
                                              child: Text(
                                                sub['name'][0].toUpperCase(),
                                                style: TextStyle(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                            title: Text(
                                              '${sub['username']} - ${sub['name']}',
                                            ),
                                            subtitle: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '₹${sub['amount']} - ${sub['frequency']} on ${sub['date']}',
                                                ),
                                                Text(
                                                  'Phone: ${sub['phone']}',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey[600],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            trailing: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                IconButton(
                                                  icon: Icon(
                                                    Icons.edit,
                                                    color: Colors.blue,
                                                  ),
                                                  onPressed:
                                                      () => _editSubscription(
                                                        index,
                                                      ),
                                                ),
                                                IconButton(
                                                  icon: Icon(
                                                    Icons.delete,
                                                    color: Colors.red,
                                                  ),
                                                  onPressed: () {
                                                    showDialog(
                                                      context: context,
                                                      builder:
                                                          (
                                                            context,
                                                          ) => AlertDialog(
                                                            title: Text(
                                                              'Delete Subscription',
                                                            ),
                                                            content: Text(
                                                              'Are you sure you want to delete this subscription?',
                                                            ),
                                                            actions: [
                                                              TextButton(
                                                                onPressed:
                                                                    () => Navigator.pop(
                                                                      context,
                                                                    ),
                                                                child: Text(
                                                                  'Cancel',
                                                                ),
                                                              ),
                                                              TextButton(
                                                                onPressed: () {
                                                                  Navigator.pop(
                                                                    context,
                                                                  );
                                                                  _deleteSubscription(
                                                                    index,
                                                                  );
                                                                },
                                                                child: Text(
                                                                  'Delete',
                                                                  style: TextStyle(
                                                                    color:
                                                                        Colors
                                                                            .red,
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                    );
                                                  },
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _nameController.dispose();
    _amountController.dispose();
    _dateController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }
}
