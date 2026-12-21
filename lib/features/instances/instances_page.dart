import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/instance.dart';
import '../../state/instances.dart';
import '../../widgets/dialogs.dart';
import 'instance_form_page.dart';

/// 面板列表：切换、编辑、删除、添加
class InstancesPage extends ConsumerWidget {
  const InstancesPage({super.key});

  String _modeLabel(BuildContext context, AuthMode mode) => switch (mode) {
    AuthMode.password => context.l10n.authPassword,
    AuthMode.apiKey => context.l10n.authApiKey,
    AuthMode.guest => context.l10n.authGuest,
  };

  Future<void> _delete(BuildContext context, WidgetRef ref, Instance instance) async {
    final ok = await Dialogs.confirm(
      message: context.l10n.deleteInstanceMessage(instance.displayName),
      destructive: true,
      confirmText: context.l10n.delete,
    );
    if (ok) await ref.read(instancesProvider.notifier).delete(instance.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(instancesProvider);
    return Scaffold(
      title: l10n.instancesTitle,
      primaryAction: IconButtonData(
        glyph: AppGlyphs.add,
        tooltip: l10n.addInstance,
        onPressed: () => pushPage(context, const InstanceFormPage()),
      ),
      body: SectionsView(
        children: [
          generateSection(
            items: [
              for (final instance in state.list)
                ListItem(
                  leading: GlyphIcon(instance.id == state.selectedId ? AppGlyphs.checkCircle : AppGlyphs.computer),
                  title: Text(instance.displayName),
                  subtitle: Text('${instance.displayHost} · ${_modeLabel(context, instance.authMode)}'),
                  trailing: MinIconButtonTheme(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: l10n.edit,
                          icon: const GlyphIcon(AppGlyphs.edit),
                          onPressed: () => pushPage(context, InstanceFormPage(instance: instance)),
                        ),
                        IconButton(
                          tooltip: l10n.delete,
                          icon: const GlyphIcon(AppGlyphs.delete),
                          onPressed: () => _delete(context, ref, instance),
                        ),
                      ],
                    ),
                  ),
                  onTap: () => ref.read(instancesProvider.notifier).select(instance.id),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
