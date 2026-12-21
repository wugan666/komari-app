import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/komari_client.dart';
import '../../api/komari_exception.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/instance.dart';
import '../../native/push.dart';
import '../../state/instances.dart';
import '../../util/json.dart';

/// 添加 / 编辑面板，或会话失效后重新登录。
class InstanceFormPage extends ConsumerStatefulWidget {
  const InstanceFormPage({super.key, this.instance, this.onboarding = false, this.relogin = false});

  final Instance? instance;
  final bool onboarding;
  final bool relogin;

  @override
  ConsumerState<InstanceFormPage> createState() => _InstanceFormPageState();
}

class _InstanceFormPageState extends ConsumerState<InstanceFormPage> {
  final _url = TextEditingController();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _apiKey = TextEditingController();
  final _otp = TextEditingController();
  AuthMode _mode = AuthMode.password;
  bool _remember = true;
  bool _needsOtp = false;
  bool _working = false;
  String? _error;
  bool _saved = false;
  late final InstancesNotifier _instances = ref.read(instancesProvider.notifier);

  Instance? get _existing => widget.instance;

  @override
  void initState() {
    super.initState();
    final existing = _existing;
    if (existing != null) {
      _url.text = existing.baseUrl;
      _name.text = existing.name;
      _mode = existing.authMode;
      _username.text = existing.username;
      _remember = ref.read(instancesProvider.notifier).passwordOf(existing.id) != null || !widget.relogin;
    }
    _plainHttp = _isPlainHttp(_url.text);
    _url.addListener(() {
      final plain = _isPlainHttp(_url.text);
      if (plain != _plainHttp) setState(() => _plainHttp = plain);
    });
  }

  /// The URL is http:// to a host outside the local network: credentials
  /// would cross the internet in plain text.
  bool _plainHttp = false;

  static bool _isPlainHttp(String text) {
    final uri = KomariClient.normalizeBaseUrl(text);
    if (uri == null || uri.scheme != 'http') return false;
    return !_isLocalHost(uri.host);
  }

  static bool _isLocalHost(String host) {
    final h = host.toLowerCase().replaceAll(RegExp(r'^\[|\]$'), '');
    if (h == 'localhost' || h.endsWith('.local') || h.endsWith('.lan') || h.endsWith('.internal')) return true;
    if (h == '::1' || h.startsWith('fe80:') || RegExp(r'^f[cd][0-9a-f]{2}:').hasMatch(h)) return true;
    final p = h.split('.').map(int.tryParse).toList();
    if (p.length != 4 || p.any((n) => n == null)) return false;
    final a = p[0]!, b = p[1]!;
    return a == 10 ||
        a == 127 ||
        (a == 192 && b == 168) ||
        (a == 172 && b >= 16 && b <= 31) ||
        (a == 169 && b == 254) ||
        (a == 100 && b >= 64 && b <= 127); // CGNAT, Tailscale
  }

  @override
  void dispose() {
    for (final c in [_url, _name, _username, _password, _apiKey, _otp]) {
      c.dispose();
    }
    // Backed out of signing in again: the next lapse may ask again later.
    if (widget.relogin && !_saved) scheduleMicrotask(_instances.dismissRelogin);
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    final notifier = ref.read(instancesProvider.notifier);
    final base = KomariClient.normalizeBaseUrl(widget.relogin ? (_existing?.baseUrl ?? _url.text) : _url.text);
    if (base == null) {
      setState(() => _error = l10n.invalidUrl);
      return;
    }
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final existing = _existing;
      // Stored secrets go only to the panel they were made for, not to a new
      // address typed over the old one.
      final samePanel = existing != null && KomariClient.normalizeBaseUrl(existing.baseUrl) == base;
      var instance = existing ?? Instance(id: Instance.newId(), name: '', baseUrl: base.toString(), authMode: _mode);
      if (!widget.relogin) {
        instance = instance.copyWith(name: _name.text.trim(), baseUrl: base.toString(), authMode: _mode);
      }
      instance = instance.copyWith(username: _mode == AuthMode.password ? _username.text.trim() : '');

      String? credential;
      String? savedPassword;
      switch (_mode) {
        case AuthMode.password:
          final secret = _password.text.isNotEmpty
              ? _password.text
              : (samePanel ? notifier.passwordOf(existing.id) ?? '' : '');
          final oldToken = samePanel ? notifier.credentialOf(existing.id) : null;
          if (secret.isEmpty &&
              existing != null &&
              existing.authMode == AuthMode.password &&
              existing.username == instance.username &&
              oldToken != null &&
              !widget.relogin) {
            credential = oldToken;
          } else {
            if (instance.username.isEmpty || secret.isEmpty) {
              throw KomariException(
                KomariErrorKind.http,
                existing != null && !samePanel ? l10n.instanceNewUrlSecret : l10n.requiredField,
              );
            }
            credential = await KomariClient.login(
              baseUri: base,
              username: instance.username,
              password: secret,
              otp: _otp.text.trim(),
            );
          }
          savedPassword = _remember && secret.isNotEmpty ? secret : null;
        case AuthMode.apiKey:
          credential = _apiKey.text.trim().isNotEmpty
              ? _apiKey.text.trim()
              : (samePanel ? notifier.credentialOf(existing.id) : null);
          if (credential == null || credential.isEmpty) {
            throw KomariException(
              KomariErrorKind.http,
              existing != null && !samePanel ? l10n.instanceNewUrlSecret : l10n.requiredField,
            );
          }
        case AuthMode.guest:
          credential = null;
      }

      final client = KomariClient(instance: instance, credential: credential);
      await client.nodes();
      if (instance.name.isEmpty) {
        String? siteName;
        try {
          siteName = asString(asMap(await client.call('common:getPublicInfo'))['sitename']);
        } catch (_) {}
        instance = instance.copyWith(name: (siteName ?? '').isNotEmpty ? siteName : instance.displayHost);
      }
      await notifier.save(instance, credential: credential, password: savedPassword);
      _saved = true;
      if (instance.isAdmin) unawaited(PushService.onAdminSignedIn(instance, client));
      if (mounted && !widget.onboarding) Navigator.of(context).maybePop();
    } on KomariException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.isTwoFactorRequired) _needsOtp = true;
        _error = e.isTwoFactorRequired ? l10n.twoFactorRequired : e.toString();
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final existing = _existing;
    final title = widget.relogin
        ? l10n.reloginTitle
        : widget.onboarding
        ? l10n.addInstance
        : existing == null
        ? l10n.addInstance
        : l10n.editInstance;
    final keepHint = existing != null ? l10n.fieldPasswordKeep : null;
    final sections = <Widget>[
      if (widget.onboarding)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Text(l10n.welcomeTitle, style: AppTextStyle.title1.of(context, emphasized: true)),
              Text(
                l10n.welcomeSubtitle,
                style: AppTextStyle.body.of(context).copyWith(color: context.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      if (widget.relogin) generateSection(items: [ListItem(title: Text(l10n.reloginHint))]),
      if (!widget.relogin)
        generateSection(
          footer: _plainHttp && _mode != AuthMode.guest ? l10n.instanceHttpWarning : null,
          items: [
            FormRow(
              title: l10n.fieldUrl,
              trailing: FormRowTextField(
                controller: _url,
                hintText: 'https://status.example.com',
                keyboardType: TextInputType.url,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.next,
              ),
            ),
            FormRow(
              title: l10n.fieldName,
              trailing: FormRowTextField(
                controller: _name,
                hintText: l10n.fieldNameHint,
                textInputAction: TextInputAction.next,
              ),
            ),
          ],
        ),
      if (!widget.relogin)
        generateSection(
          title: l10n.authMode,
          items: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: SegmentedControl<AuthMode>(
                segments: [
                  (AuthMode.password, l10n.authPassword),
                  (AuthMode.apiKey, l10n.authApiKey),
                  (AuthMode.guest, l10n.authGuest),
                ],
                value: _mode,
                onChanged: (mode) => setState(() => _mode = mode),
              ),
            ),
          ],
        ),
      if (_mode == AuthMode.password)
        generateSection(
          footer: l10n.rememberPasswordFooter,
          items: [
            FormRow(
              title: l10n.fieldUsername,
              trailing: FormRowTextField(
                controller: _username,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.next,
              ),
            ),
            FormRow(
              title: l10n.fieldPassword,
              trailing: FormRowSecretTextField(
                controller: _password,
                hintText: keepHint,
                onFieldSubmitted: (_) => _submit(),
              ),
            ),
            if (_needsOtp)
              FormRow(
                title: l10n.fieldOtp,
                trailing: FormRowTextField(
                  controller: _otp,
                  hintText: '123456',
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  onFieldSubmitted: (_) => _submit(),
                ),
              ),
            ListItem.toggle(
              title: Text(l10n.rememberPassword),
              value: _remember,
              onChanged: (v) => setState(() => _remember = v),
            ),
          ],
        ),
      if (_mode == AuthMode.apiKey)
        generateSection(
          items: [
            FormRow(
              title: l10n.fieldApiKey,
              trailing: FormRowSecretTextField(
                controller: _apiKey,
                hintText: keepHint,
                onFieldSubmitted: (_) => _submit(),
              ),
            ),
          ],
        ),
      if (_mode == AuthMode.guest) generateSection(footer: l10n.guestFooter, items: const []),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Text(_error!, style: AppTextStyle.body.of(context).copyWith(color: context.colorScheme.error)),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
        child: FilledButton(
          onPressed: _working ? null : _submit,
          child: _working ? const ActivityIndicator(size: 18) : Text(l10n.connect),
        ),
      ),
    ];
    return Scaffold(
      title: title,
      isLoading: _working,
      body: SectionsView(children: sections),
    );
  }
}
