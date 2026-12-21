import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

export 'package:prism_ui/navigator.dart' show rootNavigatorKey;

/// 推入一个新页面（手机卡片转场，宽屏淡入）
Future<T?> pushPage<T>(BuildContext context, Widget page) => BaseNavigator.push<T>(context, page);
