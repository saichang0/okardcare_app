import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:okardcare/const/api_const.dart';
import 'package:okardcare/utils/toast_helper.dart';
import 'package:provider/provider.dart';
import 'package:okardcare/model/router_provider.dart';

class ApiService_register {
  static const Duration _timeout = Duration(seconds: 20);

  static Future<void> signUpPatient({
    required String firstName,
    required String lastName,
    required String phone,
    required String email,
    required phoneCode,
    required BuildContext context,
    String? inviter,
    String? ip,
  }) async {
    try {
      if (!RegExp(
        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
      ).hasMatch(email.trim())) {
        ToastHelper.showError(
          context,
          "Error",
          "Please enter a valid email address",
        );
        return;
      }
      final cleanedPhone = phone.replaceAll(RegExp(r'\D'), '');
      if (cleanedPhone.length < 8 ||
          !['5', '2', '8', '7', '9'].contains(cleanedPhone[0])) {
        ToastHelper.showError(
          context,
          "Error",
          "Please enter a valid phone number",
        );
        return;
      }
      if (firstName.trim().isEmpty || firstName.trim().length < 2) {
        ToastHelper.showError(context, "Error", "First name cannot be empty");
        return;
      }
      if (lastName.trim().length < 2 || lastName.trim().isEmpty) {
        ToastHelper.showError(
          context,
          "Error",
          "Last name must be at least 2 characters long",
        );
        return;
      }

      final url = Uri.parse('${ApiConstants.baseUrl}/patients/signup');
      final body = json.encode({
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'phone': phone.trim(),
        'email': email.trim().toLowerCase(),
        'phoneCode': phoneCode,
        'inviter': inviter?.trim() ?? '',
        'ip': ip?.trim() ?? '',
      });

      print("📱 Phone: $phone");
      print("📧 Email: $email");
      print("👤 First Name: $firstName");
      print("👥 Inviter: $inviter");
      print("🌍 Country Code: $phoneCode");

      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: body,
          )
          .timeout(_timeout);

      print("Response Body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        ToastHelper.showSuccess(
          context,
          "Success",
          data['message'] ?? "Signup successful",
        );
        if (context.mounted) {
          context.read<RouterProvider>().goTo('/LoginPage');
        }
      } else {
        final errorData = json.decode(response.body);
        ToastHelper.showError(
          context,
          "Error",
          errorData['message'] ?? "Something went wrong. Please try again.",
        );
      }
    } catch (e) {
      ToastHelper.showError(
        context,
        "Error",
        "Your Email or phone number already exists. Please try again.",
      );
      debugPrint('Signup Error: $e');
    }
  }

  // doctor signup
  static Future<void> signUpDoctor({
    required String firstName,
    required String lastName,
    required String phone,
    required String email,
    required BuildContext context,
    required String phoneCode,
    String? inviter,
    String? ip,
  }) async {
    try {
      if (!RegExp(
        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
      ).hasMatch(email.trim())) {
        ToastHelper.showError(
          context,
          "Error",
          "Please enter a valid email address",
        );
        return;
      }

      String formatPhone(String phone) {
        String cleaned = phone.replaceAll(RegExp(r'\D'), '');
        if (cleaned.startsWith('0')) {
          cleaned = '20' + cleaned.substring(1);
        }
        return cleaned;
      }

      String formattedPhone = formatPhone(phone);

      if (firstName.trim().isEmpty || firstName.trim().length < 2) {
        ToastHelper.showError(context, "Error", "First name cannot be empty");
        return;
      }
      if (lastName.trim().length < 2 || lastName.trim().isEmpty) {
        ToastHelper.showError(
          context,
          "Error",
          "Last name must be at least 2 characters long",
        );
        return;
      }

      final url = Uri.parse('${ApiConstants.baseUrl}/doctors/signup');
      final body = json.encode({
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'phone': formattedPhone,
        'email': email.trim().toLowerCase(),
        'phoneCode': phoneCode,
      });

      print("📱 Phone: $formattedPhone");
      print("📧 Email: ${email.trim().toLowerCase()}");
      print("👤 First Name: ${firstName.trim()}");
      print('last Name: ${lastName.trim()}');
      print("👥 Inviter: ${inviter?.trim() ?? ''}");
      print("🌍 Country Code: $phoneCode");

      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: body,
          )
          .timeout(_timeout);

      print("Response Body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        ToastHelper.showSuccess(
          context,
          "Success",
          data['message'] ?? "Signup successful",
        );
        if (context.mounted) {
          context.read<RouterProvider>().goTo('/LoginPage');
        }
      } else {
        final errorData = json.decode(response.body);
        ToastHelper.showError(
          context,
          "Error",
          errorData['message'] ?? "Something went wrong. Please try again.",
        );
      }
    } catch (e) {
      print("Signup Error: $e");
      ToastHelper.showError(
        context,
        "Error",
        "Network error occurred. Please try again.",
      );
      debugPrint('Signup Error: $e');
    }
  }
}
