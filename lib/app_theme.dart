import 'package:flutter/material.dart';

final List<Map<String, String>> logoData = [
  {
    "image": "assets/img/academy2.png",
    "title": "TRANS HOTEL ACADEMY",
    "desc":
        "Learning Management System (LMS) provides hospitality training materials to employees and trainees to support skill development and professionalism in the hospitality industry.",
  },
  {
    "image": "assets/img/webmail.png",
    "title": "WEB MAIL",
    "desc":
        "A web-based email service used by hotel employees and management for communication, allowing users to access email without the need for an additional email application.",
  },
  {
    "image": "assets/img/keepup.png",
    "title": "KEEP UP",
    "desc":
        "A web-based platform to provide rewards to employees through HR to enhance their motivation and productivity.",
  },
];

class AppTheme {
  static ThemeData lightTheme = ThemeData(
    primaryColor: Colors.brown,
    fontFamily: 'Poppins',
    textTheme: const TextTheme(
      displayLarge: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Colors.black,
      ),
      bodyLarge: TextStyle(fontSize: 16, color: Colors.black87),
    ),
  );
}
