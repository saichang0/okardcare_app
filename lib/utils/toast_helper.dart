import 'package:flutter/material.dart';

class ToastHelper {
  static OverlayEntry? _currentOverlay;

  static void showToast({
    required BuildContext context,
    required String title,
    required String message,
    required Color backgroundColor,
    required Color borderColor,
    required IconData icon,
    required Color iconColor,
    Duration duration = const Duration(seconds: 4),
  }) {
    _currentOverlay?.remove();

    _currentOverlay = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.of(context).padding.top + 16,
        left: 16,
        right: 16,
        child: _ToastWidget(
          title: title,
          message: message,
          backgroundColor: backgroundColor,
          borderColor: borderColor,
          icon: icon,
          iconColor: iconColor,
          onClose: () {
            _currentOverlay?.remove();
            _currentOverlay = null;
          },
          duration: duration,
        ),
      ),
    );

    Overlay.of(context).insert(_currentOverlay!);
  }

  static void showError(BuildContext context, String title, String message) {
    showToast(
      context: context,
      title: title,
      message: message,
      backgroundColor: Color(0xFFFFE5E5),
      borderColor: Color(0xFFF44336),
      icon: Icons.error,
      iconColor: Color(0xFFF44336),
    );
  }

  static void showWarning(BuildContext context, String title, String message) {
    showToast(
      context: context,
      title: title,
      message: message,
      backgroundColor: Color(0xFFFFF8E1),
      borderColor: Color(0xFFFFC107),
      icon: Icons.warning_amber_rounded,
      iconColor: Color(0xFFFFC107),
    );
  }

  static void showSuccess(BuildContext context, String title, String message) {
    showToast(
      context: context,
      title: title,
      message: message,
      backgroundColor: Color(0xFFE8F5E9),
      borderColor: Color(0xFF43A047),
      icon: Icons.check_circle,
      iconColor: Color(0xFF43A047),
    );
  }
}

class _ToastWidget extends StatefulWidget {
  final String title;
  final String message;
  final Color backgroundColor;
  final Color borderColor;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onClose;
  final Duration duration;

  const _ToastWidget({
    Key? key,
    required this.title,
    required this.message,
    required this.backgroundColor,
    required this.borderColor,
    required this.icon,
    required this.iconColor,
    required this.onClose,
    required this.duration,
  }) : super(key: key);

  @override
  State<_ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<_ToastWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 300),
    );
    _slideAnimation = Tween<Offset>(begin: Offset(0, -1), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
        );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _animationController.forward();

    Future.delayed(widget.duration, () => dismiss());
  }

  void dismiss() async {
    await _animationController.reverse();
    widget.onClose();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Material(
          color: Colors.transparent,
          elevation: 8,
          child: Container(
            margin: EdgeInsets.symmetric(horizontal: 8),
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: widget.backgroundColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: widget.borderColor.withOpacity(0.6),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: widget.iconColor.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  width: 32,
                  height: 32,
                  child: Icon(widget.icon, color: widget.iconColor, size: 20),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.title,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.message,
                        style: TextStyle(
                          fontWeight: FontWeight.normal,
                          fontSize: 14,
                          color: Colors.black.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: dismiss,
                  child: Icon(Icons.close, color: Colors.black54, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
