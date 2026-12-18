import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:forgebase/theme/forge_theme.dart';

class ThemePreview extends StatelessWidget {
  const ThemePreview({super.key, required this.house, this.big = false});

  final HouseTheme house;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final fb = buildTheme(house).extension<ForgeTheme>()!;
    final symbol = fb.symbol;
    final symColor = fb.symColor;
    final iconSize = big ? 64.0 : 40.0;
    final dot = big ? 16.0 : 11.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(big ? 18 : 14),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [fb.top, fb.base],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          if (symbol != null && symColor != null)
            Positioned(
              right: big ? -30 : -18,
              top: big ? -20 : -10,
              width: big ? 220 : 110,
              height: big ? 220 : 110,
              child: Transform.rotate(
                angle: -0.21,
                child: Opacity(
                  opacity: (fb.symOp * 2.2).clamp(0.0, 1.0),
                  child: SvgPicture.asset(
                    symbol,
                    colorFilter: ColorFilter.mode(symColor, BlendMode.srcIn),
                  ),
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.all(big ? 16 : 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (house.houseAsset != null)
                Container(
                  width: iconSize,
                  height: iconSize,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: fb.surface,
                    border: Border.all(color: fb.ink, width: 2),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      house.houseAsset!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
                const Spacer(),
                Row(
                  spacing: 6,
                  children: [
                    for (final color in [fb.primary, fb.secondary, fb.surface])
                      Container(
                        width: dot,
                        height: dot,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: color,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
