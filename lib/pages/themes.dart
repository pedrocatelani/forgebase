import 'package:flutter/material.dart';
import 'package:forgebase/components/forge_card.dart';
import 'package:forgebase/components/star_aember_icon.dart';
import 'package:forgebase/components/sub_page.dart';
import 'package:forgebase/components/theme_preview.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/theme/theme_controller.dart';
import 'package:forgebase/utils/star_aember.dart';
import 'package:forgebase/utils/star_aember_service.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';

String themeName(HouseTheme theme) =>
    translate('THEMES.NAME.${theme.id.toUpperCase()}');

String themeDescription(HouseTheme theme) =>
    translate('THEMES.DESC.${theme.id.toUpperCase()}');

String starAemberErrorKey(Object error) {
  if (error is StarAemberException) {
    switch (error.reason) {
      case 'no-user':
        return 'THEMES.ERROR_NO_USER';
      case 'owned':
        return 'THEMES.ERROR_OWNED';
      case 'insufficient':
        return 'THEMES.ERROR_INSUFFICIENT';
      case 'not-owned':
        return 'THEMES.ERROR_NOT_OWNED';
    }
  }
  return 'THEMES.ERROR_GENERIC';
}

class ThemesPage extends StatefulWidget {
  const ThemesPage({super.key});

  @override
  State<ThemesPage> createState() => _ThemesPageState();
}

class _ThemesPageState extends State<ThemesPage> {
  final _service = StarAemberService();
  StarAemberSummary? _summary;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final summary = await _service.summary();
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _run(
    Future<void> Function() action,
    String successKey,
    HouseTheme theme,
  ) async {
    try {
      await action();
      if (!mounted) return true;
      _snack(translate(successKey, namedArgs: {'name': themeName(theme)}));
      await _load();
      return true;
    } catch (error) {
      if (!mounted) return false;
      _snack(translate(starAemberErrorKey(error)));
      if (error is StarAemberException) await _load();
      return false;
    }
  }

  Future<bool> _use(HouseTheme theme) =>
      _run(() => _service.setTheme(theme), 'THEMES.APPLIED', theme);

  Future<bool> _buy(HouseTheme theme) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: Text(translate('THEMES.CONFIRM_TITLE')),
            content: Text(
              translate(
                'THEMES.CONFIRM_BODY',
                namedArgs: {'name': themeName(theme), 'n': '${theme.price}'},
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(translate('THEMES.CANCEL')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(translate('THEMES.CONFIRM')),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return false;
    return _run(() => _service.buyTheme(theme), 'THEMES.BOUGHT', theme);
  }

  void _openSheet(HouseTheme theme) {
    final summary = _summary;
    if (summary == null) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (_) => _ThemeSheet(
            theme: theme,
            summary: summary,
            onUse: () => _use(theme),
            onBuy: () => _buy(theme),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SubPage(
      title: translate('THEMES.TITLE'),
      child: ValueListenableBuilder<HouseTheme>(
        valueListenable: ThemeController.instance.notifier,
        builder: (context, current, _) => _body(context, current),
      ),
    );
  }

  Widget _body(BuildContext context, HouseTheme current) {
    final fb = context.fb;
    final summary = _summary;
    if (summary == null) {
      if (_loading) return const Center(child: CircularProgressIndicator());
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            Text(
              translate('THEMES.LOAD_ERROR'),
              style: TextStyle(color: fb.muted, fontSize: 16),
            ),
            ElevatedButton(
              onPressed: _load,
              child: Text(translate('THEMES.RETRY')),
            ),
          ],
        ),
      );
    }
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 56, 16, 16),
          sliver: SliverToBoxAdapter(child: _balance(context, summary)),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          sliver: SliverGrid.count(
            crossAxisCount: 2,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 0.82,
            children: [
              for (final theme in HouseTheme.values)
                _ThemeCard(
                  theme: theme,
                  inUse: theme == current,
                  owned: summary.owns(theme),
                  onTap: () => _openSheet(theme),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _balance(BuildContext context, StarAemberSummary summary) {
    final fb = context.fb;
    return ForgeCard(
      child: Row(
        spacing: 12,
        children: [
          const StarAemberIcon(size: 34),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  translate('THEMES.BALANCE'),
                  style: TextStyle(fontSize: 13, color: fb.muted),
                ),
                Text(
                  '${summary.available}',
                  style: GoogleFonts.cinzel(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: fb.secondary,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pushNamed(context, '/star-aember'),
            child: Text(
              translate('THEMES.HOW_TO_EARN'),
              style: TextStyle(color: fb.primary, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.theme,
    required this.inUse,
    required this.owned,
    required this.onTap,
  });

  final HouseTheme theme;
  final bool inUse;
  final bool owned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fb = context.fb;
    return ForgeCard(
      padding: const EdgeInsets.all(8),
      onTap: onTap,
      highlight: inUse ? fb.primary : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Expanded(child: ThemePreview(house: theme)),
          Text(
            themeName(theme),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cinzel(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: fb.title,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: _status(context),
          ),
        ],
      ),
    );
  }

  Widget _status(BuildContext context) {
    final fb = context.fb;
    if (inUse) {
      return Text(
        translate('THEMES.IN_USE'),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: fb.primary,
        ),
      );
    }
    if (owned) {
      return Text(
        translate('THEMES.OWNED'),
        style: TextStyle(fontSize: 13, color: fb.muted),
      );
    }
    return Row(
      spacing: 5,
      children: [
        const StarAemberIcon(size: 14),
        Text(
          '${theme.price}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: fb.secondary,
          ),
        ),
      ],
    );
  }
}

class _ThemeSheet extends StatefulWidget {
  const _ThemeSheet({
    required this.theme,
    required this.summary,
    required this.onUse,
    required this.onBuy,
  });

  final HouseTheme theme;
  final StarAemberSummary summary;
  final Future<bool> Function() onUse;
  final Future<bool> Function() onBuy;

  @override
  State<_ThemeSheet> createState() => _ThemeSheetState();
}

class _ThemeSheetState extends State<_ThemeSheet> {
  bool _busy = false;

  Future<void> _act(Future<bool> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final fb = context.fb;
    final theme = widget.theme;
    final summary = widget.summary;
    final inUse = theme == ThemeController.instance.current;
    final owned = summary.owns(theme);

    String label;
    VoidCallback? onPressed;
    if (inUse) {
      label = translate('THEMES.CURRENT');
    } else if (owned) {
      label = translate('THEMES.USE');
      onPressed = () => _act(widget.onUse);
    } else if (summary.canAfford(theme)) {
      label = translate('THEMES.BUY', namedArgs: {'n': '${theme.price}'});
      onPressed = () => _act(widget.onBuy);
    } else {
      label = translate(
        'THEMES.MISSING',
        namedArgs: {'n': '${theme.price - summary.available}'},
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: fb.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: fb.ink, width: 2),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: fb.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              SizedBox(
                height: 180,
                child: ThemePreview(house: theme, big: true),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      themeName(theme),
                      style: GoogleFonts.cinzel(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: fb.title,
                      ),
                    ),
                  ),
                  if (!theme.isFree)
                    Row(
                      spacing: 5,
                      children: [
                        const StarAemberIcon(size: 16),
                        Text(
                          '${theme.price}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: fb.secondary,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              Text(
                themeDescription(theme),
                style: TextStyle(fontSize: 15, color: fb.muted, height: 1.4),
              ),
              ElevatedButton(
                onPressed: _busy ? null : onPressed,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 54),
                  backgroundColor: fb.primary,
                  foregroundColor: fb.onPrimary,
                  disabledBackgroundColor: fb.btn,
                  disabledForegroundColor: fb.muted,
                ),
                child:
                    _busy
                        ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                        : Text(
                          label,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
