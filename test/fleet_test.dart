import 'package:flutter_test/flutter_test.dart';
import 'package:komari/features/exec/exec_tasks_page.dart';
import 'package:komari/features/manage/agent_versions.dart';

void main() {
  group('agent versions', () {
    const fleet = AgentFleet(hosted: '2.1.0', hostedRs: '0.3.0');

    test('compares x.y.z, with rs- and v prefixes', () {
      expect(AgentFleet.compare('2.0.9', '2.1.0'), lessThan(0));
      expect(AgentFleet.compare('v2.1.0', '2.1.0'), 0);
      expect(AgentFleet.compare('rs-0.3.1', '0.3.0'), greaterThan(0));
      expect(AgentFleet.compare('snapshot-abc', '2.1.0'), isNull);
    });

    test('a Go agent is measured against VERSION, a Rust one against VERSION-rs', () {
      expect(fleet.isOutdated('2.0.4'), isTrue);
      expect(fleet.isOutdated('2.1.0'), isFalse);
      expect(fleet.isOutdated('rs-0.2.0'), isTrue);
      expect(fleet.isOutdated('rs-0.3.0'), isFalse);
      expect(fleet.labelFor('rs-0.2.0'), 'rs-0.3.0');
      expect(fleet.labelFor('2.0.4'), '2.1.0');
    });

    test('only agents new enough take the switch; unknown versions are left alone', () {
      expect(fleet.canUpgrade('2.0.4'), isTrue);
      expect(fleet.canUpgrade('2.0.3'), isFalse);
      expect(fleet.canUpgrade('rs-0.1.9'), isFalse);
      expect(fleet.canUpgrade('dev'), isFalse);
      expect(const AgentFleet().isOutdated('1.0.0'), isFalse);
    });
  });

  test('a panel task reads its command, nodes and outcome', () {
    final task = ExecTask({
      'task_id': 't1',
      'command': 'uptime',
      'clients': ['a', 'b', 'c'],
      'results': [
        {
          'client': 'a',
          'result': 'up',
          'exit_code': 0,
          'finished_at': '2026-12-20T10:00:05Z',
          'created_at': '2026-12-20T10:00:00Z',
        },
        {
          'client': 'b',
          'result': 'err',
          'exit_code': 1,
          'finished_at': '2026-12-20T10:00:06Z',
          'created_at': '2026-12-20T09:59:59Z',
        },
        {'client': 'c', 'result': '', 'exit_code': null, 'finished_at': null, 'created_at': '2026-12-20T10:00:01Z'},
      ],
    });
    expect(task.clients, ['a', 'b', 'c']);
    expect(task.succeeded, 1);
    expect(task.failed, 1);
    expect(task.startedAt, DateTime.utc(2026, 12, 20, 9, 59, 59).toLocal());
  });
}
