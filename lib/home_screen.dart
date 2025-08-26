import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'splash_screen.dart';
import 'home_button.dart';
import 'view_all.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import 'dart:io';
import 'dart:math' as math;

// WebView Screen - Android
class CustomWebViewScreen extends StatefulWidget {
  final String url;

  const CustomWebViewScreen({required this.url, super.key});

  @override
  State<CustomWebViewScreen> createState() => _CustomWebViewScreenState();
}

class _CustomWebViewScreenState extends State<CustomWebViewScreen> {
  late final WebViewController _controller;
  bool _isPageLoaded = false;

  @override
  void initState() {
    super.initState();
    _initializeWebView();
  }

  void _initializeWebView() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(
        'Mozilla/5.0 (Linux; Android 10; SM-G973F) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {},
          onPageFinished: (url) {
            setState(() {
              _isPageLoaded = true;
            });
          },
          onNavigationRequest: (NavigationRequest request) {
            if (kIsWeb ||
                (!kIsWeb &&
                    (Platform.isWindows ||
                        Platform.isMacOS ||
                        Platform.isLinux))) {
              return NavigationDecision.navigate;
            }

            // PDF URL interception - automatically open in browser
            if (_isPdfUrl(request.url)) {
              _openInBrowser(request.url);
              return NavigationDecision.prevent;
            }

            return NavigationDecision.navigate;
          },
          onWebResourceError: (error) {},
        ),
      )
      ..addJavaScriptChannel(
        'PdfDetector',
        onMessageReceived: (JavaScriptMessage message) {
          if (message.message.startsWith('PDF_FOUND:')) {
            final pdfData = message.message.substring(10);
            final parts = pdfData.split('|||');
            if (parts.length >= 2) {
              final url = parts[0];
              _openInBrowser(url);
            }
          }
        },
      )
      ..loadRequest(Uri.parse(widget.url));

    Future.delayed(const Duration(milliseconds: 2000), () {
      _injectPdfDetection();
    });
  }

  bool _isPdfUrl(String url) {
    final lowercaseUrl = url.toLowerCase();
    return lowercaseUrl.contains('.pdf') ||
        lowercaseUrl.contains('content-type=application/pdf') ||
        lowercaseUrl.contains('application/pdf');
  }

  void _injectPdfDetection() {
    if (!_isPageLoaded) return;

    _controller.runJavaScript('''
      (function() {
        window.PdfDetector.postMessage('LOG:Starting PDF detection');
        
        // Clean up existing handlers
        if (window.pdfHandlerSet) {
          document.removeEventListener('click', window.pdfClickHandler, true);
        }
        
        window.pdfClickHandler = function(event) {
          let target = event.target;
          let attempts = 0;
          
          while (target && attempts < 10) {
            if (target.tagName === 'A') {
              const href = target.href;
              const text = target.textContent || target.title || '';
              
              if (href && (href.toLowerCase().includes('.pdf') || 
                          href.toLowerCase().includes('pdf'))) {
                event.preventDefault();
                event.stopPropagation();
                
                const fileName = text.trim() || 'document.pdf';
                window.PdfDetector.postMessage('PDF_FOUND:' + href + '|||' + fileName);
                return false;
              }
            }
            
            // Check data attributes
            const pdfUrl = target.getAttribute && target.getAttribute('data-pdf');
            if (pdfUrl) {
              event.preventDefault();
              const fileName = target.textContent || 'document.pdf';
              window.PdfDetector.postMessage('PDF_FOUND:' + pdfUrl + '|||' + fileName);
              return false;
            }
            
            target = target.parentElement;
            attempts++;
          }
        };
        
        document.addEventListener('click', window.pdfClickHandler, true);
        window.pdfHandlerSet = true;
        
        // Scan for existing PDF links
        const pdfLinks = document.querySelectorAll('a[href*=".pdf"], a[href*="pdf"]');
        window.PdfDetector.postMessage('LOG:Found ' + pdfLinks.length + ' PDF links on page');
        
      })();
    ''');
  }

  // Open in Browser - automatically download
  Future<void> _openInBrowser(String pdfUrl) async {
    try {
      final Uri uri = Uri.parse(pdfUrl);

      bool launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (launched) {
      } else {
        launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
        if (launched) {
          throw Exception('Cannot open PDF link');
        }
      }
    } catch (e) {}
  }

  String _extractFileNameFromUrl(String url) {
    try {
      final uri = Uri.parse(url);
      if (uri.pathSegments.isNotEmpty) {
        return Uri.decodeComponent(uri.pathSegments.last);
      }
    } catch (e) {}
    return 'document_${DateTime.now().millisecondsSinceEpoch}.pdf';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            // WebView - Main content
            Container(
              color: Colors.white,
              child: WebViewWidget(controller: _controller),
            ),

            // Home Button for Webview
            DraggableHomeButton(
              initialPosition: Offset(
                MediaQuery.of(context).size.width - 78,
                MediaQuery.of(context).size.height - 150,
              ),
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
      ),
    );
  }
}

// HomeScreen Class
class HomeScreen extends StatefulWidget {
  final Map<String, String>? selectedLogo;
  final int? initialIndex;

  const HomeScreen({super.key, this.selectedLogo, this.initialIndex});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool showDescription = false;
  late int currentLogoIndex;
  late String imagePath;
  late String title;
  late String description;
  late PageController _pageController;
  double _textOpacity = 0.0;

  final List<String> links = [
    "https://academy.thetranshotel.co.id/",
    "https://keep-up.thetranshotel.co.id",
    "https://webmail.thetranshotel.co.id",
  ];

  final List<Map<String, String>> logoData = [
    {
      "image": "assets/img/academy2.png",
      "title": "TRANS HOTEL ACADEMY",
      "desc":
          "A Learning Management System designed to provide hospitality training materials to employees and trainees, supporting their skill development and professionalism within the hospitality industry, specifically in Trans Hotel Group.",
    },
    {
      "image": "assets/img/keepup.png",
      "title": "KEEP UP",
      "desc":
          "A web-based platform designed to provide recognition to employees, enhancing their motivation and productivity.",
    },
    {
      "image": "assets/img/webmail.png",
      "title": "WEB MAIL",
      "desc":
          "A web-based email service used by hotel employees and management for communication, which allows users to access their email without the need for an additional email application.",
    },
  ];

  @override
  void initState() {
    super.initState();
    currentLogoIndex = widget.initialIndex?.clamp(0, logoData.length - 1) ?? 0;
    _updateLogoData();
    _pageController = PageController(initialPage: currentLogoIndex);
    _startDescriptionTimer();

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() {
          _textOpacity = 1.0;
        });
      }
    });

    // Show popup Web (PWA) only
    if (kIsWeb) {
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          _showPwaPopup(context);
        }
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _updateLogoData() {
    imagePath = logoData[currentLogoIndex]["image"] ?? '';
    title = logoData[currentLogoIndex]["title"] ?? '';
    description = logoData[currentLogoIndex]["desc"] ?? '';
  }

  void nextLogo() {
    if (currentLogoIndex < logoData.length - 1) {
      _pageController.animateToPage(
        currentLogoIndex + 1,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    }
  }

  void prevLogo() {
    if (currentLogoIndex > 0) {
      _pageController.animateToPage(
        currentLogoIndex - 1,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    }
  }

  // Access to link
  Future<void> openLink() async {
    if (currentLogoIndex >= 0 && currentLogoIndex < links.length) {
      final Uri url = Uri.parse(links[currentLogoIndex]);

      try {
        if (kIsWeb) {
          print('WEB/PWA: Opening in same window...');
          await launchUrl(
            url,
            mode: LaunchMode.platformDefault,
            webOnlyWindowName: '_self', // for same windows
          );
        } else {
          if (mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CustomWebViewScreen(url: url.toString()),
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  void _startDescriptionTimer() {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        setState(() {
          showDescription = true;
        });
      }
    });
  }

  void _onPageChanged(int index) {
    setState(() {
      currentLogoIndex = index;
      showDescription = false;
      _updateLogoData();
    });
    _startDescriptionTimer();
  }

  // Responsiveness
  double _getAdjustedCardWidth(
    double baseWidth,
    double screenWidth,
    bool isMobile,
  ) {
    const maxWidth = 320.0; // Reduced from 380.0 to make it even narrower
    double adjustedWidth = isMobile
        ? math.min(baseWidth, screenWidth * 0.65) // Reduced from 0.75 to 0.65
        : math.min(baseWidth, screenWidth * 0.25); // Reduced from 0.30 to 0.25
    return math.min(adjustedWidth, maxWidth);
  }

  double _getAdjustedCardHeight(
    double baseHeight,
    double screenHeight,
    bool isMobile,
  ) {
    const maxHeight = 500.0; // Increased from 450.0 for web
    double adjustedHeight = isMobile
        ? math.min(baseHeight, screenHeight * 0.45)
        : math.min(
            baseHeight,
            screenHeight * 0.5,
          ); // Increased from 0.4 to 0.5 for web
    return math.min(adjustedHeight, maxHeight);
  }

  // for PageView
  double _getPageViewTop(double screenHeight, bool isMobile) {
    final double baseTop = MediaQuery.of(context).padding.top;

    if (isMobile) {
      // Mobile
      return baseTop + (screenHeight * 0.10).clamp(30.0, 100.0);
    } else {
      // Desktop
      return baseTop + (screenHeight * 0.15).clamp(40.0, 150.0);
    }
  }

  double _getSafeBottomPadding(BuildContext context) {
    return math.max(MediaQuery.of(context).padding.bottom, 20.0);
  }

  double _getCardWidth(double screenWidth, bool isMobile, bool isTablet) {
    if (isMobile) {
      return math.min(
        screenWidth * 0.65, // Reduced from 0.75 to 0.65
        300.0, // Reduced from 350.0 to 300.0
      );
    } else if (isTablet) {
      return math.min(
        screenWidth * 0.55, // Reduced from 0.65 to 0.55
        400.0, // Reduced from 450.0 to 400.0
      );
    } else {
      return math.min(
        screenWidth * 0.32, // Reduced from 0.4 to 0.32
        420.0, // Reduced from 500.0 to 420.0
      );
    }
  }

  double _getCardHeight(bool isMobile, bool isTablet, bool showDesc) {
    if (showDesc) {
      if (isMobile) return 400.0;
      if (isTablet) return 450.0;
      return 500.0;
    } else {
      if (isMobile) return 300.0;
      if (isTablet) return 350.0;
      return 400.0;
    }
  }

  // for Access Here Button
  double _getAccessButtonBottom(
    double screenHeight,
    bool isMobile,
    double safeBottomPadding,
  ) {
    if (isMobile) {
      return safeBottomPadding + (screenHeight * 0.12);
    } else {
      return safeBottomPadding + (screenHeight * 0.13);
    }
  }

  // for Indicator
  double _getIndicatorBottom(
    double screenHeight,
    bool isMobile,
    double safeBottomPadding,
  ) {
    if (isMobile) {
      return safeBottomPadding + (screenHeight * 0.220);
    } else {
      return safeBottomPadding + (screenHeight * 0.21);
    }
  }

  // for View All Button
  double _getViewAllButtonBottom(
    double screenHeight,
    bool isMobile,
    double safeBottomPadding,
  ) {
    if (isMobile) {
      return safeBottomPadding + (screenHeight * 0.010);
    } else {
      return safeBottomPadding +
          (screenHeight * 0.02); // Slightly higher for desktop
    }
  }

  // Popup
  void _showPwaPopup(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final bool isMobile = screenWidth < 600;

    final dialogWidth = isMobile ? screenWidth * 0.85 : screenWidth * 0.5;
    final dialogHeight = isMobile ? screenHeight * 0.45 : screenHeight * 0.5;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Center(
          child: StatefulBuilder(
            builder: (context, setState) {
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.6, end: 1.0),
                duration: const Duration(seconds: 2),
                curve: Curves.easeInOut,
                builder: (context, value, child) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      // Glow effect
                      Container(
                        width: dialogWidth,
                        height: dialogHeight,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.white.withOpacity(0.20 * value),
                              blurRadius: 50 * value,
                              spreadRadius: 20 * value,
                            ),
                          ],
                        ),
                      ),

                      // Popup Content
                      Dialog(
                        backgroundColor: Colors.white.withOpacity(0.90),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth: dialogWidth,
                            maxHeight: dialogHeight,
                          ),
                          padding: EdgeInsets.fromLTRB(
                            dialogWidth * 0.05,
                            dialogHeight * 0.1,
                            dialogWidth * 0.05,
                            dialogHeight * 0.05,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                "Get The App Experience",
                                style: TextStyle(
                                  fontSize: dialogWidth * 0.06,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF645A50),
                                ),
                              ),
                              SizedBox(height: dialogHeight * 0.03),
                              Text(
                                "Now Available on",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: dialogWidth * 0.05,
                                  color: Colors.black87,
                                ),
                              ),
                              SizedBox(height: dialogHeight * 0.05),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  GestureDetector(
                                    onTap: () async {
                                      const String playStoreUrl =
                                          'https://play.google.com/store/apps/details?id=com.tlh.portal';
                                      final Uri uri = Uri.parse(playStoreUrl);
                                      if (await canLaunchUrl(uri)) {
                                        await launchUrl(
                                          uri,
                                          mode: LaunchMode.externalApplication,
                                        );
                                      } else {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                "Could not launch Play Store",
                                              ),
                                            ),
                                          );
                                        }
                                      }
                                    },
                                    child: Image.asset(
                                      'assets/img/play-store.png',
                                      height: dialogHeight * 0.10,
                                    ),
                                  ),
                                  SizedBox(width: dialogWidth * 0.04),
                                  GestureDetector(
                                    onTap: () async {
                                      const String appStoreUrl =
                                          'https://apps.apple.com/app/id6744430473';
                                      final Uri uri = Uri.parse(appStoreUrl);
                                      if (await canLaunchUrl(uri)) {
                                        await launchUrl(
                                          uri,
                                          mode: LaunchMode.externalApplication,
                                        );
                                      } else {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                "Could not launch App Store",
                                              ),
                                            ),
                                          );
                                        }
                                      }
                                    },
                                    child: Image.asset(
                                      'assets/img/app-store.png',
                                      height: dialogHeight * 0.10,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: dialogHeight * 0.06),
                              TextButton(
                                onPressed: () => Navigator.of(context).pop(),
                                child: const Text(
                                  "CLOSE",
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF645A50),
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double screenWidth = constraints.maxWidth;
        final double screenHeight = constraints.maxHeight;
        final double safeBottomPadding = _getSafeBottomPadding(context);

        final bool isMobile = screenWidth < 600;
        final bool isTablet = screenWidth >= 600 && screenWidth < 1200;
        final bool isDesktop = screenWidth >= 1200;

        final bool isMobileDevice = screenWidth < 768;

        final double fontScale = isMobile
            ? 1.0
            : isTablet
            ? 1.2
            : 1.1;
        final double paddingScale = isMobile
            ? 1.0
            : isTablet
            ? 1.2
            : 1.4;

        // Responsive dimensions
        final double cardWidth = _getCardWidth(screenWidth, isMobile, isTablet);
        final double cardHeight = _getCardHeight(
          isMobile,
          isTablet,
          showDescription,
        );

        return Scaffold(
          body: Center(
            child: Stack(
              children: [
                // Background
                Positioned.fill(
                  child: OverflowBox(
                    maxWidth: double.infinity,
                    maxHeight: double.infinity,
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: Image.asset('assets/img/homeback.png'),
                    ),
                  ),
                ),

                // White Overlay
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: screenHeight * 0.88,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(screenWidth * 0.2),
                      ),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.10),
                        width: 5,
                      ),
                    ),
                  ),
                ),

                // Welcome Text
                Positioned(
                  top:
                      MediaQuery.of(context).padding.top +
                      (screenHeight * 0.05),
                  left: 0,
                  right: 0,
                  child: AnimatedOpacity(
                    opacity: _textOpacity,
                    duration: const Duration(seconds: 2),
                    curve: Curves.easeInOut,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          "WELCOME TO",
                          style: TextStyle(
                            fontSize: (screenWidth * 0.06 * fontScale).clamp(
                              20.0,
                              48.0,
                            ),
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 1.2,
                            shadows: const [
                              Shadow(
                                color: Colors.black26,
                                offset: Offset(2, 2),
                                blurRadius: 15,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: screenHeight * 0.01),
                        ShaderMask(
                          shaderCallback: (Rect bounds) {
                            return const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFF8D8073), Color(0xFF756A5E)],
                            ).createShader(bounds);
                          },
                          child: Text(
                            "THE TRANS LUXURY HOTEL PORTAL",
                            style: TextStyle(
                              fontSize: (screenWidth * 0.04 * fontScale).clamp(
                                16.0,
                                36.0,
                              ),
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              letterSpacing: 1.2,
                              shadows: const [
                                Shadow(
                                  color: Colors.black26,
                                  offset: Offset(0, 1),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // PageView
                Positioned(
                  top: _getPageViewTop(screenHeight, isMobile),
                  left: 0,
                  right: 0,
                  child: SizedBox(
                    height:
                        _getAdjustedCardHeight(
                          cardHeight,
                          screenHeight,
                          isMobile,
                        ) +
                        120, // Added extra space for shadow cards
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: _onPageChanged,
                      itemCount: logoData.length,
                      physics: const BouncingScrollPhysics(),
                      itemBuilder: (context, index) {
                        return Center(
                          child: GestureDetector(
                            onTap: openLink,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 900),
                              curve: Curves.easeInOut,
                              child: Stack(
                                alignment: Alignment.center,
                                clipBehavior: Clip.none,
                                children: [
                                  // Shadow Card 1 (Bottom) - Improved positioning
                                  Positioned(
                                    top: isMobile
                                        ? 30
                                        : 36, // Responsive top offset
                                    child: Container(
                                      width:
                                          _getAdjustedCardWidth(
                                            cardWidth,
                                            screenWidth,
                                            isMobile,
                                          ) *
                                          0.95, // Slightly smaller than main card
                                      height:
                                          _getAdjustedCardHeight(
                                            cardHeight,
                                            screenHeight,
                                            isMobile,
                                          ) *
                                          0.98, // Slightly smaller than main card
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.3),
                                        borderRadius: BorderRadius.circular(50),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(
                                              0.08,
                                            ),
                                            blurRadius: 8,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  // Shadow Card 2 (Middle) - Improved positioning
                                  Positioned(
                                    top: isMobile
                                        ? 16
                                        : 20, // Responsive top offset
                                    child: Container(
                                      width:
                                          _getAdjustedCardWidth(
                                            cardWidth,
                                            screenWidth,
                                            isMobile,
                                          ) *
                                          0.97, // Slightly smaller than main card
                                      height:
                                          _getAdjustedCardHeight(
                                            cardHeight,
                                            screenHeight,
                                            isMobile,
                                          ) *
                                          0.99, // Slightly smaller than main card
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.6),
                                        borderRadius: BorderRadius.circular(50),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(
                                              0.06,
                                            ),
                                            blurRadius: 6,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  // Main Card
                                  Container(
                                    width: _getAdjustedCardWidth(
                                      cardWidth,
                                      screenWidth,
                                      isMobile,
                                    ),
                                    height: _getAdjustedCardHeight(
                                      cardHeight,
                                      screenHeight,
                                      isMobile,
                                    ),
                                    padding: EdgeInsets.all(
                                      20 * paddingScale.clamp(1.0, 1.5),
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(50),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.15),
                                          blurRadius: 15,
                                          offset: const Offset(0, 8),
                                        ),
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.08),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      children: [
                                        // Logo section
                                        AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 900,
                                          ),
                                          curve: Curves.easeOutQuart,
                                          height: showDescription
                                              ? (_getAdjustedCardHeight(
                                                      cardHeight,
                                                      screenHeight,
                                                      isMobile,
                                                    ) *
                                                    0.4)
                                              : (_getAdjustedCardHeight(
                                                      cardHeight,
                                                      screenHeight,
                                                      isMobile,
                                                    ) *
                                                    0.8),
                                          child: Center(
                                            child: AnimatedSize(
                                              duration: const Duration(
                                                milliseconds: 1000,
                                              ),
                                              curve: Curves.easeOutQuart,
                                              alignment: Alignment.center,
                                              child: Image.asset(
                                                logoData[index]['image']!,
                                                key: ValueKey(index),
                                                width: showDescription
                                                    ? _getAdjustedCardWidth(
                                                            cardWidth,
                                                            screenWidth,
                                                            isMobile,
                                                          ) *
                                                          0.75
                                                    : _getAdjustedCardWidth(
                                                            cardWidth,
                                                            screenWidth,
                                                            isMobile,
                                                          ) *
                                                          0.8,
                                                height: showDescription
                                                    ? (_getAdjustedCardHeight(
                                                            cardHeight,
                                                            screenHeight,
                                                            isMobile,
                                                          ) *
                                                          0.4)
                                                    : (_getAdjustedCardHeight(
                                                            cardHeight,
                                                            screenHeight,
                                                            isMobile,
                                                          ) *
                                                          0.6),
                                                fit: BoxFit.contain,
                                              ),
                                            ),
                                          ),
                                        ),
                                        // Spacing between logo & description
                                        if (showDescription &&
                                            (logoData[index]["desc"]
                                                    ?.toString()
                                                    .trim()
                                                    .isNotEmpty ??
                                                false))
                                          SizedBox(
                                            height:
                                                15 *
                                                paddingScale.clamp(1.0, 1.5),
                                          ),

                                        // Description
                                        if (showDescription &&
                                            (logoData[index]["desc"]
                                                    ?.toString()
                                                    .trim()
                                                    .isNotEmpty ??
                                                false))
                                          Expanded(
                                            child: Container(
                                              width: double.infinity,
                                              padding: EdgeInsets.symmetric(
                                                horizontal:
                                                    _getAdjustedCardWidth(
                                                      cardWidth,
                                                      screenWidth,
                                                      isMobile,
                                                    ) *
                                                    0.05,
                                                vertical:
                                                    5 *
                                                    paddingScale.clamp(
                                                      1.0,
                                                      1.5,
                                                    ),
                                              ),
                                              child: Center(
                                                child: SingleChildScrollView(
                                                  physics:
                                                      const ClampingScrollPhysics(),
                                                  child: Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    // FORCE iPhone 13 style untuk semua mobile
                                                    crossAxisAlignment:
                                                        isMobileDevice
                                                        ? CrossAxisAlignment
                                                              .start // iPhone 13 style
                                                        : CrossAxisAlignment
                                                              .center, // Desktop tetap center
                                                    children: [
                                                      Text(
                                                        logoData[index]["desc"]!
                                                            .replaceAll(
                                                              RegExp(r'\s+'),
                                                              ' ',
                                                            )
                                                            .trim(),
                                                        style: TextStyle(
                                                          // FORCE iPhone 13 font size untuk semua mobile
                                                          fontSize:
                                                              isMobileDevice
                                                              ? 12 *
                                                                    fontScale // iPhone 13 style
                                                              : 14 *
                                                                    fontScale, // Desktop tetap besar
                                                          color: Colors.black87,
                                                          height: 1.5,
                                                          fontWeight:
                                                              FontWeight.w400,
                                                        ),
                                                        // FORCE iPhone 13 alignment untuk semua mobile
                                                        textAlign:
                                                            isMobileDevice
                                                            ? TextAlign
                                                                  .left // iPhone 13 style
                                                            : TextAlign
                                                                  .center, // Desktop tetap center
                                                        overflow: TextOverflow
                                                            .visible,
                                                        softWrap: true,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),

                // Access Here Button
                Positioned(
                  bottom: _getAccessButtonBottom(
                    screenHeight,
                    isMobile,
                    safeBottomPadding,
                  ),
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      constraints: BoxConstraints(
                        maxWidth: isDesktop ? 400 : cardWidth,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF8D8073), Color(0xFF645A50)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            offset: Offset(0, 1),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: openLink,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: EdgeInsets.symmetric(
                            horizontal: isDesktop ? 40 : screenWidth * 0.1,
                            vertical: isDesktop ? 12 : screenHeight * 0.015,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        child: Text(
                          "Access Here",
                          style: TextStyle(
                            fontSize: (screenWidth * 0.05 * fontScale).clamp(
                              16.0,
                              28.0,
                            ),
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Indicator
                Positioned(
                  bottom: _getIndicatorBottom(
                    screenHeight,
                    isMobile,
                    safeBottomPadding,
                  ),
                  left: 0,
                  right: 0,
                  child: Center(
                    child: SmoothPageIndicator(
                      controller: _pageController,
                      count: logoData.length,
                      effect: ExpandingDotsEffect(
                        activeDotColor: Color(0xFF8D8073).withOpacity(0.8),
                        dotColor: Colors.white70,
                        dotHeight: 5.0,
                        dotWidth: 30.0,
                        expansionFactor: 1.5,
                        spacing: 8.0,
                        radius: 8.0,
                      ),
                      onDotClicked: (index) {
                        _pageController.animateToPage(
                          index,
                          duration: const Duration(milliseconds: 600),
                          curve: Curves.easeInOut,
                        );
                      },
                    ),
                  ),
                ),

                // View All Button
                Positioned(
                  bottom: _getViewAllButtonBottom(
                    screenHeight,
                    isMobile,
                    safeBottomPadding,
                  ),
                  left: 0,
                  right: 0,
                  child: Center(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          PageRouteBuilder(
                            pageBuilder:
                                (context, animation, secondaryAnimation) =>
                                    AnimatedHomeScreen(),
                            transitionsBuilder:
                                (
                                  context,
                                  animation,
                                  secondaryAnimation,
                                  child,
                                ) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: child,
                                  );
                                },
                            transitionDuration: const Duration(
                              milliseconds: 500,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isDesktop
                              ? 24.0
                              : screenWidth * 0.04 * paddingScale,
                          vertical: isDesktop ? 10.0 : screenHeight * 0.012,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          color: Colors.white.withOpacity(0.8),
                          boxShadow: const [
                            BoxShadow(
                              color: Color.fromRGBO(0, 0, 0, 0.122),
                              offset: Offset(0, 5),
                              blurRadius: 0.1,
                            ),
                          ],
                        ),
                        child: Text(
                          "View All",
                          style: TextStyle(
                            fontSize: isDesktop
                                ? 18.0
                                : screenWidth * 0.035 * fontScale,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF756A5E),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Home Button
                Positioned(
                  bottom: safeBottomPadding + 20,
                  right: 20,
                  child: DraggableHomeButton(
                    initialPosition: Offset(
                      screenWidth - 82,
                      screenHeight - safeBottomPadding - 52,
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
                ),

                // Navigation
                if (currentLogoIndex < logoData.length - 1)
                  Positioned(
                    top: screenHeight * 0.4,
                    right: isMobile ? screenWidth * 0.05 : screenWidth * 0.1,
                    child: _buildNavigationButton(
                      Icons.chevron_right,
                      nextLogo,
                      fontScale,
                    ),
                  ),

                if (currentLogoIndex > 0)
                  Positioned(
                    top: screenHeight * 0.4,
                    left: isMobile ? screenWidth * 0.05 : screenWidth * 0.1,
                    child: _buildNavigationButton(
                      Icons.chevron_left,
                      prevLogo,
                      fontScale,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavigationButton(
    IconData icon,
    VoidCallback onPressed,
    double fontScale,
  ) {
    return Container(
      child: IconButton(
        icon: Icon(icon, size: 30 * fontScale, color: const Color(0xFF8D8073)),
        onPressed: onPressed,
        splashRadius: 20,
      ),
    );
  }
}
