/// The debug-build-only rows at the bottom of Settings. Never built in release
/// (the caller checks `kDebugMode`).
library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../gallery/design_gallery.dart';
import '../kit/kit.dart';
import '../ledger/ledger_screen.dart';
import '../simulator/notification_simulator_screen.dart';

class DeveloperToolsGroup extends StatelessWidget {
  const DeveloperToolsGroup({super.key});

  @override
  Widget build(BuildContext context) {
    const chevron = Icon(LucideIcons.chevronRight, size: 18, color: AppColors.textTertiary);
    void open(Widget page) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const GroupLabel('Developer tools (debug build only)'),
        ListGroup(
          children: [
            ListRow(
              title: 'Design gallery',
              subtitle: 'Every Figma frame with sample data',
              trailing: chevron,
              onTap: () => open(const DesignGallery()),
            ),
            ListRow(
              title: 'Notification simulator',
              subtitle: 'Post test payment notifications',
              trailing: chevron,
              onTap: () => open(const NotificationSimulatorScreen()),
            ),
            ListRow(
              title: 'Raw ledger',
              subtitle: 'Unstyled ledger inspector',
              trailing: chevron,
              onTap: () => open(const LedgerScreen()),
            ),
          ],
        ),
      ],
    );
  }
}
