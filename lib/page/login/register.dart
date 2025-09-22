import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:okardcare/const/color_data.dart';
import 'package:okardcare/controller/google_login.dart';
import 'package:okardcare/controller/register.dart';
import 'package:okardcare/model/toggle_provider.dart';
import 'package:provider/provider.dart';
import 'package:okardcare/model/router_provider.dart';
import 'package:okardcare/page/login/conponemts/swich.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  _RegisterPageState createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  // final _formKey = GlobalKey<FormState>();

  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _referralController = TextEditingController();

  bool isLoading = true;
  bool isRegistering = false;
  bool _agreeToTerms = false;
  String selectedUserType = 'Patient';
  String? _initialCountryCode;
  String? selectedDialCode;

  @override
  void initState() {
    super.initState();
    _setupCountry();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _referralController.dispose();
    super.dispose();
  }

  // Enhanced country setup with multiple fallback methods
  Future<void> _setupCountry() async {
    try {
      setState(() => isLoading = true);

      // 1. Try to load saved country first
      final savedCountry = await _loadSavedCountry();
      print("Saved country: $savedCountry");

      if (savedCountry != null && savedCountry.isNotEmpty) {
        if (!mounted) return;
        setState(() {
          _initialCountryCode = savedCountry;
          isLoading = false;
        });
        return;
      }

      // 2. Try multiple IP-based detection services
      String? ipCountry = await _detectCountryFromMultipleSources();
      print("IP detected country: $ipCountry");

      if (ipCountry != null && ipCountry.isNotEmpty) {
        if (!mounted) return;
        setState(() {
          _initialCountryCode = ipCountry;
          isLoading = false;
        });
        await _saveCountry(ipCountry);
        return;
      }

      // 3. Fallback to device locale
      final deviceIso = _getDeviceCountryCode();
      print("Device locale country: $deviceIso");

      if (!mounted) return;
      setState(() {
        _initialCountryCode = deviceIso;
        isLoading = false;
      });
      await _saveCountry(deviceIso);
    } catch (e) {
      print("Error in _setupCountry: $e");
      // Final fallback
      if (!mounted) return;
      setState(() {
        _initialCountryCode = 'US';
        isLoading = false;
      });
    }
  }

  // Try multiple IP geolocation services for better reliability
  Future<String?> _detectCountryFromMultipleSources() async {
    final services = [
      _getCountryFromIpApi,
      _getCountryFromIpInfo,
      _getCountryFromIpGeolocation,
      _getCountryFromHttpBin,
    ];

    for (final service in services) {
      try {
        final result = await service();
        if (result != null && result.isNotEmpty && result.length == 2) {
          print("Successfully detected country: $result");
          return result.toUpperCase();
        }
      } catch (e) {
        print("Service failed: $e");
        continue;
      }
    }
    return null;
  }

  // Service 1: ipapi.co (your current one, but improved)
  Future<String?> _getCountryFromIpApi() async {
    try {
      final response = await http
          .get(
            Uri.parse("https://ipapi.co/json/"),
            headers: {'User-Agent': 'Flutter App'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final countryCode = data['country_code'] as String?;

        // Check if we hit rate limit
        if (data['error'] != null) {
          print("ipapi.co error: ${data['error']}");
          return null;
        }

        return countryCode;
      }
    } catch (e) {
      print("ipapi.co failed: $e");
    }
    return null;
  }

  // Service 2: ipinfo.io
  Future<String?> _getCountryFromIpInfo() async {
    try {
      final response = await http
          .get(
            Uri.parse("https://ipinfo.io/json"),
            headers: {'User-Agent': 'Flutter App'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['country'] as String?;
      }
    } catch (e) {
      print("ipinfo.io failed: $e");
    }
    return null;
  }

  // Service 3: ip-api.com
  Future<String?> _getCountryFromIpGeolocation() async {
    try {
      final response = await http
          .get(Uri.parse("http://ip-api.com/json/?fields=countryCode"))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['countryCode'] as String?;
      }
    } catch (e) {
      print("ip-api.com failed: $e");
    }
    return null;
  }

  // Service 4: httpbin.org (as last resort)
  Future<String?> _getCountryFromHttpBin() async {
    try {
      final response = await http
          .get(Uri.parse("https://httpbin.org/ip"))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final ip = data['origin'] as String?;

        if (ip != null) {
          // Use the IP with another service
          final geoResponse = await http
              .get(Uri.parse("https://ipapi.co/$ip/json/"))
              .timeout(const Duration(seconds: 10));

          if (geoResponse.statusCode == 200) {
            final geoData = jsonDecode(geoResponse.body);
            return geoData['country_code'] as String?;
          }
        }
      }
    } catch (e) {
      print("httpbin.org method failed: $e");
    }
    return null;
  }

  // Get country code from device locale
  String _getDeviceCountryCode() {
    try {
      // Try to get country from platform locale
      final locale = Platform.localeName; // e.g., "en_US" or "la_LA"
      final parts = locale.split('_');

      if (parts.length > 1) {
        return parts[1].toUpperCase(); // Return "US" or "LA"
      }

      // Fallback to window locale
      final windowLocale = WidgetsBinding.instance.window.locale;
      return windowLocale.countryCode ?? 'US';
    } catch (e) {
      print("Error getting device country: $e");
      return 'US';
    }
  }

  Future<void> _saveCountry(String countryIso) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString("default_country", countryIso.toUpperCase());
      print("Saved country: $countryIso");
    } catch (e) {
      print("Error saving country: $e");
    }
  }

  Future<String?> _loadSavedCountry() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString("default_country");
    } catch (e) {
      print("Error loading saved country: $e");
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_initialCountryCode == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: double.infinity,
                      height: 80,
                      alignment: Alignment.center,
                      child: Image.asset(
                        'assets/images/okard_care.png',
                        width: 150,
                        height: 150,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Create Your Account',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 20),
              InputDecorator(
                decoration: InputDecoration(
                  hintStyle: const TextStyle(color: Colors.grey, fontSize: 16),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 5,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(
                      color: AppBorder.borderColor,
                      width: 1.5,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(
                      color: AppBorder.borderColor,
                      width: 1.5,
                    ),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(
                      color: AppBorder.borderColor,
                      width: 1.5,
                    ),
                  ),
                ),
                child: Consumer<ToggleProvider>(
                  builder: (context, toggleProvider, child) {
                    return ToggleSwitch(
                      options: const ['Patient', 'Doctor'],
                      activeColor: AppBorder.primary,
                      inactiveColor: Colors.transparent,
                      activeTextColor: Colors.white,
                      inactiveTextColor: Colors.black54,
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              _buildLabel('First name', isRequired: true),
              const SizedBox(height: 4),
              _buildTextField(
                controller: _firstNameController,
                hintText: 'First name',
              ),
              const SizedBox(height: 20),
              _buildLabel('Last name', isRequired: true),
              const SizedBox(height: 4),
              _buildTextField(
                controller: _lastNameController,
                hintText: 'Last name',
              ),
              const SizedBox(height: 20),
              _buildLabel('Phone', isRequired: true),
              const SizedBox(height: 4),
              IntlPhoneField(
                controller: _phoneController,
                initialCountryCode: _initialCountryCode,
                decoration: InputDecoration(
                  hintText: '207799xxxx',
                  hintStyle: const TextStyle(color: Colors.grey, fontSize: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(
                      color: Colors.grey,
                      width: 1.5,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(
                      color: AppBorder.borderColor,
                      width: 1.5,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(
                      color: AppBorder.borderColor,
                      width: 1.5,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                ),
                autovalidateMode: AutovalidateMode.disabled,
                showCountryFlag: true,
                dropdownTextStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                flagsButtonPadding: const EdgeInsets.only(left: 16, right: 8),
                dropdownIconPosition: IconPosition.trailing,
                dropdownIcon: const Icon(
                  Icons.keyboard_arrow_down,
                  color: Colors.grey,
                  size: 20,
                ),
                showDropdownIcon: true,
                onChanged: (phone) {
                  selectedDialCode = phone.countryCode;
                  print("Full phone: ${phone.completeNumber}");
                  print("Dial code: $selectedDialCode");
                },
                onCountryChanged: (country) async {
                  selectedDialCode = country.dialCode;
                  print(
                    'Country changed to: ${country.name} (${country.code})',
                  );
                  await _saveCountry(country.code); // save for next app launch
                },
              ),
              const SizedBox(height: 8),
              _buildLabel('Email', isRequired: true),
              const SizedBox(height: 4),
              _buildTextField(
                controller: _emailController,
                hintText: 'Email',
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 24),
              _buildLabel('Referral Code'),
              const SizedBox(height: 4),
              _buildTextField(
                controller: _referralController,
                hintText: 'Enter code',
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Checkbox(
                    value: _agreeToTerms,
                    onChanged: (value) {
                      setState(() {
                        _agreeToTerms = value ?? false;
                      });
                    },
                    activeColor: const Color(0xFF2D8B7B),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Expanded(
                    child: RichText(
                      text: const TextSpan(
                        text: 'I Agree to ',
                        style: TextStyle(color: Colors.black54, fontSize: 16),
                        children: [
                          TextSpan(
                            text: 'Terms and Conditions',
                            style: TextStyle(
                              color: Color(0xFF2D8B7B),
                              decoration: TextDecoration.underline,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: Consumer<ToggleProvider>(
                  builder: (context, toggleProvider, child) {
                    final isDoctor = toggleProvider.isDoctor;
                    return ElevatedButton(
                      onPressed: isRegistering
                          ? null
                          : () async {
                              FocusScope.of(context).unfocus();
                              setState(() => isRegistering = true);
                              try {
                                if (isDoctor) {
                                  await ApiService_register.signUpDoctor(
                                    firstName: _firstNameController.text.trim(),
                                    lastName: _lastNameController.text.trim(),
                                    phone: _phoneController.text.trim(),
                                    email: _emailController.text.trim(),
                                    inviter: _referralController.text.trim(),
                                    phoneCode: selectedDialCode,
                                    context: context,
                                  );
                                } else {
                                  await ApiService_register.signUpPatient(
                                    firstName: _firstNameController.text.trim(),
                                    lastName: _lastNameController.text.trim(),
                                    phone: _phoneController.text.trim(),
                                    email: _emailController.text.trim(),
                                    inviter: _referralController.text.trim(),
                                    phoneCode: selectedDialCode,
                                    context: context,
                                  );
                                }
                                print("phonecode $selectedDialCode");
                              } finally {
                                if (mounted) {
                                  setState(() => isRegistering = false);
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppBorder.primary,
                        disabledBackgroundColor: AppBorder.primary,
                        foregroundColor: Colors.white,
                        disabledForegroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                        elevation: 2,
                      ),
                      child: isRegistering
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Text(
                              'Register',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Container(height: 1, color: Colors.grey.shade300),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Or',
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                  ),
                  Expanded(
                    child: Container(height: 1, color: Colors.grey.shade300),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Google Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final userCredential = await GoogleLogin.signInWithGoogle(
                      context,
                    );
                    if (userCredential != null) {
                      print(
                        "Google Sign-Up success: ${userCredential.user?.email}",
                      );
                    } else {
                      print("Google Sign-Up failed or canceled.");
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(
                      color: AppBorder.borderColor,
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                  icon: Image.asset(
                    'assets/images/images-removebg-preview.png',
                    width: 24,
                    height: 24,
                  ),
                  label: const Text(
                    'Register with Google',
                    style: TextStyle(
                      fontSize: 16,
                      color: Color(0xFF2D8B7B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 32),
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Already have an account? ',
                      style: TextStyle(color: Colors.black54, fontSize: 16),
                    ),
                    GestureDetector(
                      onTap: () {
                        context.read<RouterProvider>().goTo('/LoginPage');
                      },
                      child: const Text(
                        'Login',
                        style: TextStyle(
                          color: Color(0xFF2D8B7B),
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text, {bool isRequired = false}) {
    return RichText(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontSize: 16,
          color: Colors.black54,
          fontWeight: FontWeight.w500,
        ),
        children: isRequired
            ? [
                const TextSpan(
                  text: ' *',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ]
            : [],
      ),
    );
  }

  // TextField Builder
  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    TextInputType? keyboardType,
    bool isPassword = false,
    String? errorText,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: isPassword,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: Colors.grey, fontSize: 16),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 15,
        ),
        errorText: errorText,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(
            color: AppBorder.borderColor,
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(
            color: AppBorder.borderColor,
            width: 1.5,
          ),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(
            color: AppBorder.borderColor,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}
