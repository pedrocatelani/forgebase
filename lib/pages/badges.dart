import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/components/badge_icon.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/badges.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';

class BadgesPage extends StatefulWidget {
  const BadgesPage({super.key});

  @override
  State<BadgesPage> createState() => _BadgesPageState();
}

class _BadgesPageState extends State<BadgesPage> {
  static const _accent = Color(0xFFB692F6);
  static const _muted = Color(0xFFC4BFD6);

  final FirebaseColletion database = FirebaseColletion();
  StreamSubscription<PublicProfile?>? _profileSub;
  bool _initialized = false;
  bool _saving = false;
  String _uid = '';
  String _name = '';
  BadgeStats _stats = const BadgeStats(deckCount: 0, sasTop5: 0);
  ForgeBadge _selected = ForgeBadge.decks;
  ForgeBadge? _featured;

  bool get _isOwner =>
      _uid.isNotEmpty && _uid == FirebaseAuth.instance.currentUser?.uid;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    final map = args is Map ? args : const {};
    int number(Object? value) => value is num ? value.toInt() : 0;
    _uid = '${map['uid'] ?? ''}';
    _name = '${map['name'] ?? ''}';
    _stats = BadgeStats(
      deckCount: number(map['deckCount']),
      sasTop5: number(map['sasTop5']),
      tournamentPoints: number(map['tournamentPoints']),
    );
    _featured = ForgeBadge.fromId('${map['featured'] ?? ''}');
    _selected = _featured ?? ForgeBadge.decks;

    if (_isOwner) {
      _profileSub = database.profileStream(_uid).listen((profile) {
        if (!mounted) return;
        setState(() => _featured = featuredBadge(_stats, profile?.featuredId));
      }, onError: (_) {});
    }
  }

  @override
  void dispose() {
    _profileSub?.cancel();
    super.dispose();
  }

  Future<void> _expose() async {
    if (_saving) return;
    final badge = _selected;
    setState(() => _saving = true);
    try {
      await database.setFeaturedBadge(badge.id);
      if (!mounted) return;
      setState(() => _featured = featuredBadge(_stats, badge.id));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text(translate('BADGES.EXPOSE_ERROR'))),
          );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final badge = _selected;
    final tier = _stats.tier(badge);

    return Scaffold(
      body: Stack(
        children: [
          const CustomBackground(),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                spacing: 18,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _titleBar(),
                  _selector(),
                  _hero(badge, tier),
                  if (badge.active) _progress(badge, tier) else _comingSoon(),
                  _stages(badge, tier),
                  if (_isOwner) _exposeButton(badge, tier),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _titleBar() {
    return Row(
      spacing: 8,
      children: [
        IconButton(
          tooltip: translate('COMMON.BACK'),
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.maybePop(context),
        ),
        Expanded(
          child: Text(
            _isOwner
                ? translate('BADGES.TITLE_MINE')
                : translate('BADGES.TITLE_OTHER', namedArgs: {'name': _name}),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cinzel(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: DeckColors.textTitle,
            ),
          ),
        ),
      ],
    );
  }

  Widget _selector() {
    return Row(
      spacing: 4,
      children: [
        for (final badge in ForgeBadge.values)
          Expanded(child: _selectorItem(badge)),
      ],
    );
  }

  Widget _selectorItem(ForgeBadge badge) {
    final selected = badge == _selected;
    final tier = _stats.tier(badge);
    return Semantics(
      button: true,
      selected: selected,
      label: badgeLabel(badge, tier),
      excludeSemantics: true,
      onTap: () => setState(() => _selected = badge),
      child: Material(
        color: selected ? const Color(0xFF39364B) : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? _accent : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onTap: () => setState(() => _selected = badge),
          child: SizedBox(
            height: 62,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: BadgeIcon(badge: badge, tier: tier, decorative: true),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _hero(ForgeBadge badge, BadgeTier tier) {
    return Column(
      spacing: 6,
      children: [
        BadgeIcon(badge: badge, tier: tier, width: 190),
        Text(
          translate(badge.nameKey),
          textAlign: TextAlign.center,
          style: GoogleFonts.cinzel(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: DeckColors.textTitle,
          ),
        ),
        Text(
          translate(tier.labelKey),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: tier.color,
          ),
        ),
        Text(
          translate(badge.descriptionKey),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, height: 1.4, color: _muted),
        ),
      ],
    );
  }

  Widget _progress(ForgeBadge badge, BadgeTier tier) {
    final missing = _stats.missing(badge);
    final value = _stats.value(badge);
    final valueText = translate(
      badge == ForgeBadge.decks ? 'BADGES.VALUE_DECKS' : 'BADGES.VALUE_SAS',
      namedArgs: {'count': '$value'},
    );
    final goalText =
        missing == null
            ? translate('BADGES.MAX_STAGE')
            : translate(
              'BADGES.MISSING',
              namedArgs: {
                'count': '$missing',
                'tier': translate(BadgeTier.values[tier.index + 1].labelKey),
              },
            );

    return Column(
      spacing: 8,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text(
              valueText,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            Expanded(
              child: Text(
                goalText,
                textAlign: TextAlign.end,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, color: _muted),
              ),
            ),
          ],
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Container(
            height: 12,
            color: const Color(0xFF15121C),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: _stats.progress(badge),
              child: Container(color: tier.color),
            ),
          ),
        ),
      ],
    );
  }

  Widget _comingSoon() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: DeckColors.surfaceSunken,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 8,
        children: [
          const Icon(Icons.lock_outline, size: 18, color: _muted),
          Flexible(
            child: Text(
              translate('BADGES.COMING_SOON'),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: _muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stages(ForgeBadge badge, BadgeTier current) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
      decoration: BoxDecoration(
        color: DeckColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: DeckColors.ink, width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0xFF15121C), offset: Offset(0, 5)),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final stage in BadgeTier.values)
            Expanded(child: _stage(badge, stage, stage.index <= current.index)),
        ],
      ),
    );
  }

  Widget _stage(ForgeBadge badge, BadgeTier stage, bool reached) {
    final String threshold;
    if (stage == BadgeTier.chained) {
      threshold = translate('BADGES.STAGE_START');
    } else if (stage.index <= badge.thresholds.length) {
      threshold = '${badge.thresholds[stage.index - 1]}';
    } else {
      threshold = translate('BADGES.TBD');
    }

    return Column(
      spacing: 3,
      children: [
        BadgeIcon(
          badge: badge,
          tier: stage,
          width: 60,
          opacity: reached ? 1 : 0.5,
          decorative: true,
        ),
        Text(
          translate(stage.labelKey),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
        Text(
          threshold,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, color: _muted),
        ),
      ],
    );
  }

  Widget _exposeButton(ForgeBadge badge, BadgeTier tier) {
    final exposed = _featured == badge;
    final locked = !tier.achieved;
    final highlighted = exposed || !locked;
    final label =
        exposed
            ? 'BADGES.EXPOSED'
            : locked
            ? 'BADGES.EXPOSE_LOCKED'
            : 'BADGES.EXPOSE';

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: ElevatedButton(
        onPressed: (exposed || locked || _saving) ? null : _expose,
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(double.infinity, 52),
          backgroundColor: _accent,
          foregroundColor: const Color(0xFF1C1B22),
          disabledBackgroundColor:
              highlighted ? const Color(0xFF39364B) : DeckColors.surface,
          disabledForegroundColor:
              highlighted ? DeckColors.textPrimary : DeckColors.textMuted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: highlighted ? _accent : const Color(0xFF3E3A4E),
              width: 1.5,
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            if (_saving)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Icon(
                exposed
                    ? Icons.check
                    : locked
                    ? Icons.lock_outline
                    : Icons.push_pin_outlined,
                size: 18,
              ),
            Flexible(
              child: Text(
                translate(label),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
