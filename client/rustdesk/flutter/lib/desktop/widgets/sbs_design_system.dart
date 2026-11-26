import 'package:flutter/material.dart';

/// Visual tokens and small building blocks used by SBS Desk surfaces.
abstract final class SbsPalette {
  static const background = Color(0xFFC62828);
  static const surface = Color(0xFFC62828);
  static const card = Color(0xFFB71C1C);
  static const primary = Color(0xFFFEFEFD);
  static const accent = Color(0xFFFEFEFD);
  static const text = Color(0xFFFEFEFD);
  static const secondaryText = Color(0xFFFFE4E4);
  static const success = Color(0xFFFEFEFD);
  static const warning = Color(0xFFFEFEFD);
  static const error = Color(0xFFFEFEFD);
  static const outline = Color(0xFFF39A9A);

  static ThemeData get theme {
    final scheme = const ColorScheme.light(
      primary: primary,
      onPrimary: Color(0xFFC62828),
      secondary: primary,
      onSecondary: Color(0xFFC62828),
      error: Color(0xFFFEFEFD),
      onError: Color(0xFFC62828),
      background: background,
      onBackground: text,
      surface: Color(0xFFB71C1C),
      onSurface: text,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      primaryColor: primary,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      cardColor: card,
      dividerColor: outline,
      textTheme: ThemeData.light().textTheme.apply(
            bodyColor: text,
            displayColor: text,
          ),
      iconTheme: const IconThemeData(color: primary),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: const TextStyle(color: secondaryText),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
      ),
    );
  }
}

class SbsBrandLogo extends StatelessWidget {
  const SbsBrandLogo({
    super.key,
    this.width = 42,
    this.height = 34,
  });

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: 'Grupo SBS',
        child: Image.asset(
          'assets/sbs_grupo_logo.png',
          width: width,
          height: height,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      );
}

abstract final class SbsSpace {
  static const x1 = 4.0;
  static const x2 = 8.0;
  static const x3 = 12.0;
  static const x4 = 16.0;
  static const x5 = 20.0;
  static const x6 = 24.0;
}

class SbsCard extends StatelessWidget {
  const SbsCard({super.key, required this.child, this.padding, this.margin});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) => Container(
        margin: margin,
        padding: padding ?? const EdgeInsets.all(SbsSpace.x4),
        decoration: BoxDecoration(
          color: SbsPalette.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: SbsPalette.outline),
        ),
        child: child,
      );
}

class SbsStatusPill extends StatelessWidget {
  const SbsStatusPill({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(.35)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      );
}

class SbsSectionHeading extends StatelessWidget {
  const SbsSectionHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: SbsPalette.text,
                        fontSize: 22,
                        fontWeight: FontWeight.w700)),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!,
                      style: const TextStyle(
                          color: SbsPalette.secondaryText, fontSize: 12)),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      );
}

/// Constrains SBS settings cards to the width actually available in a tab.
///
/// Settings content is also shown in resizable windows and at high DPI, so the
/// old fixed card width could exceed the page even though the tab navigation
/// itself had already adapted to narrow layouts.
class SbsResponsiveSettingCard extends StatelessWidget {
  const SbsResponsiveSettingCard({
    super.key,
    required this.child,
    this.maxWidth = 600,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite
              ? constraints.maxWidth.clamp(0.0, maxWidth).toDouble()
              : maxWidth;
          return Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: width, child: child),
          );
        },
      );
}

/// Identifies the remote endpoint in the SBS session toolbar.
class SbsRemoteSessionIdentity extends StatelessWidget {
  const SbsRemoteSessionIdentity({
    super.key,
    required this.remoteId,
    required this.isHorizontal,
  });

  final String remoteId;
  final bool isHorizontal;

  @override
  Widget build(BuildContext context) {
    if (!isHorizontal) {
      return Tooltip(
        message: 'Remote session: ' + remoteId,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Image.asset(
              'assets/sbs_grupo_logo.png',
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
    }
    return Tooltip(
      message: 'Remote session: ' + remoteId,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 190),
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: SbsPalette.card,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: SbsPalette.outline),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const SbsBrandLogo(width: 27, height: 25),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SBS DESK | REMOTE SESSION',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: SbsPalette.secondaryText,
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .5,
                  ),
                ),
                Text(
                  'ID ' + remoteId,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: SbsPalette.text,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}
