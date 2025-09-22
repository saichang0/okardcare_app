// lib/services/http_service.dart
import 'package:dio/dio.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

class HttpService {
  static HttpService? _instance;
  late Dio _dio;
  late CookieJar _cookieJar;
  bool _isInitialized = false;

  static HttpService get instance {
    _instance ??= HttpService._internal();
    return _instance!;
  }

  HttpService._internal();

  Future<void> init() async {
    if (_isInitialized) return;

    // print('🔧 Initializing HttpService...');

    // Initialize cookie jar with persistent storage
    final appDocDir = await getApplicationDocumentsDirectory();
    final cookiePath = Directory('${appDocDir.path}/cookies');
    _cookieJar = PersistCookieJar(storage: FileStorage(cookiePath.path));

    _dio = Dio();
    _dio.interceptors.add(CookieManager(_cookieJar));

    // Add request/response interceptors
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          // print('🚀 REQUEST: ${options.method} ${options.uri}');
          handler.next(options);
        },
        onResponse: (response, handler) {
          // print('✅ RESPONSE: ${response.statusCode}');

          // Check if response indicates logout/session expired
          if (response.statusCode == 401 ||
              response.statusCode == 403 ||
              (response.data != null &&
                  response.data.toString().contains('unauthorized'))) {
            // print('🚪 Session expired detected in response');
          }

          handler.next(response);
        },
        onError: (error, handler) {
          // print('❌ ERROR: ${error.message}');

          // Handle auth errors
          if (error.response?.statusCode == 401 ||
              error.response?.statusCode == 403) {
            // print('🚪 Authentication error detected');
          }

          handler.next(error);
        },
      ),
    );

    _isInitialized = true;
    // print('✅ HttpService initialized successfully');
  }

  Dio get dio => _dio;

  // Check if we have valid auth token by making a request
  Future<bool> hasAuthToken() async {
    try {
      // print('🔍 Checking auth token validity...');

      final response = await _dio.get(
        'https://okardcare.com/la/client/dashboard',
        options: Options(
          validateStatus: (status) => status != null && status < 500,
          followRedirects: false,
        ),
      );

      if (response.statusCode == 200) {
        // print('✅ Auth token is valid');
        return true;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        // print('❌ Auth token is invalid (status: ${response.statusCode})');
        await clearCookies();
        return false;
      } else if (response.statusCode == 302) {
        // Check if redirecting to login
        final location = response.headers['location']?.first ?? '';
        if (location.contains('/login') || location.contains('/auth')) {
          // print('❌ Redirected to login - auth token invalid');
          await clearCookies();
          return false;
        }
        // print('✅ Auth token valid (redirected but not to login)');
        return true;
      } else {
        // print('⚠️ Unexpected response status: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      // print('❌ Error checking auth token: $e');
      return false;
    }
  }

  // Get auth token value specifically
  Future<String?> getAuthTokenValue() async {
    try {
      final cookies = await getCookies();
      for (final cookie in cookies) {
        if (cookie.name == 'auth_token' && cookie.value.isNotEmpty) {
          return cookie.value;
        }
      }
      return null;
    } catch (e) {
      // print('❌ Error getting auth token value: $e');
      return null;
    }
  }

  // Alias for getAuthTokenValue for backward compatibility
  Future<String?> getAuthToken() async {
    return await getAuthTokenValue();
  }

  // Get all cookies
  Future<List<Cookie>> getCookies() async {
    try {
      final cookies = await _cookieJar.loadForRequest(
        Uri.parse("https://okardcare.com/"),
      );
      // print('🍪 Retrieved ${cookies.length} cookies from storage');
      return cookies;
    } catch (e) {
      // print('❌ Error getting cookies: $e');
      return [];
    }
  }

  // Clear all cookies and reset session
  Future<void> clearCookies() async {
    try {
      await _cookieJar.deleteAll();
      // print('🗑️ All cookies cleared from HttpService');
    } catch (e) {
      // print('❌ Error clearing cookies: $e');
    }
  }

  // Login method
  Future<bool> login(String email, String password) async {
    try {
      // print('🔐 Attempting login...');

      final response = await _dio.post(
        'https://okardcare.com/api/auth/login', // Replace with your actual login endpoint
        data: {'email': email, 'password': password},
      );

      if (response.statusCode == 200) {
        // print('✅ Login successful');

        // Cookies should be automatically saved by dio_cookie_manager
        final cookies = await getCookies();
        // print('🍪 Saved ${cookies.length} cookies after login');

        return true;
      } else {
        // print('❌ Login failed with status: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      // print('❌ Login error: $e');
      return false;
    }
  }

  // Logout method
  Future<bool> logout() async {
    try {
      // print('🚪 Attempting logout...');

      // Call logout endpoint if your backend has one
      await _dio.post('https://okardcare.com/api/auth/logout');

      // Clear local cookies
      await clearCookies();

      // Also clear WebView cookies
      final cookieManager = WebViewCookieManager();
      await cookieManager.clearCookies();

      // print('✅ Logout completed');
      return true;
    } catch (e) {
      // print('❌ Logout error: $e');

      // Even if logout request fails, clear local cookies
      await clearCookies();
      return false;
    }
  }
}
