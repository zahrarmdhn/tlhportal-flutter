import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:tlh_portal/splash_screen.dart';
import 'app_theme.dart';

void main() {
  runApp(const TransApp());
}

class TransApp extends StatelessWidget {
  const TransApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'The Trans Hotel Luxury Portal',
          theme: AppTheme.lightTheme,
          home: const SplashScreen(),
        );
      },
      child: const SplashScreen(),
    );
  }
}
