import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

class WebViewScreen extends StatefulWidget {
  const WebViewScreen({super.key});
  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController controller;
  bool isLoading = true;
  int loadingProgress = 0;

  @override
  void initState() {
    super.initState();

    WebViewPlatform.instance ??= AndroidWebViewPlatform();

    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(
        'Mozilla/5.0 (Linux; Android 12; Pixel 6) '
        'AppleWebKit/537.36 (KHTML, like Gecko) '
        'Chrome/120.0.0.0 Mobile Safari/537.36',
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) {
            debugPrint('🔀 Navigation request: ${request.url}'); // ✅ debug
            return NavigationDecision.navigate;
          },
          onPageStarted: (url) {
            debugPrint('🟡 Page started: $url');
            if (mounted) setState(() => isLoading = true);
          },
          onProgress: (progress) {
            debugPrint('📶 Progress: $progress%'); // ✅ debug
            if (mounted) setState(() => loadingProgress = progress);
            if (progress == 100 && mounted) {
              setState(() => isLoading = false);
            }
          },
          onPageFinished: (url) {
            debugPrint('✅ Page finished: $url');
            if (mounted) setState(() => isLoading = false);

            // ✅ Check if page actually rendered
            controller
                .runJavaScriptReturningResult('document.title')
                .then((result) {
              debugPrint('📄 Page title: $result');
            }).catchError((e) {
              debugPrint('❌ JS error: $e');
            });

            // ✅ Check page body content
            controller
                .runJavaScriptReturningResult('document.body.innerHTML.length')
                .then((result) {
              debugPrint('📦 Body length: $result chars');
            });
          },
          onWebResourceError: (error) {
            debugPrint('❌ Error: ${error.description}');
            debugPrint('❌ Error code: ${error.errorCode}');
            debugPrint('❌ Error URL: ${error.url}');
            debugPrint('❌ Error type: ${error.errorType}');
            if (mounted) setState(() => isLoading = false);
          },
        ),
      )
      ..loadRequest(
        Uri.parse('https://advocatechai.web.app/'),
        headers: {
          'Accept':
              'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
          'Accept-Language': 'en-US,en;q=0.5',
        },
      );

    // ✅ Enable Android WebView debugging
    if (controller.platform is AndroidWebViewController) {
      AndroidWebViewController.enableDebugging(true);
      (controller.platform as AndroidWebViewController)
          .setMediaPlaybackRequiresUserGesture(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: PopScope(
          canPop: false,
          onPopInvoked: (didPop) async {
            if (didPop) return;
            if (await controller.canGoBack()) {
              controller.goBack();
            } else {
              if (context.mounted) Navigator.of(context).pop();
            }
          },
          child: Stack(
            children: [
              WebViewWidget(controller: controller),
              if (isLoading)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(
                    value: loadingProgress / 100,
                    backgroundColor: Colors.transparent,
                    color: Colors.green,
                    minHeight: 3,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
