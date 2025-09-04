import 'package:flutter/material.dart';
import 'package:okardcare/const/color_data.dart';
import 'package:okardcare/controller/google_login.dart';
import 'package:okardcare/controller/register.dart';
import 'package:okardcare/model/toggle_provider.dart';
import 'package:okardcare/page/login/conponemts/search_country.dart';
import 'package:provider/provider.dart';
import 'package:okardcare/const/country_data.dart';
import 'package:okardcare/model/router_provider.dart';
import 'package:okardcare/page/login/conponemts/swich.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  _RegisterPageState createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _referralController = TextEditingController();

  CountryData? selectedCountry;
  CountryData? detectedCountry;
  bool isLoading = true;
  bool isRegistering = false;
  List<CountryData> orderedCountries = [];
  bool _agreeToTerms = false;
  String selectedUserType = 'Patient';

  @override
  void initState() {
    super.initState();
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

  @override
  Widget build(BuildContext context) {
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
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () async {
                        final selectedCountry =
                            await showModalBottomSheet<CountryData>(
                              context: context,
                              isScrollControlled: true,
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(20),
                                ),
                              ),
                              builder: (context) => const SearchCountry(),
                            );

                        if (selectedCountry != null) {
                          print("User selected: ${selectedCountry.name}");
                          // TODO: save it in your form
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(left: 16, right: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isLoading)
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF2D8B7B),
                                ),
                              )
                            else ...[
                              Text(
                                selectedCountry?.flag ?? '🇱🇦',
                                style: const TextStyle(fontSize: 20),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                selectedCountry?.dialCode ?? '+856',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.keyboard_arrow_down,
                              color: Colors.grey,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      height: 30,
                      width: 1,
                      color: Colors.grey.shade300,
                    ),
                    Expanded(
                      child: TextField(
                        controller: _phoneController,
                        textAlignVertical: TextAlignVertical.center,
                        textAlign: TextAlign.start,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          hintText: '207799xxxx',
                          hintStyle: TextStyle(
                            color: Colors.grey,
                            fontSize: 16,
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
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
                                    phoneCode: selectedCountry!.dialCode,
                                    context: context,
                                  );
                                } else {
                                  await ApiService_register.signUpPatient(
                                    firstName: _firstNameController.text.trim(),
                                    lastName: _lastNameController.text.trim(),
                                    phone: _phoneController.text.trim(),
                                    email: _emailController.text.trim(),
                                    inviter: _referralController.text.trim(),
                                    phoneCode: selectedCountry?.dialCode,
                                    context: context,
                                  );
                                }
                                print('countryCode = ${selectedCountry?.code}');
                              } finally {
                                if (mounted)
                                  setState(() => isRegistering = false);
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
                    final userCredential = await GoogleLogin.signInWithGoogle();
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
