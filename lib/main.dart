import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api/komari_client.dart';
import 'app/app.dart';
import 'features/node_detail/detail_cards.dart';
import 'native/background.dart';
import 'native/deeplink.dart';
import 'native/native_bridge.dart';
import 'native/push.dart';
import 'state/providers.dart';
import 'state/repository.dart';
import 'widgets/step_up.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  KomariClient.stepUpHandler = promptStepUp;
  final repo = await InstanceRepository.load();
  migrateNodeDetailLayout(repo.prefs);
  final container = ProviderContainer(
    overrides: [prefsProvider.overrideWithValue(repo.prefs), repositoryProvider.overrideWithValue(repo)],
  );
  runApp(UncontrolledProviderScope(container: container, child: const KomariApp()));
  DeepLinks.attach(container);
  unawaited(BackgroundService.init(repo));
  unawaited(PushService.init(repo));
  unawaited(NativeBridge.syncInstances(repo));
}
