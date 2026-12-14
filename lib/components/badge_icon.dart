import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:forgebase/utils/badges.dart';
import 'package:forgebase/utils/translate.dart';

String badgeLabel(ForgeBadge badge, BadgeTier tier) {
  return translate(
    'BADGES.A11Y',
    namedArgs: {
      'name': translate(badge.nameKey),
      'tier': translate(tier.labelKey),
    },
  );
}

class BadgeIcon extends StatelessWidget {
  const BadgeIcon({
    super.key,
    required this.badge,
    required this.tier,
    this.width = 46,
    this.opacity = 1,
    this.decorative = false,
  });

  static const double _aspect = 114 / 104;

  final ForgeBadge badge;
  final BadgeTier tier;
  final double width;
  final double opacity;
  final bool decorative;

  @override
  Widget build(BuildContext context) {
    final icon = SvgPicture.asset(
      'assets/icons/badges/${badge.id}_${tier.fileSuffix}.svg',
      width: width,
      height: width * _aspect,
      excludeFromSemantics: true,
    );
    final content = opacity < 1 ? Opacity(opacity: opacity, child: icon) : icon;
    if (decorative) return ExcludeSemantics(child: content);
    return Semantics(
      image: true,
      label: badgeLabel(badge, tier),
      child: ExcludeSemantics(child: content),
    );
  }
}
