import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:okardcare/const/api_const.dart';
import 'package:okardcare/page/home/home.dart';
import 'package:okardcare/services/http_service.dart';

class GoogleLogin {
  static Future<UserCredential?> signInWithGoogle(BuildContext context) async {
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn(
        scopes: ['email', 'profile'],
      );
      await googleSignIn.signOut();

      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      print("user $googleUser");
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await FirebaseAuth.instance.signInWithCredential(
        credential,
      );

      final rawAccountId = googleUser.id;
      final rawDisplayName = googleUser.displayName ?? "";
      final names = rawDisplayName.split(" ");
      final rawFirstName = names.isNotEmpty ? names.first : "";

      String onlyAlphabetsAndNumbers(String input) {
        final regExp = RegExp(r'[a-zA-Z0-9]+');
        return regExp.allMatches(input).map((m) => m.group(0)!).join();
      }

      final accountId = onlyAlphabetsAndNumbers(rawAccountId);
      final firstName = onlyAlphabetsAndNumbers(rawFirstName);

      final ip = await _getPublicIp();

      print("Account ID: $accountId");
      print("First Name: $firstName");
      print("Public IP: $ip");

      await _storeUserInBackend(
        context: context,
        accountId: accountId,
        email: googleUser.email,
        firstName: firstName,
        ip: ip,
      );

      return userCredential;
    } catch (e) {
      print("Google Sign-In error: $e");
      return null;
    }
  }

  static Future<String> _getPublicIp() async {
    try {
      final response = await http.get(
        Uri.parse('https://api.ipify.org?format=json'),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['ip'] ?? '';
      }
    } catch (e) {
      print("Failed to get public IP: $e");
    }
    return '';
  }

  static Future<void> _storeUserInBackend({
    required BuildContext context,
    required String accountId,
    required String email,
    required String firstName,
    required String ip,
  }) async {
    final Map<String, String> data = {
      "accountId": accountId.toString(),
      "email": email.toString(),
      "firstName": firstName.toString(),
      "ip": ip.toString(),
    };

    print("Sending user data to backend: $data");

    try {
      final dio = HttpService.instance.dio;
      final response = await dio.post(
        '${ApiConstants.baseUrl}/patients/google-auth',
        data: data,
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

      print("Response Body: ${response.data}");

      // ✅ Read cookies from the shared persistent jar
      final cookies = await HttpService.instance.getCookies();
      print("cookies verify $cookies");

      if (response.statusCode == 200) {
        if (context.mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomePage()),
          );
        }
        print("✅ User synced with backend: ${response.data}");
      } else {
        print("❌ Backend sync failed: ${response.statusCode} ${response.data}");
      }
    } catch (e) {
      print("Backend sync error: $e");
    }
  }
}
