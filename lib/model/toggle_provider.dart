import 'package:flutter/material.dart';

class ToggleProvider with ChangeNotifier {
  String _selectedOption = "Patient";

  String get selectedOption => _selectedOption;

  bool get isDoctor => _selectedOption == "Doctor";
  bool get isPatient => _selectedOption == "Patient";

  void setOption(String option) {
    _selectedOption = option;
    notifyListeners();
  }
}
