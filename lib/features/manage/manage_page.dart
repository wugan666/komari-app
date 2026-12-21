import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/komari_client.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../app/navigation.dart';
import '../../models/instance.dart';
import '../../models/node.dart';
import '../../state/instances.dart';
import '../../state/nodes.dart';
import '../../util/json.dart';
import '../../widgets/dialogs.dart';
import '../exec/exec_page.dart';
import '../files/files_page.dart';
import '../return_route/return_route_page.dart';
import '../ssh/ssh_terminal_page.dart';
import '../terminal/terminal_page.dart';
import '../traffic/traffic_page.dart';
import 'clients_page.dart';
import 'node_picker_page.dart';
import 'ping_tasks_page.dart';
import '../../widgets/value_text.dart';

/// 管理 tab 首页：节点管理、批量命令、延迟监测，按节点打开的工具，以及面板信息。
class ManagePage extends ConsumerStatefulWidget {
  const ManagePage({super.key});

  @override
  ConsumerState<ManagePage> createState() => _ManagePageState();
}

class _ManagePageState extends ConsumerState<ManagePage> {
  KomariClient? _versionClient;
  Future<Map<String, dynamic>>? _version;

  Future<Map<String, dynamic>> _versionOf(KomariClient client) {
    if (!identical(client, _versionClient) || _version == null) {
      _versionClient = client;
      _version = client.call('common:getVersion').then(asMap);
    }
    return _version!;
  }

  String _authLabel(AuthMode mode) {
    final l10n = context.l10n;
    return switch (mode) {
      AuthMode.password => l10n.manageAuthPassword,
      AuthMode.apiKey => l10n.manageAuthApiKey,
      AuthMode.guest => l10n.manageAuthGuest,
    };
  }

  Widget _tool(Glyph glyph, String title, Widget Function(Node) builder) => ListItem(
        leading: GlyphIcon(glyph),
        title: Text(title),
        trailing: const GlyphIcon(AppGlyphs.chevronForward),
        onTap: () => pushPage(context, NodePickerPage(title: title, builder: builder)),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final client = ref.watch(clientProvider);
    final nodes = ref.watch(nodesProvider);
    final isAdmin = client?.isAdmin ?? false;
    final instance = client?.instance;
    return Scaffold(
      title: l10n.navManage,
      body: SectionsView(children: [
        if (!isAdmin)
          generateSection(items: [
            ListItem(
              leading: const GlyphIcon(AppGlyphs.lock),
              title: Text(l10n.manageGuestTitle),
              subtitle: Text(l10n.manageGuestHint),
            ),
          ]),
        if (isAdmin)
          generateSection(items: [
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.computer),
              title: Text(l10n.manageClients),
              widget: const ClientsPage(),
            ),
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.code),
              title: Text(l10n.manageExec),
              widget: const ExecPage(),
            ),
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.radar),
              title: Text(l10n.managePingTasks),
              widget: const PingTasksPage(),
            ),
          ]),
        generateSection(title: l10n.manageTools, items: [
          ListItem.open(
            leading: const GlyphIcon(AppGlyphs.link),
            title: Text(l10n.sshTitle),
            subtitle: Text(l10n.sshEntryHint),
            widget: const SshTerminalPage(),
          ),
          if (isAdmin) _tool(AppGlyphs.keyboard, l10n.manageTerminal, (node) => TerminalPage(node: node)),
          if (isAdmin) _tool(AppGlyphs.resourceBox, l10n.manageFiles, (node) => FilesPage(node: node)),
          if (isAdmin) _tool(AppGlyphs.dataUsage, l10n.manageTraffic, (node) => TrafficPage(node: node)),
          _tool(AppGlyphs.nodeGroup, l10n.manageReturnRoute, (node) => ReturnRoutePage(node: node)),
        ]),
        if (client != null && instance != null)
          generateSection(title: l10n.manageInstanceInfo, items: [
            ListItem(title: Text(l10n.manageInstanceName), trailing: ValueText(instance.displayName)),
            ListItem(
              title: Text(l10n.manageInstanceAddress),
              trailing: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: ValueText(client.baseUri.toString()),
              ),
              onTap: () => Dialogs.copy(client.baseUri.toString()),
            ),
            ListItem(title: Text(l10n.manageInstanceAuth), trailing: ValueText(_authLabel(instance.authMode))),
            ListItem(
              title: Text(l10n.manageInstanceNodes),
              trailing: ValueText(l10n.manageOnlineCount(nodes.onlineCount, nodes.nodes.length)),
            ),
            FutureBuilder<Map<String, dynamic>>(
              future: _versionOf(client),
              builder: (context, snapshot) {
                final version = asString(snapshot.data?['version']);
                final hash = asString(snapshot.data?['hash']) ?? '';
                final text = snapshot.hasError
                    ? '–'
                    : version == null
                        ? (snapshot.connectionState == ConnectionState.done ? '–' : l10n.loading)
                        : (hash.isEmpty ? version : '$version (${hash.length > 7 ? hash.substring(0, 7) : hash})');
                return ListItem(
                  title: Text(l10n.manageInstanceVersion),
                  trailing: ValueText(text),
                  onTap: version == null ? null : () => Dialogs.copy(text),
                );
              },
            ),
          ]),
      ]),
    );
  }
}
