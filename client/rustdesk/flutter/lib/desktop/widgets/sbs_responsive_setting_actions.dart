import 'package:flutter/material.dart';

/// Keeps a setting and its secondary action usable in narrow settings panes.
class SbsResponsiveSettingActions extends StatelessWidget {
  const SbsResponsiveSettingActions({
    super.key,
    required this.setting,
    required this.action,
    this.breakpoint = 520,
  });

  final Widget setting;
  final Widget action;
  final double breakpoint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < breakpoint) {
        return Column(
          key: const ValueKey('sbs-setting-actions-stacked'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            setting,
            Padding(
              padding: const EdgeInsets.only(left: 48, top: 4),
              child: Align(alignment: Alignment.centerLeft, child: action),
            ),
          ],
        );
      }

      return Row(
        key: const ValueKey('sbs-setting-actions-inline'),
        children: [
          Expanded(child: setting),
          const SizedBox(width: 8),
          action,
        ],
      );
    });
  }
}
