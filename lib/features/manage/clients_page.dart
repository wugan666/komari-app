import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/komari_client.dart';
import '../../app/navigation.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/node.dart';
import '../../state/instances.dart';
import '../../state/nodes.dart';
import '../../util/json.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/status.dart';
import '../return_route/return_route_page.dart';
import '../traffic/traffic_page.dart';
import 'client_edit_page.dart';
import 'client_install_page.dart';
import 'manage_widgets.dart';

/// 节点管理（对应网页 /admin/servers）：admin:listClients 列表、拖拽排序（admin:orderClients）、
/// 添加（admin:addClient）、编辑信息与账单（admin:editClient）、删除（admin:removeClient）、
/// 复制 Token（admin:getClientToken）与一键部署指令。
class ClientsPage extends ConsumerStatefulWidget {
  const ClientsPage({super.key});

  @override
  ConsumerState<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends ConsumerState<ClientsPage> {
  List<Node> _clients = const [];
  bool _loading = true;
  Object? _error;
  String _query = '';

  KomariClient? get _client => ref.read(clientProvider);

  @override
  void initState() {
    super.initState();
    // 首次加载放到第一帧之后（_load 会同步 setState）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load());
    });
  }

  Future<void> _load() async {
    final client = _client;
    if (client == null) return;
    setState(() => _loading = true);
    try {
      final result = await client.call('admin:listClients');
      final list = asList(result).map((e) => Node(Map<String, dynamic>.of(asMap(e)))).toList();
      // 按 weight 升序（拖拽排序写入的就是 weight），同 weight 保持主控返回的顺序
      final indexed = list.indexed.toList()
        ..sort((a, b) {
          final w = a.$2.weight.compareTo(b.$2.weight);
          return w != 0 ? w : a.$1.compareTo(b.$1);
        });
      if (!mounted) return;
      setState(() {
        _clients = [for (final e in indexed) e.$2];
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _refreshNodes() => unawaited(ref.read(nodesProvider.notifier).refresh(forceNodes: true));

  List<Node> get _filtered {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return _clients;
    return _clients.where((node) {
      return [node.name, node.region, node.group, node.ipv4, node.ipv6, node.uuid, node.tags]
          .whereType<String>()
          .any((s) => s.toLowerCase().contains(query));
    }).toList();
  }

  // MARK: 操作

  Future<void> _add() async {
    final l10n = context.l10n;
    final client = _client;
    if (client == null) return;
    final name = await Dialogs.input(
      title: l10n.manageAddClient,
      label: l10n.manageAddClientName,
      keyboardType: TextInputType.text,
    );
    if (name == null || !mounted) return;
    final trimmed = name.trim();
    try {
      final created = asMap(await client.call('admin:addClient', {'name': trimmed}));
      final uuid = asString(created['uuid']) ?? '';
      final token = asString(created['token']) ?? '';
      unawaited(_load());
      _refreshNodes();
      if (!mounted) return;
      final display = trimmed.isEmpty ? 'client_${uuid.length > 8 ? uuid.substring(0, 8) : uuid}' : trimmed;
      unawaited(pushPage(context, ClientInstallPage(nodeName: display, token: token, showsToken: true)));
    } catch (e) {
      Dialogs.error(e);
    }
  }

  Future<String?> _token(Node node) async {
    final client = _client;
    if (client == null) return null;
    try {
      final result = asMap(await client.call('admin:getClientToken', {'uuid': node.uuid}));
      return asString(result['token']);
    } catch (e) {
      Dialogs.error(e);
      return null;
    }
  }

  Future<void> _copyToken(Node node) async {
    final token = await _token(node);
    if (token == null) return;
    await Clipboard.setData(ClipboardData(text: token));
    if (mounted) Dialogs.success(context.l10n.manageTokenCopied);
  }

  Future<void> _showInstall(Node node) async {
    final token = await _token(node);
    if (token == null || !mounted) return;
    unawaited(pushPage(context, ClientInstallPage(nodeName: node.displayName, token: token)));
  }

  Future<void> _edit(Node node) async {
    final saved = await pushPage<bool>(context, ClientEditPage(node: node));
    if (saved == true) {
      unawaited(_load());
      _refreshNodes();
    }
  }

  Future<void> _delete(Node node) async {
    final l10n = context.l10n;
    final client = _client;
    if (client == null) return;
    final ok = await Dialogs.confirm(
      title: l10n.manageDeleteClient,
      message: l10n.manageDeleteClientMessage(node.displayName),
      confirmText: l10n.manageConfirmDelete,
      destructive: true,
    );
    if (!ok) return;
    try {
      await client.call('admin:removeClient', {'uuid': node.uuid});
      if (!mounted) return;
      setState(() => _clients = _clients.where((n) => n.uuid != node.uuid).toList());
      _refreshNodes();
      Dialogs.success(l10n.manageDeleted(node.displayName));
    } catch (e) {
      Dialogs.error(e);
    }
  }

  /// 与网页一致：{ uuid: 序号 }，序号为拖拽后的位置
  Future<void> _reorder(int oldIndex, int newIndex) async {
    final client = _client;
    if (client == null) return;
    final list = [..._clients];
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    final order = <String, dynamic>{};
    for (final (index, node) in list.indexed) {
      order[node.uuid] = index;
      node.json['weight'] = index;
    }
    setState(() => _clients = list);
    try {
      await client.call('admin:orderClients', order);
      _refreshNodes();
    } catch (e) {
      if (mounted) Dialogs.banner(context.l10n.manageOrderFailed(e.toString()), level: BannerLevel.error);
      unawaited(_load());
    }
  }

  List<PopupMenuItem> _menu(Node node) {
    final l10n = context.l10n;
    return [
      PopupMenuItem(glyph: AppGlyphs.edit, label: l10n.manageEditInfo, onPressed: () => _edit(node)),
      PopupMenuItem(glyph: AppGlyphs.key, label: l10n.manageCopyToken, onPressed: () => _copyToken(node)),
      PopupMenuItem(glyph: AppGlyphs.code, label: l10n.manageInstallCommand, onPressed: () => _showInstall(node)),
      PopupMenuItem(
        glyph: AppGlyphs.dataUsage,
        label: l10n.manageTrafficManage,
        onPressed: () => pushPage(context, TrafficPage(node: node)),
      ),
      PopupMenuItem(
        glyph: AppGlyphs.nodeGroup,
        label: l10n.manageReturnRoute,
        onPressed: () => pushPage(context, ReturnRoutePage(node: node)),
      ),
      PopupMenuItem(
        glyph: AppGlyphs.delete,
        label: l10n.delete,
        danger: true,
        section: const PopupMenuSection(),
        onPressed: () => _delete(node),
      ),
    ];
  }

  Widget _row(List<Node> list, int index, Set<String> onlineSet) {
    final l10n = context.l10n;
    final node = list[index];
    final online = onlineSet.contains(node.uuid);
    final version = (node.version ?? '').trim();
    final scheme = context.colorScheme;
    return SortableItem(
      key: ValueKey(node.uuid),
      index: index,
      child: ContextMenuRegion(
        menuItems: _menu(node),
        child: ItemPositionProvider(
          position: ItemPosition.get(index, list.length),
          child: DecorationListItem(
            leading: OnlineDot(online: online),
            title: Row(spacing: 4, children: [
              Flexible(
                child: Text(
                  [if (node.region.isNotEmpty) node.region, node.displayName].join(' '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (node.hidden) GlyphIcon(AppGlyphs.eyeOff, size: 16, color: scheme.onSurfaceVariant),
            ]),
            subtitle: Row(spacing: 6, children: [
              if (node.group.isNotEmpty) ManageBadge(node.group),
              Flexible(
                child: Text(
                  version.isEmpty ? '–' : version,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.caption1.of(context).copyWith(
                        color: scheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
            ]),
            trailing: PopupAnchor(
              targetBuilder: (open) => MinIconButtonTheme(
                child: IconButton(tooltip: l10n.more, icon: const GlyphIcon(AppGlyphs.moreCircle), onPressed: open),
              ),
              popupBuilder: (_) => PopupMenu(items: _menu(node)),
            ),
            onPressed: () => _edit(node),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ref.listen(clientProvider, (_, _) => _load());
    // 只在在线集合变化时重建
    final onlineKey = ref.watch(nodesProvider.select(
      (s) => (s.status.entries.where((e) => e.value.online).map((e) => e.key).toList()..sort()).join(','),
    ));
    final onlineSet = onlineKey.split(',').toSet();
    final list = _filtered;
    final searching = _query.trim().isNotEmpty;
    Widget body;
    if (_clients.isEmpty && _loading) {
      body = const LoadingView();
    } else if (_clients.isEmpty && _error != null) {
      body = ErrorView(error: _error!, onRetry: _load);
    } else if (_clients.isEmpty) {
      body = EmptyView(label: l10n.manageNoClients, description: l10n.manageNoClientsHint);
    } else if (list.isEmpty) {
      body = EmptyView(label: l10n.noSearchResults);
    } else {
      body = PrismReorderableListView(
        padding: context.listInsets.page(top: context.contentTopPadding, bottom: 16 + context.bottomInset),
        header: _error == null ? null : InlineNotice(message: _error.toString()),
        // The hint points at the sort button, which shows for two or more.
        footer: searching || _clients.length < 2 ? null : l10n.manageClientsFooter(_clients.length),
        itemCount: list.length,
        itemBuilder: (_, index) => _row(list, index, onlineSet),
        proxyDecorator: (_, index, animation) => commonProxyDecorator(_row(list, index, onlineSet), index, animation),
        onReorderItem: _reorder,
      );
    }
    return Scaffold(
      title: l10n.manageClientsTitle,
      isLoading: _loading && _clients.isNotEmpty,
      canSort: !searching && _clients.length > 1,
      searchState: AppBarSearchState(onSearch: (q) => setState(() => _query = q)),
      primaryAction: IconButtonData(glyph: AppGlyphs.add, tooltip: l10n.manageAddClient, onPressed: _add),
      iconActions: [IconButtonData(glyph: AppGlyphs.refresh, tooltip: l10n.refresh, onPressed: _load)],
      body: body,
    );
  }
}
