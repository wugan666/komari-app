import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../state/instances.dart';
import 'audit_log_page.dart';
import 'notification_settings_page.dart';
import 'offline_alerts_page.dart';
import 'push_devices_page.dart';
import 'sessions_page.dart';

export 'offline_alerts_page.dart' show OfflineAlertTile, editOfflineAlert, showOfflineAlertDialog;

/// Settings section with the panel-wide admin pages: offline alerts, notification settings, push
/// devices, sessions and the audit log. Builds nothing unless the current panel is signed in as admin.
class PanelAdminSection extends ConsumerWidget {
  const PanelAdminSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final client = ref.watch(clientProvider);
    if (client == null || !client.isAdmin) return const SizedBox.shrink();
    return generateSection(
      title: l10n.panelAdminTitle,
      footer: l10n.panelAdminFooter(client.instance.displayName),
      items: [
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.wifiOff),
          title: Text(l10n.panelOfflineAlerts),
          widget: const OfflineAlertsPage(),
        ),
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.status),
          title: Text(l10n.panelNotifications),
          widget: const NotificationSettingsPage(),
        ),
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.devices),
          title: Text(l10n.panelPushDevices),
          widget: const PushDevicesPage(),
        ),
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.account),
          title: Text(l10n.panelSessions),
          widget: const SessionsPage(),
        ),
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.logs),
          title: Text(l10n.panelAuditLog),
          widget: const AuditLogPage(),
        ),
      ],
    );
  }
}
