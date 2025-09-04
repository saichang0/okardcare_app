import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:okardcare/const/api_const.dart';
import 'package:okardcare/page/home/home.dart';
import 'package:okardcare/utils/toast_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService_Login {
  static const Duration _timeout = Duration(seconds: 30);

  static Future<bool> signIn({
    required String input,
    required BuildContext context,
  }) async {
    try {
      final emailRegex = RegExp(
        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
      );

      final bool isEmail = emailRegex.hasMatch(input.trim());

      Map<String, dynamic> body;
      if (isEmail) {
        body = {'email': input.trim().toLowerCase()};
        print("📧 Sending login request with Email: ${body['email']}");
      } else {
        final cleanedPhone = input.replaceAll(RegExp(r'\D'), '');
        if (cleanedPhone.length < 10 ||
            !['5', '2', '8', '7', '9'].contains(cleanedPhone[0])) {
          ToastHelper.showError(
            context,
            "Error",
            "Please enter a valid phone number",
          );
          return false;
        }
        body = {'phone': cleanedPhone};
        print("📱 Sending login request with Phone: ${body['phone']}");
      }

      final url = Uri.parse('${ApiConstants.baseUrl}/patients/login');

      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: json.encode(body),
          )
          .timeout(_timeout);

      print("Response Body: ${response.body}");

      if (response.statusCode >= 200 && response.statusCode < 300) {
        ToastHelper.showSuccess(
          context,
          "Success",
          isEmail
              ? "We have sent an OTP to your email"
              : "We have sent an OTP to your phone number",
        );
        return true;
      } else {
        final errorData = json.decode(response.body);
        ToastHelper.showError(
          context,
          errorData['message'] ?? "Error",
          isEmail
              ? "Your email address is not in the system Please try again."
              : "Your phoneNumber is not in the system Please try again.",
        );
        return false;
      }
    } catch (e) {
      ToastHelper.showError(
        context,
        "Error",
        "Unexpected error. Please try again.",
      );
      debugPrint('Login Error: $e');
      return false;
    }
  }

  static Future<bool> RequestOtp({
    required String input,
    required BuildContext context,
  }) async {
    try {
      final emailRegex = RegExp(
        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
      );

      final bool isEmail = emailRegex.hasMatch(input.trim());

      Map<String, dynamic> body;
      if (isEmail) {
        body = {'email': input.trim().toLowerCase()};
        print("📧 Sending login request with Email: ${body['email']}");
      } else {
        final cleanedPhone = input.replaceAll(RegExp(r'\D'), '');
        if (cleanedPhone.length < 8 ||
            !['5', '2', '8', '7', '9'].contains(cleanedPhone[0])) {
          ToastHelper.showError(
            context,
            "Error",
            "Please enter a valid phone number",
          );
          return false;
        }
        body = {'phone': cleanedPhone};
        print("📱 Sending login request with Phone: ${body['phone']}");
      }

      final url = Uri.parse(
        '${ApiConstants.baseUrl}/patients/sms/generate-otp',
      );

      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: json.encode(body),
          )
          .timeout(_timeout);

      print("Response Body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        final token = data['data']?['token'];

        if (token != null && token.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('auth_token', token);
        }

        ToastHelper.showSuccess(
          context,
          isEmail
              ? "We have sent an OTP to your email"
              : "We have sent an OTP to your phone number",
          data['message'] ?? "Login successful",
        );

        return true;
      } else {
        final errorData = json.decode(response.body);
        ToastHelper.showError(
          context,
          errorData['message'] ?? "Error",
          "Something went wrong. Please try again.",
        );
        return false;
      }
    } catch (e) {
      ToastHelper.showError(
        context,
        "Error",
        "Unexpected error. Please try again.",
      );
      debugPrint('Login Error: $e');
      return false;
    }
  }

  static Future<bool> verifyOtp({
    required String otp,
    required String input,
    required BuildContext context,
  }) async {
    try {
      final emailRegex = RegExp(
        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
      );
      final bool isEmail = emailRegex.hasMatch(input.trim());

      Map<String, dynamic> body;
      if (isEmail) {
        body = {'email': input.trim().toLowerCase(), 'otp': otp.trim()};
        print("📧 Verifying OTP for Email: ${body['email']}");
      } else {
        final cleanedPhone = input.replaceAll(RegExp(r'\D'), '');
        if (cleanedPhone.length < 8 ||
            !['5', '2', '8', '7', '9'].contains(cleanedPhone[0])) {
          ToastHelper.showError(
            context,
            "Error",
            "Please enter a valid phone number",
          );
          return false;
        }
        body = {'phone': cleanedPhone, 'otpCode': otp.trim()};
        print("📱 Verifying OTP for Phone: ${body['phone']}");
        print("🔢 OTP: ${body['otpCode']}");
      }

      final url = Uri.parse('${ApiConstants.baseUrl}/patients/verify-otp');
      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: json.encode(body),
          )
          .timeout(_timeout);

      print("Response Body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        final token = data['data']?['token'];

        if (token != null && token.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('authpatient_token', token);
        }

        ToastHelper.showSuccess(
          context,
          "Success",
          isEmail
              ? "OTP verified for your email"
              : "OTP verified for your phone number",
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomePage()),
        );
        return true;
      } else {
        final errorData = json.decode(response.body);
        ToastHelper.showError(
          context,
          "Error",
          errorData['message'] ?? "Invalid OTP. Please try again.",
        );
        return false;
      }
    } catch (e) {
      ToastHelper.showError(
        context,
        "Error",
        "Unexpected error. Please try again.",
      );
      debugPrint('OTP Verification Error: $e');
      return false;
    }
  }

  // doctor
  static Future<bool> signInDoctor({
    required String input,
    required BuildContext context,
  }) async {
    try {
      final emailRegex = RegExp(
        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
      );

      final bool isEmail = emailRegex.hasMatch(input.trim());

      Map<String, dynamic> body;
      if (isEmail) {
        body = {'email': input.trim().toLowerCase()};
        print("📧 Sending doctor login request with Email: ${body['email']}");
      } else {
        final cleanedPhone = input.replaceAll(RegExp(r'\D'), '');
        if (cleanedPhone.length < 10 ||
            !['5', '2', '8', '7', '9'].contains(cleanedPhone[0])) {
          ToastHelper.showError(
            context,
            "Error",
            "Please enter a valid phone number",
          );
          return false;
        }
        body = {'phone': cleanedPhone};
        print("📱 Sending doctor login request with Phone: ${body['phone']}");
      }

      final url = Uri.parse('${ApiConstants.baseUrl}/doctors/login');

      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: json.encode(body),
          )
          .timeout(_timeout);

      print("Response doctor Body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        ToastHelper.showSuccess(
          context,
          "Success",
          isEmail
              ? "We have sent an OTP to your email"
              : "We have sent an OTP to your phone number",
        );
        return true;
      } else {
        final errorData = json.decode(response.body);
        final isEmail = input.contains('@');

        ToastHelper.showError(
          context,
          errorData['message'] ?? "Error",
          isEmail
              ? "Your email address is not in the system. Please try again."
              : "Your phone number is not in the system. Please try again.",
        );
        return false;
      }
    } catch (e) {
      ToastHelper.showError(
        context,
        "Error",
        "Unexpected error. Please try again.",
      );
      debugPrint('Login Error: $e');
      return false;
    }
  }

  static Future<bool> RequestOtpDoctor({
    required String input,
    required BuildContext context,
  }) async {
    try {
      final emailRegex = RegExp(
        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
      );

      final bool isEmail = emailRegex.hasMatch(input.trim());

      Map<String, dynamic> body;
      if (isEmail) {
        body = {'email': input.trim().toLowerCase()};
        print("📧 Sending doctor login request with Email: ${body['email']}");
      } else {
        final cleanedPhone = input.replaceAll(RegExp(r'\D'), '');
        if (cleanedPhone.length < 8 ||
            !['5', '2', '8', '7', '9'].contains(cleanedPhone[0])) {
          ToastHelper.showError(
            context,
            "Error",
            "Please enter a valid phone number",
          );
          return false;
        }
        body = {'phone': cleanedPhone};
        print("📱 Sending login request with Phone: ${body['phone']}");
      }

      final url = Uri.parse('${ApiConstants.baseUrl}/doctors/generate-otp');

      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: json.encode(body),
          )
          .timeout(_timeout);

      print("Response doctor Body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        final token = data['data']?['token'];

        if (token != null && token.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('auth_token', token);
        }

        ToastHelper.showSuccess(
          context,
          isEmail
              ? "We have sent an OTP to your email"
              : "We have sent an OTP to your phone number",
          data['message'] ?? "Login successful",
        );

        return true;
      } else {
        final errorData = json.decode(response.body);
        ToastHelper.showError(
          context,
          errorData['message'] ?? "Error",
          "Something went wrong. Please try again.",
        );
        return false;
      }
    } catch (e) {
      ToastHelper.showError(
        context,
        "Error",
        "Unexpected error. Please try again.",
      );
      debugPrint('Login Error: $e');
      return false;
    }
  }

  static Future<bool> verifyOtpDoctor({
    required String otp,
    required String input,
    required BuildContext context,
  }) async {
    try {
      final emailRegex = RegExp(
        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
      );
      final bool isEmail = emailRegex.hasMatch(input.trim());

      Map<String, dynamic> body;
      if (isEmail) {
        body = {'email': input.trim().toLowerCase(), 'otp': otp.trim()};
        print("📧 Verifying OTP for Email: ${body['email']}");
      } else {
        final cleanedPhone = input.replaceAll(RegExp(r'\D'), '');
        if (cleanedPhone.length < 8 ||
            !['5', '2', '8', '7', '9'].contains(cleanedPhone[0])) {
          ToastHelper.showError(
            context,
            "Error",
            "Please enter a valid phone number",
          );
          return false;
        }
        body = {'phone doctor': cleanedPhone, 'otpCode': otp.trim()};
        print("📱 Verifying OTP for Phone: ${body['phone']}");
        print("🔢 OTP: ${body['otpCode']}");
      }

      final url = Uri.parse('${ApiConstants.baseUrl}/doctors/verify-otp');
      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: json.encode(body),
          )
          .timeout(_timeout);

      print("Response doctor Body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        final token = data['data']?['token'];

        if (token != null && token.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('authdoctor_token', token);
        }

        ToastHelper.showSuccess(
          context,
          "Success",
          isEmail
              ? "OTP verified for your email"
              : "OTP verified for your phone number",
        );
        if (context.mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomePage()),
          );
        }
        return true;
      } else {
        final errorData = json.decode(response.body);
        ToastHelper.showError(
          context,
          "Error",
          errorData['message'] ?? "Invalid OTP. Please try again.",
        );
        return false;
      }
    } catch (e) {
      ToastHelper.showError(
        context,
        "Error",
        "Unexpected error. Please try again.",
      );
      debugPrint('OTP Verification Error: $e');
      return false;
    }
  }
}
