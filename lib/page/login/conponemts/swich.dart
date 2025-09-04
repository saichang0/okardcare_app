import 'package:flutter/material.dart';
import 'package:okardcare/const/color_data.dart';
import 'package:okardcare/model/toggle_provider.dart';
import 'package:provider/provider.dart';

class ToggleSwitch extends StatelessWidget {
  final List<String> options;
  final double? width;
  final Color? activeColor;
  final Color? inactiveColor;
  final Color? activeTextColor;
  final Color? inactiveTextColor;

  const ToggleSwitch({
    Key? key,
    required this.options,
    this.width,
    this.activeColor,
    this.inactiveColor,
    this.activeTextColor,
    this.inactiveTextColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final toggleProvider = Provider.of<ToggleProvider>(context);

    return Row(
      children: options
          .map(
            (option) => Expanded(
              child: _buildToggleButton(context, option, toggleProvider),
            ),
          )
          .toList(),
    );
  }

  Widget _buildToggleButton(
    BuildContext context,
    String option,
    ToggleProvider toggleProvider,
  ) {
    final isSelected = toggleProvider.selectedOption == option;

    final backgroundColor = isSelected
        ? (activeColor ?? AppBorder.primary)
        : (inactiveColor ?? Colors.transparent);

    final textColor = isSelected
        ? (activeTextColor ?? Colors.white)
        : (inactiveTextColor ?? Colors.black54);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2.0),
      child: GestureDetector(
        onTap: () {
          toggleProvider.setOption(option); // 🔥 update provider state
          print("Selected option: ${toggleProvider.selectedOption}");
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text(
            option,
            style: TextStyle(
              color: textColor,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
