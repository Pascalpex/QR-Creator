import 'package:flutter/material.dart';

class QrButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String label;
  final IconData? icon;
  final double? width;
  final double? height;
  const QrButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: ElevatedButton.icon(
        icon: icon == null ? null : Icon(icon),
        onPressed: onPressed,
        label: Text(label),
      ),
    );
  }
}
