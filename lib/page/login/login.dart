import 'dart:async';

import 'package:flutter/material.dart';
import 'package:okardcare/const/color_data.dart';
import 'package:okardcare/controller/google_login.dart';
import 'package:okardcare/controller/login.dart';
import 'package:okardcare/model/router_provider.dart';
import 'package:okardcare/model/toggle_provider.dart';
import 'package:okardcare/page/login/conponemts/swich.dart';
import 'package:okardcare/utils/toast_helper.dart';
import 'package:provider/provider.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _phoneController = TextEditingController();
  final List<TextEditingController> _otpControllers = List.generate(
    6,
    (_) => TextEditingController(),
  );

  bool _showOtpField = false;
  bool _showPhoneField = true;
  bool _ReQuestNewOtp = false;
  bool _isLoading = false;
  String selectedUserType = 'Patient';

  int _otpCountdown = 60;
  Timer? _otpTimer;

  @override
  void dispose() {
    _phoneController.dispose();
    for (var controller in _otpControllers) {
      controller.dispose();
    }
    _otpTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleLoginPatient() async {
    if (!_showOtpField) {
      final success = await ApiService_Login.signIn(
        input: _phoneController.text,
        context: context,
      );
      if (success && mounted) {
        setState(() {
          _showOtpField = true;
          _showPhoneField = false;
          _otpCountdown = 60;
        });
        _startOtpCountdown();
      }
    }
  }

  Future<void> _handleLoginDoctor() async {
    if (!_showOtpField) {
      final success = await ApiService_Login.signInDoctor(
        input: _phoneController.text,
        context: context,
      );
      if (success && mounted) {
        setState(() {
          _showOtpField = true;
          _showPhoneField = false;
          _otpCountdown = 60;
        });
        _startOtpCountdown();
      }
    }
  }

  Future<void> _RequestNewOtpPatient() async {
    final success = await ApiService_Login.RequestOtp(
      input: _phoneController.text,
      context: context,
    );
    if (success && mounted) {
      setState(() {
        _showOtpField = true;
        _showPhoneField = false;
        _ReQuestNewOtp = false;
        _otpCountdown = 60;
      });
      _startOtpCountdown();
    }
  }

  Future<void> _RequestNewOtpDoctor() async {
    final success = await ApiService_Login.RequestOtpDoctor(
      input: _phoneController.text,
      context: context,
    );
    if (success && mounted) {
      setState(() {
        _showOtpField = true;
        _showPhoneField = false;
        _ReQuestNewOtp = false;
        _otpCountdown = 60;
      });
      _startOtpCountdown();
    }
  }

  void _startOtpCountdown() {
    _otpTimer?.cancel();
    _otpTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_otpCountdown > 0) {
        setState(() {
          _otpCountdown--;
        });
      } else {
        timer.cancel();
        ToastHelper.showError(
          context,
          "OTP Expired",
          "Your OTP has expired. Please request a new one.",
        );
        setState(() {
          _ReQuestNewOtp = true;
        });
      }
    });
  }

  Future<void> _verifyOtpPatient() async {
    await ApiService_Login.verifyOtp(
      otp: _otpControllers.map((c) => c.text).join(),
      input: _phoneController.text,
      context: context,
    );
  }

  Future<void> _verifyOtpDoctor() async {
    await ApiService_Login.verifyOtpDoctor(
      otp: _otpControllers.map((c) => c.text).join(),
      input: _phoneController.text,
      context: context,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: _showOtpField
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black54),
                onPressed: () {
                  setState(() {
                    _showOtpField = false;
                    _showPhoneField = true;
                    _otpTimer?.cancel();
                    for (final controller in _otpControllers) {
                      controller.clear();
                    }
                  });
                },
              )
            : null,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            children: [
              const SizedBox(height: 20),
              _showOtpField
                  ? Icon(Icons.lock_person, size: 80, color: AppBorder.primary)
                  : Container(
                      width: double.infinity,
                      height: 80,
                      alignment: Alignment.center,
                      child: Image.asset(
                        'assets/images/okard_care.png',
                        width: 200,
                        height: 200,
                        fit: BoxFit.contain,
                      ),
                    ),
              const SizedBox(height: 20),
              _showOtpField
                  ? Align(
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Verification Code',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Enter the OTP sent to your '
                            '${_phoneController.text.contains("@") ? "email: ${_phoneController.text}" : "phone: ${_phoneController.text}"}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Welcome back',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ),
              const SizedBox(height: 20),
              _showOtpField
                  ? const SizedBox.shrink()
                  : InputDecorator(
                      decoration: InputDecoration(
                        hintStyle: const TextStyle(
                          color: Colors.grey,
                          fontSize: 16,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 6,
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
              const SizedBox(height: 8),
              if (_showPhoneField) ...[
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Email Or Phone',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.black54,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                InputDecorator(
                  decoration: InputDecoration(
                    hintStyle: const TextStyle(
                      color: Colors.grey,
                      fontSize: 16,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 3,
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
                  child: TextField(
                    controller: _phoneController,
                    decoration: const InputDecoration(
                      hintText: 'Email Or Phone',
                      hintStyle: TextStyle(color: Colors.grey, fontSize: 16),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
              ],
              if (_showOtpField) ...[
                const SizedBox(height: 16),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'OTP',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.black54,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(6, (index) {
                    return SizedBox(
                      width: 48,
                      child: TextField(
                        controller: _otpControllers[index],
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        maxLength: 1,
                        decoration: InputDecoration(
                          counterText: "",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Colors.grey.shade300,
                              width: 1.5,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppBorder.borderColor,
                              width: 1.5,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: AppBorder.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
                        onChanged: (value) {
                          if (value.isNotEmpty && index < 5) {
                            FocusScope.of(context).nextFocus();
                          } else if (value.isEmpty && index > 0) {
                            FocusScope.of(context).previousFocus();
                          }
                        },
                      ),
                    );
                  }),
                ),
              ],
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: Consumer<ToggleProvider>(
                  builder: (context, toggleProvider, child) {
                    final isDoctor = toggleProvider.isDoctor;
                    return ElevatedButton(
                      onPressed: _isLoading
                          ? null
                          : () async {
                              FocusScope.of(context).unfocus();
                              setState(() {
                                _isLoading = true;
                              });

                              try {
                                if (_showOtpField) {
                                  if (_otpCountdown == 0) {
                                    isDoctor
                                        ? await _RequestNewOtpDoctor()
                                        : await _RequestNewOtpPatient();
                                  } else {
                                    isDoctor
                                        ? await _verifyOtpDoctor()
                                        : await _verifyOtpPatient();
                                  }
                                } else {
                                  isDoctor
                                      ? await _handleLoginDoctor()
                                      : await _handleLoginPatient();
                                }
                              } catch (e) {
                                print('Error: $e');
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Error: ${e.toString()}'),
                                    ),
                                  );
                                }
                              } finally {
                                if (mounted) {
                                  setState(() {
                                    _isLoading = false;
                                  });
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppBorder.primary,
                        disabledBackgroundColor: AppBorder.primary.withOpacity(
                          0.6,
                        ),
                        foregroundColor: Colors.white,
                        disabledForegroundColor: Colors.white.withOpacity(0.7),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                        elevation: 2,
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              _showOtpField
                                  ? (_otpCountdown == 0
                                        ? 'Request new OTP'
                                        : 'Confirm')
                                  : 'Login',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 15),
              if (_showOtpField)
                Text(
                  "OTP expires in $_otpCountdown s",
                  style: const TextStyle(color: Colors.red, fontSize: 14),
                ),
              const SizedBox(height: 10),
              _showOtpField
                  ? const SizedBox.shrink()
                  : Column(
                      children: [
                        Consumer<ToggleProvider>(
                          builder: (context, ToggleProvider, child) {
                            if (ToggleProvider.isDoctor) {
                              return const SizedBox.shrink();
                            }
                            return Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        height: 1,
                                        color: Colors.grey.shade300,
                                      ),
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      child: Text(
                                        'Or',
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Container(
                                        height: 1,
                                        color: Colors.grey.shade300,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  height: 54,
                                  child: OutlinedButton.icon(
                                    onPressed: () async {
                                      final userCredential =
                                          await GoogleLogin.signInWithGoogle(
                                            context,
                                          );
                                      print("userCredential $userCredential");
                                      if (userCredential != null) {
                                        print(
                                          "Google Sign-In success: ${userCredential.user?.email}",
                                        );
                                      } else {
                                        print(
                                          "Google Sign-In failed or canceled.",
                                        );
                                      }
                                    },
                                    style: OutlinedButton.styleFrom(
                                      side: BorderSide(
                                        color: Colors.grey.shade300,
                                        width: 1.5,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(28),
                                      ),
                                      backgroundColor: Colors.white,
                                    ),
                                    icon: Image.asset(
                                      'assets/images/images-removebg-preview.png',
                                      width: 24,
                                      height: 24,
                                    ),
                                    label: const Text(
                                      'Login with google',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Color(0xFF2D8B7B),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 30),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 32),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                "Don't have an account? ",
                                style: TextStyle(
                                  color: Colors.black54,
                                  fontSize: 16,
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  context.read<RouterProvider>().goTo(
                                    '/RegisterPage',
                                  );
                                },
                                child: const Text(
                                  'Register',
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
                      ],
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
