// flutter/lib/desktop/pages/desktop_keyboard_shortcuts_page.dart
//
// Desktop shell for the Keyboard Shortcuts configuration page. Users land
// here from the General settings tab. The page exposes:
//   * A top-level enable/disable toggle (mirrors the General-tab toggle —
//     same JSON key, same semantics).
//   * A grouped, scrollable list of actions, each with a current binding and
//     edit / clear icons.
//   * An AppBar "Reset to defaults" action with a confirmation dialog.
//
// All edits write back to LocalConfig under [kShortcutLocalConfigKey] in the
// canonical {enabled, bindings:[{action,mods,key}]} shape that the Rust and
// Web matchers consume.
//
// The body — group definitions, JSON I/O, conflict-replace flow,
// recording-dialog round-trip — lives in
// `common/widgets/keyboard_shortcuts/page_body.dart` and is shared with the
// mobile shell at `mobile/pages/mobile_keyboard_shortcuts_page.dart`.

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../common.dart';
import '../../common/widgets/keyboard_shortcuts/page_body.dart';
import '../../models/platform_model.dart';
import '../widgets/sbs_design_system.dart';
import '../widgets/sbs_subpage_header.dart';

class DesktopKeyboardShortcutsPage extends StatefulWidget {
  const DesktopKeyboardShortcutsPage({Key? key}) : super(key: key);

  @override
  State<DesktopKeyboardShortcutsPage> createState() =>
      _DesktopKeyboardShortcutsPageState();
}

class _DesktopKeyboardShortcutsPageState
    extends State<DesktopKeyboardShortcutsPage> {
  final GlobalKey<KeyboardShortcutsPageBodyState> _bodyKey = GlobalKey();

  void _resetToDefaults() {
    _bodyKey.currentState?.resetToDefaultsWithConfirm();
  }

  @override
  Widget build(BuildContext context) {
    final isSbsDesk = bind.mainGetAppNameSync() == 'SBS Desk';
    final body = KeyboardShortcutsPageBody(
      key: _bodyKey,
      compact: true,
      // Desktop's General settings tab already exposes the Enable +
      // Pass-through checkboxes (it's the only entry point to this page),
      // so we hide the duplicates here. Mobile shells keep the default
      // (true) because their entry tile doesn't carry the toggles.
      showMasterToggles: false,
    );
    if (!isSbsDesk) {
      final foregroundColor =
          AppBarTheme.of(context).titleTextStyle?.color ?? Colors.white;
      return Scaffold(
        appBar: AppBar(
          title: Text(translate('Keyboard shortcuts')),
          actions: [
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: foregroundColor),
              onPressed: _resetToDefaults,
              icon: const Icon(Icons.restore),
              label: Text(translate('Reset to defaults')),
            ).marginOnly(right: 12),
          ],
        ),
        body: body,
      );
    }

    final baseTheme = Theme.of(context);
    final sbsTheme = baseTheme.copyWith(
      brightness: Brightness.dark,
      colorScheme: baseTheme.colorScheme.copyWith(
        brightness: Brightness.dark,
        primary: SbsPalette.primary,
        secondary: SbsPalette.accent,
        surface: SbsPalette.surface,
        error: SbsPalette.error,
      ),
      scaffoldBackgroundColor: SbsPalette.background,
      canvasColor: SbsPalette.surface,
      dividerColor: SbsPalette.outline,
      cardTheme: baseTheme.cardTheme.copyWith(color: SbsPalette.card),
      iconTheme: baseTheme.iconTheme.copyWith(color: SbsPalette.secondaryText),
      textTheme: baseTheme.textTheme.apply(
        bodyColor: SbsPalette.text,
        displayColor: SbsPalette.text,
      ),
    );
    return Theme(
      data: sbsTheme,
      child: Scaffold(
        backgroundColor: SbsPalette.background,
        body: Column(children: [
          SbsSubpageHeader(
            title: translate('Keyboard shortcuts'),
            onBack: () => Navigator.of(context).pop(),
            onAction: _resetToDefaults,
            actionLabel: translate('Reset to defaults'),
            actionTooltip: translate('Reset to defaults'),
            actionIcon: Icons.restore_rounded,
          ),
          const Divider(height: 1),
          Expanded(child: body),
        ]),
      ),
    );
  }
}
