import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'dart:io';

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
          onPageStarted: (String url) {
            if (_isPdfUrl(url)) {
              _openInBrowser(url);
            }
          },
          onPageFinished: (url) {
            setState(() {
              _isPageLoaded = true;
            });

            Future.delayed(const Duration(milliseconds: 2000), () {
              _injectPdfDetection();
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
        
      })();
    ''');
  }

  // Open in Browser - automatically triggers download
  Future<void> _openInBrowser(String pdfUrl) async {
    try {
      final Uri uri = Uri.parse(pdfUrl);

      bool launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (launched) {
      } else {
        // Fallback to platform default
        launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
        if (!launched) {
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
          ],
        ),
      ),
    );
  }
}
