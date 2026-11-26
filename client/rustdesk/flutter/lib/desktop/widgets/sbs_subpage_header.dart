import 'package:flutter/material.dart';

import '../utils/sbs_window_drag_area.dart';
import 'sbs_design_system.dart';

class SbsSubpageHeader extends StatelessWidget {
  const SbsSubpageHeader({
    super.key,
    required this.title,
    required this.onBack,
    required this.onAction,
    required this.actionLabel,
    required this.actionTooltip,
    required this.actionIcon,
  });

  final String title;
  final VoidCallback onBack;
  final VoidCallback onAction;
  final String actionLabel;
  final String actionTooltip;
  final IconData actionIcon;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 620;
    return Container(
      height: 58,
      color: SbsPalette.surface,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(children: [
        IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        Expanded(
          child: SbsWindowDragArea(
            child: SizedBox.expand(
              child: Row(children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: SbsPalette.text,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.drag_indicator_rounded,
                      size: 18, color: SbsPalette.secondaryText),
                ),
              ]),
            ),
          ),
        ),
        if (compact)
          IconButton(
            tooltip: actionTooltip,
            onPressed: onAction,
            icon: Icon(actionIcon),
          )
        else
          TextButton.icon(
            onPressed: onAction,
            icon: Icon(actionIcon),
            label: Text(actionLabel),
          ),
      ]),
    );
  }
}
