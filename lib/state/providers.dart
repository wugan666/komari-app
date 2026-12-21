import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'repository.dart';

/// 在 main() 里用 overrideWithValue 注入
final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError('prefsProvider'));
final repositoryProvider = Provider<InstanceRepository>((ref) => throw UnimplementedError('repositoryProvider'));
