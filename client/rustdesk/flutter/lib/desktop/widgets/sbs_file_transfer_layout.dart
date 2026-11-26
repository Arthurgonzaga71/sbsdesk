import 'package:flutter/material.dart';

import 'sbs_design_system.dart';

/// Keeps the two file browsers and transfer queue usable as the window shrinks.
class SbsFileTransferLayout extends StatefulWidget {
  const SbsFileTransferLayout({
    super.key,
    this.localFiles,
    required this.remoteFiles,
    required this.transfers,
    this.compactBreakpoint = 900,
  });

  final Widget? localFiles;
  final Widget remoteFiles;
  final Widget transfers;
  final double compactBreakpoint;

  @override
  State<SbsFileTransferLayout> createState() => _SbsFileTransferLayoutState();
}

class _SbsFileTransferLayoutState extends State<SbsFileTransferLayout> {
  int _selectedPane = 0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final panes = <({String label, IconData icon, Widget child})>[
            if (widget.localFiles != null)
              (
                label: 'Este computador',
                icon: Icons.computer_rounded,
                child: widget.localFiles!,
              ),
            (
              label: 'Remoto',
              icon: Icons.desktop_windows_rounded,
              child: widget.remoteFiles,
            ),
            (
              label: 'Transferências',
              icon: Icons.swap_horiz_rounded,
              child: widget.transfers,
            ),
          ];
          if (constraints.maxWidth >= widget.compactBreakpoint) {
            return Row(children: [
              if (widget.localFiles != null)
                Expanded(flex: 3, child: widget.localFiles!),
              Expanded(flex: 3, child: widget.remoteFiles),
              Expanded(flex: 2, child: widget.transfers),
            ]);
          }
          return Column(children: [
            _paneSelector(panes),
            Expanded(
              child: IndexedStack(
                  index: _selectedPane,
                  children: panes.map((pane) => pane.child).toList()),
            ),
          ]);
        },
      );

  Widget _paneSelector(
          List<({String label, IconData icon, Widget child})> panes) =>
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        child: Row(
          children: [
            for (var index = 0; index < panes.length; index++) ...[
              if (index > 0) const SizedBox(width: 8),
              _paneChip(index, panes[index].label, panes[index].icon),
            ],
          ],
        ),
      );

  Widget _paneChip(int index, String label, IconData icon) {
    final selected = _selectedPane == index;
    return ChoiceChip(
      avatar: Icon(icon,
          size: 15,
          color: selected ? SbsPalette.text : SbsPalette.secondaryText),
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => setState(() => _selectedPane = index),
      backgroundColor: SbsPalette.surface,
      selectedColor: SbsPalette.primary,
      labelStyle: TextStyle(
        color: selected ? SbsPalette.text : SbsPalette.secondaryText,
        fontSize: 11,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
      ),
      side:
          BorderSide(color: selected ? SbsPalette.accent : SbsPalette.outline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
  }
}
