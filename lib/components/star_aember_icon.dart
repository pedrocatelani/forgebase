import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:google_fonts/google_fonts.dart';

const starAemberAsset = 'assets/icons/themes/star_aember.svg';

class StarAemberIcon extends StatelessWidget {
  const StarAemberIcon({super.key, this.size = 18});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      starAemberAsset,
      width: size,
      height: size,
    );
  }
}

class StarAemberChip extends StatelessWidget {
  const StarAemberChip({super.key, required this.amount});

  final int amount;

  @override
  Widget build(BuildContext context) {
    final fb = context.fb;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: fb.secondary.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: fb.secondary.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          const StarAemberIcon(size: 15),
          Text(
            '$amount',
            style: GoogleFonts.cinzel(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: fb.secondary,
            ),
          ),
        ],
      ),
    );
  }
}
