import 'dart:async';

import 'package:dio/dio.dart' show ResponseType;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../api/komari_exception.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../state/instances.dart';
import '../../util/json.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/value_text.dart';
import 'manage_widgets.dart';

/// 一键部署指令：移植自 komari-web 的 servers/installCommand.ts、useInstallOptions.ts、InstallOptionFields.tsx。
/// 平台、功能开关与「勾选后才生效」的输入项与网页一致；主控地址优先用设置里的脚本域名（script_domain），否则用当前实例的地址。
/// 含 Rust 版 Agent（--install-variant rust，仅 Linux）。
class ClientInstallPage extends ConsumerStatefulWidget {
  const ClientInstallPage({super.key, required this.nodeName, required this.token, this.showsToken = false});

  final String nodeName;
  final String token;

  /// 新添加的节点同时展示 Token
  final bool showsToken;

  @override
  ConsumerState<ClientInstallPage> createState() => _ClientInstallPageState();
}

enum InstallPlatform { linux, windows, macos, docker }

/// 需要勾选才生效的输入项
enum InstallField {
  installVersion,
  ghproxy,
  dir,
  serviceName,
  includeNics,
  excludeNics,
  includeMountpoints,
  interval,
  monthRotate,
}

/// 对应网页的 InstallOptions 与各个 enableXxx 开关
class InstallOptions {
  InstallPlatform platform = InstallPlatform.linux;
  bool disableWebSsh = false;
  bool disableAutoUpdate = false;
  bool ignoreUnsafeCert = false;
  bool memoryIncludeCache = false;
  bool getIpAddrFromNic = false;
  bool enableGpu = false;
  bool rustAgent = false;
  final Set<InstallField> enabled = {};
  final Map<InstallField, String> values = {};

  String value(InstallField field) => (values[field] ?? '').trim();

  static const agentRepository = 'wugan666/komari-agent';
  static const _installOnlyFlags = {
    '--install-ghproxy',
    '--install-dir',
    '--install-service-name',
    '--install-version',
  };

  /// buildInstallCommand：identityArgs 为 ['-t', token]
  String command({required String endpoint, required String token}) {
    final host = stripTrailingSlashes(endpoint);
    // 控制器自身提供的 Agent 安装包入口（install.sh + 二进制 + 校验）
    final controllerBase = '$host/download/agent';
    final args = <String>['-e', host, '-t', token];
    if (disableWebSsh) args.add('--disable-web-ssh');
    if (disableAutoUpdate) args.add('--disable-auto-update');
    if (ignoreUnsafeCert) args.add('--ignore-unsafe-cert');
    if (memoryIncludeCache) args.add('--memory-include-cache');
    if (getIpAddrFromNic) args.add('--get-ip-addr-from-nic');
    if (enableGpu) args.add('--gpu');
    // Rust 精简版只有 Linux 二进制；其他平台忽略该选项
    if (rustAgent && platform == InstallPlatform.linux) args.addAll(['--install-variant', 'rust']);

    bool on(InstallField f) => enabled.contains(f) && value(f).isNotEmpty;
    if (on(InstallField.ghproxy)) {
      final proxy = value(InstallField.ghproxy);
      args.addAll(['--install-ghproxy', stripTrailingSlashes(proxy.startsWith('http') ? proxy : 'http://$proxy')]);
    }
    if (on(InstallField.dir)) args.addAll(['--install-dir', value(InstallField.dir)]);
    if (on(InstallField.serviceName)) args.addAll(['--install-service-name', value(InstallField.serviceName)]);
    if (on(InstallField.installVersion)) args.addAll(['--install-version', value(InstallField.installVersion)]);
    if (on(InstallField.includeNics)) args.addAll(['--include-nics', value(InstallField.includeNics)]);
    if (on(InstallField.excludeNics)) args.addAll(['--exclude-nics', value(InstallField.excludeNics)]);
    if (on(InstallField.includeMountpoints)) {
      args.addAll(['--include-mountpoint', value(InstallField.includeMountpoints)]);
    }
    if (enabled.contains(InstallField.interval)) {
      var interval = '1';
      final parsed = double.tryParse(value(InstallField.interval));
      if (parsed != null && parsed.isFinite && parsed >= 1) interval = jsNumber(parsed);
      args.addAll(['-i', interval]);
    }
    if (enabled.contains(InstallField.monthRotate)) {
      final rotate = value(InstallField.monthRotate);
      args.addAll(['--month-rotate', rotate.isEmpty ? '1' : rotate]);
    }

    final installSh = '$controllerBase/install.sh';
    switch (platform) {
      case InstallPlatform.linux:
        // 从控制器下载 install.sh，并用 KOMARI_DL_BASE 让其直接取控制器的二进制与校验
        return 'wget -qO- ${quote(installSh)} | sudo KOMARI_DL_BASE=${quote(controllerBase)} bash -s -- ${quoteAll(args)}';
      case InstallPlatform.windows:
        final installPs1 = '$controllerBase/install.ps1';
        // 不使用 $env:，整条指令粘贴到 cmd 或 PowerShell 都不会被外层提前展开
        final buffer = StringBuffer('powershell.exe -NoProfile -ExecutionPolicy Bypass -Command ')
          ..write('"[Environment]::SetEnvironmentVariable(\'KOMARI_DL_BASE\',${powerShell(controllerBase)});')
          ..write(' iwr ${powerShell(installPs1)} -UseBasicParsing -OutFile \'install.ps1\'; &')
          ..write(" '.\\install.ps1'");
        for (final arg in args) {
          buffer.write(' ${powerShell(arg)}');
        }
        buffer.write('"');
        return buffer.toString();
      case InstallPlatform.macos:
        return 'KOMARI_DL_BASE=${quote(controllerBase)} zsh <(curl -sL ${quote(installSh)}) ${quoteAll(args)}';
      case InstallPlatform.docker:
        // Docker 运行时不支持安装脚本专用参数，剔除它们及其取值
        final dockerArgs = <String>[];
        for (var i = 0; i < args.length; i++) {
          if (_installOnlyFlags.contains(args[i])) {
            i++;
            continue;
          }
          dockerArgs.add(args[i]);
        }
        return 'docker run -d --name komari-agent --restart=always ghcr.io/$agentRepository:latest ${quoteAll(dockerArgs)}';
    }
  }

  /// installCommand.ts：设置了脚本域名时用它（没写协议一律补 https://，指令以 root 执行），否则用 fallback
  static String endpoint(String? scriptDomain, String fallback) {
    final domain = stripTrailingSlashes(scriptDomain?.trim() ?? '');
    if (domain.isEmpty) return fallback;
    final lower = domain.toLowerCase();
    return lower.startsWith('http://') || lower.startsWith('https://') ? domain : 'https://$domain';
  }

  // utils/shellQuote.ts 的移植

  static String stripTrailingSlashes(String value) {
    var text = value;
    while (text.endsWith('/')) {
      text = text.substring(0, text.length - 1);
    }
    return text;
  }

  static final _unsafe = RegExp(r'''[\s"'\\$`!#&*();<>?\[\]^{|}~]''');

  /// quoteShellArg
  static String quote(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return "''";
    if (!_unsafe.hasMatch(trimmed)) return trimmed;
    return "'${trimmed.replaceAll("'", "'\\''")}'";
  }

  static String quoteAll(List<String> args) => args.map(quote).join(' ');

  /// quotePowerShellArg
  static String powerShell(String value) => "'${value.trim().replaceAll("'", "''")}'";

  /// 与 JS 的 String(number) 一致：整数不带小数点
  static String jsNumber(double value) {
    if (value == value.roundToDouble() && value.abs() < 1e15) return value.toInt().toString();
    return value.toString();
  }
}

class _ClientInstallPageState extends ConsumerState<ClientInstallPage> {
  final _options = InstallOptions();
  final _controllers = {for (final f in InstallField.values) f: TextEditingController()};

  /// Whether the panel serves the agent packages the commands download
  /// (wugan666/komari does, at /download/agent; the original Komari doesn't).
  bool _served = true;

  /// admin:getSettings 的 script_domain；读不到（无权限、旧版主控）时为 null
  String? _scriptDomain;

  @override
  void initState() {
    super.initState();
    unawaited(_checkSnapshotBackend());
    unawaited(_checkAgentPackages());
    unawaited(_loadScriptDomain());
  }

  Future<void> _loadScriptDomain() async {
    final client = ref.read(clientProvider);
    if (client == null) return;
    try {
      final settings = asMap(await client.call('admin:getSettings'));
      final domain = asString(settings['script_domain'])?.trim() ?? '';
      if (domain.isNotEmpty && mounted) setState(() => _scriptDomain = domain);
    } catch (_) {}
  }

  Future<void> _checkAgentPackages() async {
    final client = ref.read(clientProvider);
    if (client == null) return;
    try {
      await client.send<String>(
        'GET',
        '/download/agent/install.sh',
        responseType: ResponseType.plain,
        timeout: const Duration(seconds: 10),
      );
    } on KomariException catch (e) {
      // Only a clear "not here" counts; a network hiccup leaves the commands.
      if (e.kind == KomariErrorKind.http && e.code == 404 && mounted) {
        setState(() => _served = false);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// 主控是 snapshot 版本时自动勾选「指定安装版本」并填入 snapshot（useInstallOptions.ts）
  Future<void> _checkSnapshotBackend() async {
    final client = ref.read(clientProvider);
    if (client == null) return;
    try {
      final info = asMap(await client.call('common:getVersion'));
      final version = (asString(info['version']) ?? '').trim().toLowerCase();
      if (!version.startsWith('snapshot') || !mounted) return;
      setState(() {
        _options.enabled.add(InstallField.installVersion);
        if (_options.value(InstallField.installVersion).isEmpty) _setValue(InstallField.installVersion, 'snapshot');
      });
    } catch (_) {}
  }

  void _setValue(InstallField field, String value) {
    _options.values[field] = value;
    _controllers[field]!.text = value;
  }

  /// 勾选框关闭时清空对应输入；采集间隔与月重置日开启时默认填 1（与网页一致）
  void _toggleField(InstallField field, bool on) {
    setState(() {
      if (on) {
        _options.enabled.add(field);
        if ((field == InstallField.interval || field == InstallField.monthRotate) && _options.value(field).isEmpty) {
          _setValue(field, '1');
        }
      } else {
        _options.enabled.remove(field);
        _setValue(field, '');
      }
    });
  }

  String _fieldTitle(InstallField field) {
    final l10n = context.l10n;
    return switch (field) {
      InstallField.installVersion => l10n.manageOptInstallVersion,
      InstallField.ghproxy => l10n.manageOptGhproxy,
      InstallField.dir => l10n.manageOptDir,
      InstallField.serviceName => l10n.manageOptServiceName,
      InstallField.includeNics => l10n.manageOptIncludeNics,
      InstallField.excludeNics => l10n.manageOptExcludeNics,
      InstallField.includeMountpoints => l10n.manageOptIncludeMountpoints,
      InstallField.interval => l10n.manageOptInterval,
      InstallField.monthRotate => l10n.manageOptMonthRotate,
    };
  }

  String _fieldHint(InstallField field) {
    final l10n = context.l10n;
    return switch (field) {
      InstallField.installVersion => 'snapshot',
      InstallField.ghproxy => 'https://ghfast.top/',
      InstallField.dir => l10n.manageOptDirHint,
      InstallField.serviceName => l10n.manageOptServiceNameHint,
      InstallField.includeNics => 'eth0,eth1',
      InstallField.excludeNics => 'lo',
      InstallField.includeMountpoints => '/;/home;/var',
      InstallField.interval => '1',
      InstallField.monthRotate => '1',
    };
  }

  TextInputType _fieldKeyboard(InstallField field) => switch (field) {
    InstallField.ghproxy => TextInputType.url,
    InstallField.interval => const TextInputType.numberWithOptions(decimal: true),
    InstallField.monthRotate => TextInputType.number,
    _ => TextInputType.text,
  };

  List<Widget> _optionField(InstallField field) {
    final on = _options.enabled.contains(field);
    return [
      ListItem.toggle(title: Text(_fieldTitle(field)), value: on, onChanged: (v) => _toggleField(field, v)),
      if (on)
        DecorationListItem(
          title: TextField(
            controller: _controllers[field],
            keyboardType: _fieldKeyboard(field),
            autocorrect: false,
            enableSuggestions: false,
            style: AppTextStyle.body.of(context).copyWith(fontFamily: 'monospace'),
            decoration: InputDecoration.collapsed(border: const NoInputBorder(), hintText: _fieldHint(field)),
            onChanged: (v) => setState(() => _options.values[field] = v),
          ),
        ),
    ];
  }

  Widget _toggle(String title, bool value, ValueChanged<bool> onChanged, {String? subtitle}) => ListItem.toggle(
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle),
    value: value,
    onChanged: (v) => setState(() => onChanged(v)),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final client = ref.watch(clientProvider);
    final endpoint = InstallOptions.endpoint(_scriptDomain, client?.baseUri.toString() ?? '');
    final command = _options.command(endpoint: endpoint, token: widget.token);
    final mono = AppTextStyle.footnote.of(context).copyWith(fontFamily: 'monospace');
    return Scaffold(
      title: l10n.manageInstallCommand,
      body: SectionsView(
        children: [
          if (widget.showsToken)
            generateSection(
              title: l10n.manageTokenTitle,
              footer: l10n.manageTokenCreatedFooter,
              items: [
                ListItem(
                  title: SelectableText(widget.token, style: mono),
                  trailing: MinIconButtonTheme(
                    child: IconButton(
                      tooltip: l10n.manageCopyToken,
                      icon: const GlyphIcon(AppGlyphs.copy),
                      onPressed: () => Dialogs.copy(widget.token),
                    ),
                  ),
                ),
              ],
            ),
          if (!_served)
            InlineNotice(
              message: l10n.manageInstallUnsupported,
              level: BannerLevel.info,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            ),
          // The commands download from the panel: nothing to show without it.
          if (_served) ...[
            generateSection(
              items: [
                if (widget.nodeName.isNotEmpty)
                  ListItem(title: Text(l10n.manageNodeLabel), trailing: ValueText(widget.nodeName)),
                DecorationListItem(
                  title: SegmentedControl<InstallPlatform>(
                    segments: const [
                      (InstallPlatform.linux, 'Linux'),
                      (InstallPlatform.windows, 'Windows'),
                      (InstallPlatform.macos, 'macOS'),
                      (InstallPlatform.docker, 'Docker'),
                    ],
                    value: _options.platform,
                    onChanged: (p) => setState(() => _options.platform = p),
                  ),
                ),
              ],
            ),
            generateSection(
              title: l10n.manageInstallOptions,
              items: [
                _toggle(l10n.manageOptDisableWebSsh, _options.disableWebSsh, (v) => _options.disableWebSsh = v),
                _toggle(
                  l10n.manageOptDisableAutoUpdate,
                  _options.disableAutoUpdate,
                  (v) => _options.disableAutoUpdate = v,
                ),
                _toggle(
                  l10n.manageOptIgnoreUnsafeCert,
                  _options.ignoreUnsafeCert,
                  (v) => _options.ignoreUnsafeCert = v,
                ),
                _toggle(
                  l10n.manageOptMemoryIncludeCache,
                  _options.memoryIncludeCache,
                  (v) => _options.memoryIncludeCache = v,
                  subtitle: l10n.manageOptMemoryIncludeCacheHint,
                ),
                _toggle(l10n.manageOptIpFromNic, _options.getIpAddrFromNic, (v) => _options.getIpAddrFromNic = v),
                _toggle(l10n.manageOptGpu, _options.enableGpu, (v) => _options.enableGpu = v),
                _toggle(
                  l10n.manageOptRustAgent,
                  _options.rustAgent,
                  (v) => _options.rustAgent = v,
                  subtitle: l10n.manageOptRustAgentHint,
                ),
              ],
            ),
            generateSection(
              title: l10n.manageAdvancedOptions,
              footer: _options.enabled.contains(InstallField.monthRotate) ? l10n.manageOptMonthRotateHint : null,
              items: [for (final field in InstallField.values) ..._optionField(field)],
            ),
            generateSection(
              title: l10n.manageCommandTitle,
              footer: _options.rustAgent && _options.platform != InstallPlatform.linux
                  ? l10n.manageRustLinuxOnly
                  : null,
              items: [
                DecorationListItem(title: SelectableText(command, style: mono)),
                ListItem(
                  leading: const GlyphIcon(AppGlyphs.copy),
                  title: Text(l10n.manageCopyCommand),
                  onTap: () => Dialogs.copy(command),
                ),
                ListItem(
                  leading: const GlyphIcon(AppGlyphs.export),
                  title: Text(l10n.manageShareCommand),
                  onTap: () => SharePlus.instance.share(ShareParams(text: command)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
