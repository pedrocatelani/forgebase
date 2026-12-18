import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/components/profile_header.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/tournaments.dart';
import 'package:google_fonts/google_fonts.dart';

class TColors {
  static const gold = Color(0xFFFFC23D);
  static const green = Color(0xFF8EE07E);
  static const red = Color(0xFFFF8A73);
}

void showTournamentSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<T?> runGuarded<T>(
  BuildContext context,
  Future<T> Function() action,
) async {
  try {
    return await action();
  } catch (error) {
    if (context.mounted) {
      showTournamentSnack(context, tournamentError(error));
    }
    return null;
  }
}

TextStyle titleStyle([double size = 16, Color? color]) =>
    GoogleFonts.cinzel(
      fontSize: size,
      fontWeight: FontWeight.bold,
      color: color,
    );

class TCard extends StatelessWidget {
  const TCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color,
    this.borderColor,
    this.shadow = true,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final bool shadow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fb = context.fb;
    final decoration = BoxDecoration(
      color: color ?? fb.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: borderColor ?? fb.ink, width: 2),
      boxShadow:
          shadow
              ? [BoxShadow(color: fb.shadow, offset: const Offset(0, 5))]
              : null,
    );
    final content = Padding(padding: padding, child: child);
    if (onTap == null) {
      return Container(decoration: decoration, child: content);
    }
    return Container(
      decoration: decoration,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: content,
        ),
      ),
    );
  }
}

class TPill extends StatelessWidget {
  const TPill(
    this.text, {
    super.key,
    this.background,
    this.foreground,
    this.border,
  });

  final String text;
  final Color? background;
  final Color? foreground;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    final fb = context.fb;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background ?? fb.sunken,
        borderRadius: BorderRadius.circular(10),
        border: border == null ? null : Border.all(color: border!),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: foreground ?? fb.text,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class TSectionTitle extends StatelessWidget {
  const TSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: context.fb.muted,
        ),
      ),
    );
  }
}

class TButton extends StatelessWidget {
  const TButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.primary = true,
    this.loading = false,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool primary;
  final bool loading;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final fb = context.fb;
    final enabled = onPressed != null && !loading;
    final Color background =
        danger
            ? Colors.transparent
            : primary
            ? fb.primary
            : fb.btn;
    final Color foreground =
        danger
            ? TColors.red
            : primary
            ? fb.onPrimary
            : fb.text;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow:
            primary && !danger && enabled
                ? [BoxShadow(color: fb.ring[2], offset: const Offset(0, 4))]
                : null,
      ),
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(0, 52),
          backgroundColor: background,
          foregroundColor: foreground,
          iconColor: foreground,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          disabledBackgroundColor: fb.btn,
          disabledForegroundColor: fb.muted.withValues(alpha: 0.6),
          disabledIconColor: fb.muted.withValues(alpha: 0.6),
          elevation: 0,
          side: danger ? const BorderSide(color: TColors.red) : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            if (loading)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else if (icon != null)
              Icon(icon, size: 18),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TLinkButton extends StatelessWidget {
  const TLinkButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: color ?? context.fb.primary,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          if (icon != null) Icon(icon, size: 16),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                decoration: TextDecoration.underline,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TBackButton extends StatelessWidget {
  const TBackButton({super.key, required this.tooltip});

  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      icon: const Icon(Icons.arrow_back),
      onPressed: () => Navigator.maybePop(context),
    );
  }
}

class TKeys extends StatelessWidget {
  const TKeys(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Icon(
              Icons.vpn_key,
              size: 12,
              color: i < count ? TColors.gold : context.fb.divider,
            ),
        ],
      ),
    );
  }
}

class TPlayerAvatar extends StatelessWidget {
  const TPlayerAvatar({
    super.key,
    required this.player,
    this.size = 36,
    this.image,
  });

  final TournamentPlayer? player;
  final double size;
  final Uint8List? image;

  @override
  Widget build(BuildContext context) {
    return ProfileAvatar(name: player?.name ?? '?', image: image, size: size);
  }
}

class SasMedallion extends StatelessWidget {
  const SasMedallion({super.key, required this.sas, this.size = 40});

  final num sas;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tier = sasTier(sas);
    final fb = context.fb;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: fb.sunken,
          border: Border.all(color: tier.color, width: 3),
        ),
        child: Text(
          sas.round().toString(),
          style: GoogleFonts.cinzel(
            fontSize: size * 0.34,
            fontWeight: FontWeight.bold,
            color: fb.title,
          ),
        ),
      ),
    );
  }
}

String formatMoney(num value) {
  final text =
      value == value.roundToDouble()
          ? value.toInt().toString()
          : value.toStringAsFixed(2);
  return 'R\$ ${text.replaceAll('.', ',')}';
}

String formatShortDate(BuildContext context, DateTime date) {
  final locale = Localizations.localeOf(context).languageCode;
  final months = {
    'pt': [
      'jan',
      'fev',
      'mar',
      'abr',
      'mai',
      'jun',
      'jul',
      'ago',
      'set',
      'out',
      'nov',
      'dez',
    ],
    'es': [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ],
    'en': [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ],
  };
  final list = months[locale] ?? months['en']!;
  final time =
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  final day =
      locale == 'en'
          ? '${list[date.month - 1]} ${date.day}'
          : '${date.day} ${list[date.month - 1]}';
  return '$day, $time';
}

InputDecoration tFieldDecoration(
  BuildContext context, {
  String? hint,
  String? prefix,
  Widget? suffix,
}) {
  final fb = context.fb;
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color),
  );
  return InputDecoration(
    hintText: hint,
    prefixText: prefix,
    suffixIcon: suffix,
    filled: true,
    fillColor: fb.sunken,
    counterText: '',
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    enabledBorder: border(fb.divider),
    focusedBorder: border(fb.primary),
    errorBorder: border(TColors.red),
    focusedErrorBorder: border(TColors.red),
  );
}

class TSwitchCard extends StatelessWidget {
  const TSwitchCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final fb = context.fb;
    return TCard(
      shadow: false,
      borderColor: value ? fb.primary : fb.ink,
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      child: MergeSemantics(
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 13, color: fb.muted),
                  ),
                ],
              ),
            ),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

class TStepper extends StatelessWidget {
  const TStepper({
    super.key,
    required this.value,
    required this.onChanged,
    required this.decreaseLabel,
    required this.increaseLabel,
    this.min = 1,
    this.max = 9,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final String decreaseLabel;
  final String increaseLabel;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, String label, bool enabled, int delta) {
      return IconButton(
        tooltip: label,
        style: IconButton.styleFrom(
          backgroundColor: context.fb.btn,
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: Icon(icon),
        onPressed: enabled ? () => onChanged(value + delta) : null,
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 14,
      children: [
        button(Icons.remove, decreaseLabel, value > min, -1),
        Text('$value', style: titleStyle(28, context.fb.title)),
        button(Icons.add, increaseLabel, value < max, 1),
      ],
    );
  }
}
