import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:forgebase/theme/forge_theme.dart';

class CustomBackground extends StatelessWidget {
  const CustomBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final fb = context.fb;
    final symbol = fb.symbol;
    final symColor = fb.symColor;
    return LayoutBuilder(
      builder: (context, c) {
        final screen = MediaQuery.sizeOf(context);
        return SizedBox(
          width: c.hasBoundedWidth ? c.maxWidth : screen.width,
          height: c.hasBoundedHeight ? c.maxHeight : screen.height,
          child: _layers(fb, symbol, symColor),
        );
      },
    );
  }

  Widget _layers(ForgeTheme fb, String? symbol, Color? symColor) {
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.hardEdge,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [fb.top, fb.base],
              begin: Alignment.topCenter,
              end: Alignment.center,
            ),
          ),
        ),
        if (symbol != null && symColor != null)
          Positioned(
            top: 28,
            right: -58,
            width: 300,
            height: 300,
            child: IgnorePointer(
              child: Transform.rotate(
                angle: -12 * math.pi / 180,
                child: Opacity(
                  opacity: fb.symOp,
                  child: SvgPicture.asset(
                    symbol,
                    width: 300,
                    height: 300,
                    colorFilter: ColorFilter.mode(symColor, BlendMode.srcIn),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
