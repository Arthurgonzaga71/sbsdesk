import 'package:flutter/material.dart';

import 'sbs_design_system.dart';

/// A real SBS device entry for the optional grid view.
class SbsDeviceCard extends StatelessWidget {
  const SbsDeviceCard({
    super.key,
    required this.name,
    required this.id,
    required this.platform,
    required this.online,
    required this.onConnect,
    required this.actions,
  });

  final String name;
  final String id;
  final String platform;
  final bool online;
  final VoidCallback onConnect;
  final Widget actions;

  @override
  Widget build(BuildContext context) => SbsCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Icon(
                platform.toLowerCase().contains('windows')
                    ? Icons.desktop_windows_rounded
                    : Icons.devices_rounded,
                color: SbsPalette.accent,
                size: 18,
              ),
              const Spacer(),
              SbsStatusPill(
                label: online ? 'Online' : 'Sem presença',
                color: online ? SbsPalette.success : SbsPalette.secondaryText,
              ),
            ]),
            const SizedBox(height: 10),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: SbsPalette.text,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              id,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: SbsPalette.secondaryText,
                fontSize: 10,
              ),
            ),
            if (platform.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                platform,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: SbsPalette.secondaryText,
                  fontSize: 9,
                ),
              ),
            ],
            const Spacer(),
            Row(children: [
              Expanded(
                child: SizedBox(
                  height: 34,
                  child: OutlinedButton.icon(
                    onPressed: onConnect,
                    icon: const Icon(Icons.link_rounded, size: 15),
                    label: const Text('Conectar',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SbsPalette.text,
                      side: const BorderSide(color: SbsPalette.outline),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              actions,
            ]),
          ],
        ),
      );
}
