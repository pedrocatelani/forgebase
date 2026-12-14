import 'package:flutter/material.dart';
import 'package:forgebase/components/badge_icon.dart';
import 'package:forgebase/utils/badges.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/translate.dart';

class FeaturedBadge extends StatelessWidget {
  const FeaturedBadge({
    super.key,
    required this.badge,
    required this.tier,
    this.onTap,
    this.showEdit = false,
  });

  final ForgeBadge badge;
  final BadgeTier tier;
  final VoidCallback? onTap;
  final bool showEdit;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: onTap != null,
      label: badgeLabel(badge, tier),
      hint: translate(showEdit ? 'BADGES.CHANGE' : 'BADGES.OPEN'),
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 70),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: [
              BadgeIcon(badge: badge, tier: tier, width: 64, decorative: true),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 1,
                  children: [
                    Text(
                      translate(badge.nameKey),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: DeckColors.textPrimary,
                      ),
                    ),
                    Text(
                      translate(tier.labelKey),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: tier.color),
                    ),
                  ],
                ),
              ),
              if (showEdit)
                const Icon(
                  Icons.edit_outlined,
                  size: 15,
                  color: Color(0xFFB692F6),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
