import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../state/instances.dart';
import '../../util/format.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/status.dart';
import '../manage/manage_widgets.dart';
import 'panel_api.dart';
import 'panel_widgets.dart';

const _readScope = 'system:read';

/// The panel's audit log (web /admin/log): newest first, loads more on scroll, search and type filter.
class AuditLogPage extends ConsumerStatefulWidget {
  const AuditLogPage({super.key});

  @override
  ConsumerState<AuditLogPage> createState() => _AuditLogPageState();
}

class _AuditLogPageState extends ConsumerState<AuditLogPage> {
  static const _pageSize = 50;
  static const _types = ['info', 'warn', 'error', 'login', 'logout', 'terminal', 'renewal'];

  final _scroll = ScrollController();
  List<AuditLog> _logs = const [];
  int _total = 0;
  int _page = 0;
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;
  Object? _moreError;
  String _type = '';
  String _query = '';
  Timer? _debounce;

  /// Bumped by every reload, so a page that arrives for an older filter is dropped.
  int _generation = 0;

  PanelApi? get _api {
    final client = ref.read(clientProvider);
    return client == null ? null : PanelApi(client);
  }

  bool get _hasMore => _page > 0 && _logs.length < _total;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    // 首次加载放到第一帧之后（_reload 会同步 setState）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_reload());
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.hasClients && _scroll.position.extentAfter < 600) unawaited(_loadMore());
  }

  Future<void> _reload() async {
    final api = _api;
    if (api == null) return;
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _moreError = null;
    });
    try {
      final result = await api.getLogs(page: 1, limit: _pageSize, type: _type, query: _query);
      if (!mounted || generation != _generation) return;
      setState(() {
        _logs = result.logs;
        _total = result.total;
        _page = 1;
        _error = null;
      });
    } catch (e) {
      if (mounted && generation == _generation) setState(() => _error = e);
    } finally {
      if (mounted && generation == _generation) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    final api = _api;
    if (api == null || _loading || _loadingMore || !_hasMore) return;
    final generation = _generation;
    setState(() {
      _loadingMore = true;
      _moreError = null;
    });
    try {
      final result = await api.getLogs(page: _page + 1, limit: _pageSize, type: _type, query: _query);
      if (!mounted || generation != _generation) return;
      // Entries logged since the first page shift the pages: skip what is already listed.
      final seen = _logs.map((l) => l.id).toSet();
      setState(() {
        _logs = [..._logs, ...result.logs.where((l) => !seen.contains(l.id))];
        _total = result.logs.isEmpty ? _logs.length : result.total;
        _page++;
      });
    } catch (e) {
      if (mounted && generation == _generation) setState(() => _moreError = e);
    } finally {
      if (mounted && generation == _generation) setState(() => _loadingMore = false);
    }
  }

  void _search(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted || query.trim() == _query.trim()) return;
      _query = query;
      unawaited(_reload());
    });
  }

  void _setType(String type) {
    if (type == _type) return;
    _type = type;
    unawaited(_reload());
  }

  String _typeLabel(String type) {
    final l10n = context.l10n;
    return switch (type) {
      '' => l10n.panelLogTypeAll,
      'info' => l10n.panelLogTypeInfo,
      'warn' => l10n.panelLogTypeWarn,
      'error' => l10n.panelLogTypeError,
      'login' => l10n.panelLogTypeLogin,
      'logout' => l10n.panelLogTypeLogout,
      'terminal' => l10n.panelLogTypeTerminal,
      'renewal' => l10n.panelLogTypeRenewal,
      _ => type,
    };
  }

  Color _typeColor(String type) {
    final scheme = context.colorScheme;
    return switch (type) {
      'warn' => scheme.warning,
      'error' => scheme.error,
      'login' => scheme.success,
      'logout' => scheme.onSurfaceVariant,
      _ => scheme.primary,
    };
  }

  static String _shortUuid(String uuid) => uuid.length > 12 ? '${uuid.substring(0, 8)}…' : uuid;

  String _asText(AuditLog log) {
    final l10n = context.l10n;
    return [
      'ID: ${log.id}',
      '${l10n.panelLogType}: ${_typeLabel(log.type)}',
      '${l10n.panelLogTime}: ${Format.dateTime(log.time)}',
      'IP: ${log.ip.isEmpty ? '–' : log.ip}',
      '${l10n.panelLogUser}: ${log.uuid.isEmpty ? '–' : log.uuid}',
      '',
      log.message,
    ].join('\n');
  }

  Future<void> _details(AuditLog log) => Dialogs.show<void>(
    child: Builder(
      builder: (context) {
        final l10n = context.l10n;
        return AlertDialog(
          title: l10n.panelLogDetails,
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.close)),
            TextButton(onPressed: () => Dialogs.copy(_asText(log)), child: Text(l10n.copy)),
          ],
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 460),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  PanelDetailField(l10n.panelLogType, _typeLabel(log.type)),
                  PanelDetailField(l10n.panelLogTime, Format.dateTime(log.time)),
                  PanelDetailField('IP', log.ip),
                  PanelDetailField(l10n.panelLogUser, log.uuid, monospace: true),
                  PanelDetailField(l10n.panelLogMessage, log.message),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );

  Widget _row(AuditLog log) {
    return DecorationListItem(
      key: ValueKey(log.id),
      title: Text(log.message.isEmpty ? '–' : log.message, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(
          spacing: 6,
          children: [
            ManageBadge(_typeLabel(log.type), color: _typeColor(log.type)),
            Flexible(
              child: PanelCaption(
                [
                  Format.dateTime(log.time),
                  if (log.ip.isNotEmpty) log.ip,
                  if (log.uuid.isNotEmpty) _shortUuid(log.uuid),
                ].join(' · '),
              ),
            ),
          ],
        ),
      ),
      onPressed: () => _details(log),
    );
  }

  List<Widget> _footer() {
    final l10n = context.l10n;
    final more = _moreError;
    return [
      if (_loadingMore || more != null || _hasMore)
        SliverToBoxAdapter(
          child: generateSection(
            items: [
              if (_loadingMore)
                ListItem(leading: const ActivityIndicator(size: 18), title: Text(l10n.loading))
              else if (more != null)
                ListItem(
                  leading: GlyphIcon(AppGlyphs.warning, color: context.colorScheme.error),
                  title: Text(l10n.panelLoadMoreFailed(panelErrorText(l10n, more, scope: _readScope))),
                  onTap: _loadMore,
                )
              else
                ActionRow(label: l10n.panelLoadMore, glyph: AppGlyphs.arrowDown, onPressed: _loadMore),
            ],
          ),
        ),
      SliverToBoxAdapter(child: ListFooter(text: l10n.panelLogsCount(_logs.length, _total), last: true)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ref.listen(clientProvider, (_, _) => _reload());
    final isAdmin = ref.watch(clientProvider.select((c) => c?.isAdmin ?? false));
    final filtered = _type.isNotEmpty || _query.trim().isNotEmpty;
    Widget body;
    if (!isAdmin) {
      body = EmptyView(label: l10n.permissionDenied, illustration: NullStatusIllustration.permission);
    } else if (_logs.isEmpty && _loading) {
      body = const LoadingView();
    } else if (_logs.isEmpty && _error != null) {
      body = panelErrorView(context, _error!, scope: _readScope, onRetry: _reload);
    } else if (_logs.isEmpty) {
      body = EmptyView(label: filtered ? l10n.panelLogsNoMatch : l10n.panelLogsEmpty);
    } else {
      body = PanelRefreshView(
        controller: _scroll,
        onRefresh: _reload,
        slivers: [
          if (_error != null)
            SliverToBoxAdapter(
              child: InlineNotice(message: panelErrorText(l10n, _error!, scope: _readScope)),
            ),
          generateSliverSection(items: _logs, itemBuilder: _row, addAutomaticKeepAlives: false),
          ..._footer(),
        ],
      );
    }
    return Scaffold(
      title: l10n.panelAuditLog,
      isLoading: _loading && _logs.isNotEmpty,
      searchState: AppBarSearchState(onSearch: _search),
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.filter,
          tooltip: l10n.panelLogType,
          isSelected: _type.isNotEmpty,
          onPressed: null,
          menuItems: () => [
            for (final type in ['', ..._types])
              PopupMenuItem(label: _typeLabel(type), checked: type == _type, onPressed: () => _setType(type)),
          ],
        ),
        IconButtonData(glyph: AppGlyphs.refresh, tooltip: l10n.refresh, onPressed: _reload),
      ],
      body: body,
    );
  }
}
