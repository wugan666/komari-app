import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/instance.dart';
import '../../state/instances.dart';
import '../../util/format.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/status.dart';
import '../manage/manage_widgets.dart';
import 'panel_api.dart';
import 'panel_widgets.dart';

const _readScope = 'system:read';
const _writeScope = 'system:write';

/// Login sessions of the panel (web /admin/sessions): who is signed in where, sign out one,
/// the others, or all of them.
class SessionsPage extends ConsumerStatefulWidget {
  const SessionsPage({super.key});

  @override
  ConsumerState<SessionsPage> createState() => _SessionsPageState();
}

class _SessionsPageState extends ConsumerState<SessionsPage> {
  SessionList? _list;
  bool _loading = true;
  bool _busy = false;
  Object? _error;

  PanelApi? get _api {
    final client = ref.read(clientProvider);
    return client == null ? null : PanelApi(client);
  }

  @override
  void initState() {
    super.initState();
    // 首次加载放到第一帧之后（_load 会同步 setState）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load());
    });
  }

  Future<void> _load() async {
    final api = _api;
    if (api == null) return;
    setState(() => _loading = true);
    try {
      final list = await api.getSessions();
      if (!mounted) return;
      setState(() {
        _list = list;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// This app's session first, then the most recently active.
  List<PanelSession> _sorted(SessionList list) {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    return [...list.sessions]..sort((a, b) {
      final current = (list.isCurrent(b) ? 1 : 0) - (list.isCurrent(a) ? 1 : 0);
      if (current != 0) return current;
      return (b.latestOnline ?? b.createdAt ?? epoch).compareTo(a.latestOnline ?? a.createdAt ?? epoch);
    });
  }

  String _label(PanelSession s) => userAgentLabel(s.displayUserAgent) ?? context.l10n.panelUnknownDevice;

  /// The panel deleted the session this app signs in with: sign in again (silently when the
  /// password is saved), which also reloads this page through clientProvider.
  void _lostOwnSession() => unawaited(ref.read(instancesProvider.notifier).handleUnauthorized());

  Future<void> _signOut(PanelSession session) async {
    final l10n = context.l10n;
    final api = _api;
    final list = _list;
    if (api == null || list == null) return;
    final current = list.isCurrent(session);
    final ok = await Dialogs.confirm(
      title: l10n.panelSignOutTitle,
      message: current ? l10n.panelSignOutCurrentMessage : l10n.panelSignOutMessage(_label(session)),
      confirmText: l10n.panelSignOut,
      destructive: true,
    );
    if (!ok) return;
    try {
      await api.deleteSession(session.id);
      if (current) return _lostOwnSession();
      if (!mounted) return;
      setState(() {
        _list = SessionList(current: list.current, sessions: list.sessions.where((s) => s.id != session.id).toList());
      });
      Dialogs.success(l10n.panelSignedOut);
    } catch (e) {
      Dialogs.error(panelErrorText(l10n, e, scope: _writeScope));
    }
  }

  /// No such RPC: deletes the other sessions one by one, so this app stays signed in.
  Future<void> _signOutOthers(List<PanelSession> others) async {
    final l10n = context.l10n;
    final api = _api;
    if (api == null || others.isEmpty) return;
    final ok = await Dialogs.confirm(
      title: l10n.panelSignOutOthers,
      message: l10n.panelSignOutOthersMessage(others.length),
      confirmText: l10n.panelSignOut,
      destructive: true,
    );
    if (!ok) return;
    setState(() => _busy = true);
    var done = 0;
    Object? failure;
    for (final s in others) {
      try {
        await api.deleteSession(s.id);
        done++;
      } catch (e) {
        failure ??= e;
      }
    }
    if (failure != null) {
      Dialogs.error(panelErrorText(l10n, failure, scope: _writeScope));
    } else {
      Dialogs.success(l10n.panelSignedOutCount(done));
    }
    if (mounted) setState(() => _busy = false);
    await _load();
  }

  /// admin:deleteAllSessions keeps nothing, the caller's own session included.
  Future<void> _signOutAll() async {
    final l10n = context.l10n;
    final api = _api;
    final client = ref.read(clientProvider);
    if (api == null || client == null) return;
    final ownSession = client.instance.authMode == AuthMode.password;
    final ok = await Dialogs.confirm(
      title: l10n.panelSignOutAll,
      message: ownSession ? l10n.panelSignOutAllMessage : l10n.panelSignOutAllApiKeyMessage,
      confirmText: l10n.panelSignOut,
      destructive: true,
    );
    if (!ok) return;
    setState(() => _busy = true);
    try {
      await api.deleteAllSessions();
      Dialogs.success(l10n.panelSignedOut);
      if (ownSession) return _lostOwnSession();
      await _load();
    } catch (e) {
      Dialogs.error(panelErrorText(l10n, e, scope: _writeScope));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _details(PanelSession s, bool current) async {
    final l10n = context.l10n;
    final signOut = await Dialogs.show<bool>(
      child: Builder(
        builder: (context) => AlertDialog(
          title: l10n.panelSessionDetails,
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.close)),
            if (s.deletable)
              TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.panelSignOut)),
          ],
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 440),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  PanelDetailField(l10n.panelSessionId, current ? '${s.id} (${l10n.panelSessionCurrent})' : s.id),
                  PanelDetailField(l10n.panelSessionMethod, s.loginMethod),
                  PanelDetailField(l10n.panelSessionIp, s.ip),
                  PanelDetailField(l10n.panelSessionLatestIp, s.latestIp),
                  PanelDetailField(l10n.panelSessionUa, s.userAgent),
                  if (s.latestUserAgent.isNotEmpty && s.latestUserAgent != s.userAgent)
                    PanelDetailField(l10n.panelSessionLatestUa, s.latestUserAgent),
                  PanelDetailField(l10n.panelSessionCreated, Format.dateTime(s.createdAt)),
                  PanelDetailField(
                    l10n.panelSessionLastActive,
                    '${Format.dateTime(s.latestOnline)} (${panelRelativeTime(l10n, s.latestOnline)})',
                  ),
                  PanelDetailField(l10n.panelSessionExpires, Format.dateTime(s.expires)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (signOut == true && mounted) await _signOut(s);
  }

  Widget _row(PanelSession s, SessionList list) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final current = list.isCurrent(s);
    final ua = s.displayUserAgent.toLowerCase();
    final mobile = ['iphone', 'ipad', 'android', 'komari-app'].any(ua.contains);
    return ContextMenuRegion(
      key: ValueKey(s.id.isEmpty ? s.hashCode : s.id),
      menuItems: [
        PopupMenuItem(glyph: AppGlyphs.info, label: l10n.panelSessionDetails, onPressed: () => _details(s, current)),
        PopupMenuItem(
          glyph: AppGlyphs.lockOpen,
          label: l10n.panelSignOut,
          danger: true,
          section: const PopupMenuSection(),
          onPressed: s.deletable && !_busy ? () => _signOut(s) : null,
        ),
      ],
      child: DecorationListItem(
        leading: GlyphIcon(mobile ? AppGlyphs.devices : AppGlyphs.computer),
        useItemIcon: true,
        title: Row(
          spacing: 6,
          children: [
            Flexible(child: Text(_label(s), maxLines: 1, overflow: TextOverflow.ellipsis)),
            if (current) ManageBadge(l10n.panelSessionCurrent, color: scheme.success),
          ],
        ),
        subtitle: PanelCaption(
          [
            if (s.displayIp.isNotEmpty) s.displayIp,
            panelRelativeTime(l10n, s.latestOnline ?? s.createdAt),
            if (s.loginMethod.isNotEmpty) s.loginMethod,
          ].join(' · '),
        ),
        onPressed: () => _details(s, current),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ref.listen(clientProvider, (_, _) => _load());
    final isAdmin = ref.watch(clientProvider.select((c) => c?.isAdmin ?? false));
    final list = _list;
    Widget body;
    if (!isAdmin) {
      body = EmptyView(label: l10n.permissionDenied, illustration: NullStatusIllustration.permission);
    } else if (list == null && _loading) {
      body = const LoadingView();
    } else if (list == null) {
      body = panelErrorView(context, _error ?? l10n.noData, scope: _readScope, onRetry: _load);
    } else {
      final sessions = _sorted(list);
      final hasCurrent = sessions.any(list.isCurrent);
      final others = sessions.where((s) => !list.isCurrent(s) && s.deletable).toList();
      final masked = sessions.any((s) => !s.deletable);
      body = PanelRefreshView(
        onRefresh: _load,
        slivers: [
          if (_error != null)
            SliverToBoxAdapter(
              child: InlineNotice(message: panelErrorText(l10n, _error!, scope: _readScope)),
            ),
          if (sessions.isEmpty)
            SliverToBoxAdapter(child: generateSection(items: [CaptionRow(l10n.panelSessionsEmpty)]))
          else
            generateSliverSection(
              items: sessions,
              itemBuilder: (s) => _row(s, list),
              footer: masked ? l10n.panelRedactedFooter : (hasCurrent ? null : l10n.panelSessionsApiKeyFooter),
            ),
          SliverToBoxAdapter(
            child: generateSection(
              last: true,
              items: [
                if (hasCurrent && others.isNotEmpty)
                  ActionRow(
                    label: l10n.panelSignOutOthers,
                    glyph: AppGlyphs.lockOpen,
                    onPressed: _busy ? null : () => _signOutOthers(others),
                  ),
                if (sessions.isNotEmpty)
                  ActionRow(
                    label: l10n.panelSignOutAll,
                    glyph: AppGlyphs.delete,
                    destructive: true,
                    onPressed: _busy ? null : _signOutAll,
                  ),
              ],
            ),
          ),
        ],
      );
    }
    return Scaffold(
      title: l10n.panelSessions,
      isLoading: (_loading && list != null) || _busy,
      iconActions: [IconButtonData(glyph: AppGlyphs.refresh, tooltip: l10n.refresh, onPressed: _load)],
      body: body,
    );
  }
}
