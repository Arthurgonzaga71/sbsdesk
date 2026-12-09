import 'package:flutter/widgets.dart';

class SbsCompactScope extends InheritedWidget {
  const SbsCompactScope({super.key, required super.child, this.statusFilter = 0});
  final int statusFilter;

  static bool isActive(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SbsCompactScope>() != null;
  static int statusOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SbsCompactScope>()?.statusFilter ?? 0;

  @override
  bool updateShouldNotify(SbsCompactScope oldWidget) => statusFilter != oldWidget.statusFilter;
}
