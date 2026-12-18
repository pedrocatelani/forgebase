import 'package:flutter/material.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/utils/deck_format.dart';

class HouseAvatar extends StatelessWidget {
  const HouseAvatar({
    super.key,
    required this.name,
    required this.size,
    this.borderColor,
  });
  final String name;
  final double size;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: context.fb.surface,
      alignment: Alignment.center,
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        style: TextStyle(
          fontSize: size * 0.45,
          fontWeight: FontWeight.bold,
          color: context.fb.text,
        ),
      ),
    );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border:
            borderColor == null
                ? null
                : Border.all(color: borderColor!, width: 2),
      ),
      child: ClipOval(
        child: Image.asset(
          houseAsset(name),
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback,
        ),
      ),
    );
  }
}
