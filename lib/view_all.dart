import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'splash_screen.dart';
import 'home_button.dart';

class AnimatedHomeScreen extends StatefulWidget {
  const AnimatedHomeScreen({super.key});

  @override
  _AnimatedHomeScreenState createState() => _AnimatedHomeScreenState();
}

class _AnimatedHomeScreenState extends State<AnimatedHomeScreen> {
  bool isViewAll = true;
  final bool _showSplash = false;

  final List<Map<String, String>> logos = [
    {
      "image": "assets/img/academy2.png",
      "title": "TRANS HOTEL ACADEMY",
      "desc":
          "Learning Management System (LMS) provides hospitality training materials to employees and trainees to support skill development and professionalism in the hospitality industry.",
    },
    {
      "image": "assets/img/keepup.png",
      "title": "KEEP UP",
      "desc":
          "A web-based platform to provide rewards to employees through HR to enhance their motivation and productivity.",
    },
    {
      "image": "assets/img/webmail.png",
      "title": "WEB MAIL",
      "desc":
          "A web-based email service used by hotel employees and management for communication, allowing users to access email without the need for an additional email application.",
    },
  ];

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;

    double maxWidth = screenWidth > 500 ? 400 : screenWidth;
    double maxHeight = screenHeight > 900 ? 800 : screenHeight;
    double imageOpacity = 1.0;

    return Scaffold(
      body: Stack(
        children: [
          if (_showSplash)
            const SplashScreen()
          else ...[
            Positioned.fill(
              child: Image.asset('assets/img/homeback.png', fit: BoxFit.cover),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: maxHeight * 0.8,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(110),
                    bottomRight: Radius.circular(110),
                  ),
                  border: Border.all(color: Colors.white, width: 0.2),
                ),
              ),
            ),

            // Logo Cards
            Positioned(
              top: maxHeight * 0.12,
              left: 0,
              right: 0,
              child: Column(
                children: logos.asMap().entries.map((entry) {
                  int index = entry.key;
                  Map<String, String> logo = entry.value;
                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        PageRouteBuilder(
                          pageBuilder:
                              (context, animation, secondaryAnimation) =>
                                  HomeScreen(
                                    selectedLogo: logo,
                                    initialIndex: index,
                                  ),
                          transitionsBuilder:
                              (context, animation, secondaryAnimation, child) {
                                const begin = Offset(1.0, 0.0);
                                const end = Offset.zero;
                                const curve = Curves.easeInOut;

                                var tween = Tween(
                                  begin: begin,
                                  end: end,
                                ).chain(CurveTween(curve: curve));

                                return SlideTransition(
                                  position: animation.drive(tween),
                                  child: child,
                                );
                              },
                          transitionDuration: const Duration(
                            milliseconds: 1000,
                          ),
                        ),
                      );
                    },
                    child: Column(
                      children: [
                        AnimatedOpacity(
                          opacity: imageOpacity,
                          duration: const Duration(seconds: 5),
                          curve: Curves.easeInOut,
                          child: _buildLogoCard(logo["image"]!),
                        ),
                        SizedBox(height: maxHeight * 0.06),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),

            // Back Button
            Positioned(
              top: maxHeight * 0.06,
              left: maxWidth * 0.070,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: maxWidth * 0.090,
                  height: maxHeight * 0.060,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 5,
                        offset: Offset(2, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      Icons.chevron_left,
                      size: maxWidth * 0.07,
                      color: Colors.black54,
                    ),
                  ),
                ),
              ),
            ),
          ],

          // Home Button for Home Screen
          DraggableHomeButton(
            initialPosition: Offset(
              MediaQuery.of(context).size.width - 82,
              MediaQuery.of(context).size.height - 72,
            ),
            iconSize: 23,
            onTap: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => SplashScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLogoCard(String imagePath) {
    return Container(
      width: 165,
      height: 121,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black26, blurRadius: 10, spreadRadius: 2),
        ],
      ),
      child: Center(
        child: Image.asset(imagePath, fit: BoxFit.contain, width: 300),
      ),
    );
  }
}
