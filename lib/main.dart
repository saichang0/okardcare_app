import 'dart:async';
import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:okardcare/model/router_provider.dart';
import 'package:okardcare/model/toggle_provider.dart';
import 'package:okardcare/page/home/home.dart';
import 'package:okardcare/page/login/login.dart';
import 'package:okardcare/page/login/register.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => RouterProvider()),
        ChangeNotifierProvider(create: (_) => ToggleProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'okardcare',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        // Add AppBar theme to make it transparent
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
          ),
        ),
      ),
      home: Consumer<RouterProvider>(
        builder: (context, router, child) {
          print('Current route: ${router.currentRoute}');
          return _buildPage(router.currentRoute);
        },
      ),
    );
  }

  Widget _buildPage(String route) {
    print('Building page for route: $route');
    switch (route) {
      case '/splash':
        return const SplashScreen();
      case '/LoginPage':
        return LoginPage();
      case '/RegisterPage':
        return RegisterPage();
      case '/HomePage':
        return HomePage();
      default:
        return const SplashScreen();
    }
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('authpatient_token');

    await Future.delayed(const Duration(seconds: 2));

    if (token == null) {
      if (mounted) context.read<RouterProvider>().goTo('/LoginPage');
      return;
    }

    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        if (mounted) context.read<RouterProvider>().goTo('/LoginPage');
        return;
      }

      final payload = json.decode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );

      final exp = payload['exp'] != null
          ? DateTime.fromMillisecondsSinceEpoch(payload['exp'] * 1000)
          : null;

      if (exp == null || exp.isBefore(DateTime.now())) {
        prefs.remove('authpatient_token');
        if (mounted) context.read<RouterProvider>().goTo('/LoginPage');
      } else {
        if (mounted) context.read<RouterProvider>().goTo('/HomePage');
      }
    } catch (e) {
      prefs.remove('authpatient_token');
      if (mounted) context.read<RouterProvider>().goTo('/LoginPage');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: Colors.white,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              "assets/images/okard-logo.png",
              width: 80,
              height: 80,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 20),
            const CircularProgressIndicator(color: Color(0xFF2D8B7B)),
          ],
        ),
      ),
    );
  }
}
