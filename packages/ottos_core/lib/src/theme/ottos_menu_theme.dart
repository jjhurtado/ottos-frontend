import 'package:flutter/material.dart';

import 'ottos_colors.dart';

/// How the menus of `OttosDropdown` differ between the app and the panel
/// (REQ-027); the shape is the same in every menu of both.
class OttosMenuTheme extends ThemeExtension<OttosMenuTheme> {
  /// The app: options big enough for a finger, and the field itself is the
  /// search box, so the menu keeps its room above the phone's keyboard.
  const OttosMenuTheme() : optionHeight = 48, searchInField = true;

  /// The panel: tighter options, and the search box is the menu's first row.
  const OttosMenuTheme.panel() : optionHeight = 44, searchInField = false;

  final double optionHeight;
  final bool searchInField;

  static OttosMenuTheme of(BuildContext context) =>
      Theme.of(context).extension<OttosMenuTheme>() ?? const OttosMenuTheme();

  static final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
    side: const BorderSide(color: OttosColors.menuBorder),
  );
  static const shadowColor = Color(0x66040A30);
  static const elevation = 8.0;

  @override
  OttosMenuTheme copyWith() => this;

  @override
  OttosMenuTheme lerp(OttosMenuTheme? other, double t) => t < 0.5 ? this : other ?? this;
}

/// The surface of a menu drawn by hand: the options of a dropdown or of an
/// autocomplete. The menus of Flutter take the same look from the theme.
class OttosMenuSurface extends StatelessWidget {
  const OttosMenuSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    surfaceTintColor: Colors.transparent,
    elevation: OttosMenuTheme.elevation,
    shadowColor: OttosMenuTheme.shadowColor,
    shape: OttosMenuTheme.shape,
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}
