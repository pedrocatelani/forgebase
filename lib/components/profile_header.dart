import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:forgebase/components/dashed_border.dart';
import 'package:forgebase/components/featured_badge.dart';
import 'package:forgebase/utils/badges.dart';
import 'package:forgebase/utils/deck_format.dart';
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
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(large ? 3 : 2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF7C548), Color(0xFFB692F6), Color(0xFF5A3BA8)],
          ),
          boxShadow:
              large
                  ? const [
                    BoxShadow(color: Color(0xFF15121C), offset: Offset(0, 5)),
                  ]
                  : null,
        ),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: DeckColors.surface,
            border: Border.all(color: DeckColors.ink, width: 2),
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
                      color: DeckColors.textTitle,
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
            color: DeckColors.textTitle,
          ),
        ),
        if (action != null) action!,
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(flex: 20, child: Center(child: _deckCount())),
            if (showSlot) ...[
              Container(width: 1, height: 48, color: const Color(0xFF3E3A4E)),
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
                          : _invite(),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _deckCount() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        Text(
          '${stats.deckCount}',
          style: GoogleFonts.cinzel(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: const Color(0xFFFFB800),
            height: 1.2,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            const Icon(
              Icons.style_outlined,
              size: 14,
              color: Color(0xFFC4BFD6),
            ),
            Flexible(
              child: Text(
                translate('USER.DECKS'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: Color(0xFFC4BFD6)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _invite() {
    return InkWell(
      onTap: onBadgeTap,
      borderRadius: BorderRadius.circular(18),
      child: CustomPaint(
        painter: DashedBorderPainter(),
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
                style: const TextStyle(fontSize: 13, color: Color(0xFFC4BFD6)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
