import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:forgebase/components/profile_header.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/tournaments.dart';
import 'package:google_fonts/google_fonts.dart';

class TColors {
  static const primary = Color(0xFFB692F6);
  static const gold = Color(0xFFFFC23D);
  static const muted = Color(0xFFC4BFD6);
  static const field = Color(0xFF25232D);
  static const chip = Color(0xFF39364B);
  static const bg = Color(0xFF1C1B22);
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

TextStyle titleStyle([double size = 16]) => GoogleFonts.cinzel(
  fontSize: size,
  fontWeight: FontWeight.bold,
  color: DeckColors.textTitle,
);

class TCard extends StatelessWidget {
  const TCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color = DeckColors.surface,
    this.borderColor = DeckColors.ink,
    this.shadow = true,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final bool shadow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: borderColor, width: 2),
      boxShadow:
          shadow
              ? const [
                BoxShadow(color: Color(0xFF15121C), offset: Offset(0, 5)),
              ]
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
    this.background = const Color(0xFF25232D),
    this.foreground = const Color(0xFFD9D7E3),
    this.border,
  });

  final String text;
  final Color background;
  final Color foreground;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
        border: border == null ? null : Border.all(color: border!),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: foreground,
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
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: TColors.muted,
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
    final enabled = onPressed != null && !loading;
    final Color background =
        danger
            ? Colors.transparent
            : primary
            ? TColors.primary
            : TColors.chip;
    final Color foreground =
        danger
            ? TColors.red
            : primary
            ? TColors.bg
            : DeckColors.textPrimary;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow:
            primary && !danger && enabled
                ? const [
                  BoxShadow(color: Color(0xFF5A3BA8), offset: Offset(0, 4)),
                ]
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
          disabledBackgroundColor: const Color(0xFF39364B),
          disabledForegroundColor: TColors.muted.withValues(alpha: 0.6),
          disabledIconColor: TColors.muted.withValues(alpha: 0.6),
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
    this.color = TColors.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: color,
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
              color: i < count ? TColors.gold : const Color(0xFF4A4660),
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
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: DeckColors.surfaceSunken,
          border: Border.all(color: tier.color, width: 3),
        ),
        child: Text(
          sas.round().toString(),
          style: GoogleFonts.cinzel(
            fontSize: size * 0.34,
            fontWeight: FontWeight.bold,
            color: DeckColors.textTitle,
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

InputDecoration tFieldDecoration({
  String? hint,
  String? prefix,
  Widget? suffix,
}) {
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color),
  );
  return InputDecoration(
    hintText: hint,
    prefixText: prefix,
    suffixIcon: suffix,
    filled: true,
    fillColor: TColors.field,
    counterText: '',
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    enabledBorder: border(const Color(0xFF4A4660)),
    focusedBorder: border(TColors.primary),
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
    return TCard(
      shadow: false,
      borderColor: value ? TColors.primary : DeckColors.ink,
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
                    style: const TextStyle(fontSize: 13, color: TColors.muted),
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
          backgroundColor: TColors.chip,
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
        Text('$value', style: titleStyle(28)),
        button(Icons.add, increaseLabel, value < max, 1),
      ],
    );
  }
}
