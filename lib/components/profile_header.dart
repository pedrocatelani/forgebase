import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:forgebase/components/dashed_border.dart';
import 'package:forgebase/components/featured_badge.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/utils/badges.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';

String initialsOf(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  return parts.take(2).map((p) => p[0].toUpperCase()).join();
}

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.name,
    this.image,
    this.size = 100,
  });

  final String name;
  final Uint8List? image;
  final double size;

  @override
  Widget build(BuildContext context) {
    final large = size >= 80;
    final fb = context.fb;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(large ? 3 : 2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: fb.ring,
          ),
          boxShadow:
              large
                  ? [BoxShadow(color: fb.shadow, offset: const Offset(0, 5))]
                  : null,
        ),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fb.surface,
            border: Border.all(color: fb.ink, width: 2),
            image:
                image != null
                    ? DecorationImage(
                      image: MemoryImage(image!),
                      fit: BoxFit.cover,
                    )
                    : null,
          ),
          alignment: Alignment.center,
          child:
              image == null
                  ? Text(
                    initialsOf(name),
                    style: GoogleFonts.cinzel(
                      fontSize: size * 0.34,
                      fontWeight: FontWeight.bold,
                      color: fb.title,
                    ),
                  )
                  : null,
        ),
      ),
    );
  }
}

class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.name,
    required this.stats,
    required this.featured,
    required this.isOwner,
    required this.onBadgeTap,
    this.image,
    this.action,
  });

  final String name;
  final Uint8List? image;
  final BadgeStats stats;
  final ForgeBadge? featured;
  final bool isOwner;
  final VoidCallback onBadgeTap;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final badge = featured;
    final showSlot = badge != null || isOwner;
    final fb = context.fb;

    return Column(
      spacing: 10,
      children: [
        ProfileAvatar(name: name, image: image),
        Text(
          name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.cinzel(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: fb.title,
          ),
        ),
        if (action != null) action!,
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(flex: 20, child: Center(child: _deckCount(fb))),
            if (showSlot) ...[
              Container(width: 1, height: 48, color: fb.divider),
              Expanded(
                flex: 27,
                child: Center(
                  child:
                      badge != null
                          ? FeaturedBadge(
                            badge: badge,
                            tier: stats.tier(badge),
                            onTap: onBadgeTap,
                            showEdit: isOwner,
                          )
                          : _invite(fb),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _deckCount(ForgeTheme fb) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        Text(
          '${stats.deckCount}',
          style: GoogleFonts.cinzel(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: fb.secondary,
            height: 1.2,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            Icon(Icons.style_outlined, size: 14, color: fb.muted),
            Flexible(
              child: Text(
                translate('USER.DECKS'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: fb.muted),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _invite(ForgeTheme fb) {
    return InkWell(
      onTap: onBadgeTap,
      borderRadius: BorderRadius.circular(18),
      child: CustomPaint(
        painter: DashedBorderPainter(
          fill: fb.surface.withValues(alpha: 0.55),
          stroke: fb.divider,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 70, minWidth: 120),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Center(
              child: Text(
                translate('BADGES.INVITE'),
                textAlign: TextAlign.center,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: fb.muted),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
