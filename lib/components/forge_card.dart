import 'package:flutter/material.dart';
import 'package:forgebase/theme/forge_theme.dart';

class ForgeCard extends StatelessWidget {
  const ForgeCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    this.highlight,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? highlight;

  @override
  Widget build(BuildContext context) {
    final fb = context.fb;
    final content = Padding(padding: padding, child: child);
    return Container(
      decoration: BoxDecoration(
        color: color ?? fb.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: highlight ?? fb.ink, width: 2),
        boxShadow: [BoxShadow(color: fb.shadow, offset: const Offset(0, 5))],
      ),
      child:
          onTap == null
              ? content
              : Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: onTap,
                  child: content,
                ),
              ),
    );
  }
}
