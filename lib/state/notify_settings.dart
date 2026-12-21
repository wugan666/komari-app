import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'providers.dart';

/// 安卓后台轮询的通知类型开关（每个面板是否通知在 Instance.notify）
class NotifyTypes {
  const NotifyTypes({this.offline = true, this.expiry = true, this.traffic = true});

  final bool offline;
  final bool expiry;
  final bool traffic;

  static NotifyTypes read(SharedPreferences prefs) => NotifyTypes(
    offline: prefs.getBool('notify.offline') ?? true,
    expiry: prefs.getBool('notify.expiry') ?? true,
    traffic: prefs.getBool('notify.traffic') ?? true,
  );

  Future<void> write(SharedPreferences prefs) async {
    await prefs.setBool('notify.offline', offline);
    await prefs.setBool('notify.expiry', expiry);
    await prefs.setBool('notify.traffic', traffic);
  }

  NotifyTypes copyWith({bool? offline, bool? expiry, bool? traffic}) =>
      NotifyTypes(offline: offline ?? this.offline, expiry: expiry ?? this.expiry, traffic: traffic ?? this.traffic);
}

final notifyTypesProvider = NotifierProvider<NotifyTypesNotifier, NotifyTypes>(NotifyTypesNotifier.new);

class NotifyTypesNotifier extends Notifier<NotifyTypes> {
  @override
  NotifyTypes build() => NotifyTypes.read(ref.watch(prefsProvider));

  void update(NotifyTypes value) {
    state = value;
    value.write(ref.read(prefsProvider));
  }
}
