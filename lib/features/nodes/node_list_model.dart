import 'package:shared_preferences/shared_preferences.dart';

import '../../models/node.dart';
import '../../state/nodes.dart';
import 'node_widgets.dart';

enum NodeSort { weight, name, cpu, memory, network, traffic, expiry }

/// The filters the overview opens the list with.
enum NodeStatusFilter { online, offline, expiring, trafficAlert }

/// 风格: cards (the default), a grid of smaller cards, or one row a node.
enum NodeLayout { list, grid, compact }

/// 布局: how many to a row and how far apart, as FlClash's ProxiesLayout.
enum NodeDensity { loose, standard, tight }

abstract final class NodeFilters {
  /// The group filter that keeps the nodes in no group.
  static const ungrouped = '__ungrouped__';
}

/// What the node list shows: the panel's nodes searched, filtered and sorted.
class NodeQuery {
  const NodeQuery({
    this.search = '',
    this.group,
    this.region,
    this.status,
    this.sort = NodeSort.weight,
    this.onlineFirst = true,
    this.hideOffline = false,
  });

  final String search;
  final String? group;
  final String? region;
  final NodeStatusFilter? status;
  final NodeSort sort;
  final bool onlineFirst;
  final bool hideOffline;

  bool _matches(Node node, NodesState state) {
    final group = this.group;
    if (group != null && group.isNotEmpty) {
      if (group == NodeFilters.ungrouped
          ? node.group.isNotEmpty
          : node.group != group) {
        return false;
      }
    }
    final region = this.region;
    if (region != null && regionFlag(node.region) != region) return false;
    if (hideOffline && !state.isOnline(node.uuid)) return false;
    final status = state.statusOf(node.uuid);
    switch (this.status) {
      case NodeStatusFilter.online when !(status?.online ?? false):
      case NodeStatusFilter.offline when status?.online ?? false:
        return false;
      case NodeStatusFilter.expiring:
        final days = node.daysLeft;
        if (days == null || days > 30) return false;
      case NodeStatusFilter.trafficAlert:
        final fraction = trafficFractionOf(node, status);
        if (fraction == null || fraction < 0.8) return false;
      default:
        break;
    }
    final query = search.trim().toLowerCase();
    if (query.isEmpty) return true;
    return [
      node.name,
      node.region,
      regionFlag(node.region),
      node.tags,
      node.group,
      node.os,
      node.publicRemark,
    ].any((field) => field != null && field.toLowerCase().contains(query));
  }

  List<Node> apply(NodesState state) {
    final list = [
      for (final node in state.nodes)
        if (_matches(node, state)) node,
    ];
    final status = state.status;
    double of(Node node, double? Function(NodeStatus status) read) {
      final item = status[node.uuid];
      return item == null ? -1 : read(item) ?? -1;
    }

    // The panel's order, as the Swift store keeps it: weight, then name.
    list.sort((a, b) {
      final weight = a.weight.compareTo(b.weight);
      if (weight != 0) return weight;
      final name = a.displayName.compareTo(b.displayName);
      return name != 0 ? name : a.uuid.compareTo(b.uuid);
    });
    final order = {for (final (i, node) in list.indexed) node.uuid: i};
    void sortBy(int Function(Node a, Node b) compare) => list.sort((a, b) {
      final result = compare(a, b);
      return result != 0 ? result : order[a.uuid]!.compareTo(order[b.uuid]!);
    });

    switch (sort) {
      case NodeSort.weight:
        break;
      case NodeSort.name:
        sortBy(
          (a, b) => a.displayName.toLowerCase().compareTo(
            b.displayName.toLowerCase(),
          ),
        );
      case NodeSort.cpu:
        sortBy((a, b) => of(b, (s) => s.cpu).compareTo(of(a, (s) => s.cpu)));
      case NodeSort.memory:
        sortBy(
          (a, b) => of(
            b,
            (s) => s.ramFraction,
          ).compareTo(of(a, (s) => s.ramFraction)),
        );
      case NodeSort.network:
        double speed(NodeStatus s) => (s.netIn ?? 0) + (s.netOut ?? 0);
        sortBy((a, b) => of(b, speed).compareTo(of(a, speed)));
      case NodeSort.traffic:
        double traffic(NodeStatus s) =>
            (s.netTotalUp ?? 0) + (s.netTotalDown ?? 0);
        sortBy((a, b) => of(b, traffic).compareTo(of(a, traffic)));
      case NodeSort.expiry:
        final far = DateTime(9999);
        DateTime at(Node node) =>
            node.daysLeft == null ? far : node.expiredAt ?? far;
        sortBy((a, b) => at(a).compareTo(at(b)));
    }
    if (!onlineFirst) return list;
    return [
      ...list.where((node) => state.isOnline(node.uuid)),
      ...list.where((node) => !state.isOnline(node.uuid)),
    ];
  }
}

/// The list's own settings, kept under `nodes.*`.
abstract final class NodeListPrefs {
  static const _sort = 'nodes.sort';
  static const _group = 'nodes.group';
  static const _onlineFirst = 'nodes.onlineFirst';
  static const _layout = 'nodes.layout';
  static const _density = 'nodes.density';
  static const _size = 'nodes.size';
  static const _icon = 'nodes.icon';
  static const _hideOffline = 'nodes.hideOffline';

  static T _enum<T extends Enum>(
    SharedPreferences prefs,
    String key,
    List<T> values,
    T fallback,
  ) => values.firstWhere(
    (value) => value.name == prefs.getString(key),
    orElse: () => fallback,
  );

  static NodeDensity density(SharedPreferences prefs) =>
      _enum(prefs, _density, NodeDensity.values, NodeDensity.standard);

  static NodeCardSize size(SharedPreferences prefs) =>
      _enum(prefs, _size, NodeCardSize.values, NodeCardSize.standard);

  static NodeIconStyle icon(SharedPreferences prefs) =>
      _enum(prefs, _icon, NodeIconStyle.values, NodeIconStyle.flag);

  static bool hideOffline(SharedPreferences prefs) =>
      prefs.getBool(_hideOffline) ?? false;

  static void setDensity(SharedPreferences prefs, NodeDensity value) =>
      prefs.setString(_density, value.name);

  static void setSize(SharedPreferences prefs, NodeCardSize value) =>
      prefs.setString(_size, value.name);

  static void setIcon(SharedPreferences prefs, NodeIconStyle value) =>
      prefs.setString(_icon, value.name);

  static void setHideOffline(SharedPreferences prefs, bool value) =>
      prefs.setBool(_hideOffline, value);

  static NodeSort sort(SharedPreferences prefs) => NodeSort.values.firstWhere(
    (sort) => sort.name == prefs.getString(_sort),
    orElse: () => NodeSort.weight,
  );

  static String? group(SharedPreferences prefs) {
    final group = prefs.getString(_group);
    return group == null || group.isEmpty ? null : group;
  }

  static bool onlineFirst(SharedPreferences prefs) =>
      prefs.getBool(_onlineFirst) ?? true;

  static NodeLayout layout(SharedPreferences prefs) =>
      NodeLayout.values.firstWhere(
        (layout) => layout.name == prefs.getString(_layout),
        orElse: () => NodeLayout.list,
      );

  static void setSort(SharedPreferences prefs, NodeSort sort) =>
      prefs.setString(_sort, sort.name);

  static void setGroup(SharedPreferences prefs, String? group) =>
      prefs.setString(_group, group ?? '');

  static void setOnlineFirst(SharedPreferences prefs, bool value) =>
      prefs.setBool(_onlineFirst, value);

  static void setLayout(SharedPreferences prefs, NodeLayout layout) =>
      prefs.setString(_layout, layout.name);
}
