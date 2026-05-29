import 'package:flutter/material.dart';
import 'get_started_screen.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Expensify',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: GetStartedScreen(), // Start from here
    );
  }
}
