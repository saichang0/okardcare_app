import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:okardcare/page/login/login.dart';
import 'package:okardcare/services/http_service.dart';
import 'package:webview_flutter/webview_flutter.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  WebViewController? controller;
  bool isLoading = true;
  String? errorMessage;
  bool _isNavigatingToLogin = false;
  bool _shouldShowWebView = false;

  // Timer to periodically check and re-inject handlers
  Timer? _handlerCheckTimer;
  Timer? _cookieMonitorTimer;

  final Uri dashboardUrl = Uri.parse(
    'https://okardcare.com/la/client/dashboard',
  );

  @override
  void initState() {
    super.initState();
    _checkAuthAndInitialize();
  }

  @override
  void dispose() {
    _isNavigatingToLogin = true;
    _handlerCheckTimer?.cancel();
    _cookieMonitorTimer?.cancel();
    super.dispose();
  }

  // Check authentication before initializing WebView
  Future<void> _checkAuthAndInitialize() async {
    try {
      // Initialize HttpService first
      await HttpService.instance.init();

      // Check if we have valid auth token with backend
      final hasValidAuth = await HttpService.instance.hasAuthToken();

      if (!hasValidAuth) {
        print("❌ No valid auth_token found → redirecting to app login");
        _navigateToLogin();
        return;
      }

      print("✅ Valid auth token found, initializing WebView...");
      await _initializeWebView();
    } catch (e) {
      print("❌ Error checking initial auth: $e");
      _navigateToLogin();
    }
  }

  // Initialize WebView with proper configuration
  Future<void> _initializeWebView() async {
    try {
      controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0x00000000))
        ..addJavaScriptChannel(
          'FlutterLogout',
          onMessageReceived: (JavaScriptMessage message) {
            print('📨 Logout message received: ${message.message}');
            _handleLogoutMessage(message.message);
          },
        )
        ..addJavaScriptChannel(
          'ReactNativeWebView',
          onMessageReceived: (JavaScriptMessage message) {
            print('📨 ReactNativeWebView message received: ${message.message}');
            _handleWebViewMessage(message.message);
          },
        )
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (String url) {
              print('🔄 Page started: $url');
              setState(() => isLoading = true);
            },
            onPageFinished: (String url) {
              print('✅ Page finished: $url');
              setState(() {
                isLoading = false;
                _shouldShowWebView = true;
              });
              _setupPersistentHandlers();
            },
            onWebResourceError: (WebResourceError error) {
              print('❌ WebView error: ${error.description}');
              setState(() {
                isLoading = false;
                errorMessage = 'Failed to load page: ${error.description}';
              });
            },
            onNavigationRequest: (NavigationRequest request) {
              print('🧭 Navigation to: ${request.url}');
              if (request.url.contains('logout') ||
                  request.url.contains('signout') ||
                  request.url.toLowerCase().contains('/auth/logout')) {
                print('🚪 Logout URL detected! Triggering logout...');
                _performLogout({}, 'Navigation to logout URL');
                return NavigationDecision.prevent;
              }
              return NavigationDecision.navigate;
            },
          ),
        );

      // ✅ Sync cookies BEFORE loading dashboard
      await _syncCookiesWithWebView();

      // ✅ Now load dashboard (backend will see valid auth_token)
      await controller!.loadRequest(dashboardUrl);
    } catch (e) {
      print('❌ Error initializing WebView: $e');
      setState(() {
        isLoading = false;
        errorMessage = 'Failed to initialize WebView: $e';
      });
    }
  }

  // Setup persistent handlers that work across page reloads
  Future<void> _setupPersistentHandlers() async {
    try {
      print('🔧 Setting up persistent handlers...');

      // First sync cookies
      await _syncCookiesWithWebView();

      // Then inject JavaScript handlers
      await _injectJavaScriptHandlers();

      // Start periodic checking to ensure handlers stay alive
      _startPeriodicChecking();

      // Start cookie monitoring from Flutter side
      _startCookieMonitoring();
    } catch (e) {
      print('❌ Error setting up persistent handlers: $e');
    }
  }

  // Start periodic checking to re-inject handlers if they get lost
  void _startPeriodicChecking() {
    _handlerCheckTimer?.cancel();
    _handlerCheckTimer = Timer.periodic(Duration(seconds: 3), (timer) async {
      if (controller != null && !_isNavigatingToLogin) {
        try {
          // Check if our handlers still exist
          final result = await controller!.runJavaScriptReturningResult("""
            (function() {
              const hasFlutterBroadcast = typeof window.sendFlutterBroadcast === 'function';
              const hasReactNative = typeof window.ReactNativeWebView === 'object';
              return hasFlutterBroadcast && hasReactNative;
            })();
          """);

          if (result.toString().toLowerCase() != 'true') {
            print('🔄 Handlers missing, re-injecting...');
            await _injectJavaScriptHandlers();
          }
        } catch (e) {
          print('⚠️ Error checking handlers: $e');
          // Try to re-inject anyway
          await _injectJavaScriptHandlers();
        }
      }
    });
  }

  // Monitor cookies from Flutter side as backup
  void _startCookieMonitoring() {
    _cookieMonitorTimer?.cancel();
    _cookieMonitorTimer = Timer.periodic(Duration(seconds: 2), (timer) async {
      if (!_isNavigatingToLogin) {
        try {
          // Check if auth token still exists in HttpService
          final authToken = await HttpService.instance.getAuthTokenValue();

          if (authToken == null || authToken.isEmpty) {
            print('🍪 Auth token cleared detected by Flutter monitoring!');
            _performLogout(
              {},
              'Auth token cleared - detected by Flutter monitoring',
            );
            return;
          }

          // Also check if HttpService can still validate the token
          final isValid = await HttpService.instance.hasAuthToken();
          if (!isValid) {
            print('🚪 Auth token invalid detected by Flutter monitoring!');
            _performLogout(
              {},
              'Auth token invalid - detected by Flutter monitoring',
            );
          }
        } catch (e) {
          print('⚠️ Error in cookie monitoring: $e');
        }
      }
    });
  }

  // Inject JavaScript handlers - this will run multiple times to ensure persistence
  Future<void> _injectJavaScriptHandlers() async {
    try {
      await controller!.runJavaScript("""
        console.log('🔧 Injecting/Re-injecting JavaScript handlers...');
        
        // Create sendFlutterBroadcast function that your backend calls
        window.sendFlutterBroadcast = function(type, payload) {
          console.log('📡 sendFlutterBroadcast called:', type, payload);
          
          try {
            if (type === 'logout') {
              console.log('🚪 Sending logout message to Flutter...');
              FlutterLogout.postMessage(JSON.stringify({
                type: type,
                ...payload
              }));
            }
          } catch (e) {
            console.error('❌ Error in sendFlutterBroadcast:', e);
          }
          
          return true;
        };
        
        // Create ReactNativeWebView object
        if (!window.ReactNativeWebView) {
          window.ReactNativeWebView = {
            postMessage: function(message) {
              console.log('📨 ReactNativeWebView.postMessage called with:', message);
              try {
                ReactNativeWebView.postMessage(message);
              } catch (e) {
                console.error('❌ Error in ReactNativeWebView.postMessage:', e);
              }
            }
          };
        }
        
        // Monitor auth_token cookie changes
        let lastAuthToken = null;
        let cookieCheckInterval = null;
        
        function checkAuthTokenChanges() {
          try {
            const cookies = document.cookie.split('; ');
            const authCookie = cookies.find(row => row.startsWith('auth_token='));
            const currentAuthToken = authCookie ? authCookie.split('=')[1] : null;
            
            // Initialize on first run
            if (lastAuthToken === null) {
              lastAuthToken = currentAuthToken || '';
              console.log('🍪 Initial auth token:', lastAuthToken ? lastAuthToken.substring(0, 10) + '...' : 'none');
              return;
            }
            
            // Check if token was cleared
            if (lastAuthToken !== '' && (currentAuthToken === null || currentAuthToken === '')) {
              console.log('🍪 AUTH TOKEN CLEARED! Was:', lastAuthToken.substring(0, 10) + '...', 'Now: none');
              
              try {
                FlutterLogout.postMessage(JSON.stringify({
                  type: 'auth_token_cleared',
                  message: 'Backend cleared auth_token cookie',
                  previousToken: lastAuthToken,
                  currentToken: currentAuthToken
                }));
              } catch (e) {
                console.error('❌ Error sending auth token cleared message:', e);
              }
            }
            
            lastAuthToken = currentAuthToken || '';
          } catch (e) {
            console.error('❌ Error in checkAuthTokenChanges:', e);
          }
        }
        
        // Clear existing interval and start new one
        if (cookieCheckInterval) {
          clearInterval(cookieCheckInterval);
        }
        cookieCheckInterval = setInterval(checkAuthTokenChanges, 1000);
        
        // Initial check
        checkAuthTokenChanges();
        
        // Enhanced fetch interception
        if (!window.originalFetchIntercepted) {
          const originalFetch = window.fetch;
          window.fetch = function(...args) {
            console.log('🌐 Fetch to:', args[0]);
            
            return originalFetch.apply(this, args).then(response => {
              const clonedResponse = response.clone();
              
              clonedResponse.text().then(responseText => {
                if (responseText.includes('sendFlutterBroadcast') || 
                    responseText.includes('ReactNativeWebView.postMessage')) {
                  console.log('🚪 Backend JavaScript detected in fetch response!');
                  
                  try {
                    eval(responseText);
                    console.log('✅ Backend JavaScript executed');
                    // Check token after execution
                    setTimeout(checkAuthTokenChanges, 100);
                  } catch (e) {
                    console.error('❌ Error executing backend JavaScript:', e);
                  }
                }
              }).catch(e => console.log('⚠️ Could not read fetch response'));
              
              return response;
            });
          };
          window.originalFetchIntercepted = true;
        }
        
        // Enhanced XHR interception
        if (!window.originalXHRIntercepted) {
          const originalXHRSend = XMLHttpRequest.prototype.send;
          XMLHttpRequest.prototype.send = function(data) {
            this.addEventListener('readystatechange', function() {
              if (this.readyState === 4) {
                if (this.responseText.includes('sendFlutterBroadcast') || 
                    this.responseText.includes('ReactNativeWebView.postMessage')) {
                  console.log('🚪 Backend JavaScript detected in XHR!');
                  
                  try {
                    eval(this.responseText);
                    console.log('✅ Backend XHR JavaScript executed');
                    setTimeout(checkAuthTokenChanges, 100);
                  } catch (e) {
                    console.error('❌ Error executing backend XHR JavaScript:', e);
                  }
                }
              }
            });
            
            return originalXHRSend.apply(this, arguments);
          };
          window.originalXHRIntercepted = true;
        }
        
        console.log('✅ JavaScript handlers injection complete');
        
        // Notify Flutter that handlers are ready
        try {
          FlutterLogout.postMessage(JSON.stringify({
            type: 'handlers_injected',
            message: 'JavaScript handlers are active',
            timestamp: new Date().toISOString()
          }));
        } catch (e) {
          console.error('❌ Error sending handlers ready message:', e);
        }
      """);

      print('✅ JavaScript handlers injected successfully');
    } catch (e) {
      print('❌ Error injecting JavaScript handlers: $e');
    }
  }

  // Sync cookies from HttpService to WebView
  Future<void> _syncCookiesWithWebView() async {
    try {
      print('🔄 Syncing cookies from HttpService to WebView...');

      final cookies = await HttpService.instance.getCookies();
      final cookieManager = WebViewCookieManager();

      for (final cookie in cookies) {
        await cookieManager.setCookie(
          WebViewCookie(
            name: cookie.name,
            value: cookie.value,
            domain: cookie.domain ?? 'okardcare.com',
            path: cookie.path ?? '/',
          ),
        );

        if (cookie.name == 'auth_token') {
          print(
            '🍪 Synced AUTH TOKEN to WebView: ${cookie.value.substring(0, 10)}...',
          );
        } else {
          print('🍪 Synced cookie to WebView: ${cookie.name}');
        }
      }

      print('✅ ${cookies.length} cookies synced to WebView successfully');
    } catch (e) {
      print('❌ Error syncing cookies: $e');
    }
  }

  // Handle logout messages from the FlutterLogout channel
  void _handleLogoutMessage(String message) {
    print('🚪 Processing logout message: $message');

    try {
      final Map<String, dynamic> data = jsonDecode(message);
      final String messageType = data['type'] ?? '';

      print('📋 Logout message type: $messageType');

      switch (messageType) {
        case 'logout':
          print('🚪 EXPLICIT LOGOUT ACTION from backend!');
          print('📧 Email: ${data['email']}');
          print('💬 Message: ${data['message']}');
          print('📊 Status: ${data['status']}');
          _performLogout(data, 'Backend explicit logout action');
          break;

        case 'auth_token_cleared':
          print('🍪 AUTH TOKEN CLEARED by backend!');
          print(
            '📄 Previous token: ${data['previousToken']?.toString().substring(0, 10)}...',
          );
          print('📄 Current token: ${data['currentToken']}');
          _performLogout(data, 'Backend cleared auth_token cookie');
          break;

        case 'handlers_injected':
          print('✅ JavaScript handlers are now active and monitoring');
          break;

        default:
          print('📋 Other logout message type: $messageType');
          break;
      }
    } catch (e) {
      print('❌ Error parsing logout message: $e');
    }
  }

  // Handle messages from ReactNativeWebView channel
  void _handleWebViewMessage(String message) {
    print('📨 Processing ReactNativeWebView message: $message');

    try {
      final Map<String, dynamic> data = jsonDecode(message);
      final String messageType = data['type'] ?? data['action'] ?? '';

      if (messageType == 'logout') {
        print('🚪 LOGOUT from ReactNativeWebView channel!');
        _performLogout(data, 'ReactNativeWebView logout');
      }
    } catch (e) {
      print('❌ Error parsing ReactNativeWebView message: $e');
    }
  }

  // Perform the actual logout and clear all cookies
  Future<void> _performLogout(
    Map<String, dynamic> logoutData,
    String reason,
  ) async {
    if (_isNavigatingToLogin) return; // Prevent multiple logout calls

    try {
      print('🚪 Performing logout...');
      print('📝 Reason: $reason');
      print('📊 Logout data: $logoutData');

      // Stop timers first
      _handlerCheckTimer?.cancel();
      _cookieMonitorTimer?.cancel();

      // Clear cookies from HttpService
      print('🗑️ Clearing HttpService cookies...');
      await HttpService.instance.clearCookies();

      // Clear cookies from WebView
      print('🗑️ Clearing WebView cookies...');
      final cookieManager = WebViewCookieManager();
      await cookieManager.clearCookies();

      // Verify cleanup
      final remainingToken = await HttpService.instance.getAuthTokenValue();
      if (remainingToken == null || remainingToken.isEmpty) {
        print('✅ Auth token successfully cleared from HttpService');
      } else {
        print(
          '⚠️ Auth token still exists: ${remainingToken.substring(0, 10)}...',
        );
      }

      print('✅ All cookies cleared, navigating to login...');
      _navigateToLogin();
    } catch (e) {
      print('❌ Error during logout: $e');
      _navigateToLogin();
    }
  }

  // Navigate to login page
  void _navigateToLogin() {
    if (_isNavigatingToLogin) return;

    _isNavigatingToLogin = true;
    _handlerCheckTimer?.cancel();
    _cookieMonitorTimer?.cancel();

    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginPage()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (controller == null) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Checking authentication...'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 1,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: Stack(
        children: [
          if (errorMessage != null)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        errorMessage = null;
                        _isNavigatingToLogin = false;
                        _shouldShowWebView = false;
                      });
                      _checkAuthAndInitialize();
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          else if (_shouldShowWebView)
            WebViewWidget(controller: controller!)
          else
            Container(),

          if (isLoading)
            const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading dashboard...'),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
