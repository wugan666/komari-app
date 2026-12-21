import 'package:dio/dio.dart';

import '../../api/komari_client.dart';
import '../../util/dates.dart';
import '../../util/json.dart';

/// The agent versions the panel hosts and the connection conflicts it saw,
/// as the web's useAgentFleet.ts: an outdated agent upgrades in place
/// (admin:switchAgentVersion) once it is new enough to take the order.
class AgentFleet {
  const AgentFleet({this.hosted = '', this.hostedRs = '', this.conflicts = const {}});

  /// /download/agent/VERSION and VERSION-rs; empty when the panel hosts none.
  final String hosted;
  final String hostedRs;
  final Map<String, AgentConflict> conflicts;

  /// The oldest agents that take a version switch from the panel.
  static const minRemoteUpgrade = '2.0.4';
  static const minRemoteUpgradeRs = '0.2.0';

  static bool isRust(String version) => version.trim().toLowerCase().startsWith('rs-');

  static List<int>? _parse(String version) {
    final match = RegExp(r'^(?:rs-)?v?(\d+)\.(\d+)\.(\d+)$', caseSensitive: false).firstMatch(version.trim());
    if (match == null) return null;
    return [for (var i = 1; i <= 3; i++) int.parse(match.group(i)!)];
  }

  /// Negative when a is older; null when either is no x.y.z (a snapshot).
  static int? compare(String a, String b) {
    final left = _parse(a), right = _parse(b);
    if (left == null || right == null) return null;
    for (var i = 0; i < 3; i++) {
      if (left[i] != right[i]) return left[i] - right[i];
    }
    return 0;
  }

  /// The hosted version for this agent's kind (Go or Rust).
  String hostedFor(String version) => isRust(version) ? hostedRs : hosted;

  /// The version to show for a hosted one: Rust agents report theirs with rs-.
  String labelFor(String version) {
    final target = hostedFor(version);
    return target.isNotEmpty && isRust(version) ? 'rs-$target' : target;
  }

  bool isOutdated(String version) {
    final target = hostedFor(version);
    return target.isNotEmpty && (compare(version, target) ?? 0) < 0;
  }

  static bool supportsRemoteUpgrade(String version) =>
      (compare(version, isRust(version) ? minRemoteUpgradeRs : minRemoteUpgrade) ?? -1) >= 0;

  bool canUpgrade(String version) => isOutdated(version) && supportsRemoteUpgrade(version);

  /// Loads what it can: an older panel without hosted agents or conflicts
  /// just has none.
  static Future<AgentFleet> load(KomariClient client) async {
    Future<String> version(String name) async {
      try {
        final response = await client.send<String>(
          'GET',
          '/download/agent/$name',
          responseType: ResponseType.plain,
          timeout: const Duration(seconds: 10),
        );
        final text = (response.data ?? '').trim();
        return _parse(text) == null ? '' : text;
      } catch (_) {
        return '';
      }
    }

    Future<Map<String, AgentConflict>> conflicts() async {
      try {
        final map = asMap(await client.call('admin:getAgentConflicts', const <String, dynamic>{}));
        return {for (final e in map.entries) e.key: AgentConflict.fromJson(asMap(e.value))};
      } catch (_) {
        return const {};
      }
    }

    final results = await Future.wait<Object>([version('VERSION'), version('VERSION-rs'), conflicts()]);
    return AgentFleet(
      hosted: results[0] as String,
      hostedRs: results[1] as String,
      conflicts: results[2] as Map<String, AgentConflict>,
    );
  }
}

/// Several agent processes take turns on one node's token.
class AgentConflict {
  const AgentConflict({required this.takeovers, this.lastAt, this.lastIp = ''});

  factory AgentConflict.fromJson(Map<String, dynamic> json) => AgentConflict(
    takeovers: asInt(json['takeovers']) ?? 0,
    lastAt: parseKomariDate(json['last_at']),
    lastIp: asString(json['last_ip']) ?? '',
  );

  final int takeovers;
  final DateTime? lastAt;
  final String lastIp;
}
