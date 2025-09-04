import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:okardcare/const/api_const.dart';

class GoogleLogin {
  static Future<UserCredential?> signInWithGoogle() async {
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn(
        scopes: ['email', 'profile'],
      );
      await googleSignIn.signOut();

      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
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

      // Extract Google user info
      final rawAccountId = googleUser.id;
      final rawDisplayName = googleUser.displayName ?? "";
      final names = rawDisplayName.split(" ");
      final rawFirstName = names.isNotEmpty ? names.first : "";
      final rawLastName = names.length > 1 ? names.sublist(1).join(" ") : "";

      // Helper to keep only alphabetic chars
      String onlyAlphabets(String input) {
        final regExp = RegExp(r'[a-zA-Z]+');
        return regExp.allMatches(input).map((m) => m.group(0)!).join();
      }

      // Sanitize inputs to pass backend validation
      final accountId = onlyAlphabets(rawAccountId);
      final firstName = onlyAlphabets(rawFirstName);
      final lastName = onlyAlphabets(rawLastName);

      // Fetch public IP for backend requirement
      final ip = await _getPublicIp();

      print("Account ID: $accountId");
      print("First Name: $firstName");
      print("Last Name: $lastName");
      print("Public IP: $ip");

      // Send sanitized data to backend
      await _storeUserInBackend(
        accountId: accountId,
        email: googleUser.email,
        firstName: firstName,
        lastName: lastName,
        ip: ip,
      );

      return userCredential;
    } catch (e) {
      print("Google Sign-In error: $e");
      return null;
    }
  }

  // Get public IP from external service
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

  // Send user data to backend
  static Future<void> _storeUserInBackend({
    required String accountId,
    required String email,
    required String firstName,
    required String lastName,
    required String ip,
  }) async {
    final Map<String, dynamic> data = {
      "accountId": accountId,
      "email": email,
      "firstName": firstName,
      "lastName": lastName,
      "ip": ip,
    };

    print("Sending user data to backend: $data");

    try {
      final response = await http.post(
        Uri.parse("${ApiConstants.baseUrl}/patients/google-auth"),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        print("✅ User synced with backend: ${response.body}");
      } else {
        print("❌ Backend sync failed: ${response.statusCode} ${response.body}");
      }
    } catch (e) {
      print("Backend sync error: $e");
    }
  }
}
