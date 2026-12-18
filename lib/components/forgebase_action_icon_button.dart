import 'package:flutter/material.dart';
import 'package:forgebase/theme/forge_theme.dart';

class ForgebaseActionIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color foregroundColor;

  const ForgebaseActionIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.backgroundColor,
    this.foregroundColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: backgroundColor ?? context.fb.action,
        foregroundColor: foregroundColor,
      ),
      icon: Icon(icon),
      onPressed: onPressed,
    );
  }
}
