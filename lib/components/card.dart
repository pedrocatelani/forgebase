import 'package:flutter/material.dart';
import 'package:forgebase/components/house_avatar.dart';
import 'package:forgebase/components/stat_icon.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';

class CardWidget extends StatelessWidget {
  const CardWidget({super.key, required this.data});
  final Map<dynamic, dynamic> data;

  static const double _margin = 8;
  static const double _height = 256;
  static const double extent = _height + _margin * 2;

  static const _footerTraits = [
    StatTrait.expectedAember,
    StatTrait.aemberControl,
    StatTrait.effectivePower,
    StatTrait.creatureControl,
    StatTrait.creatureProtection,
    StatTrait.disruption,
  ];

  @override
  Widget build(BuildContext context) {
    final tier = sasTier(numField(data, 'sas'));
    final percentile = numField(data, 'sasPercentile');
    final houses = List<dynamic>.from(data['housesNames'] ?? const []);
    final fb = context.fb;

    return Container(
      height: _height,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: _margin),
      decoration: BoxDecoration(
        color: fb.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: fb.ink, width: 2),
        boxShadow: [BoxShadow(color: fb.shadow, offset: const Offset(0, 5))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap:
                () => Navigator.pushNamed(
                  context,
                  '/deck',
                  arguments: {"id": data["vaulId"]},
                ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(fb, houses),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        _SasSeal(
                          sas: numField(data, 'sas'),
                          color: tier.color,
                          shadow: tier.shadow,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                height: 46,
                                child: Text(
                                  '${data['name'] ?? ''}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cinzel(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: fb.title,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 34,
                                child:
                                    percentile > 0
                                        ? Align(
                                          alignment: Alignment.centerLeft,
                                          child: _TopBadge(
                                            percent: topPercent(percentile),
                                            color: tier.color,
                                          ),
                                        )
                                        : null,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _footer(fb),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(ForgeTheme fb, List<dynamic> houses) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [fb.hdr, fb.surface]),
        border: Border(bottom: BorderSide(color: fb.ink, width: 2)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: houses.isEmpty ? 0 : 34.0 + 25.0 * (houses.length - 1),
            height: 34,
            child: Stack(
              children: [
                for (var i = 0; i < houses.length; i++)
                  Positioned(
                    left: i * 25.0,
                    child: HouseAvatar(
                      name: '${houses[i]}',
                      size: 34,
                      borderColor: fb.surface,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              formatExpansion('${data['expansion'] ?? ''}'),
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.5,
                color: fb.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _footer(ForgeTheme fb) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      decoration: BoxDecoration(
        color: fb.sunken,
        border: Border(top: BorderSide(color: fb.ink, width: 2)),
      ),
      child: Row(
        children: [
          for (final trait in _footerTraits)
            Expanded(
              child: Column(
                children: [
                  StatIcon(trait, size: 30),
                  const SizedBox(height: 4),
                  Text(
                    numField(data, trait.field).round().toString(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _InsetCircle extends StatelessWidget {
  const _InsetCircle({
    required this.size,
    required this.base,
    required this.shadow,
    required this.offset,
    required this.borderWidth,
    this.child,
  });
  final double size;
  final Color base;
  final Color shadow;
  final Offset offset;
  final double borderWidth;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: context.fb.ink, width: borderWidth),
      ),
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: shadow),
            Positioned(
              left: offset.dx,
              top: offset.dy,
              right: -offset.dx,
              bottom: -offset.dy,
              child: DecoratedBox(
                decoration: BoxDecoration(color: base, shape: BoxShape.circle),
              ),
            ),
            if (child != null) Center(child: child),
          ],
        ),
      ),
    );
  }
}

class _SasSeal extends StatelessWidget {
  const _SasSeal({
    required this.sas,
    required this.color,
    required this.shadow,
  });
  final num sas;
  final Color color;
  final Color shadow;

  @override
  Widget build(BuildContext context) {
    return _InsetCircle(
      size: 78,
      base: color,
      shadow: shadow,
      offset: const Offset(-4, -4),
      borderWidth: 3,
      child: _InsetCircle(
        size: 54,
        base: context.fb.surface,
        shadow: context.fb.shadow,
        offset: const Offset(3, 3),
        borderWidth: 3,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              sas.round().toString(),
              style: GoogleFonts.cinzel(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: const Color(0xFFFFD467),
                height: 1,
              ),
            ),
            Text(
              'SAS',
              style: TextStyle(
                fontSize: 8,
                color: context.fb.subtle,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBadge extends StatelessWidget {
  const _TopBadge({required this.percent, required this.color});
  final int percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.fb.ink, width: 2),
        boxShadow: [
          BoxShadow(color: context.fb.ink, offset: const Offset(0, 3)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            translate('DECK.TOP').toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: context.fb.ink,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '$percent%',
            style: GoogleFonts.cinzel(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: context.fb.ink,
            ),
          ),
        ],
      ),
    );
  }
}
