import 'package:flutter/material.dart';

class RouterProvider with ChangeNotifier {
  String _currentRoute = '/splash';

  String get currentRoute => _currentRoute;

  void goTo(String route) {
    _currentRoute = route;
    notifyListeners();
  }
}
