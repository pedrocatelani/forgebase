import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:forgebase/utils/translate.dart';

enum NavTab {
  home,
  tournaments,
  user,
  settings;

  String get route => '/$name';
}

class ForgebaseCrystalNavigationBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const ForgebaseCrystalNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const _unselected = Color(0xFF8A50EE);
  static const _selected = Color(0xFFB692F6);

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_outlined, translate('NAV.HOME')),
      (Icons.emoji_events_outlined, translate('NAV.TOURNAMENTS')),
      (Icons.person_outline, translate('NAV.USER')),
      (Icons.settings_outlined, translate('NAV.SETTINGS')),
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Container(
              height: 64,
              color: const Color(0xFF494848).withValues(alpha: 0.85),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (var i = 0; i < items.length; i++)
                    _NavItem(
                      icon: items[i].$1,
                      label: items[i].$2,
                      selected: i == currentIndex,
                      onTap: () => onTap(i),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Tooltip(
        message: label,
        child: InkResponse(
          onTap: onTap,
          radius: 28,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color:
                      selected
                          ? const Color(0xFF8A50EE).withValues(alpha: 0.25)
                          : Colors.transparent,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Icon(
                  icon,
                  size: 26,
                  color:
                      selected
                          ? ForgebaseCrystalNavigationBar._selected
                          : ForgebaseCrystalNavigationBar._unselected,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
