import 'package:flutter/material.dart';
import 'splash_screen.dart';
import 'home_screen.dart';

class EntryPoint extends StatefulWidget {
  const EntryPoint({super.key});

  @override
  State<EntryPoint> createState() => _EntryPointState();
}

class _EntryPointState extends State<EntryPoint> {
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    _showHomeAfterDelay();
  }

  void _showHomeAfterDelay() {
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _showSplash = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        transitionBuilder: (child, animation) {
          return FadeTransition(opacity: animation, child: child);
        },
        child: _showSplash
            ? const SplashScreen(key: ValueKey('splash'))
            : const HomeScreen(key: ValueKey('home')),
      ),
    );
  }
}
