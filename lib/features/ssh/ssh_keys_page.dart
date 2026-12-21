import 'dart:async';
import 'dart:convert';

import 'package:dartssh2/dartssh2.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../state/providers.dart';
import '../../widgets/dialogs.dart';
import '../terminal/terminal_theme.dart';
import 'ssh_store.dart';

/// SSH 密钥与已知主机：生成 / 导入私钥、复制公钥，查看和删除已确认过的服务器指纹。
class SshKeysPage extends ConsumerStatefulWidget {
  const SshKeysPage({super.key});

  @override
  ConsumerState<SshKeysPage> createState() => _SshKeysPageState();
}

class _SshKeysPageState extends ConsumerState<SshKeysPage> {
  final _keys = SshKeyStore.instance;
  late final SshKnownHostsStore _hosts;

  @override
  void initState() {
    super.initState();
    _hosts = SshKnownHostsStore(ref.read(prefsProvider));
    unawaited(_reload());
  }

  /// 读取失败的原因由 _keys.loadError 显示在列表里
  Future<void> _reload() async {
    try {
      await _keys.load();
    } catch (_) {}
  }

  /// 钥匙串不可用时提示，不做任何修改
  void _storeError(Object error) {
    final cause = error is SshKeyStoreException ? error.cause : error;
    Dialogs.banner(context.l10n.sshKeyStoreUnavailable('$cause'), level: BannerLevel.error);
  }

  /// 修改前必须先成功读取，否则会覆盖已保存的私钥
  Future<bool> _ensureLoaded() async {
    try {
      await _keys.load();
      return true;
    } catch (e) {
      if (mounted) _storeError(e);
      return false;
    }
  }

  @override
  void dispose() {
    _hosts.dispose();
    super.dispose();
  }

  Future<String?> _askName(String suggested) async {
    final l10n = context.l10n;
    final name = await Dialogs.input(
      title: l10n.sshKeyNameTitle,
      value: suggested,
      label: l10n.sshKeyName,
      hint: l10n.sshKeyNameHint,
      validator: (value) {
        final text = value?.trim() ?? '';
        if (!SshKeyStore.namePattern.hasMatch(text)) return l10n.sshKeyNameInvalid;
        if (_keys.byName(text) != null) return l10n.sshKeyExists(text);
        return null;
      },
    );
    return name?.trim();
  }

  Future<void> _generate() async {
    if (!await _ensureLoaded() || !mounted) return;
    final name = await _askName(_keys.freeName());
    if (name == null || !mounted) return;
    try {
      final key = await _keys.generate(name);
      if (mounted) _showKey(key);
    } on SshKeyStoreException catch (e) {
      if (mounted) _storeError(e);
    } catch (e) {
      Dialogs.error(e);
    }
  }

  Future<void> _importClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = data?.text?.trim() ?? '';
    if (!text.contains('PRIVATE KEY')) {
      Dialogs.banner(context.l10n.sshKeyNotPrivate, level: BannerLevel.warning);
      return;
    }
    await _import(text);
  }

  Future<void> _importFile() async {
    final List<PlatformFile> picked;
    try {
      picked = await FilePicker.pickFiles();
    } catch (e) {
      Dialogs.error(e);
      return;
    }
    if (picked.isEmpty || !mounted) return;
    final file = picked.first;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    final text = bytes.length > 64 * 1024 ? '' : utf8.decode(bytes, allowMalformed: true);
    if (!text.contains('PRIVATE KEY')) {
      Dialogs.banner(context.l10n.sshKeyNotPrivate, level: BannerLevel.warning);
      return;
    }
    final base = file.name.replaceAll(RegExp(r'\.(pem|key|txt)$'), '').replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    await _import(text, suggested: base);
  }

  Future<void> _import(String pem, {String? suggested}) async {
    final l10n = context.l10n;
    if (!await _ensureLoaded() || !mounted) return;
    String? passphrase;
    try {
      if (SSHKeyPair.isEncryptedPem(pem)) {
        passphrase = await Dialogs.input(
          title: l10n.sshKeyPassphraseTitle,
          label: l10n.sshKeyPassphrase,
          obscure: true,
        );
        if (passphrase == null || !mounted) return;
      }
    } catch (e) {
      Dialogs.banner(l10n.sshKeyImportFailed('$e'), level: BannerLevel.error);
      return;
    }
    final fallback = _keys.freeName('id_key');
    final usable =
        suggested != null &&
        suggested.length <= 40 &&
        SshKeyStore.namePattern.hasMatch(suggested) &&
        _keys.byName(suggested) == null;
    final name = await _askName(usable ? suggested : fallback);
    if (name == null || !mounted) return;
    try {
      final key = await _keys.import(name, pem, passphrase: passphrase);
      if (mounted) Dialogs.success(context.l10n.sshKeyImported(key.name));
    } on SshKeyStoreException catch (e) {
      if (mounted) _storeError(e);
    } catch (e) {
      if (mounted) Dialogs.banner(context.l10n.sshKeyImportFailed('$e'), level: BannerLevel.error);
    }
  }

  void _showKey(SshKey key) {
    unawaited(
      Dialogs.show<void>(
        child: Builder(
          builder: (context) {
            final l10n = context.l10n;
            final muted = AppTextStyle.footnote.of(context).copyWith(color: context.colorScheme.onSurfaceVariant);
            return AlertDialog(
              title: key.name,
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    unawaited(_delete(key));
                  },
                  child: Text(l10n.delete, style: TextStyle(color: context.colorScheme.error)),
                ),
                TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.close)),
                TextButton(onPressed: () => unawaited(Dialogs.copy(key.publicKey)), child: Text(l10n.sshCopyPublicKey)),
              ],
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  Text('${key.typeLabel} · ${key.fingerprint}', style: muted),
                  Text(key.publicKey, style: TerminalColors.mono(12, color: context.colorScheme.onSurface)),
                  Text(l10n.sshPublicKeyHint(key.name), style: muted),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _delete(SshKey key) async {
    final l10n = context.l10n;
    final ok = await Dialogs.confirm(
      title: l10n.sshKeyDeleteTitle,
      message: l10n.sshKeyDeleteMessage(key.name),
      confirmText: l10n.delete,
      destructive: true,
    );
    if (!ok) return;
    try {
      await _keys.delete(key.name);
    } catch (e) {
      if (mounted) _storeError(e);
    }
  }

  Future<void> _removeHost(SshKnownHost host) async {
    final l10n = context.l10n;
    final ok = await Dialogs.confirm(
      title: l10n.sshKnownHostDeleteTitle,
      message: l10n.sshKnownHostDeleteMessage(host.hashed ? l10n.sshHashedHost : host.hosts),
      confirmText: l10n.delete,
      destructive: true,
    );
    if (ok) await _hosts.removeAt(host.index);
  }

  List<PopupMenuItem> _addMenu() {
    final l10n = context.l10n;
    return [
      PopupMenuItem(label: l10n.sshKeyGenerate, glyph: AppGlyphs.sparkle, onPressed: () => unawaited(_generate())),
      PopupMenuItem(label: l10n.sshKeyPaste, glyph: AppGlyphs.paste, onPressed: () => unawaited(_importClipboard())),
      PopupMenuItem(
        label: l10n.sshKeyImportFile,
        glyph: AppGlyphs.importFile,
        onPressed: () => unawaited(_importFile()),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: Listenable.merge([_keys, _hosts]),
      builder: (context, _) {
        final keys = _keys.keys;
        final loadError = _keys.loadError;
        final hosts = _hosts.entries;
        final muted = AppTextStyle.footnote.of(context).copyWith(color: context.colorScheme.onSurfaceVariant);
        return Scaffold(
          title: l10n.sshKeysTitle,
          iconActions: [
            IconButtonData(
              glyph: AppGlyphs.add,
              tooltip: l10n.sshKeyAdd,
              onPressed: null,
              menuItems: loadError == null ? _addMenu : null,
            ),
          ],
          body: SectionsView(
            children: [
              generateSection(
                title: l10n.sshKeysSection,
                items: [
                  if (loadError != null)
                    ListItem(
                      leading: GlyphIcon(AppGlyphs.warning, color: context.colorScheme.error),
                      title: Text(l10n.sshKeysLoadFailed),
                      subtitle: Text('$loadError\n${l10n.sshKeysLoadFailedHint}'),
                      trailing: Text(l10n.retry, style: TextStyle(color: context.colorScheme.primary)),
                      onTap: () => unawaited(_reload()),
                    )
                  else if (keys.isEmpty)
                    ListItem(
                      leading: const GlyphIcon(AppGlyphs.key),
                      title: Text(l10n.sshNoKeys),
                      subtitle: Text(l10n.sshNoKeysHint),
                    ),
                  for (final key in keys)
                    ListItem(
                      leading: const GlyphIcon(AppGlyphs.key),
                      title: Text(key.name),
                      subtitle: Text(
                        '${key.typeLabel}${key.encrypted ? ' · ${l10n.sshKeyEncrypted}' : ''}\n${key.fingerprint}',
                      ),
                      onTap: () => _showKey(key),
                    ),
                ],
              ),
              generateSection(
                title: l10n.sshKnownHostsSection,
                items: [
                  if (hosts.isEmpty) ListItem(title: Text(l10n.sshNoKnownHosts)),
                  for (final host in hosts)
                    ListItem(
                      leading: const GlyphIcon(AppGlyphs.verified),
                      title: Text(host.hashed ? l10n.sshHashedHost : host.hosts),
                      subtitle: Text('${host.type} · ${host.fingerprint}'),
                      trailing: const GlyphIcon(AppGlyphs.delete),
                      onTap: () => unawaited(_removeHost(host)),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Text(l10n.sshKeysSecurityNote, style: muted),
              ),
            ],
          ),
        );
      },
    );
  }
}
