import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// No description provided for @add.
  ///
  /// In zh, this message translates to:
  /// **'添加'**
  String get add;

  /// No description provided for @addInstance.
  ///
  /// In zh, this message translates to:
  /// **'添加面板'**
  String get addInstance;

  /// No description provided for @agoHours.
  ///
  /// In zh, this message translates to:
  /// **'{n} 小时'**
  String agoHours(int n);

  /// No description provided for @agoMinutes.
  ///
  /// In zh, this message translates to:
  /// **'{n} 分钟'**
  String agoMinutes(int n);

  /// No description provided for @agoSeconds.
  ///
  /// In zh, this message translates to:
  /// **'{n} 秒'**
  String agoSeconds(int n);

  /// No description provided for @alertChannel.
  ///
  /// In zh, this message translates to:
  /// **'节点告警'**
  String get alertChannel;

  /// No description provided for @alertChannelDescription.
  ///
  /// In zh, this message translates to:
  /// **'离线、到期、流量提醒'**
  String get alertChannelDescription;

  /// No description provided for @alertExpiry.
  ///
  /// In zh, this message translates to:
  /// **'{node} 将在 {days} 天内到期'**
  String alertExpiry(String node, int days);

  /// No description provided for @alertOffline.
  ///
  /// In zh, this message translates to:
  /// **'{node} 离线'**
  String alertOffline(String node);

  /// No description provided for @alertOnline.
  ///
  /// In zh, this message translates to:
  /// **'{node} 已恢复在线'**
  String alertOnline(String node);

  /// No description provided for @alertTraffic.
  ///
  /// In zh, this message translates to:
  /// **'{node} 流量已用 {percent}%'**
  String alertTraffic(String node, int percent);

  /// No description provided for @appName.
  ///
  /// In zh, this message translates to:
  /// **'Komari'**
  String get appName;

  /// No description provided for @authApiKey.
  ///
  /// In zh, this message translates to:
  /// **'API Key'**
  String get authApiKey;

  /// No description provided for @authGuest.
  ///
  /// In zh, this message translates to:
  /// **'游客'**
  String get authGuest;

  /// No description provided for @authMode.
  ///
  /// In zh, this message translates to:
  /// **'登录方式'**
  String get authMode;

  /// No description provided for @authPassword.
  ///
  /// In zh, this message translates to:
  /// **'账号密码'**
  String get authPassword;

  /// No description provided for @autostartHint.
  ///
  /// In zh, this message translates to:
  /// **'小米、华为、OPPO、vivo 等系统还要允许 Komari 自启动、后台运行'**
  String get autostartHint;

  /// No description provided for @autostartTitle.
  ///
  /// In zh, this message translates to:
  /// **'自启动与后台管理'**
  String get autostartTitle;

  /// No description provided for @back.
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get back;

  /// No description provided for @batchActions.
  ///
  /// In zh, this message translates to:
  /// **'操作'**
  String get batchActions;

  /// No description provided for @batchAlertsOff.
  ///
  /// In zh, this message translates to:
  /// **'关闭离线告警'**
  String get batchAlertsOff;

  /// No description provided for @batchAlertsOn.
  ///
  /// In zh, this message translates to:
  /// **'开启离线告警'**
  String get batchAlertsOn;

  /// No description provided for @batchDone.
  ///
  /// In zh, this message translates to:
  /// **'已更新 {n} 个节点'**
  String batchDone(int n);

  /// No description provided for @batchFailed.
  ///
  /// In zh, this message translates to:
  /// **'{total} 个中有 {failed} 个失败：{error}'**
  String batchFailed(int failed, int total, String error);

  /// No description provided for @batchFooter.
  ///
  /// In zh, this message translates to:
  /// **'勾选节点后，从右上角选择操作。'**
  String get batchFooter;

  /// No description provided for @batchGroupHint.
  ///
  /// In zh, this message translates to:
  /// **'留空即移出分组'**
  String get batchGroupHint;

  /// No description provided for @batchHiddenMark.
  ///
  /// In zh, this message translates to:
  /// **'已隐藏'**
  String get batchHiddenMark;

  /// No description provided for @batchHide.
  ///
  /// In zh, this message translates to:
  /// **'隐藏'**
  String get batchHide;

  /// No description provided for @batchNothingToUpgrade.
  ///
  /// In zh, this message translates to:
  /// **'所选节点中没有可在线升级的 Agent'**
  String get batchNothingToUpgrade;

  /// No description provided for @batchSelectAll.
  ///
  /// In zh, this message translates to:
  /// **'全选'**
  String get batchSelectAll;

  /// No description provided for @batchSelectNone.
  ///
  /// In zh, this message translates to:
  /// **'全不选'**
  String get batchSelectNone;

  /// No description provided for @batchSelected.
  ///
  /// In zh, this message translates to:
  /// **'已选 {n} 个'**
  String batchSelected(int n);

  /// No description provided for @batchSetGroup.
  ///
  /// In zh, this message translates to:
  /// **'设置分组'**
  String get batchSetGroup;

  /// No description provided for @batchShow.
  ///
  /// In zh, this message translates to:
  /// **'取消隐藏'**
  String get batchShow;

  /// No description provided for @batchTitle.
  ///
  /// In zh, this message translates to:
  /// **'批量操作'**
  String get batchTitle;

  /// No description provided for @batchUpgradeMessage.
  ///
  /// In zh, this message translates to:
  /// **'向 {n} 个节点下发升级？其余 {skipped} 个已是最新、离线或版本过旧，将跳过。'**
  String batchUpgradeMessage(int n, int skipped);

  /// No description provided for @batteryAllowed.
  ///
  /// In zh, this message translates to:
  /// **'已允许，不受电池优化限制'**
  String get batteryAllowed;

  /// No description provided for @batteryPromptAction.
  ///
  /// In zh, this message translates to:
  /// **'去允许'**
  String get batteryPromptAction;

  /// No description provided for @batteryPromptMessage.
  ///
  /// In zh, this message translates to:
  /// **'通知靠后台每 15 分钟检查一次。系统的电池优化会推迟甚至停掉检查，导致提醒延迟或收不到。'**
  String get batteryPromptMessage;

  /// No description provided for @batteryPromptTitle.
  ///
  /// In zh, this message translates to:
  /// **'允许后台运行？'**
  String get batteryPromptTitle;

  /// No description provided for @batteryRestricted.
  ///
  /// In zh, this message translates to:
  /// **'受电池优化限制，提醒可能延迟或收不到。点按解除'**
  String get batteryRestricted;

  /// No description provided for @batteryTitle.
  ///
  /// In zh, this message translates to:
  /// **'后台运行'**
  String get batteryTitle;

  /// No description provided for @cancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get cancel;

  /// No description provided for @clearSearch.
  ///
  /// In zh, this message translates to:
  /// **'清除搜索'**
  String get clearSearch;

  /// No description provided for @close.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get close;

  /// No description provided for @confirmDelete.
  ///
  /// In zh, this message translates to:
  /// **'确认删除'**
  String get confirmDelete;

  /// No description provided for @connect.
  ///
  /// In zh, this message translates to:
  /// **'连接'**
  String get connect;

  /// No description provided for @copied.
  ///
  /// In zh, this message translates to:
  /// **'已复制'**
  String get copied;

  /// No description provided for @copy.
  ///
  /// In zh, this message translates to:
  /// **'复制'**
  String get copy;

  /// No description provided for @currentInstance.
  ///
  /// In zh, this message translates to:
  /// **'当前'**
  String get currentInstance;

  /// No description provided for @cut.
  ///
  /// In zh, this message translates to:
  /// **'剪切'**
  String get cut;

  /// No description provided for @dashAddCard.
  ///
  /// In zh, this message translates to:
  /// **'添加“{name}”'**
  String dashAddCard(String name);

  /// No description provided for @dashAddableSection.
  ///
  /// In zh, this message translates to:
  /// **'添加卡片'**
  String get dashAddableSection;

  /// No description provided for @dashAllOnline.
  ///
  /// In zh, this message translates to:
  /// **'全部在线'**
  String get dashAllOnline;

  /// No description provided for @dashCardCost.
  ///
  /// In zh, this message translates to:
  /// **'费用'**
  String get dashCardCost;

  /// No description provided for @dashCardCostDesc.
  ///
  /// In zh, this message translates to:
  /// **'按币种汇总每月、每年费用，以及 30 天内到期的节点'**
  String get dashCardCostDesc;

  /// No description provided for @dashCardExpiring.
  ///
  /// In zh, this message translates to:
  /// **'即将到期'**
  String get dashCardExpiring;

  /// No description provided for @dashCardExpiringDesc.
  ///
  /// In zh, this message translates to:
  /// **'30 天内到期的节点'**
  String get dashCardExpiringDesc;

  /// No description provided for @dashCardGroups.
  ///
  /// In zh, this message translates to:
  /// **'分组统计'**
  String get dashCardGroups;

  /// No description provided for @dashCardOffline.
  ///
  /// In zh, this message translates to:
  /// **'离线节点'**
  String get dashCardOffline;

  /// No description provided for @dashCardOnline.
  ///
  /// In zh, this message translates to:
  /// **'在线状态'**
  String get dashCardOnline;

  /// No description provided for @dashCardOnlineDesc.
  ///
  /// In zh, this message translates to:
  /// **'在线与离线的节点数'**
  String get dashCardOnlineDesc;

  /// No description provided for @dashCardPing.
  ///
  /// In zh, this message translates to:
  /// **'延迟概览'**
  String get dashCardPing;

  /// No description provided for @dashCardPingDesc.
  ///
  /// In zh, this message translates to:
  /// **'各节点近一小时的平均延迟和丢包，最差的排在前面'**
  String get dashCardPingDesc;

  /// No description provided for @dashCardRegions.
  ///
  /// In zh, this message translates to:
  /// **'地区分布'**
  String get dashCardRegions;

  /// No description provided for @dashCardResources.
  ///
  /// In zh, this message translates to:
  /// **'平均占用'**
  String get dashCardResources;

  /// No description provided for @dashCardResourcesDesc.
  ///
  /// In zh, this message translates to:
  /// **'在线节点的平均 CPU、内存与磁盘占用'**
  String get dashCardResourcesDesc;

  /// No description provided for @dashCardSpeed.
  ///
  /// In zh, this message translates to:
  /// **'实时网速'**
  String get dashCardSpeed;

  /// No description provided for @dashCardSpeedDesc.
  ///
  /// In zh, this message translates to:
  /// **'所有节点的总上传与下载速率'**
  String get dashCardSpeedDesc;

  /// No description provided for @dashCardTopCpu.
  ///
  /// In zh, this message translates to:
  /// **'高负载节点'**
  String get dashCardTopCpu;

  /// No description provided for @dashCardTopCpuDesc.
  ///
  /// In zh, this message translates to:
  /// **'CPU 占用最高的节点'**
  String get dashCardTopCpuDesc;

  /// No description provided for @dashCardTraffic.
  ///
  /// In zh, this message translates to:
  /// **'总流量'**
  String get dashCardTraffic;

  /// No description provided for @dashCardTrafficAlert.
  ///
  /// In zh, this message translates to:
  /// **'流量告警'**
  String get dashCardTrafficAlert;

  /// No description provided for @dashCardTrafficAlertDesc.
  ///
  /// In zh, this message translates to:
  /// **'流量用量达到 80% 的节点'**
  String get dashCardTrafficAlertDesc;

  /// No description provided for @dashCardTrafficDesc.
  ///
  /// In zh, this message translates to:
  /// **'所有节点的累计上传与下载'**
  String get dashCardTrafficDesc;

  /// No description provided for @dashCardUptime.
  ///
  /// In zh, this message translates to:
  /// **'运行时间'**
  String get dashCardUptime;

  /// No description provided for @dashCardUptimeDesc.
  ///
  /// In zh, this message translates to:
  /// **'24 小时内重启过的节点和运行最久的节点'**
  String get dashCardUptimeDesc;

  /// No description provided for @dashCostDue.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个节点 30 天内到期'**
  String dashCostDue(int count);

  /// No description provided for @dashCostNone.
  ///
  /// In zh, this message translates to:
  /// **'还没有节点设置价格'**
  String get dashCostNone;

  /// No description provided for @dashCostPerMonth.
  ///
  /// In zh, this message translates to:
  /// **'{amount}/月'**
  String dashCostPerMonth(String amount);

  /// No description provided for @dashCostPerYear.
  ///
  /// In zh, this message translates to:
  /// **'{amount}/年'**
  String dashCostPerYear(String amount);

  /// No description provided for @dashCpu.
  ///
  /// In zh, this message translates to:
  /// **'CPU'**
  String get dashCpu;

  /// No description provided for @dashDays.
  ///
  /// In zh, this message translates to:
  /// **'{days} 天'**
  String dashDays(int days);

  /// No description provided for @dashDisk.
  ///
  /// In zh, this message translates to:
  /// **'磁盘'**
  String get dashDisk;

  /// No description provided for @dashDone.
  ///
  /// In zh, this message translates to:
  /// **'完成'**
  String get dashDone;

  /// No description provided for @dashEditCards.
  ///
  /// In zh, this message translates to:
  /// **'编辑卡片'**
  String get dashEditCards;

  /// No description provided for @dashLongestUptime.
  ///
  /// In zh, this message translates to:
  /// **'运行最久'**
  String get dashLongestUptime;

  /// No description provided for @dashManagePanels.
  ///
  /// In zh, this message translates to:
  /// **'管理面板'**
  String get dashManagePanels;

  /// No description provided for @dashMemory.
  ///
  /// In zh, this message translates to:
  /// **'内存'**
  String get dashMemory;

  /// No description provided for @dashMore.
  ///
  /// In zh, this message translates to:
  /// **'还有 {count} 台'**
  String dashMore(int count);

  /// No description provided for @dashNoExpiring.
  ///
  /// In zh, this message translates to:
  /// **'30 天内没有到期的节点'**
  String get dashNoExpiring;

  /// No description provided for @dashNoNodes.
  ///
  /// In zh, this message translates to:
  /// **'暂无节点'**
  String get dashNoNodes;

  /// No description provided for @dashNoOnline.
  ///
  /// In zh, this message translates to:
  /// **'没有在线节点'**
  String get dashNoOnline;

  /// No description provided for @dashNoPing.
  ///
  /// In zh, this message translates to:
  /// **'还没有延迟数据'**
  String get dashNoPing;

  /// No description provided for @dashNoReboots.
  ///
  /// In zh, this message translates to:
  /// **'24 小时内没有节点重启'**
  String get dashNoReboots;

  /// No description provided for @dashNoTrafficAlert.
  ///
  /// In zh, this message translates to:
  /// **'没有节点用量超过 80%'**
  String get dashNoTrafficAlert;

  /// No description provided for @dashNodesCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 台服务器'**
  String dashNodesCount(int count);

  /// No description provided for @dashOfflineCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 台离线'**
  String dashOfflineCount(int count);

  /// No description provided for @dashPeak.
  ///
  /// In zh, this message translates to:
  /// **'峰值 {value}'**
  String dashPeak(String value);

  /// No description provided for @dashPingLoss.
  ///
  /// In zh, this message translates to:
  /// **'丢包 {value}'**
  String dashPingLoss(String value);

  /// No description provided for @dashRebootedCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个节点 24 小时内重启过'**
  String dashRebootedCount(int count);

  /// No description provided for @dashRemoveCard.
  ///
  /// In zh, this message translates to:
  /// **'移除“{name}”'**
  String dashRemoveCard(String name);

  /// No description provided for @dashResetLayout.
  ///
  /// In zh, this message translates to:
  /// **'恢复默认布局'**
  String get dashResetLayout;

  /// No description provided for @dashResizeCard.
  ///
  /// In zh, this message translates to:
  /// **'调整“{name}”的大小'**
  String dashResizeCard(String name);

  /// No description provided for @dashTotalDown.
  ///
  /// In zh, this message translates to:
  /// **'总下载'**
  String get dashTotalDown;

  /// No description provided for @dashTotalUp.
  ///
  /// In zh, this message translates to:
  /// **'总上传'**
  String get dashTotalUp;

  /// No description provided for @dashUngrouped.
  ///
  /// In zh, this message translates to:
  /// **'未分组'**
  String get dashUngrouped;

  /// No description provided for @dashUnknownRegion.
  ///
  /// In zh, this message translates to:
  /// **'未知'**
  String get dashUnknownRegion;

  /// No description provided for @daysLeft.
  ///
  /// In zh, this message translates to:
  /// **'{days} 天后到期'**
  String daysLeft(int days);

  /// No description provided for @delete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get delete;

  /// No description provided for @deleteInstanceMessage.
  ///
  /// In zh, this message translates to:
  /// **'删除面板「{name}」？保存的登录信息也会删除。'**
  String deleteInstanceMessage(String name);

  /// No description provided for @detailAgent.
  ///
  /// In zh, this message translates to:
  /// **'Agent'**
  String get detailAgent;

  /// No description provided for @detailAggregation.
  ///
  /// In zh, this message translates to:
  /// **'聚合方式'**
  String get detailAggregation;

  /// No description provided for @detailArch.
  ///
  /// In zh, this message translates to:
  /// **'架构'**
  String get detailArch;

  /// No description provided for @detailAutoRenewal.
  ///
  /// In zh, this message translates to:
  /// **'自动续费'**
  String get detailAutoRenewal;

  /// No description provided for @detailAvg.
  ///
  /// In zh, this message translates to:
  /// **'平均'**
  String get detailAvg;

  /// No description provided for @detailBillingCycle.
  ///
  /// In zh, this message translates to:
  /// **'计费周期'**
  String get detailBillingCycle;

  /// No description provided for @detailChartConnections.
  ///
  /// In zh, this message translates to:
  /// **'连接数历史'**
  String get detailChartConnections;

  /// No description provided for @detailChartCpu.
  ///
  /// In zh, this message translates to:
  /// **'CPU 历史'**
  String get detailChartCpu;

  /// No description provided for @detailChartDisk.
  ///
  /// In zh, this message translates to:
  /// **'磁盘历史'**
  String get detailChartDisk;

  /// No description provided for @detailChartGpu.
  ///
  /// In zh, this message translates to:
  /// **'GPU 历史'**
  String get detailChartGpu;

  /// No description provided for @detailChartGpuMemory.
  ///
  /// In zh, this message translates to:
  /// **'显存历史'**
  String get detailChartGpuMemory;

  /// No description provided for @detailChartLoad.
  ///
  /// In zh, this message translates to:
  /// **'负载历史'**
  String get detailChartLoad;

  /// No description provided for @detailChartMemory.
  ///
  /// In zh, this message translates to:
  /// **'内存历史'**
  String get detailChartMemory;

  /// No description provided for @detailChartNetwork.
  ///
  /// In zh, this message translates to:
  /// **'网络历史'**
  String get detailChartNetwork;

  /// No description provided for @detailChartPing.
  ///
  /// In zh, this message translates to:
  /// **'延迟'**
  String get detailChartPing;

  /// No description provided for @detailChartPingDesc.
  ///
  /// In zh, this message translates to:
  /// **'各探测任务的延迟曲线'**
  String get detailChartPingDesc;

  /// No description provided for @detailChartProcesses.
  ///
  /// In zh, this message translates to:
  /// **'进程数历史'**
  String get detailChartProcesses;

  /// No description provided for @detailChartTemperature.
  ///
  /// In zh, this message translates to:
  /// **'温度历史'**
  String get detailChartTemperature;

  /// No description provided for @detailConnections.
  ///
  /// In zh, this message translates to:
  /// **'连接数'**
  String get detailConnections;

  /// No description provided for @detailCores.
  ///
  /// In zh, this message translates to:
  /// **'{count} 核'**
  String detailCores(int count);

  /// No description provided for @detailCpu.
  ///
  /// In zh, this message translates to:
  /// **'CPU'**
  String get detailCpu;

  /// No description provided for @detailCycleAnnually.
  ///
  /// In zh, this message translates to:
  /// **'年付（365 天）'**
  String get detailCycleAnnually;

  /// No description provided for @detailCycleBiennially.
  ///
  /// In zh, this message translates to:
  /// **'两年付（730 天）'**
  String get detailCycleBiennially;

  /// No description provided for @detailCycleDays.
  ///
  /// In zh, this message translates to:
  /// **'{days} 天'**
  String detailCycleDays(int days);

  /// No description provided for @detailCycleMonthly.
  ///
  /// In zh, this message translates to:
  /// **'月付（30 天）'**
  String get detailCycleMonthly;

  /// No description provided for @detailCycleOneTime.
  ///
  /// In zh, this message translates to:
  /// **'一次性'**
  String get detailCycleOneTime;

  /// No description provided for @detailCycleQuarterly.
  ///
  /// In zh, this message translates to:
  /// **'季付（92 天）'**
  String get detailCycleQuarterly;

  /// No description provided for @detailCycleQuinquennially.
  ///
  /// In zh, this message translates to:
  /// **'五年付（1825 天）'**
  String get detailCycleQuinquennially;

  /// No description provided for @detailCycleSemiannually.
  ///
  /// In zh, this message translates to:
  /// **'半年付（184 天）'**
  String get detailCycleSemiannually;

  /// No description provided for @detailCycleTriennially.
  ///
  /// In zh, this message translates to:
  /// **'三年付（1095 天）'**
  String get detailCycleTriennially;

  /// No description provided for @detailDisk.
  ///
  /// In zh, this message translates to:
  /// **'磁盘'**
  String get detailDisk;

  /// No description provided for @detailExpires.
  ///
  /// In zh, this message translates to:
  /// **'到期'**
  String get detailExpires;

  /// No description provided for @detailFiles.
  ///
  /// In zh, this message translates to:
  /// **'文件'**
  String get detailFiles;

  /// No description provided for @detailFree.
  ///
  /// In zh, this message translates to:
  /// **'免费'**
  String get detailFree;

  /// No description provided for @detailGpu.
  ///
  /// In zh, this message translates to:
  /// **'GPU'**
  String get detailGpu;

  /// No description provided for @detailGroup.
  ///
  /// In zh, this message translates to:
  /// **'分组'**
  String get detailGroup;

  /// No description provided for @detailKernel.
  ///
  /// In zh, this message translates to:
  /// **'内核'**
  String get detailKernel;

  /// No description provided for @detailLastReport.
  ///
  /// In zh, this message translates to:
  /// **'最后上报'**
  String get detailLastReport;

  /// No description provided for @detailLatest.
  ///
  /// In zh, this message translates to:
  /// **'最新'**
  String get detailLatest;

  /// No description provided for @detailLiveCard.
  ///
  /// In zh, this message translates to:
  /// **'实时数据'**
  String get detailLiveCard;

  /// No description provided for @detailLiveCardDesc.
  ///
  /// In zh, this message translates to:
  /// **'负载、进程、连接、温度、运行时间与流量'**
  String get detailLiveCardDesc;

  /// No description provided for @detailLoad.
  ///
  /// In zh, this message translates to:
  /// **'负载'**
  String get detailLoad;

  /// No description provided for @detailLoss.
  ///
  /// In zh, this message translates to:
  /// **'丢包'**
  String get detailLoss;

  /// No description provided for @detailMax.
  ///
  /// In zh, this message translates to:
  /// **'最大'**
  String get detailMax;

  /// No description provided for @detailMemory.
  ///
  /// In zh, this message translates to:
  /// **'内存'**
  String get detailMemory;

  /// No description provided for @detailMin.
  ///
  /// In zh, this message translates to:
  /// **'最小'**
  String get detailMin;

  /// No description provided for @detailNoData.
  ///
  /// In zh, this message translates to:
  /// **'暂无数据'**
  String get detailNoData;

  /// No description provided for @detailNotFound.
  ///
  /// In zh, this message translates to:
  /// **'节点不存在'**
  String get detailNotFound;

  /// No description provided for @detailNote.
  ///
  /// In zh, this message translates to:
  /// **'备注'**
  String get detailNote;

  /// No description provided for @detailOs.
  ///
  /// In zh, this message translates to:
  /// **'系统'**
  String get detailOs;

  /// No description provided for @detailPingStats.
  ///
  /// In zh, this message translates to:
  /// **'延迟统计'**
  String get detailPingStats;

  /// No description provided for @detailPrice.
  ///
  /// In zh, this message translates to:
  /// **'价格'**
  String get detailPrice;

  /// No description provided for @detailPrivateNote.
  ///
  /// In zh, this message translates to:
  /// **'私有备注'**
  String get detailPrivateNote;

  /// No description provided for @detailProcesses.
  ///
  /// In zh, this message translates to:
  /// **'进程'**
  String get detailProcesses;

  /// No description provided for @detailQuota.
  ///
  /// In zh, this message translates to:
  /// **'流量配额'**
  String get detailQuota;

  /// No description provided for @detailRange10m.
  ///
  /// In zh, this message translates to:
  /// **'10分钟'**
  String get detailRange10m;

  /// No description provided for @detailRange1h.
  ///
  /// In zh, this message translates to:
  /// **'1小时'**
  String get detailRange1h;

  /// No description provided for @detailRange24h.
  ///
  /// In zh, this message translates to:
  /// **'24小时'**
  String get detailRange24h;

  /// No description provided for @detailRange30d.
  ///
  /// In zh, this message translates to:
  /// **'30天'**
  String get detailRange30d;

  /// No description provided for @detailRange6h.
  ///
  /// In zh, this message translates to:
  /// **'6小时'**
  String get detailRange6h;

  /// No description provided for @detailRange7d.
  ///
  /// In zh, this message translates to:
  /// **'7天'**
  String get detailRange7d;

  /// No description provided for @detailRangeApply.
  ///
  /// In zh, this message translates to:
  /// **'应用'**
  String get detailRangeApply;

  /// No description provided for @detailRangeCustom.
  ///
  /// In zh, this message translates to:
  /// **'自定义时间段'**
  String get detailRangeCustom;

  /// No description provided for @detailRangeEnd.
  ///
  /// In zh, this message translates to:
  /// **'结束'**
  String get detailRangeEnd;

  /// No description provided for @detailRangeInvalid.
  ///
  /// In zh, this message translates to:
  /// **'结束时间必须晚于开始时间'**
  String get detailRangeInvalid;

  /// No description provided for @detailRangeOutside.
  ///
  /// In zh, this message translates to:
  /// **'面板没有保留这段时间的历史'**
  String get detailRangeOutside;

  /// No description provided for @detailRangeRetention.
  ///
  /// In zh, this message translates to:
  /// **'面板保留最近 {days} 天的历史，更早的部分会被截掉'**
  String detailRangeRetention(int days);

  /// No description provided for @detailRangeStart.
  ///
  /// In zh, this message translates to:
  /// **'开始'**
  String get detailRangeStart;

  /// No description provided for @detailRangeTimeInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请按 HH:mm 输入时间'**
  String get detailRangeTimeInvalid;

  /// No description provided for @detailReturnRoute.
  ///
  /// In zh, this message translates to:
  /// **'三网回程'**
  String get detailReturnRoute;

  /// No description provided for @detailSpeedCard.
  ///
  /// In zh, this message translates to:
  /// **'实时网速'**
  String get detailSpeedCard;

  /// No description provided for @detailSpeedCardDesc.
  ///
  /// In zh, this message translates to:
  /// **'最近两分钟的上传与下载速率'**
  String get detailSpeedCardDesc;

  /// No description provided for @detailSwap.
  ///
  /// In zh, this message translates to:
  /// **'交换'**
  String get detailSwap;

  /// No description provided for @detailSystemInfo.
  ///
  /// In zh, this message translates to:
  /// **'系统信息'**
  String get detailSystemInfo;

  /// No description provided for @detailTags.
  ///
  /// In zh, this message translates to:
  /// **'标签'**
  String get detailTags;

  /// No description provided for @detailTarget.
  ///
  /// In zh, this message translates to:
  /// **'目标'**
  String get detailTarget;

  /// No description provided for @detailTemperature.
  ///
  /// In zh, this message translates to:
  /// **'温度'**
  String get detailTemperature;

  /// No description provided for @detailTemperatureSystem.
  ///
  /// In zh, this message translates to:
  /// **'系统'**
  String get detailTemperatureSystem;

  /// No description provided for @detailTerminal.
  ///
  /// In zh, this message translates to:
  /// **'终端'**
  String get detailTerminal;

  /// No description provided for @detailTotalDown.
  ///
  /// In zh, this message translates to:
  /// **'总下载'**
  String get detailTotalDown;

  /// No description provided for @detailTotalUp.
  ///
  /// In zh, this message translates to:
  /// **'总上传'**
  String get detailTotalUp;

  /// No description provided for @detailTraffic.
  ///
  /// In zh, this message translates to:
  /// **'流量'**
  String get detailTraffic;

  /// No description provided for @detailUptime.
  ///
  /// In zh, this message translates to:
  /// **'运行时间'**
  String get detailUptime;

  /// No description provided for @detailUsageCard.
  ///
  /// In zh, this message translates to:
  /// **'资源占用'**
  String get detailUsageCard;

  /// No description provided for @detailUsageCardDesc.
  ///
  /// In zh, this message translates to:
  /// **'CPU、内存、磁盘与交换的占用'**
  String get detailUsageCardDesc;

  /// No description provided for @detailVirtualization.
  ///
  /// In zh, this message translates to:
  /// **'虚拟化'**
  String get detailVirtualization;

  /// No description provided for @dialog.
  ///
  /// In zh, this message translates to:
  /// **'对话框'**
  String get dialog;

  /// No description provided for @download.
  ///
  /// In zh, this message translates to:
  /// **'下载'**
  String get download;

  /// No description provided for @edit.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get edit;

  /// No description provided for @editInstance.
  ///
  /// In zh, this message translates to:
  /// **'编辑面板'**
  String get editInstance;

  /// No description provided for @errorTitle.
  ///
  /// In zh, this message translates to:
  /// **'出错了'**
  String get errorTitle;

  /// No description provided for @execAdminOnly.
  ///
  /// In zh, this message translates to:
  /// **'批量命令需要管理员账号'**
  String get execAdminOnly;

  /// No description provided for @execAllGroups.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get execAllGroups;

  /// No description provided for @execClearHistory.
  ///
  /// In zh, this message translates to:
  /// **'清空历史'**
  String get execClearHistory;

  /// No description provided for @execCommand.
  ///
  /// In zh, this message translates to:
  /// **'命令'**
  String get execCommand;

  /// No description provided for @execCommandHint.
  ///
  /// In zh, this message translates to:
  /// **'输入要执行的命令，例如 uptime'**
  String get execCommandHint;

  /// No description provided for @execCopyOutput.
  ///
  /// In zh, this message translates to:
  /// **'复制输出'**
  String get execCopyOutput;

  /// No description provided for @execDeselectAll.
  ///
  /// In zh, this message translates to:
  /// **'全不选'**
  String get execDeselectAll;

  /// No description provided for @execExitCode.
  ///
  /// In zh, this message translates to:
  /// **'退出码 {code}'**
  String execExitCode(int code);

  /// No description provided for @execFailed.
  ///
  /// In zh, this message translates to:
  /// **'执行失败'**
  String get execFailed;

  /// No description provided for @execFooter.
  ///
  /// In zh, this message translates to:
  /// **'Linux / macOS 使用 sh 执行，Windows 使用 PowerShell。超过超时时间仍未返回的节点标记为超时。'**
  String get execFooter;

  /// No description provided for @execGroup.
  ///
  /// In zh, this message translates to:
  /// **'分组'**
  String get execGroup;

  /// No description provided for @execHistory.
  ///
  /// In zh, this message translates to:
  /// **'历史命令'**
  String get execHistory;

  /// No description provided for @execMinutes.
  ///
  /// In zh, this message translates to:
  /// **'{count} 分钟'**
  String execMinutes(int count);

  /// No description provided for @execMissingTaskId.
  ///
  /// In zh, this message translates to:
  /// **'主控没有返回任务 ID'**
  String get execMissingTaskId;

  /// No description provided for @execNoHistory.
  ///
  /// In zh, this message translates to:
  /// **'暂无历史命令'**
  String get execNoHistory;

  /// No description provided for @execNoMatchingNodes.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的节点'**
  String get execNoMatchingNodes;

  /// No description provided for @execNoNodes.
  ///
  /// In zh, this message translates to:
  /// **'暂无节点'**
  String get execNoNodes;

  /// No description provided for @execNoOutput.
  ///
  /// In zh, this message translates to:
  /// **'（无输出）'**
  String get execNoOutput;

  /// No description provided for @execOnlineOnly.
  ///
  /// In zh, this message translates to:
  /// **'只显示在线节点'**
  String get execOnlineOnly;

  /// No description provided for @execOutputTruncated.
  ///
  /// In zh, this message translates to:
  /// **'…（输出过长，仅显示前一部分，复制可获得完整内容）'**
  String get execOutputTruncated;

  /// No description provided for @execResultsTitle.
  ///
  /// In zh, this message translates to:
  /// **'执行结果（{done}/{total}）'**
  String execResultsTitle(int done, int total);

  /// No description provided for @execRun.
  ///
  /// In zh, this message translates to:
  /// **'执行'**
  String get execRun;

  /// No description provided for @execRunning.
  ///
  /// In zh, this message translates to:
  /// **'执行中…'**
  String get execRunning;

  /// No description provided for @execSeconds.
  ///
  /// In zh, this message translates to:
  /// **'{count} 秒'**
  String execSeconds(int count);

  /// No description provided for @execSelectOnline.
  ///
  /// In zh, this message translates to:
  /// **'全选在线'**
  String get execSelectOnline;

  /// No description provided for @execStatusFailed.
  ///
  /// In zh, this message translates to:
  /// **'失败'**
  String get execStatusFailed;

  /// No description provided for @execStatusRunning.
  ///
  /// In zh, this message translates to:
  /// **'执行中'**
  String get execStatusRunning;

  /// No description provided for @execStatusStopped.
  ///
  /// In zh, this message translates to:
  /// **'未完成'**
  String get execStatusStopped;

  /// No description provided for @execStatusTimedOut.
  ///
  /// In zh, this message translates to:
  /// **'超时'**
  String get execStatusTimedOut;

  /// No description provided for @execStopWaiting.
  ///
  /// In zh, this message translates to:
  /// **'停止等待'**
  String get execStopWaiting;

  /// No description provided for @execStoppedWaiting.
  ///
  /// In zh, this message translates to:
  /// **'已停止等待'**
  String get execStoppedWaiting;

  /// No description provided for @execTargetNodes.
  ///
  /// In zh, this message translates to:
  /// **'目标节点（已选 {count}）'**
  String execTargetNodes(int count);

  /// No description provided for @execTaskId.
  ///
  /// In zh, this message translates to:
  /// **'任务 ID：{id}'**
  String execTaskId(String id);

  /// No description provided for @execTasksCommand.
  ///
  /// In zh, this message translates to:
  /// **'命令'**
  String get execTasksCommand;

  /// No description provided for @execTasksEmpty.
  ///
  /// In zh, this message translates to:
  /// **'面板上还没有执行记录'**
  String get execTasksEmpty;

  /// No description provided for @execTasksExit.
  ///
  /// In zh, this message translates to:
  /// **'退出码 {code}'**
  String execTasksExit(int code);

  /// No description provided for @execTasksLimit.
  ///
  /// In zh, this message translates to:
  /// **'只显示最近 {n} 条'**
  String execTasksLimit(int n);

  /// No description provided for @execTasksNoResult.
  ///
  /// In zh, this message translates to:
  /// **'没有结果（未执行或超时）'**
  String get execTasksNoResult;

  /// No description provided for @execTasksReuse.
  ///
  /// In zh, this message translates to:
  /// **'再次执行'**
  String get execTasksReuse;

  /// No description provided for @execTasksSummary.
  ///
  /// In zh, this message translates to:
  /// **'{total} 个节点 · 成功 {ok} · 失败 {failed}'**
  String execTasksSummary(int total, int ok, int failed);

  /// No description provided for @execTasksTitle.
  ///
  /// In zh, this message translates to:
  /// **'服务器执行记录'**
  String get execTasksTitle;

  /// No description provided for @execTimedOutNoResult.
  ///
  /// In zh, this message translates to:
  /// **'超时未返回结果'**
  String get execTimedOutNoResult;

  /// No description provided for @execTimeout.
  ///
  /// In zh, this message translates to:
  /// **'超时时间'**
  String get execTimeout;

  /// No description provided for @execTitle.
  ///
  /// In zh, this message translates to:
  /// **'批量命令'**
  String get execTitle;

  /// No description provided for @execTwoFactorHint.
  ///
  /// In zh, this message translates to:
  /// **'6 位验证码'**
  String get execTwoFactorHint;

  /// No description provided for @execTwoFactorInvalid.
  ///
  /// In zh, this message translates to:
  /// **'验证码错误，请重新输入'**
  String get execTwoFactorInvalid;

  /// No description provided for @execTwoFactorTitle.
  ///
  /// In zh, this message translates to:
  /// **'远程执行属于敏感操作，请输入两步验证码'**
  String get execTwoFactorTitle;

  /// No description provided for @execWaitingOutput.
  ///
  /// In zh, this message translates to:
  /// **'等待输出…'**
  String get execWaitingOutput;

  /// No description provided for @expired.
  ///
  /// In zh, this message translates to:
  /// **'已过期'**
  String get expired;

  /// No description provided for @fieldApiKey.
  ///
  /// In zh, this message translates to:
  /// **'API Key'**
  String get fieldApiKey;

  /// No description provided for @fieldName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get fieldName;

  /// No description provided for @fieldNameHint.
  ///
  /// In zh, this message translates to:
  /// **'可选，默认用站点名'**
  String get fieldNameHint;

  /// No description provided for @fieldOtp.
  ///
  /// In zh, this message translates to:
  /// **'两步验证码'**
  String get fieldOtp;

  /// No description provided for @fieldPassword.
  ///
  /// In zh, this message translates to:
  /// **'密码'**
  String get fieldPassword;

  /// No description provided for @fieldPasswordKeep.
  ///
  /// In zh, this message translates to:
  /// **'留空则不修改'**
  String get fieldPasswordKeep;

  /// No description provided for @fieldUrl.
  ///
  /// In zh, this message translates to:
  /// **'面板地址'**
  String get fieldUrl;

  /// No description provided for @fieldUsername.
  ///
  /// In zh, this message translates to:
  /// **'用户名'**
  String get fieldUsername;

  /// No description provided for @filesAdminOnly.
  ///
  /// In zh, this message translates to:
  /// **'文件管理需要管理员账号'**
  String get filesAdminOnly;

  /// No description provided for @filesCannotOpen.
  ///
  /// In zh, this message translates to:
  /// **'无法打开'**
  String get filesCannotOpen;

  /// No description provided for @filesChmod.
  ///
  /// In zh, this message translates to:
  /// **'修改权限'**
  String get filesChmod;

  /// No description provided for @filesChmodItemsMessage.
  ///
  /// In zh, this message translates to:
  /// **'修改选中的 {count} 项的权限'**
  String filesChmodItemsMessage(int count);

  /// No description provided for @filesChown.
  ///
  /// In zh, this message translates to:
  /// **'修改所有者'**
  String get filesChown;

  /// No description provided for @filesChownMessage.
  ///
  /// In zh, this message translates to:
  /// **'修改“{target}”的用户与用户组，可填名称或数字 ID'**
  String filesChownMessage(String target);

  /// No description provided for @filesCopyCurrentPath.
  ///
  /// In zh, this message translates to:
  /// **'复制当前路径'**
  String get filesCopyCurrentPath;

  /// No description provided for @filesCopyMessage.
  ///
  /// In zh, this message translates to:
  /// **'将“{target}”复制到输入的目录中'**
  String filesCopyMessage(String target);

  /// No description provided for @filesCopyPath.
  ///
  /// In zh, this message translates to:
  /// **'复制路径'**
  String get filesCopyPath;

  /// No description provided for @filesCopyTitle.
  ///
  /// In zh, this message translates to:
  /// **'复制到'**
  String get filesCopyTitle;

  /// No description provided for @filesCopyTo.
  ///
  /// In zh, this message translates to:
  /// **'复制到…'**
  String get filesCopyTo;

  /// No description provided for @filesCurrentMode.
  ///
  /// In zh, this message translates to:
  /// **'当前权限：{mode}'**
  String filesCurrentMode(String mode);

  /// No description provided for @filesDeleteFileMessage.
  ///
  /// In zh, this message translates to:
  /// **'将删除“{name}”，无法恢复。'**
  String filesDeleteFileMessage(String name);

  /// No description provided for @filesDeleteFolderMessage.
  ///
  /// In zh, this message translates to:
  /// **'将删除文件夹“{name}”及其中的全部内容，无法恢复。'**
  String filesDeleteFolderMessage(String name);

  /// No description provided for @filesDeleteItemsMessage.
  ///
  /// In zh, this message translates to:
  /// **'将删除选中的 {count} 项（文件夹连同其中的全部内容），无法恢复。'**
  String filesDeleteItemsMessage(int count);

  /// No description provided for @filesDiscard.
  ///
  /// In zh, this message translates to:
  /// **'放弃修改'**
  String get filesDiscard;

  /// No description provided for @filesDiscardMessage.
  ///
  /// In zh, this message translates to:
  /// **'未保存的修改将会丢失。'**
  String get filesDiscardMessage;

  /// No description provided for @filesDiscardTitle.
  ///
  /// In zh, this message translates to:
  /// **'放弃未保存的修改？'**
  String get filesDiscardTitle;

  /// No description provided for @filesDownloading.
  ///
  /// In zh, this message translates to:
  /// **'下载中'**
  String get filesDownloading;

  /// No description provided for @filesEmptyDirectory.
  ///
  /// In zh, this message translates to:
  /// **'此目录为空'**
  String get filesEmptyDirectory;

  /// No description provided for @filesErrorBinary.
  ///
  /// In zh, this message translates to:
  /// **'这是二进制文件，无法以文本方式打开'**
  String get filesErrorBinary;

  /// No description provided for @filesErrorExists.
  ///
  /// In zh, this message translates to:
  /// **'同名文件或文件夹已存在'**
  String get filesErrorExists;

  /// No description provided for @filesErrorInvalidMode.
  ///
  /// In zh, this message translates to:
  /// **'权限需为 3 到 4 位八进制数字，例如 0644'**
  String get filesErrorInvalidMode;

  /// No description provided for @filesErrorInvalidName.
  ///
  /// In zh, this message translates to:
  /// **'名称不能为空、不能包含 /，也不能是 . 或 ..'**
  String get filesErrorInvalidName;

  /// No description provided for @filesErrorInvalidResponse.
  ///
  /// In zh, this message translates to:
  /// **'主控返回了无法识别的数据'**
  String get filesErrorInvalidResponse;

  /// No description provided for @filesErrorNotUtf8.
  ///
  /// In zh, this message translates to:
  /// **'文件不是 UTF-8 文本，无法在线编辑'**
  String get filesErrorNotUtf8;

  /// No description provided for @filesErrorOwnerRequired.
  ///
  /// In zh, this message translates to:
  /// **'请至少填写用户或用户组'**
  String get filesErrorOwnerRequired;

  /// No description provided for @filesErrorReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'读取本地文件失败'**
  String get filesErrorReadFailed;

  /// No description provided for @filesErrorSameLocation.
  ///
  /// In zh, this message translates to:
  /// **'目标位置与原位置相同'**
  String get filesErrorSameLocation;

  /// No description provided for @filesErrorTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'文件超过 1 MB，无法在线编辑，请下载后查看'**
  String get filesErrorTooLarge;

  /// No description provided for @filesErrorTransferBusy.
  ///
  /// In zh, this message translates to:
  /// **'已有传输任务正在进行'**
  String get filesErrorTransferBusy;

  /// No description provided for @filesFileName.
  ///
  /// In zh, this message translates to:
  /// **'文件名'**
  String get filesFileName;

  /// No description provided for @filesFolderCount.
  ///
  /// In zh, this message translates to:
  /// **'{folders} 个文件夹，{files} 个文件'**
  String filesFolderCount(int folders, int files);

  /// No description provided for @filesFolderName.
  ///
  /// In zh, this message translates to:
  /// **'文件夹名称'**
  String get filesFolderName;

  /// No description provided for @filesGoToMessage.
  ///
  /// In zh, this message translates to:
  /// **'输入要打开的目录或文件路径'**
  String get filesGoToMessage;

  /// No description provided for @filesGoToPath.
  ///
  /// In zh, this message translates to:
  /// **'前往路径'**
  String get filesGoToPath;

  /// No description provided for @filesGroup.
  ///
  /// In zh, this message translates to:
  /// **'用户组'**
  String get filesGroup;

  /// No description provided for @filesInThisDirectory.
  ///
  /// In zh, this message translates to:
  /// **'当前目录中的匹配'**
  String get filesInThisDirectory;

  /// No description provided for @filesItemCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 项'**
  String filesItemCount(int count);

  /// No description provided for @filesModeHint.
  ///
  /// In zh, this message translates to:
  /// **'八进制权限，如 0644'**
  String get filesModeHint;

  /// No description provided for @filesMoveMessage.
  ///
  /// In zh, this message translates to:
  /// **'将“{target}”移动到输入的目录中'**
  String filesMoveMessage(String target);

  /// No description provided for @filesMoveTitle.
  ///
  /// In zh, this message translates to:
  /// **'移动到'**
  String get filesMoveTitle;

  /// No description provided for @filesMoveTo.
  ///
  /// In zh, this message translates to:
  /// **'移动到…'**
  String get filesMoveTo;

  /// No description provided for @filesNewFile.
  ///
  /// In zh, this message translates to:
  /// **'新建文件'**
  String get filesNewFile;

  /// No description provided for @filesNewFileMessage.
  ///
  /// In zh, this message translates to:
  /// **'在当前目录中创建空文件'**
  String get filesNewFileMessage;

  /// No description provided for @filesNewFolder.
  ///
  /// In zh, this message translates to:
  /// **'新建文件夹'**
  String get filesNewFolder;

  /// No description provided for @filesNewFolderMessage.
  ///
  /// In zh, this message translates to:
  /// **'在当前目录中创建文件夹'**
  String get filesNewFolderMessage;

  /// No description provided for @filesNewName.
  ///
  /// In zh, this message translates to:
  /// **'新名称'**
  String get filesNewName;

  /// No description provided for @filesNoMatches.
  ///
  /// In zh, this message translates to:
  /// **'没有找到匹配项'**
  String get filesNoMatches;

  /// No description provided for @filesOpen.
  ///
  /// In zh, this message translates to:
  /// **'打开'**
  String get filesOpen;

  /// No description provided for @filesOpenEnclosing.
  ///
  /// In zh, this message translates to:
  /// **'打开所在目录'**
  String get filesOpenEnclosing;

  /// No description provided for @filesOperationFailed.
  ///
  /// In zh, this message translates to:
  /// **'操作失败'**
  String get filesOperationFailed;

  /// No description provided for @filesParentDirectory.
  ///
  /// In zh, this message translates to:
  /// **'上级目录'**
  String get filesParentDirectory;

  /// No description provided for @filesPathHint.
  ///
  /// In zh, this message translates to:
  /// **'路径，支持 ~'**
  String get filesPathHint;

  /// No description provided for @filesRename.
  ///
  /// In zh, this message translates to:
  /// **'重命名'**
  String get filesRename;

  /// No description provided for @filesRenameMessage.
  ///
  /// In zh, this message translates to:
  /// **'重命名“{name}”'**
  String filesRenameMessage(String name);

  /// No description provided for @filesSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存失败'**
  String get filesSaveFailed;

  /// No description provided for @filesSaveTo.
  ///
  /// In zh, this message translates to:
  /// **'选择保存位置'**
  String get filesSaveTo;

  /// No description provided for @filesSaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存'**
  String get filesSaved;

  /// No description provided for @filesSavedTo.
  ///
  /// In zh, this message translates to:
  /// **'已保存到 {path}'**
  String filesSavedTo(String path);

  /// No description provided for @filesSearchContent.
  ///
  /// In zh, this message translates to:
  /// **'文件内容'**
  String get filesSearchContent;

  /// No description provided for @filesSearchFound.
  ///
  /// In zh, this message translates to:
  /// **'找到 {count} 项'**
  String filesSearchFound(int count);

  /// No description provided for @filesSearchLimited.
  ///
  /// In zh, this message translates to:
  /// **'结果过多，仅显示前 {count} 项'**
  String filesSearchLimited(int count);

  /// No description provided for @filesSearchName.
  ///
  /// In zh, this message translates to:
  /// **'文件名'**
  String get filesSearchName;

  /// No description provided for @filesSearchSubdirectories.
  ///
  /// In zh, this message translates to:
  /// **'在当前目录及子目录中搜索“{query}”'**
  String filesSearchSubdirectories(String query);

  /// No description provided for @filesSearching.
  ///
  /// In zh, this message translates to:
  /// **'正在搜索…'**
  String get filesSearching;

  /// No description provided for @filesSelectedCount.
  ///
  /// In zh, this message translates to:
  /// **'已选 {count} 项'**
  String filesSelectedCount(int count);

  /// No description provided for @filesSortAscending.
  ///
  /// In zh, this message translates to:
  /// **'升序'**
  String get filesSortAscending;

  /// No description provided for @filesSortDescending.
  ///
  /// In zh, this message translates to:
  /// **'降序'**
  String get filesSortDescending;

  /// No description provided for @filesSortModified.
  ///
  /// In zh, this message translates to:
  /// **'修改时间'**
  String get filesSortModified;

  /// No description provided for @filesSortName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get filesSortName;

  /// No description provided for @filesSortSize.
  ///
  /// In zh, this message translates to:
  /// **'大小'**
  String get filesSortSize;

  /// No description provided for @filesTargetDirectory.
  ///
  /// In zh, this message translates to:
  /// **'目标目录'**
  String get filesTargetDirectory;

  /// No description provided for @filesTooLargeMessage.
  ///
  /// In zh, this message translates to:
  /// **'“{name}”超过 1 MB，无法在线编辑，可以下载后查看。'**
  String filesTooLargeMessage(String name);

  /// No description provided for @filesTooLargeTitle.
  ///
  /// In zh, this message translates to:
  /// **'文件过大'**
  String get filesTooLargeTitle;

  /// No description provided for @filesUnsaved.
  ///
  /// In zh, this message translates to:
  /// **'未保存'**
  String get filesUnsaved;

  /// No description provided for @filesUploadFile.
  ///
  /// In zh, this message translates to:
  /// **'上传文件'**
  String get filesUploadFile;

  /// No description provided for @filesUploading.
  ///
  /// In zh, this message translates to:
  /// **'上传中'**
  String get filesUploading;

  /// No description provided for @filesUser.
  ///
  /// In zh, this message translates to:
  /// **'用户'**
  String get filesUser;

  /// No description provided for @filesViewEdit.
  ///
  /// In zh, this message translates to:
  /// **'查看 / 编辑'**
  String get filesViewEdit;

  /// No description provided for @fleetConflict.
  ///
  /// In zh, this message translates to:
  /// **'连接冲突'**
  String get fleetConflict;

  /// No description provided for @fleetConflictMessage.
  ///
  /// In zh, this message translates to:
  /// **'最近有 {n} 次连接被另一个 Agent 抢占（最后一次来自 {ip}，{at}）。可能有多台机器或多个进程在用同一个 Token。'**
  String fleetConflictMessage(int n, String ip, String at);

  /// No description provided for @fleetFilter.
  ///
  /// In zh, this message translates to:
  /// **'筛选'**
  String get fleetFilter;

  /// No description provided for @fleetFilterAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get fleetFilterAll;

  /// No description provided for @fleetOutdated.
  ///
  /// In zh, this message translates to:
  /// **'可升级'**
  String get fleetOutdated;

  /// No description provided for @fleetTooOld.
  ///
  /// In zh, this message translates to:
  /// **'版本过旧，需手动更新'**
  String get fleetTooOld;

  /// No description provided for @fleetUpgrade.
  ///
  /// In zh, this message translates to:
  /// **'升级 Agent'**
  String get fleetUpgrade;

  /// No description provided for @fleetUpgradeMessage.
  ///
  /// In zh, this message translates to:
  /// **'把 {name} 的 Agent 从 {from} 升级到 {to}？Agent 会下载新版本并自行重启，期间短暂离线。'**
  String fleetUpgradeMessage(String name, String from, String to);

  /// No description provided for @fleetUpgradeQueued.
  ///
  /// In zh, this message translates to:
  /// **'已向 {name} 下发升级'**
  String fleetUpgradeQueued(String name);

  /// No description provided for @fleetUpgradeQueuedMany.
  ///
  /// In zh, this message translates to:
  /// **'已向 {n} 个节点下发升级'**
  String fleetUpgradeQueuedMany(int n);

  /// No description provided for @fleetUpgradeTo.
  ///
  /// In zh, this message translates to:
  /// **'升级 Agent 到 {version}'**
  String fleetUpgradeTo(String version);

  /// No description provided for @guestFooter.
  ///
  /// In zh, this message translates to:
  /// **'游客模式只能查看公开节点，不能使用终端、文件管理等管理功能。'**
  String get guestFooter;

  /// No description provided for @hidePassword.
  ///
  /// In zh, this message translates to:
  /// **'隐藏密码'**
  String get hidePassword;

  /// No description provided for @instanceHttpWarning.
  ///
  /// In zh, this message translates to:
  /// **'这个面板使用 HTTP：密码和会话令牌以明文传输，同一网络中的人可以截获。建议改用 HTTPS。'**
  String get instanceHttpWarning;

  /// No description provided for @instanceNewUrlSecret.
  ///
  /// In zh, this message translates to:
  /// **'面板地址变了，请重新输入密码或 API Key'**
  String get instanceNewUrlSecret;

  /// No description provided for @instancesTitle.
  ///
  /// In zh, this message translates to:
  /// **'面板'**
  String get instancesTitle;

  /// No description provided for @invalidUrl.
  ///
  /// In zh, this message translates to:
  /// **'地址无效'**
  String get invalidUrl;

  /// No description provided for @loading.
  ///
  /// In zh, this message translates to:
  /// **'加载中…'**
  String get loading;

  /// No description provided for @manageAddClient.
  ///
  /// In zh, this message translates to:
  /// **'添加节点'**
  String get manageAddClient;

  /// No description provided for @manageAddClientName.
  ///
  /// In zh, this message translates to:
  /// **'名称 (可选)'**
  String get manageAddClientName;

  /// No description provided for @manageAdvancedOptions.
  ///
  /// In zh, this message translates to:
  /// **'高级选项'**
  String get manageAdvancedOptions;

  /// No description provided for @manageAuthApiKey.
  ///
  /// In zh, this message translates to:
  /// **'API Key'**
  String get manageAuthApiKey;

  /// No description provided for @manageAuthGuest.
  ///
  /// In zh, this message translates to:
  /// **'游客'**
  String get manageAuthGuest;

  /// No description provided for @manageAuthPassword.
  ///
  /// In zh, this message translates to:
  /// **'账号密码'**
  String get manageAuthPassword;

  /// No description provided for @manageAutoRenewal.
  ///
  /// In zh, this message translates to:
  /// **'自动续费'**
  String get manageAutoRenewal;

  /// No description provided for @manageAutoRenewalFooter.
  ///
  /// In zh, this message translates to:
  /// **'开启自动续费后，如果服务器过期且当前在线，Komari 将自动把到期时间顺延一个计费周期。'**
  String get manageAutoRenewalFooter;

  /// No description provided for @manageBasicInfo.
  ///
  /// In zh, this message translates to:
  /// **'基本信息'**
  String get manageBasicInfo;

  /// No description provided for @manageBilling.
  ///
  /// In zh, this message translates to:
  /// **'账单'**
  String get manageBilling;

  /// No description provided for @manageBillingCycle.
  ///
  /// In zh, this message translates to:
  /// **'计费周期'**
  String get manageBillingCycle;

  /// No description provided for @manageBillingFooter.
  ///
  /// In zh, this message translates to:
  /// **'价格填 0 不显示，-1 表示免费。计费周期接近预设值时按日历周期续费，其他天数严格按天续费，-1 表示一次性付费。'**
  String get manageBillingFooter;

  /// No description provided for @manageClients.
  ///
  /// In zh, this message translates to:
  /// **'节点管理'**
  String get manageClients;

  /// No description provided for @manageClientsFooter.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 个节点。点右上角的排序按钮后拖动可调整排序。'**
  String manageClientsFooter(int count);

  /// No description provided for @manageClientsTitle.
  ///
  /// In zh, this message translates to:
  /// **'节点管理'**
  String get manageClientsTitle;

  /// No description provided for @manageCommandTitle.
  ///
  /// In zh, this message translates to:
  /// **'指令'**
  String get manageCommandTitle;

  /// No description provided for @manageConfirmDelete.
  ///
  /// In zh, this message translates to:
  /// **'确认删除'**
  String get manageConfirmDelete;

  /// No description provided for @manageCopyCommand.
  ///
  /// In zh, this message translates to:
  /// **'复制指令'**
  String get manageCopyCommand;

  /// No description provided for @manageCopyToken.
  ///
  /// In zh, this message translates to:
  /// **'复制 Token'**
  String get manageCopyToken;

  /// No description provided for @manageCurrency.
  ///
  /// In zh, this message translates to:
  /// **'货币'**
  String get manageCurrency;

  /// No description provided for @manageCycleCustom.
  ///
  /// In zh, this message translates to:
  /// **'自定义天数'**
  String get manageCycleCustom;

  /// No description provided for @manageCycleDays.
  ///
  /// In zh, this message translates to:
  /// **'天数'**
  String get manageCycleDays;

  /// No description provided for @manageCycleFiveYears.
  ///
  /// In zh, this message translates to:
  /// **'五年付（1825 天）'**
  String get manageCycleFiveYears;

  /// No description provided for @manageCycleHalfYear.
  ///
  /// In zh, this message translates to:
  /// **'半年付（184 天）'**
  String get manageCycleHalfYear;

  /// No description provided for @manageCycleMonthly.
  ///
  /// In zh, this message translates to:
  /// **'月付（30 天）'**
  String get manageCycleMonthly;

  /// No description provided for @manageCycleOnce.
  ///
  /// In zh, this message translates to:
  /// **'一次性'**
  String get manageCycleOnce;

  /// No description provided for @manageCycleQuarterly.
  ///
  /// In zh, this message translates to:
  /// **'季付（92 天）'**
  String get manageCycleQuarterly;

  /// No description provided for @manageCycleThreeYears.
  ///
  /// In zh, this message translates to:
  /// **'三年付（1095 天）'**
  String get manageCycleThreeYears;

  /// No description provided for @manageCycleTwoYears.
  ///
  /// In zh, this message translates to:
  /// **'两年付（730 天）'**
  String get manageCycleTwoYears;

  /// No description provided for @manageCycleYearly.
  ///
  /// In zh, this message translates to:
  /// **'年付（365 天）'**
  String get manageCycleYearly;

  /// No description provided for @manageDefaultOn.
  ///
  /// In zh, this message translates to:
  /// **'默认开启'**
  String get manageDefaultOn;

  /// No description provided for @manageDefaultOnFooter.
  ///
  /// In zh, this message translates to:
  /// **'开启后，新加入的服务器会自动启用此监测；已存在的服务器不受影响。'**
  String get manageDefaultOnFooter;

  /// No description provided for @manageDeleteClient.
  ///
  /// In zh, this message translates to:
  /// **'删除节点'**
  String get manageDeleteClient;

  /// No description provided for @manageDeleteClientMessage.
  ///
  /// In zh, this message translates to:
  /// **'确定删除「{name}」？节点的监控数据与流量记录会一并删除，这个操作将无法恢复！'**
  String manageDeleteClientMessage(String name);

  /// No description provided for @manageDeleteTask.
  ///
  /// In zh, this message translates to:
  /// **'删除任务'**
  String get manageDeleteTask;

  /// No description provided for @manageDeleteTaskMessage.
  ///
  /// In zh, this message translates to:
  /// **'确定删除「{name}」？对应的延迟记录将不再更新。'**
  String manageDeleteTaskMessage(String name);

  /// No description provided for @manageDeleted.
  ///
  /// In zh, this message translates to:
  /// **'已删除 {name}'**
  String manageDeleted(String name);

  /// No description provided for @manageEditInfo.
  ///
  /// In zh, this message translates to:
  /// **'编辑信息'**
  String get manageEditInfo;

  /// No description provided for @manageExec.
  ///
  /// In zh, this message translates to:
  /// **'批量命令'**
  String get manageExec;

  /// No description provided for @manageExpiry.
  ///
  /// In zh, this message translates to:
  /// **'到期时间'**
  String get manageExpiry;

  /// No description provided for @manageFieldGroup.
  ///
  /// In zh, this message translates to:
  /// **'分组'**
  String get manageFieldGroup;

  /// No description provided for @manageFieldName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get manageFieldName;

  /// No description provided for @manageFieldNameHint.
  ///
  /// In zh, this message translates to:
  /// **'请输入名称'**
  String get manageFieldNameHint;

  /// No description provided for @manageFieldTags.
  ///
  /// In zh, this message translates to:
  /// **'标签'**
  String get manageFieldTags;

  /// No description provided for @manageFiles.
  ///
  /// In zh, this message translates to:
  /// **'文件'**
  String get manageFiles;

  /// No description provided for @manageGuestHint.
  ///
  /// In zh, this message translates to:
  /// **'当前为游客模式，登录管理员账号或使用 API Key 后可管理节点。三网回程的已有结果仍可查看。'**
  String get manageGuestHint;

  /// No description provided for @manageGuestTitle.
  ///
  /// In zh, this message translates to:
  /// **'需要管理员权限'**
  String get manageGuestTitle;

  /// No description provided for @manageHiddenNode.
  ///
  /// In zh, this message translates to:
  /// **'隐藏节点'**
  String get manageHiddenNode;

  /// No description provided for @manageInstallCommand.
  ///
  /// In zh, this message translates to:
  /// **'一键部署指令'**
  String get manageInstallCommand;

  /// No description provided for @manageInstallOptions.
  ///
  /// In zh, this message translates to:
  /// **'安装选项'**
  String get manageInstallOptions;

  /// No description provided for @manageInstallUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前主控不支持在 App 中生成安装命令（主控没有提供 Agent 安装包）。原版 Komari 请在网页面板中复制安装命令。'**
  String get manageInstallUnsupported;

  /// No description provided for @manageInstanceAddress.
  ///
  /// In zh, this message translates to:
  /// **'地址'**
  String get manageInstanceAddress;

  /// No description provided for @manageInstanceAuth.
  ///
  /// In zh, this message translates to:
  /// **'登录方式'**
  String get manageInstanceAuth;

  /// No description provided for @manageInstanceInfo.
  ///
  /// In zh, this message translates to:
  /// **'面板信息'**
  String get manageInstanceInfo;

  /// No description provided for @manageInstanceName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get manageInstanceName;

  /// No description provided for @manageInstanceNodes.
  ///
  /// In zh, this message translates to:
  /// **'节点'**
  String get manageInstanceNodes;

  /// No description provided for @manageInstanceVersion.
  ///
  /// In zh, this message translates to:
  /// **'主控版本'**
  String get manageInstanceVersion;

  /// No description provided for @manageInvalidCycle.
  ///
  /// In zh, this message translates to:
  /// **'计费周期无效'**
  String get manageInvalidCycle;

  /// No description provided for @manageInvalidPrice.
  ///
  /// In zh, this message translates to:
  /// **'价格无效'**
  String get manageInvalidPrice;

  /// No description provided for @manageNextMonth.
  ///
  /// In zh, this message translates to:
  /// **'下个月'**
  String get manageNextMonth;

  /// No description provided for @manageNextYear.
  ///
  /// In zh, this message translates to:
  /// **'下一年'**
  String get manageNextYear;

  /// No description provided for @manageNoClients.
  ///
  /// In zh, this message translates to:
  /// **'还没有任何服务器'**
  String get manageNoClients;

  /// No description provided for @manageNoClientsHint.
  ///
  /// In zh, this message translates to:
  /// **'点击右上角的“添加节点”开始。'**
  String get manageNoClientsHint;

  /// No description provided for @manageNoPingTasks.
  ///
  /// In zh, this message translates to:
  /// **'暂无延迟监测任务'**
  String get manageNoPingTasks;

  /// No description provided for @manageNoPingTasksHint.
  ///
  /// In zh, this message translates to:
  /// **'点击右上角的“+”添加 ICMP、TCP 或 HTTP 监测。'**
  String get manageNoPingTasksHint;

  /// No description provided for @manageNoServersAssigned.
  ///
  /// In zh, this message translates to:
  /// **'未分配服务器'**
  String get manageNoServersAssigned;

  /// No description provided for @manageNodeLabel.
  ///
  /// In zh, this message translates to:
  /// **'节点'**
  String get manageNodeLabel;

  /// No description provided for @manageOnlineCount.
  ///
  /// In zh, this message translates to:
  /// **'{online} / {total} 在线'**
  String manageOnlineCount(int online, int total);

  /// No description provided for @manageOptDir.
  ///
  /// In zh, this message translates to:
  /// **'安装目录'**
  String get manageOptDir;

  /// No description provided for @manageOptDirHint.
  ///
  /// In zh, this message translates to:
  /// **'安装目录，为空则使用默认目录(/opt/komari-agent)'**
  String get manageOptDirHint;

  /// No description provided for @manageOptDisableAutoUpdate.
  ///
  /// In zh, this message translates to:
  /// **'禁用自动更新'**
  String get manageOptDisableAutoUpdate;

  /// No description provided for @manageOptDisableWebSsh.
  ///
  /// In zh, this message translates to:
  /// **'禁用远程控制'**
  String get manageOptDisableWebSsh;

  /// No description provided for @manageOptExcludeNics.
  ///
  /// In zh, this message translates to:
  /// **'排除特定网卡'**
  String get manageOptExcludeNics;

  /// No description provided for @manageOptGhproxy.
  ///
  /// In zh, this message translates to:
  /// **'GitHub 代理'**
  String get manageOptGhproxy;

  /// No description provided for @manageOptGpu.
  ///
  /// In zh, this message translates to:
  /// **'启用详细 GPU 监控'**
  String get manageOptGpu;

  /// No description provided for @manageOptIgnoreUnsafeCert.
  ///
  /// In zh, this message translates to:
  /// **'忽略不安全证书'**
  String get manageOptIgnoreUnsafeCert;

  /// No description provided for @manageOptIncludeMountpoints.
  ///
  /// In zh, this message translates to:
  /// **'只监测特定挂载点'**
  String get manageOptIncludeMountpoints;

  /// No description provided for @manageOptIncludeNics.
  ///
  /// In zh, this message translates to:
  /// **'只监测特定网卡'**
  String get manageOptIncludeNics;

  /// No description provided for @manageOptInstallVersion.
  ///
  /// In zh, this message translates to:
  /// **'指定安装版本'**
  String get manageOptInstallVersion;

  /// No description provided for @manageOptInterval.
  ///
  /// In zh, this message translates to:
  /// **'采集间隔（秒）'**
  String get manageOptInterval;

  /// No description provided for @manageOptIpFromNic.
  ///
  /// In zh, this message translates to:
  /// **'从网卡获取 IP 地址'**
  String get manageOptIpFromNic;

  /// No description provided for @manageOptMemoryIncludeCache.
  ///
  /// In zh, this message translates to:
  /// **'包含缓冲区内存'**
  String get manageOptMemoryIncludeCache;

  /// No description provided for @manageOptMemoryIncludeCacheHint.
  ///
  /// In zh, this message translates to:
  /// **'Agent 默认监测并上报已用内存，勾选此选项将上报已用内存+缓冲区内存。'**
  String get manageOptMemoryIncludeCacheHint;

  /// No description provided for @manageOptMonthRotate.
  ///
  /// In zh, this message translates to:
  /// **'网络统计月重置日'**
  String get manageOptMonthRotate;

  /// No description provided for @manageOptMonthRotateHint.
  ///
  /// In zh, this message translates to:
  /// **'由被控端在本地按月重置计数器。更推荐在节点「流量管理」中由服务端统一控制周期，可免重启修改并支持校准。'**
  String get manageOptMonthRotateHint;

  /// No description provided for @manageOptRustAgent.
  ///
  /// In zh, this message translates to:
  /// **'Rust 版 Agent'**
  String get manageOptRustAgent;

  /// No description provided for @manageOptRustAgentHint.
  ///
  /// In zh, this message translates to:
  /// **'仅 Linux。功能与 Go 版一致，内存占用更小。'**
  String get manageOptRustAgentHint;

  /// No description provided for @manageOptServiceName.
  ///
  /// In zh, this message translates to:
  /// **'服务名称'**
  String get manageOptServiceName;

  /// No description provided for @manageOptServiceNameHint.
  ///
  /// In zh, this message translates to:
  /// **'服务名称，为空则使用默认名称(komari-agent)'**
  String get manageOptServiceNameHint;

  /// No description provided for @manageOrderFailed.
  ///
  /// In zh, this message translates to:
  /// **'排序保存失败：{error}'**
  String manageOrderFailed(String error);

  /// No description provided for @managePingTasks.
  ///
  /// In zh, this message translates to:
  /// **'延迟监测'**
  String get managePingTasks;

  /// No description provided for @managePrevMonth.
  ///
  /// In zh, this message translates to:
  /// **'上个月'**
  String get managePrevMonth;

  /// No description provided for @managePrevYear.
  ///
  /// In zh, this message translates to:
  /// **'上一年'**
  String get managePrevYear;

  /// No description provided for @managePrice.
  ///
  /// In zh, this message translates to:
  /// **'价格'**
  String get managePrice;

  /// No description provided for @managePrivateRemark.
  ///
  /// In zh, this message translates to:
  /// **'私有备注'**
  String get managePrivateRemark;

  /// No description provided for @managePrivateRemarkHint.
  ///
  /// In zh, this message translates to:
  /// **'请输入私有备注'**
  String get managePrivateRemarkHint;

  /// No description provided for @managePublicRemark.
  ///
  /// In zh, this message translates to:
  /// **'公开备注'**
  String get managePublicRemark;

  /// No description provided for @managePublicRemarkHint.
  ///
  /// In zh, this message translates to:
  /// **'请输入公开备注'**
  String get managePublicRemarkHint;

  /// No description provided for @manageReturnRoute.
  ///
  /// In zh, this message translates to:
  /// **'三网回程'**
  String get manageReturnRoute;

  /// No description provided for @manageRustLinuxOnly.
  ///
  /// In zh, this message translates to:
  /// **'Rust 版 Agent 只有 Linux 版本，其他平台会忽略该选项。'**
  String get manageRustLinuxOnly;

  /// No description provided for @manageSeconds.
  ///
  /// In zh, this message translates to:
  /// **'{seconds} 秒'**
  String manageSeconds(int seconds);

  /// No description provided for @manageSelectInvert.
  ///
  /// In zh, this message translates to:
  /// **'反选'**
  String get manageSelectInvert;

  /// No description provided for @manageSelectNone.
  ///
  /// In zh, this message translates to:
  /// **'全不选'**
  String get manageSelectNone;

  /// No description provided for @manageSelectServers.
  ///
  /// In zh, this message translates to:
  /// **'选择服务器'**
  String get manageSelectServers;

  /// No description provided for @manageSelectedCount.
  ///
  /// In zh, this message translates to:
  /// **'已选 {selected} / 共 {total}'**
  String manageSelectedCount(int selected, int total);

  /// No description provided for @manageServers.
  ///
  /// In zh, this message translates to:
  /// **'服务器'**
  String get manageServers;

  /// No description provided for @manageServersCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 台服务器'**
  String manageServersCount(int count);

  /// No description provided for @manageSetExpiry.
  ///
  /// In zh, this message translates to:
  /// **'设置到期时间'**
  String get manageSetExpiry;

  /// No description provided for @manageSetLongTerm.
  ///
  /// In zh, this message translates to:
  /// **'设置为长期'**
  String get manageSetLongTerm;

  /// No description provided for @manageShareCommand.
  ///
  /// In zh, this message translates to:
  /// **'分享指令'**
  String get manageShareCommand;

  /// No description provided for @manageSortFooter.
  ///
  /// In zh, this message translates to:
  /// **'点右上角的排序按钮后拖动可调整排序。'**
  String get manageSortFooter;

  /// No description provided for @manageTagsFooter.
  ///
  /// In zh, this message translates to:
  /// **'多个标签用“;”分隔，可在标签末尾加 <color> 指定颜色，如 1Gbps<green>。隐藏节点在未登录时不显示。'**
  String get manageTagsFooter;

  /// No description provided for @manageTaskInterval.
  ///
  /// In zh, this message translates to:
  /// **'间隔（秒）'**
  String get manageTaskInterval;

  /// No description provided for @manageTaskInvalid.
  ///
  /// In zh, this message translates to:
  /// **'名称、目标和间隔为必填项，间隔须为正整数'**
  String get manageTaskInvalid;

  /// No description provided for @manageTaskName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get manageTaskName;

  /// No description provided for @manageTaskTarget.
  ///
  /// In zh, this message translates to:
  /// **'目标'**
  String get manageTaskTarget;

  /// No description provided for @manageTerminal.
  ///
  /// In zh, this message translates to:
  /// **'终端'**
  String get manageTerminal;

  /// No description provided for @manageTokenCopied.
  ///
  /// In zh, this message translates to:
  /// **'已复制 Token'**
  String get manageTokenCopied;

  /// No description provided for @manageTokenCreatedFooter.
  ///
  /// In zh, this message translates to:
  /// **'节点已创建，在服务器上执行下方指令即可接入。'**
  String get manageTokenCreatedFooter;

  /// No description provided for @manageTokenTitle.
  ///
  /// In zh, this message translates to:
  /// **'Token 令牌'**
  String get manageTokenTitle;

  /// No description provided for @manageTools.
  ///
  /// In zh, this message translates to:
  /// **'工具'**
  String get manageTools;

  /// No description provided for @manageTraffic.
  ///
  /// In zh, this message translates to:
  /// **'流量'**
  String get manageTraffic;

  /// No description provided for @manageTrafficManage.
  ///
  /// In zh, this message translates to:
  /// **'流量管理'**
  String get manageTrafficManage;

  /// No description provided for @manageWeekdays.
  ///
  /// In zh, this message translates to:
  /// **'日 一 二 三 四 五 六'**
  String get manageWeekdays;

  /// No description provided for @more.
  ///
  /// In zh, this message translates to:
  /// **'更多'**
  String get more;

  /// No description provided for @navManage.
  ///
  /// In zh, this message translates to:
  /// **'管理'**
  String get navManage;

  /// No description provided for @navNodes.
  ///
  /// In zh, this message translates to:
  /// **'节点'**
  String get navNodes;

  /// No description provided for @navOverview.
  ///
  /// In zh, this message translates to:
  /// **'概览'**
  String get navOverview;

  /// No description provided for @navSettings.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get navSettings;

  /// No description provided for @noData.
  ///
  /// In zh, this message translates to:
  /// **'暂无数据'**
  String get noData;

  /// No description provided for @noSearchResults.
  ///
  /// In zh, this message translates to:
  /// **'没有搜索结果'**
  String get noSearchResults;

  /// No description provided for @nodesAllGroups.
  ///
  /// In zh, this message translates to:
  /// **'全部分组'**
  String get nodesAllGroups;

  /// No description provided for @nodesClearFilters.
  ///
  /// In zh, this message translates to:
  /// **'清除筛选'**
  String get nodesClearFilters;

  /// No description provided for @nodesCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个节点'**
  String nodesCount(int count);

  /// No description provided for @nodesCpu.
  ///
  /// In zh, this message translates to:
  /// **'CPU'**
  String get nodesCpu;

  /// No description provided for @nodesDensity.
  ///
  /// In zh, this message translates to:
  /// **'布局'**
  String get nodesDensity;

  /// No description provided for @nodesDisk.
  ///
  /// In zh, this message translates to:
  /// **'磁盘'**
  String get nodesDisk;

  /// No description provided for @nodesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无节点'**
  String get nodesEmpty;

  /// No description provided for @nodesExpiringFilter.
  ///
  /// In zh, this message translates to:
  /// **'30 天内到期'**
  String get nodesExpiringFilter;

  /// No description provided for @nodesGridView.
  ///
  /// In zh, this message translates to:
  /// **'网格'**
  String get nodesGridView;

  /// No description provided for @nodesHideOffline.
  ///
  /// In zh, this message translates to:
  /// **'隐藏离线节点'**
  String get nodesHideOffline;

  /// No description provided for @nodesIconCode.
  ///
  /// In zh, this message translates to:
  /// **'地区代码'**
  String get nodesIconCode;

  /// No description provided for @nodesIconFlag.
  ///
  /// In zh, this message translates to:
  /// **'国旗'**
  String get nodesIconFlag;

  /// No description provided for @nodesIconHidden.
  ///
  /// In zh, this message translates to:
  /// **'隐藏'**
  String get nodesIconHidden;

  /// No description provided for @nodesIconStyle.
  ///
  /// In zh, this message translates to:
  /// **'图标样式'**
  String get nodesIconStyle;

  /// No description provided for @nodesLayoutCards.
  ///
  /// In zh, this message translates to:
  /// **'卡片'**
  String get nodesLayoutCards;

  /// No description provided for @nodesLayoutCompact.
  ///
  /// In zh, this message translates to:
  /// **'列表'**
  String get nodesLayoutCompact;

  /// No description provided for @nodesLoose.
  ///
  /// In zh, this message translates to:
  /// **'宽松'**
  String get nodesLoose;

  /// No description provided for @nodesMemory.
  ///
  /// In zh, this message translates to:
  /// **'内存'**
  String get nodesMemory;

  /// No description provided for @nodesNoMatch.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的节点'**
  String get nodesNoMatch;

  /// No description provided for @nodesOnlineFirst.
  ///
  /// In zh, this message translates to:
  /// **'在线优先'**
  String get nodesOnlineFirst;

  /// No description provided for @nodesRegionFilter.
  ///
  /// In zh, this message translates to:
  /// **'地区 {region}'**
  String nodesRegionFilter(String region);

  /// No description provided for @nodesSize.
  ///
  /// In zh, this message translates to:
  /// **'尺寸'**
  String get nodesSize;

  /// No description provided for @nodesSortCpu.
  ///
  /// In zh, this message translates to:
  /// **'CPU'**
  String get nodesSortCpu;

  /// No description provided for @nodesSortDefault.
  ///
  /// In zh, this message translates to:
  /// **'默认'**
  String get nodesSortDefault;

  /// No description provided for @nodesSortExpiry.
  ///
  /// In zh, this message translates to:
  /// **'到期时间'**
  String get nodesSortExpiry;

  /// No description provided for @nodesSortMemory.
  ///
  /// In zh, this message translates to:
  /// **'内存'**
  String get nodesSortMemory;

  /// No description provided for @nodesSortName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get nodesSortName;

  /// No description provided for @nodesSortNetwork.
  ///
  /// In zh, this message translates to:
  /// **'网速'**
  String get nodesSortNetwork;

  /// No description provided for @nodesSortTraffic.
  ///
  /// In zh, this message translates to:
  /// **'流量'**
  String get nodesSortTraffic;

  /// No description provided for @nodesStandard.
  ///
  /// In zh, this message translates to:
  /// **'标准'**
  String get nodesStandard;

  /// No description provided for @nodesStyle.
  ///
  /// In zh, this message translates to:
  /// **'风格'**
  String get nodesStyle;

  /// No description provided for @nodesTight.
  ///
  /// In zh, this message translates to:
  /// **'紧凑'**
  String get nodesTight;

  /// No description provided for @nodesTrafficAlertFilter.
  ///
  /// In zh, this message translates to:
  /// **'流量用量 ≥ 80%'**
  String get nodesTrafficAlertFilter;

  /// No description provided for @nodesUngrouped.
  ///
  /// In zh, this message translates to:
  /// **'未分组'**
  String get nodesUngrouped;

  /// No description provided for @offline.
  ///
  /// In zh, this message translates to:
  /// **'离线'**
  String get offline;

  /// No description provided for @ok.
  ///
  /// In zh, this message translates to:
  /// **'确定'**
  String get ok;

  /// No description provided for @online.
  ///
  /// In zh, this message translates to:
  /// **'在线'**
  String get online;

  /// No description provided for @panelAdminFooter.
  ///
  /// In zh, this message translates to:
  /// **'这些设置保存在 {name} 的主控上，对所有设备生效。'**
  String panelAdminFooter(String name);

  /// No description provided for @panelAdminTitle.
  ///
  /// In zh, this message translates to:
  /// **'面板管理'**
  String get panelAdminTitle;

  /// No description provided for @panelAlertSwitch.
  ///
  /// In zh, this message translates to:
  /// **'离线时通知'**
  String get panelAlertSwitch;

  /// No description provided for @panelAuditLog.
  ///
  /// In zh, this message translates to:
  /// **'审计日志'**
  String get panelAuditLog;

  /// No description provided for @panelBatchActions.
  ///
  /// In zh, this message translates to:
  /// **'批量操作'**
  String get panelBatchActions;

  /// No description provided for @panelBatchGraceTitle.
  ///
  /// In zh, this message translates to:
  /// **'{n} 个节点的宽限期'**
  String panelBatchGraceTitle(int n);

  /// No description provided for @panelChannel.
  ///
  /// In zh, this message translates to:
  /// **'通知渠道'**
  String get panelChannel;

  /// No description provided for @panelChannelFooter.
  ///
  /// In zh, this message translates to:
  /// **'通知渠道与消息模板请在网页后台设置。'**
  String get panelChannelFooter;

  /// No description provided for @panelChannelNone.
  ///
  /// In zh, this message translates to:
  /// **'未设置'**
  String get panelChannelNone;

  /// No description provided for @panelDays.
  ///
  /// In zh, this message translates to:
  /// **'{n} 天'**
  String panelDays(int n);

  /// No description provided for @panelDaysAgo.
  ///
  /// In zh, this message translates to:
  /// **'{n} 天前'**
  String panelDaysAgo(int n);

  /// No description provided for @panelDaysInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入不小于 0 的整数'**
  String get panelDaysInvalid;

  /// No description provided for @panelDisableAlerts.
  ///
  /// In zh, this message translates to:
  /// **'关闭离线通知'**
  String get panelDisableAlerts;

  /// No description provided for @panelEnableAlerts.
  ///
  /// In zh, this message translates to:
  /// **'开启离线通知'**
  String get panelEnableAlerts;

  /// No description provided for @panelExpireEnabled.
  ///
  /// In zh, this message translates to:
  /// **'到期前提醒'**
  String get panelExpireEnabled;

  /// No description provided for @panelExpireLeadDays.
  ///
  /// In zh, this message translates to:
  /// **'提前天数'**
  String get panelExpireLeadDays;

  /// No description provided for @panelExpireTitle.
  ///
  /// In zh, this message translates to:
  /// **'到期提醒'**
  String get panelExpireTitle;

  /// No description provided for @panelGeneral.
  ///
  /// In zh, this message translates to:
  /// **'通用'**
  String get panelGeneral;

  /// No description provided for @panelGraceFooter.
  ///
  /// In zh, this message translates to:
  /// **'节点离线超过宽限期才发送通知，避免短暂断线误报。'**
  String get panelGraceFooter;

  /// No description provided for @panelGraceInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入大于 0 的整数'**
  String get panelGraceInvalid;

  /// No description provided for @panelGracePeriod.
  ///
  /// In zh, this message translates to:
  /// **'宽限期'**
  String get panelGracePeriod;

  /// No description provided for @panelGraceValue.
  ///
  /// In zh, this message translates to:
  /// **'宽限 {value}'**
  String panelGraceValue(String value);

  /// No description provided for @panelHours.
  ///
  /// In zh, this message translates to:
  /// **'{n} 小时'**
  String panelHours(int n);

  /// No description provided for @panelHoursAgo.
  ///
  /// In zh, this message translates to:
  /// **'{n} 小时前'**
  String panelHoursAgo(int n);

  /// No description provided for @panelJustNow.
  ///
  /// In zh, this message translates to:
  /// **'刚刚'**
  String get panelJustNow;

  /// No description provided for @panelLastAlert.
  ///
  /// In zh, this message translates to:
  /// **'上次通知 {time}'**
  String panelLastAlert(String time);

  /// No description provided for @panelLoadMore.
  ///
  /// In zh, this message translates to:
  /// **'加载更多'**
  String get panelLoadMore;

  /// No description provided for @panelLoadMoreFailed.
  ///
  /// In zh, this message translates to:
  /// **'加载失败：{error}'**
  String panelLoadMoreFailed(String error);

  /// No description provided for @panelLogDetails.
  ///
  /// In zh, this message translates to:
  /// **'日志详情'**
  String get panelLogDetails;

  /// No description provided for @panelLogMessage.
  ///
  /// In zh, this message translates to:
  /// **'内容'**
  String get panelLogMessage;

  /// No description provided for @panelLogTime.
  ///
  /// In zh, this message translates to:
  /// **'时间'**
  String get panelLogTime;

  /// No description provided for @panelLogType.
  ///
  /// In zh, this message translates to:
  /// **'类型'**
  String get panelLogType;

  /// No description provided for @panelLogTypeAll.
  ///
  /// In zh, this message translates to:
  /// **'全部类型'**
  String get panelLogTypeAll;

  /// No description provided for @panelLogTypeError.
  ///
  /// In zh, this message translates to:
  /// **'错误'**
  String get panelLogTypeError;

  /// No description provided for @panelLogTypeInfo.
  ///
  /// In zh, this message translates to:
  /// **'信息'**
  String get panelLogTypeInfo;

  /// No description provided for @panelLogTypeLogin.
  ///
  /// In zh, this message translates to:
  /// **'登录'**
  String get panelLogTypeLogin;

  /// No description provided for @panelLogTypeLogout.
  ///
  /// In zh, this message translates to:
  /// **'登出'**
  String get panelLogTypeLogout;

  /// No description provided for @panelLogTypeRenewal.
  ///
  /// In zh, this message translates to:
  /// **'续费'**
  String get panelLogTypeRenewal;

  /// No description provided for @panelLogTypeTerminal.
  ///
  /// In zh, this message translates to:
  /// **'终端'**
  String get panelLogTypeTerminal;

  /// No description provided for @panelLogTypeWarn.
  ///
  /// In zh, this message translates to:
  /// **'警告'**
  String get panelLogTypeWarn;

  /// No description provided for @panelLogUser.
  ///
  /// In zh, this message translates to:
  /// **'用户'**
  String get panelLogUser;

  /// No description provided for @panelLoginNotify.
  ///
  /// In zh, this message translates to:
  /// **'登录通知'**
  String get panelLoginNotify;

  /// No description provided for @panelLoginNotifyDesc.
  ///
  /// In zh, this message translates to:
  /// **'有人登录面板时通知'**
  String get panelLoginNotifyDesc;

  /// No description provided for @panelLogsCount.
  ///
  /// In zh, this message translates to:
  /// **'已加载 {shown}/{total} 条'**
  String panelLogsCount(int shown, int total);

  /// No description provided for @panelLogsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有日志'**
  String get panelLogsEmpty;

  /// No description provided for @panelLogsNoMatch.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的日志'**
  String get panelLogsNoMatch;

  /// No description provided for @panelMinutes.
  ///
  /// In zh, this message translates to:
  /// **'{n} 分钟'**
  String panelMinutes(int n);

  /// No description provided for @panelMinutesAgo.
  ///
  /// In zh, this message translates to:
  /// **'{n} 分钟前'**
  String panelMinutesAgo(int n);

  /// No description provided for @panelMinutesSeconds.
  ///
  /// In zh, this message translates to:
  /// **'{m} 分 {s} 秒'**
  String panelMinutesSeconds(int m, int s);

  /// No description provided for @panelNoClients.
  ///
  /// In zh, this message translates to:
  /// **'还没有节点'**
  String get panelNoClients;

  /// No description provided for @panelNotifications.
  ///
  /// In zh, this message translates to:
  /// **'通知设置'**
  String get panelNotifications;

  /// No description provided for @panelNotifyMaster.
  ///
  /// In zh, this message translates to:
  /// **'发送通知'**
  String get panelNotifyMaster;

  /// No description provided for @panelNotifyMasterDesc.
  ///
  /// In zh, this message translates to:
  /// **'关闭后主控不再发送任何通知'**
  String get panelNotifyMasterDesc;

  /// No description provided for @panelOff.
  ///
  /// In zh, this message translates to:
  /// **'关'**
  String get panelOff;

  /// No description provided for @panelOfflineAlerts.
  ///
  /// In zh, this message translates to:
  /// **'离线通知'**
  String get panelOfflineAlerts;

  /// No description provided for @panelOfflineFooter.
  ///
  /// In zh, this message translates to:
  /// **'{on}/{total} 个节点开启了离线通知，通知经面板设置的渠道发送。'**
  String panelOfflineFooter(int on, int total);

  /// No description provided for @panelOn.
  ///
  /// In zh, this message translates to:
  /// **'开'**
  String get panelOn;

  /// No description provided for @panelOtherAlerts.
  ///
  /// In zh, this message translates to:
  /// **'其他通知'**
  String get panelOtherAlerts;

  /// No description provided for @panelPercentInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入 0 到 100 之间的数'**
  String get panelPercentInvalid;

  /// No description provided for @panelPushDevices.
  ///
  /// In zh, this message translates to:
  /// **'推送设备'**
  String get panelPushDevices;

  /// No description provided for @panelPushEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有登记推送的设备'**
  String get panelPushEmpty;

  /// No description provided for @panelPushEnvDev.
  ///
  /// In zh, this message translates to:
  /// **'开发'**
  String get panelPushEnvDev;

  /// No description provided for @panelPushFailedItem.
  ///
  /// In zh, this message translates to:
  /// **'{name}：{reason}'**
  String panelPushFailedItem(String name, String reason);

  /// No description provided for @panelPushFooter.
  ///
  /// In zh, this message translates to:
  /// **'APNs 凭据请在网页后台设置。iPhone 上的 Komari 登录管理员账号后会自动登记。'**
  String get panelPushFooter;

  /// No description provided for @panelPushLastSeen.
  ///
  /// In zh, this message translates to:
  /// **'活跃于 {time}'**
  String panelPushLastSeen(String time);

  /// No description provided for @panelPushRegistered.
  ///
  /// In zh, this message translates to:
  /// **'登记于 {time}'**
  String panelPushRegistered(String time);

  /// No description provided for @panelPushRemove.
  ///
  /// In zh, this message translates to:
  /// **'移除'**
  String get panelPushRemove;

  /// No description provided for @panelPushRemoveMessage.
  ///
  /// In zh, this message translates to:
  /// **'{name} 将不再收到这个面板的推送。在 iPhone 上重新登记即可恢复。'**
  String panelPushRemoveMessage(String name);

  /// No description provided for @panelPushRemoveTitle.
  ///
  /// In zh, this message translates to:
  /// **'移除推送设备'**
  String get panelPushRemoveTitle;

  /// No description provided for @panelPushRemoved.
  ///
  /// In zh, this message translates to:
  /// **'已移除'**
  String get panelPushRemoved;

  /// No description provided for @panelPushResult.
  ///
  /// In zh, this message translates to:
  /// **'已送达 {ok}/{total} 台设备'**
  String panelPushResult(int ok, int total);

  /// No description provided for @panelPushStatus.
  ///
  /// In zh, this message translates to:
  /// **'APNs 推送'**
  String get panelPushStatus;

  /// No description provided for @panelPushTest.
  ///
  /// In zh, this message translates to:
  /// **'发送测试推送'**
  String get panelPushTest;

  /// No description provided for @panelPushTestAll.
  ///
  /// In zh, this message translates to:
  /// **'测试全部设备'**
  String get panelPushTestAll;

  /// No description provided for @panelPushThisDevice.
  ///
  /// In zh, this message translates to:
  /// **'本机'**
  String get panelPushThisDevice;

  /// No description provided for @panelRedactedFooter.
  ///
  /// In zh, this message translates to:
  /// **'这个 API Key 开启了数据脱敏，被隐藏的条目无法操作。'**
  String get panelRedactedFooter;

  /// No description provided for @panelSaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存'**
  String get panelSaved;

  /// No description provided for @panelScopeHint.
  ///
  /// In zh, this message translates to:
  /// **'这个 API Key 没有 {scope} 权限'**
  String panelScopeHint(String scope);

  /// No description provided for @panelSeconds.
  ///
  /// In zh, this message translates to:
  /// **'{n} 秒'**
  String panelSeconds(int n);

  /// No description provided for @panelSelectedCount.
  ///
  /// In zh, this message translates to:
  /// **'已选 {n} 项'**
  String panelSelectedCount(int n);

  /// No description provided for @panelSendTest.
  ///
  /// In zh, this message translates to:
  /// **'发送测试消息'**
  String get panelSendTest;

  /// No description provided for @panelSessionCreated.
  ///
  /// In zh, this message translates to:
  /// **'登录时间'**
  String get panelSessionCreated;

  /// No description provided for @panelSessionCurrent.
  ///
  /// In zh, this message translates to:
  /// **'当前会话'**
  String get panelSessionCurrent;

  /// No description provided for @panelSessionDetails.
  ///
  /// In zh, this message translates to:
  /// **'会话详情'**
  String get panelSessionDetails;

  /// No description provided for @panelSessionExpires.
  ///
  /// In zh, this message translates to:
  /// **'过期时间'**
  String get panelSessionExpires;

  /// No description provided for @panelSessionId.
  ///
  /// In zh, this message translates to:
  /// **'会话 ID'**
  String get panelSessionId;

  /// No description provided for @panelSessionIp.
  ///
  /// In zh, this message translates to:
  /// **'登录 IP'**
  String get panelSessionIp;

  /// No description provided for @panelSessionLastActive.
  ///
  /// In zh, this message translates to:
  /// **'最近活跃'**
  String get panelSessionLastActive;

  /// No description provided for @panelSessionLatestIp.
  ///
  /// In zh, this message translates to:
  /// **'最近 IP'**
  String get panelSessionLatestIp;

  /// No description provided for @panelSessionLatestUa.
  ///
  /// In zh, this message translates to:
  /// **'最近 User Agent'**
  String get panelSessionLatestUa;

  /// No description provided for @panelSessionMethod.
  ///
  /// In zh, this message translates to:
  /// **'登录方式'**
  String get panelSessionMethod;

  /// No description provided for @panelSessionUa.
  ///
  /// In zh, this message translates to:
  /// **'登录 User Agent'**
  String get panelSessionUa;

  /// No description provided for @panelSessions.
  ///
  /// In zh, this message translates to:
  /// **'登录会话'**
  String get panelSessions;

  /// No description provided for @panelSessionsApiKeyFooter.
  ///
  /// In zh, this message translates to:
  /// **'本应用通过 API Key 连接，没有自己的会话。'**
  String get panelSessionsApiKeyFooter;

  /// No description provided for @panelSessionsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有登录会话'**
  String get panelSessionsEmpty;

  /// No description provided for @panelSetGrace.
  ///
  /// In zh, this message translates to:
  /// **'设置宽限期'**
  String get panelSetGrace;

  /// No description provided for @panelSignOut.
  ///
  /// In zh, this message translates to:
  /// **'注销'**
  String get panelSignOut;

  /// No description provided for @panelSignOutAll.
  ///
  /// In zh, this message translates to:
  /// **'注销全部会话'**
  String get panelSignOutAll;

  /// No description provided for @panelSignOutAllApiKeyMessage.
  ///
  /// In zh, this message translates to:
  /// **'主控会删除所有用户的全部会话，所有人都要重新登录。本应用使用 API Key 连接，不受影响。'**
  String get panelSignOutAllApiKeyMessage;

  /// No description provided for @panelSignOutAllMessage.
  ///
  /// In zh, this message translates to:
  /// **'主控会删除所有用户的全部会话，包括本应用正在使用的这个，所有人都要重新登录。API Key 不受影响。'**
  String get panelSignOutAllMessage;

  /// No description provided for @panelSignOutCurrentMessage.
  ///
  /// In zh, this message translates to:
  /// **'这是本应用正在使用的会话，注销后需要重新登录。'**
  String get panelSignOutCurrentMessage;

  /// No description provided for @panelSignOutMessage.
  ///
  /// In zh, this message translates to:
  /// **'{device} 需要重新登录。'**
  String panelSignOutMessage(String device);

  /// No description provided for @panelSignOutOthers.
  ///
  /// In zh, this message translates to:
  /// **'注销其他会话'**
  String get panelSignOutOthers;

  /// No description provided for @panelSignOutOthersMessage.
  ///
  /// In zh, this message translates to:
  /// **'注销本应用以外的 {n} 个会话，本应用保持登录。'**
  String panelSignOutOthersMessage(int n);

  /// No description provided for @panelSignOutTitle.
  ///
  /// In zh, this message translates to:
  /// **'注销会话'**
  String get panelSignOutTitle;

  /// No description provided for @panelSignedOut.
  ///
  /// In zh, this message translates to:
  /// **'已注销'**
  String get panelSignedOut;

  /// No description provided for @panelSignedOutCount.
  ///
  /// In zh, this message translates to:
  /// **'已注销 {n} 个会话'**
  String panelSignedOutCount(int n);

  /// No description provided for @panelTestSent.
  ///
  /// In zh, this message translates to:
  /// **'测试消息已发送'**
  String get panelTestSent;

  /// No description provided for @panelTrafficFooter.
  ///
  /// In zh, this message translates to:
  /// **'节点用掉流量限额的这个比例时通知；节点需要设置流量限额。'**
  String get panelTrafficFooter;

  /// No description provided for @panelTrafficThreshold.
  ///
  /// In zh, this message translates to:
  /// **'流量提醒阈值'**
  String get panelTrafficThreshold;

  /// No description provided for @panelUnitMinutes.
  ///
  /// In zh, this message translates to:
  /// **'分钟'**
  String get panelUnitMinutes;

  /// No description provided for @panelUnitSeconds.
  ///
  /// In zh, this message translates to:
  /// **'秒'**
  String get panelUnitSeconds;

  /// No description provided for @panelUnknownDevice.
  ///
  /// In zh, this message translates to:
  /// **'未知设备'**
  String get panelUnknownDevice;

  /// No description provided for @panelUnsupportedHint.
  ///
  /// In zh, this message translates to:
  /// **'升级主控后即可使用'**
  String get panelUnsupportedHint;

  /// No description provided for @panelUpdatedCount.
  ///
  /// In zh, this message translates to:
  /// **'已更新 {n} 个节点'**
  String panelUpdatedCount(int n);

  /// No description provided for @paste.
  ///
  /// In zh, this message translates to:
  /// **'粘贴'**
  String get paste;

  /// No description provided for @permissionDenied.
  ///
  /// In zh, this message translates to:
  /// **'没有权限'**
  String get permissionDenied;

  /// No description provided for @refresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get refresh;

  /// No description provided for @reloginHint.
  ///
  /// In zh, this message translates to:
  /// **'登录已过期，请重新登录。'**
  String get reloginHint;

  /// No description provided for @reloginTitle.
  ///
  /// In zh, this message translates to:
  /// **'重新登录'**
  String get reloginTitle;

  /// No description provided for @rememberPassword.
  ///
  /// In zh, this message translates to:
  /// **'记住密码'**
  String get rememberPassword;

  /// No description provided for @rememberPasswordFooter.
  ///
  /// In zh, this message translates to:
  /// **'记住密码后，登录过期时会自动重新登录。密码保存在系统钥匙串中。'**
  String get rememberPasswordFooter;

  /// No description provided for @requiredField.
  ///
  /// In zh, this message translates to:
  /// **'必填'**
  String get requiredField;

  /// No description provided for @reset.
  ///
  /// In zh, this message translates to:
  /// **'重置'**
  String get reset;

  /// No description provided for @retry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get retry;

  /// No description provided for @routeCarrierCM.
  ///
  /// In zh, this message translates to:
  /// **'移动'**
  String get routeCarrierCM;

  /// No description provided for @routeCarrierCT.
  ///
  /// In zh, this message translates to:
  /// **'电信'**
  String get routeCarrierCT;

  /// No description provided for @routeCarrierCU.
  ///
  /// In zh, this message translates to:
  /// **'联通'**
  String get routeCarrierCU;

  /// No description provided for @routeChangedFrom.
  ///
  /// In zh, this message translates to:
  /// **'上次：{route}'**
  String routeChangedFrom(String route);

  /// No description provided for @routeCityBeijing.
  ///
  /// In zh, this message translates to:
  /// **'北京'**
  String get routeCityBeijing;

  /// No description provided for @routeCityCarriers.
  ///
  /// In zh, this message translates to:
  /// **'{city}三网'**
  String routeCityCarriers(String city);

  /// No description provided for @routeCityGuangzhou.
  ///
  /// In zh, this message translates to:
  /// **'广州'**
  String get routeCityGuangzhou;

  /// No description provided for @routeCityShanghai.
  ///
  /// In zh, this message translates to:
  /// **'上海'**
  String get routeCityShanghai;

  /// No description provided for @routeCollectingFirst.
  ///
  /// In zh, this message translates to:
  /// **'正在采集第一份回程记录'**
  String get routeCollectingFirst;

  /// No description provided for @routeEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'选择目标城市，检测后可查看三网线路和逐跳依据。'**
  String get routeEmptyHint;

  /// No description provided for @routeErrBusy.
  ///
  /// In zh, this message translates to:
  /// **'检测正在执行，或四个采集名额已占满，请稍后再试。'**
  String get routeErrBusy;

  /// No description provided for @routeErrCooldown.
  ///
  /// In zh, this message translates to:
  /// **'同一节点、同一城市每两分钟可检测一次。'**
  String get routeErrCooldown;

  /// No description provided for @routeErrGeneric.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取回程数据，请稍后重试。'**
  String get routeErrGeneric;

  /// No description provided for @routeErrPermission.
  ///
  /// In zh, this message translates to:
  /// **'登录已失效或没有权限，请重新登录。'**
  String get routeErrPermission;

  /// No description provided for @routeErrUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前主控不支持三网回程（原版 Komari 没有这个功能）。'**
  String get routeErrUnsupported;

  /// No description provided for @routeFailCollection.
  ///
  /// In zh, this message translates to:
  /// **'节点采集没有完成，请检查 Agent 的运行状态。'**
  String get routeFailCollection;

  /// No description provided for @routeFailInvalidReport.
  ///
  /// In zh, this message translates to:
  /// **'节点返回的结果无法解析，未覆盖已有记录。'**
  String get routeFailInvalidReport;

  /// No description provided for @routeFailNetwork.
  ///
  /// In zh, this message translates to:
  /// **'节点无法发出探测包，请检查网络和 ICMP 策略。'**
  String get routeFailNetwork;

  /// No description provided for @routeFailNoReply.
  ///
  /// In zh, this message translates to:
  /// **'未收到有效跳点响应，暂时无法判定线路。'**
  String get routeFailNoReply;

  /// No description provided for @routeFailOffline.
  ///
  /// In zh, this message translates to:
  /// **'节点当前离线，已保存的结果仍可查看。'**
  String get routeFailOffline;

  /// No description provided for @routeFailPermission.
  ///
  /// In zh, this message translates to:
  /// **'节点进程没有原始 ICMP 权限，需要 root 或 CAP_NET_RAW。'**
  String get routeFailPermission;

  /// No description provided for @routeFailPlatform.
  ///
  /// In zh, this message translates to:
  /// **'目前支持 Linux 节点的 IPv4 回程检测。'**
  String get routeFailPlatform;

  /// No description provided for @routeFailPythonMissing.
  ///
  /// In zh, this message translates to:
  /// **'节点缺少 Python 3，安装后可重新检测。'**
  String get routeFailPythonMissing;

  /// No description provided for @routeFailRemoteDisabled.
  ///
  /// In zh, this message translates to:
  /// **'此节点已关闭远程控制，无法通过 Agent 发起检测。'**
  String get routeFailRemoteDisabled;

  /// No description provided for @routeFailTimeout.
  ///
  /// In zh, this message translates to:
  /// **'节点未在两分钟内回报结果，请确认 Agent 的连接状态。'**
  String get routeFailTimeout;

  /// No description provided for @routeFailUnknown.
  ///
  /// In zh, this message translates to:
  /// **'本次采集没有完成，已保存的结果仍然保留。'**
  String get routeFailUnknown;

  /// No description provided for @routeFailUnreachable.
  ///
  /// In zh, this message translates to:
  /// **'网络设备返回目标不可达，已保留此前收到的跳点。'**
  String get routeFailUnreachable;

  /// No description provided for @routeFooter.
  ///
  /// In zh, this message translates to:
  /// **'判定基于实测跳点及已知骨干 IP 段，不代表当前网络质量。* 表示该跳未回应，不等于业务丢包；不同城市可能经过不同线路。每个城市保留最近 {count} 次有效采集。'**
  String routeFooter(int count);

  /// No description provided for @routeHistory.
  ///
  /// In zh, this message translates to:
  /// **'历史记录'**
  String get routeHistory;

  /// No description provided for @routeHistoryRecord.
  ///
  /// In zh, this message translates to:
  /// **'历史采集'**
  String get routeHistoryRecord;

  /// No description provided for @routeHopMasked.
  ///
  /// In zh, this message translates to:
  /// **'已隐藏'**
  String get routeHopMasked;

  /// No description provided for @routeHopTarget.
  ///
  /// In zh, this message translates to:
  /// **'此 VPS → {target}'**
  String routeHopTarget(String target);

  /// No description provided for @routeLatestValid.
  ///
  /// In zh, this message translates to:
  /// **'最近有效采集'**
  String get routeLatestValid;

  /// No description provided for @routeLatestValidResult.
  ///
  /// In zh, this message translates to:
  /// **'最近有效结果'**
  String get routeLatestValidResult;

  /// No description provided for @routeLinesFooter.
  ///
  /// In zh, this message translates to:
  /// **'从此 VPS 出发，观察到国内电信、联通、移动的 IPv4 路径。'**
  String get routeLinesFooter;

  /// No description provided for @routeLinesTitle.
  ///
  /// In zh, this message translates to:
  /// **'三网回程线路'**
  String get routeLinesTitle;

  /// No description provided for @routeLoadingRecords.
  ///
  /// In zh, this message translates to:
  /// **'正在读取回程记录…'**
  String get routeLoadingRecords;

  /// No description provided for @routeNoRecords.
  ///
  /// In zh, this message translates to:
  /// **'暂无回程记录'**
  String get routeNoRecords;

  /// No description provided for @routePartial.
  ///
  /// In zh, this message translates to:
  /// **'部分路径'**
  String get routePartial;

  /// No description provided for @routePendingHint.
  ///
  /// In zh, this message translates to:
  /// **'正在由节点采集 {city} 三网路径，通常需要约 30 秒。已有结果会继续保留。'**
  String routePendingHint(String city);

  /// No description provided for @routeProbe.
  ///
  /// In zh, this message translates to:
  /// **'检测回程'**
  String get routeProbe;

  /// No description provided for @routeProbing.
  ///
  /// In zh, this message translates to:
  /// **'检测中'**
  String get routeProbing;

  /// No description provided for @routeReached.
  ///
  /// In zh, this message translates to:
  /// **'到达目标'**
  String get routeReached;

  /// No description provided for @routeRefresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新回程结果'**
  String get routeRefresh;

  /// No description provided for @routeResponses.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个响应'**
  String routeResponses(int count);

  /// No description provided for @routeRetryAfter.
  ///
  /// In zh, this message translates to:
  /// **'{seconds}s 后可重测'**
  String routeRetryAfter(int seconds);

  /// No description provided for @routeShowHops.
  ///
  /// In zh, this message translates to:
  /// **'查看逐跳路径'**
  String get routeShowHops;

  /// No description provided for @routeStale.
  ///
  /// In zh, this message translates to:
  /// **'已超过 7 天'**
  String get routeStale;

  /// No description provided for @routeTitle.
  ///
  /// In zh, this message translates to:
  /// **'三网回程'**
  String get routeTitle;

  /// No description provided for @save.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get save;

  /// No description provided for @search.
  ///
  /// In zh, this message translates to:
  /// **'搜索'**
  String get search;

  /// No description provided for @securityAppLock.
  ///
  /// In zh, this message translates to:
  /// **'应用锁'**
  String get securityAppLock;

  /// No description provided for @securityAppLockDesc.
  ///
  /// In zh, this message translates to:
  /// **'打开 Komari 时需要指纹、面容或设备密码'**
  String get securityAppLockDesc;

  /// No description provided for @securityEnableReason.
  ///
  /// In zh, this message translates to:
  /// **'验证身份以开启应用锁'**
  String get securityEnableReason;

  /// No description provided for @securityFooter.
  ///
  /// In zh, this message translates to:
  /// **'开启后，最近任务里不再显示 Komari 的画面。锁定期间终端保持连接。'**
  String get securityFooter;

  /// No description provided for @securityLockAfter.
  ///
  /// In zh, this message translates to:
  /// **'自动锁定'**
  String get securityLockAfter;

  /// No description provided for @securityLockImmediately.
  ///
  /// In zh, this message translates to:
  /// **'离开后立即'**
  String get securityLockImmediately;

  /// No description provided for @securityLockMinutes.
  ///
  /// In zh, this message translates to:
  /// **'离开 {n} 分钟后'**
  String securityLockMinutes(int n);

  /// No description provided for @securityLocked.
  ///
  /// In zh, this message translates to:
  /// **'Komari 已锁定'**
  String get securityLocked;

  /// No description provided for @securityTitle.
  ///
  /// In zh, this message translates to:
  /// **'安全'**
  String get securityTitle;

  /// No description provided for @securityUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'这台设备没有设置锁屏密码或生物识别，无法开启应用锁'**
  String get securityUnavailable;

  /// No description provided for @securityUnlock.
  ///
  /// In zh, this message translates to:
  /// **'解锁'**
  String get securityUnlock;

  /// No description provided for @securityUnlockReason.
  ///
  /// In zh, this message translates to:
  /// **'解锁 Komari'**
  String get securityUnlockReason;

  /// No description provided for @select.
  ///
  /// In zh, this message translates to:
  /// **'选择'**
  String get select;

  /// No description provided for @selectAll.
  ///
  /// In zh, this message translates to:
  /// **'全选'**
  String get selectAll;

  /// No description provided for @serverUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前主控不支持此功能'**
  String get serverUnsupported;

  /// No description provided for @settingsAbout.
  ///
  /// In zh, this message translates to:
  /// **'关于'**
  String get settingsAbout;

  /// No description provided for @settingsAppearance.
  ///
  /// In zh, this message translates to:
  /// **'外观'**
  String get settingsAppearance;

  /// No description provided for @settingsColorStyle.
  ///
  /// In zh, this message translates to:
  /// **'配色风格'**
  String get settingsColorStyle;

  /// No description provided for @settingsCredits.
  ///
  /// In zh, this message translates to:
  /// **'致谢'**
  String get settingsCredits;

  /// No description provided for @settingsCreditsFooter.
  ///
  /// In zh, this message translates to:
  /// **'界面组件来自 FlClash 与 prism_ui（GPL-3.0），功能参考 Yanami。本应用以 GPL-3.0 开源。'**
  String get settingsCreditsFooter;

  /// No description provided for @settingsKomariProject.
  ///
  /// In zh, this message translates to:
  /// **'Komari 项目'**
  String get settingsKomariProject;

  /// No description provided for @settingsLanguage.
  ///
  /// In zh, this message translates to:
  /// **'语言'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLiquidGlass.
  ///
  /// In zh, this message translates to:
  /// **'液态玻璃效果'**
  String get settingsLiquidGlass;

  /// No description provided for @settingsManageInstances.
  ///
  /// In zh, this message translates to:
  /// **'管理面板'**
  String get settingsManageInstances;

  /// No description provided for @settingsNotifications.
  ///
  /// In zh, this message translates to:
  /// **'通知'**
  String get settingsNotifications;

  /// No description provided for @settingsNotifyAllow.
  ///
  /// In zh, this message translates to:
  /// **'去开启'**
  String get settingsNotifyAllow;

  /// No description provided for @settingsNotifyAndroidFooter.
  ///
  /// In zh, this message translates to:
  /// **'安卓版不依赖谷歌服务：后台大约每 15 分钟检查一次，系统可能因省电推迟。若收不到通知，请在系统设置里允许本应用后台运行、关闭电池优化。'**
  String get settingsNotifyAndroidFooter;

  /// No description provided for @settingsNotifyBlocked.
  ///
  /// In zh, this message translates to:
  /// **'系统禁止了本应用的通知，提醒不会显示'**
  String get settingsNotifyBlocked;

  /// No description provided for @settingsNotifyCheckNow.
  ///
  /// In zh, this message translates to:
  /// **'立即检查'**
  String get settingsNotifyCheckNow;

  /// No description provided for @settingsNotifyEnabled.
  ///
  /// In zh, this message translates to:
  /// **'为此面板发送通知'**
  String get settingsNotifyEnabled;

  /// No description provided for @settingsNotifyExpiry.
  ///
  /// In zh, this message translates to:
  /// **'即将到期（3 天、1 天）'**
  String get settingsNotifyExpiry;

  /// No description provided for @settingsNotifyOffline.
  ///
  /// In zh, this message translates to:
  /// **'节点离线 / 恢复'**
  String get settingsNotifyOffline;

  /// No description provided for @settingsNotifyTraffic.
  ///
  /// In zh, this message translates to:
  /// **'流量达到 90% / 100%'**
  String get settingsNotifyTraffic;

  /// No description provided for @settingsPanel.
  ///
  /// In zh, this message translates to:
  /// **'面板'**
  String get settingsPanel;

  /// No description provided for @settingsPushIos.
  ///
  /// In zh, this message translates to:
  /// **'推送通知'**
  String get settingsPushIos;

  /// No description provided for @settingsPushIosFooter.
  ///
  /// In zh, this message translates to:
  /// **'离线、到期、流量等告警由面板通过 APNs 推送。需在面板「通知 → iOS 推送」中填写 APNs 密钥；未签名安装包无法接收推送。'**
  String get settingsPushIosFooter;

  /// No description provided for @settingsPushRegister.
  ///
  /// In zh, this message translates to:
  /// **'注册此设备'**
  String get settingsPushRegister;

  /// No description provided for @settingsPushRegistered.
  ///
  /// In zh, this message translates to:
  /// **'已注册'**
  String get settingsPushRegistered;

  /// No description provided for @settingsPushResult.
  ///
  /// In zh, this message translates to:
  /// **'已发送 {ok} 台，失败 {failed} 台'**
  String settingsPushResult(int ok, int failed);

  /// No description provided for @settingsPushTest.
  ///
  /// In zh, this message translates to:
  /// **'发送测试推送'**
  String get settingsPushTest;

  /// No description provided for @settingsPushUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'没有拿到推送令牌（未签名安装包或未授权通知）'**
  String get settingsPushUnavailable;

  /// No description provided for @settingsSeedColor.
  ///
  /// In zh, this message translates to:
  /// **'主题色'**
  String get settingsSeedColor;

  /// No description provided for @settingsSourceCode.
  ///
  /// In zh, this message translates to:
  /// **'源代码'**
  String get settingsSourceCode;

  /// No description provided for @settingsStyleMonochrome.
  ///
  /// In zh, this message translates to:
  /// **'单色'**
  String get settingsStyleMonochrome;

  /// No description provided for @settingsStyleSoft.
  ///
  /// In zh, this message translates to:
  /// **'柔和'**
  String get settingsStyleSoft;

  /// No description provided for @settingsStyleTinted.
  ///
  /// In zh, this message translates to:
  /// **'着色'**
  String get settingsStyleTinted;

  /// No description provided for @settingsStyleVivid.
  ///
  /// In zh, this message translates to:
  /// **'鲜艳'**
  String get settingsStyleVivid;

  /// No description provided for @settingsThemeDark.
  ///
  /// In zh, this message translates to:
  /// **'深色'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeLight.
  ///
  /// In zh, this message translates to:
  /// **'浅色'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeMode.
  ///
  /// In zh, this message translates to:
  /// **'主题模式'**
  String get settingsThemeMode;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get settingsThemeSystem;

  /// No description provided for @settingsVersion.
  ///
  /// In zh, this message translates to:
  /// **'版本'**
  String get settingsVersion;

  /// No description provided for @showLess.
  ///
  /// In zh, this message translates to:
  /// **'收起'**
  String get showLess;

  /// No description provided for @showMore.
  ///
  /// In zh, this message translates to:
  /// **'展开'**
  String get showMore;

  /// No description provided for @showPassword.
  ///
  /// In zh, this message translates to:
  /// **'显示密码'**
  String get showPassword;

  /// No description provided for @sort.
  ///
  /// In zh, this message translates to:
  /// **'排序'**
  String get sort;

  /// No description provided for @sshAuthFailedHint.
  ///
  /// In zh, this message translates to:
  /// **'用户名、密码或密钥不对。可以用 -i 指定密钥，或在“SSH 密钥”页导入密钥。'**
  String get sshAuthFailedHint;

  /// No description provided for @sshCommandNotFound.
  ///
  /// In zh, this message translates to:
  /// **'{command}：找不到命令，输入 help 查看可用命令'**
  String sshCommandNotFound(String command);

  /// No description provided for @sshConnectNode.
  ///
  /// In zh, this message translates to:
  /// **'SSH 连接'**
  String get sshConnectNode;

  /// No description provided for @sshConnecting.
  ///
  /// In zh, this message translates to:
  /// **'正在连接 {host}…'**
  String sshConnecting(String host);

  /// No description provided for @sshConnectionClosed.
  ///
  /// In zh, this message translates to:
  /// **'与 {host} 的连接已关闭。按 ↑ 回车可以重新连接。'**
  String sshConnectionClosed(String host);

  /// No description provided for @sshConnectionLost.
  ///
  /// In zh, this message translates to:
  /// **'与 {host} 的连接已断开：{error}。按 ↑ 回车可以重新连接。'**
  String sshConnectionLost(String host, String error);

  /// No description provided for @sshCopyIdAdded.
  ///
  /// In zh, this message translates to:
  /// **'已添加 {count} 把公钥到服务器。'**
  String sshCopyIdAdded(int count);

  /// No description provided for @sshCopyIdAlready.
  ///
  /// In zh, this message translates to:
  /// **'服务器上已经有这些公钥，无需添加。'**
  String get sshCopyIdAlready;

  /// No description provided for @sshCopyIdFailed.
  ///
  /// In zh, this message translates to:
  /// **'安装公钥失败：{message}'**
  String sshCopyIdFailed(String message);

  /// No description provided for @sshCopyIdNext.
  ///
  /// In zh, this message translates to:
  /// **'现在可以直接 ssh {target}，不用再输密码。'**
  String sshCopyIdNext(String target);

  /// No description provided for @sshCopyIdNoKeys.
  ///
  /// In zh, this message translates to:
  /// **'App 里还没有密钥：先执行 ssh-keygen 生成一把'**
  String get sshCopyIdNoKeys;

  /// No description provided for @sshCopyPublicKey.
  ///
  /// In zh, this message translates to:
  /// **'复制公钥'**
  String get sshCopyPublicKey;

  /// No description provided for @sshDisconnect.
  ///
  /// In zh, this message translates to:
  /// **'断开连接'**
  String get sshDisconnect;

  /// No description provided for @sshEntryHint.
  ///
  /// In zh, this message translates to:
  /// **'空白终端，ssh 连接任意服务器 / VPS'**
  String get sshEntryHint;

  /// No description provided for @sshHashedHost.
  ///
  /// In zh, this message translates to:
  /// **'（已哈希的主机名）'**
  String get sshHashedHost;

  /// No description provided for @sshHelpClear.
  ///
  /// In zh, this message translates to:
  /// **'清屏'**
  String get sshHelpClear;

  /// No description provided for @sshHelpCopyId.
  ///
  /// In zh, this message translates to:
  /// **'把 App 里的公钥装到服务器上，之后免密码登录'**
  String get sshHelpCopyId;

  /// No description provided for @sshHelpExit.
  ///
  /// In zh, this message translates to:
  /// **'关闭终端'**
  String get sshHelpExit;

  /// No description provided for @sshHelpHistory.
  ///
  /// In zh, this message translates to:
  /// **'查看 / 清空命令历史'**
  String get sshHelpHistory;

  /// No description provided for @sshHelpKeygen.
  ///
  /// In zh, this message translates to:
  /// **'生成 Ed25519 密钥，保存在 App 里'**
  String get sshHelpKeygen;

  /// No description provided for @sshHelpKeygenList.
  ///
  /// In zh, this message translates to:
  /// **'列出 App 里的密钥'**
  String get sshHelpKeygenList;

  /// No description provided for @sshHelpKeygenRemove.
  ///
  /// In zh, this message translates to:
  /// **'删除已知主机记录（服务器重装后用）'**
  String get sshHelpKeygenRemove;

  /// No description provided for @sshHelpKeys.
  ///
  /// In zh, this message translates to:
  /// **'快捷键：↑↓ 历史  Tab 补全  Ctrl+C 取消  Ctrl+L 清屏'**
  String get sshHelpKeys;

  /// No description provided for @sshHelpSsh.
  ///
  /// In zh, this message translates to:
  /// **'连接服务器；不写用户名时用 root，-i 指定 App 里保存的密钥'**
  String get sshHelpSsh;

  /// No description provided for @sshHelpTitle.
  ///
  /// In zh, this message translates to:
  /// **'可用命令：'**
  String get sshHelpTitle;

  /// No description provided for @sshHostAdded.
  ///
  /// In zh, this message translates to:
  /// **'已把 {host}（{type}）永久加入已知主机列表。'**
  String sshHostAdded(String host, String type);

  /// No description provided for @sshHostConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定要继续连接吗 (yes/no)? '**
  String get sshHostConfirm;

  /// No description provided for @sshHostConfirmAgain.
  ///
  /// In zh, this message translates to:
  /// **'请输入 yes 或 no：'**
  String get sshHostConfirmAgain;

  /// No description provided for @sshHostFingerprint.
  ///
  /// In zh, this message translates to:
  /// **'{type} 密钥指纹是 {fingerprint}。'**
  String sshHostFingerprint(String type, String fingerprint);

  /// No description provided for @sshHostKeyChanged.
  ///
  /// In zh, this message translates to:
  /// **'服务器发来的 {type} 主机密钥与上次记录的不同：可能有人在窃听（中间人攻击），也可能是服务器重装过。\n服务器发来的指纹是 {fingerprint}。\n为安全起见已拒绝连接。'**
  String sshHostKeyChanged(String type, String fingerprint);

  /// No description provided for @sshHostKeyChangedFix.
  ///
  /// In zh, this message translates to:
  /// **'确认服务器重装过的话，执行 ssh-keygen -R {host} 删除旧记录后再连接。'**
  String sshHostKeyChangedFix(String host);

  /// No description provided for @sshHostKeyRevoked.
  ///
  /// In zh, this message translates to:
  /// **'{host} 的 {type} 主机密钥已被吊销，拒绝连接。'**
  String sshHostKeyRevoked(String type, String host);

  /// No description provided for @sshHostUnknown.
  ///
  /// In zh, this message translates to:
  /// **'无法确认主机 {host} 的真实性（第一次连接）。'**
  String sshHostUnknown(String host);

  /// No description provided for @sshKeyAdd.
  ///
  /// In zh, this message translates to:
  /// **'添加密钥'**
  String get sshKeyAdd;

  /// No description provided for @sshKeyDeleteMessage.
  ///
  /// In zh, this message translates to:
  /// **'删除后无法恢复，只认 {name} 的服务器需要改用其他方式登录。'**
  String sshKeyDeleteMessage(String name);

  /// No description provided for @sshKeyDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除密钥？'**
  String get sshKeyDeleteTitle;

  /// No description provided for @sshKeyEncrypted.
  ///
  /// In zh, this message translates to:
  /// **'已加密'**
  String get sshKeyEncrypted;

  /// No description provided for @sshKeyExists.
  ///
  /// In zh, this message translates to:
  /// **'已经有名为 {name} 的密钥'**
  String sshKeyExists(String name);

  /// No description provided for @sshKeyGenerate.
  ///
  /// In zh, this message translates to:
  /// **'生成 Ed25519 密钥'**
  String get sshKeyGenerate;

  /// No description provided for @sshKeyImportFailed.
  ///
  /// In zh, this message translates to:
  /// **'导入失败：{error}'**
  String sshKeyImportFailed(String error);

  /// No description provided for @sshKeyImportFile.
  ///
  /// In zh, this message translates to:
  /// **'从文件导入'**
  String get sshKeyImportFile;

  /// No description provided for @sshKeyImported.
  ///
  /// In zh, this message translates to:
  /// **'已导入密钥 {name}'**
  String sshKeyImported(String name);

  /// No description provided for @sshKeyLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取密钥 {name}：口令错误或格式不支持'**
  String sshKeyLoadFailed(String name);

  /// No description provided for @sshKeyName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get sshKeyName;

  /// No description provided for @sshKeyNameHint.
  ///
  /// In zh, this message translates to:
  /// **'连接时用 ssh -i 名称 指定'**
  String get sshKeyNameHint;

  /// No description provided for @sshKeyNameInvalid.
  ///
  /// In zh, this message translates to:
  /// **'名称只能用字母、数字、点、下划线和减号，最多 40 个字符'**
  String get sshKeyNameInvalid;

  /// No description provided for @sshKeyNameTitle.
  ///
  /// In zh, this message translates to:
  /// **'密钥名称'**
  String get sshKeyNameTitle;

  /// No description provided for @sshKeyNotFound.
  ///
  /// In zh, this message translates to:
  /// **'警告：App 里没有名为 {name} 的密钥'**
  String sshKeyNotFound(String name);

  /// No description provided for @sshKeyNotPrivate.
  ///
  /// In zh, this message translates to:
  /// **'没有找到私钥（应以 -----BEGIN … PRIVATE KEY----- 开头）'**
  String get sshKeyNotPrivate;

  /// No description provided for @sshKeyPassphrase.
  ///
  /// In zh, this message translates to:
  /// **'口令（只用来校验，不会保存）'**
  String get sshKeyPassphrase;

  /// No description provided for @sshKeyPassphraseTitle.
  ///
  /// In zh, this message translates to:
  /// **'私钥口令'**
  String get sshKeyPassphraseTitle;

  /// No description provided for @sshKeyPaste.
  ///
  /// In zh, this message translates to:
  /// **'从剪贴板导入'**
  String get sshKeyPaste;

  /// No description provided for @sshKeySaved.
  ///
  /// In zh, this message translates to:
  /// **'私钥已保存在 App 里，名称 {name}（用 ssh -i {name} 指定）'**
  String sshKeySaved(String name);

  /// No description provided for @sshKeyStoreUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'无法访问密钥存储，未做任何更改：{error}'**
  String sshKeyStoreUnavailable(String error);

  /// No description provided for @sshKeygenNext.
  ///
  /// In zh, this message translates to:
  /// **'执行 ssh-copy-id -i {name} root@服务器IP 把公钥装到服务器'**
  String sshKeygenNext(String name);

  /// No description provided for @sshKeygenOnlyEd25519.
  ///
  /// In zh, this message translates to:
  /// **'这里只能生成 ed25519 密钥；RSA 等密钥请在“SSH 密钥”页导入'**
  String get sshKeygenOnlyEd25519;

  /// No description provided for @sshKeysLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取已保存的密钥'**
  String get sshKeysLoadFailed;

  /// No description provided for @sshKeysLoadFailedHint.
  ///
  /// In zh, this message translates to:
  /// **'为避免覆盖已保存的私钥，读取成功前不能添加或删除密钥。点按重试。'**
  String get sshKeysLoadFailedHint;

  /// No description provided for @sshKeysSection.
  ///
  /// In zh, this message translates to:
  /// **'密钥'**
  String get sshKeysSection;

  /// No description provided for @sshKeysSecurityNote.
  ///
  /// In zh, this message translates to:
  /// **'私钥保存在系统钥匙串里（iOS Keychain / Android Keystore 加密），不会上传到任何地方；登录密码从不保存。已知主机记录每台服务器的公钥指纹，用来发现中间人攻击。'**
  String get sshKeysSecurityNote;

  /// No description provided for @sshKeysTitle.
  ///
  /// In zh, this message translates to:
  /// **'SSH 密钥'**
  String get sshKeysTitle;

  /// No description provided for @sshKnownHostDeleteMessage.
  ///
  /// In zh, this message translates to:
  /// **'下次连接 {host} 时会重新询问是否信任它的主机密钥。'**
  String sshKnownHostDeleteMessage(String host);

  /// No description provided for @sshKnownHostDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除已知主机？'**
  String get sshKnownHostDeleteTitle;

  /// No description provided for @sshKnownHostNotFound.
  ///
  /// In zh, this message translates to:
  /// **'已知主机里没有 {host}'**
  String sshKnownHostNotFound(String host);

  /// No description provided for @sshKnownHostRemoved.
  ///
  /// In zh, this message translates to:
  /// **'已删除 {host} 的主机密钥记录'**
  String sshKnownHostRemoved(String host);

  /// No description provided for @sshKnownHostsSection.
  ///
  /// In zh, this message translates to:
  /// **'已知主机'**
  String get sshKnownHostsSection;

  /// No description provided for @sshLeaveMessage.
  ///
  /// In zh, this message translates to:
  /// **'离开页面会断开与服务器的连接。服务器上用 tmux 运行的程序不受影响。'**
  String get sshLeaveMessage;

  /// No description provided for @sshLeaveTitle.
  ///
  /// In zh, this message translates to:
  /// **'断开 SSH 连接？'**
  String get sshLeaveTitle;

  /// No description provided for @sshNoKeys.
  ///
  /// In zh, this message translates to:
  /// **'还没有密钥'**
  String get sshNoKeys;

  /// No description provided for @sshNoKeysHint.
  ///
  /// In zh, this message translates to:
  /// **'生成或导入私钥后可以免密码登录；没有密钥也能用密码登录'**
  String get sshNoKeysHint;

  /// No description provided for @sshNoKnownHosts.
  ///
  /// In zh, this message translates to:
  /// **'还没有确认过的服务器'**
  String get sshNoKnownHosts;

  /// No description provided for @sshNoRecent.
  ///
  /// In zh, this message translates to:
  /// **'还没有连接记录'**
  String get sshNoRecent;

  /// No description provided for @sshPassphrasePrompt.
  ///
  /// In zh, this message translates to:
  /// **'输入密钥 {name} 的口令（留空跳过）：'**
  String sshPassphrasePrompt(String name);

  /// No description provided for @sshPublicKeyHint.
  ///
  /// In zh, this message translates to:
  /// **'把公钥加到服务器的 ~/.ssh/authorized_keys，或在 SSH 终端执行 ssh-copy-id -i {name} root@服务器IP。'**
  String sshPublicKeyHint(String name);

  /// No description provided for @sshPublicKeyLabel.
  ///
  /// In zh, this message translates to:
  /// **'公钥：'**
  String get sshPublicKeyLabel;

  /// No description provided for @sshRecent.
  ///
  /// In zh, this message translates to:
  /// **'最近连接'**
  String get sshRecent;

  /// No description provided for @sshStatusConnecting.
  ///
  /// In zh, this message translates to:
  /// **'正在连接 {target}'**
  String sshStatusConnecting(String target);

  /// No description provided for @sshStatusLocal.
  ///
  /// In zh, this message translates to:
  /// **'本地'**
  String get sshStatusLocal;

  /// No description provided for @sshTitle.
  ///
  /// In zh, this message translates to:
  /// **'SSH 终端'**
  String get sshTitle;

  /// No description provided for @sshTmuxNeedsConnection.
  ///
  /// In zh, this message translates to:
  /// **'连上服务器后可用'**
  String get sshTmuxNeedsConnection;

  /// No description provided for @sshWelcomeHint.
  ///
  /// In zh, this message translates to:
  /// **'输入 ssh root@服务器IP 连接服务器，help 查看全部命令'**
  String get sshWelcomeHint;

  /// No description provided for @sshWelcomeTitle.
  ///
  /// In zh, this message translates to:
  /// **'Komari SSH 终端'**
  String get sshWelcomeTitle;

  /// No description provided for @staleOffline.
  ///
  /// In zh, this message translates to:
  /// **'连不上面板，显示的是 {ago}前的数据'**
  String staleOffline(String ago);

  /// No description provided for @staleRelogin.
  ///
  /// In zh, this message translates to:
  /// **'重新登录'**
  String get staleRelogin;

  /// No description provided for @staleSessionLost.
  ///
  /// In zh, this message translates to:
  /// **'面板已将此登录注销，数据不再更新'**
  String get staleSessionLost;

  /// No description provided for @stepUpHint.
  ///
  /// In zh, this message translates to:
  /// **'输入 6 位验证码，验证后 5 分钟内不再询问'**
  String get stepUpHint;

  /// No description provided for @stepUpInvalid.
  ///
  /// In zh, this message translates to:
  /// **'验证码错误，请重新输入'**
  String get stepUpInvalid;

  /// No description provided for @stepUpTitle.
  ///
  /// In zh, this message translates to:
  /// **'需要两步验证'**
  String get stepUpTitle;

  /// No description provided for @submit.
  ///
  /// In zh, this message translates to:
  /// **'提交'**
  String get submit;

  /// No description provided for @switchInstance.
  ///
  /// In zh, this message translates to:
  /// **'切换面板'**
  String get switchInstance;

  /// No description provided for @terminalAdminRequired.
  ///
  /// In zh, this message translates to:
  /// **'终端需要管理员账号或带终端权限的 API Key'**
  String get terminalAdminRequired;

  /// No description provided for @terminalAgentRejected.
  ///
  /// In zh, this message translates to:
  /// **'被控端离线或拒绝了终端请求'**
  String get terminalAgentRejected;

  /// No description provided for @terminalConnect.
  ///
  /// In zh, this message translates to:
  /// **'连接'**
  String get terminalConnect;

  /// No description provided for @terminalConnectingHint.
  ///
  /// In zh, this message translates to:
  /// **'正在连接…'**
  String get terminalConnectingHint;

  /// No description provided for @terminalConnectionLost.
  ///
  /// In zh, this message translates to:
  /// **'连接已断开'**
  String get terminalConnectionLost;

  /// No description provided for @terminalDetach.
  ///
  /// In zh, this message translates to:
  /// **'断开并保留会话'**
  String get terminalDetach;

  /// No description provided for @terminalEndConfirmMessage.
  ///
  /// In zh, this message translates to:
  /// **'远端 Shell 会被关闭，会话无法再恢复。关闭终端页面同样会结束会话；想稍后继续，请使用“断开并保留会话”。'**
  String get terminalEndConfirmMessage;

  /// No description provided for @terminalEndConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'结束终端会话？'**
  String get terminalEndConfirmTitle;

  /// No description provided for @terminalEndOldAndNew.
  ///
  /// In zh, this message translates to:
  /// **'结束旧会话并新建'**
  String get terminalEndOldAndNew;

  /// No description provided for @terminalEndSession.
  ///
  /// In zh, this message translates to:
  /// **'结束会话'**
  String get terminalEndSession;

  /// No description provided for @terminalExport.
  ///
  /// In zh, this message translates to:
  /// **'导出输出'**
  String get terminalExport;

  /// No description provided for @terminalExportEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有可导出的内容'**
  String get terminalExportEmpty;

  /// No description provided for @terminalExportSaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存到 {path}'**
  String terminalExportSaved(String path);

  /// No description provided for @terminalExportTitle.
  ///
  /// In zh, this message translates to:
  /// **'导出终端输出'**
  String get terminalExportTitle;

  /// No description provided for @terminalFontDecrease.
  ///
  /// In zh, this message translates to:
  /// **'减小字号'**
  String get terminalFontDecrease;

  /// No description provided for @terminalFontIncrease.
  ///
  /// In zh, this message translates to:
  /// **'增大字号'**
  String get terminalFontIncrease;

  /// No description provided for @terminalFontReset.
  ///
  /// In zh, this message translates to:
  /// **'恢复默认字号'**
  String get terminalFontReset;

  /// No description provided for @terminalFontSize.
  ///
  /// In zh, this message translates to:
  /// **'字号'**
  String get terminalFontSize;

  /// No description provided for @terminalFontSizeValue.
  ///
  /// In zh, this message translates to:
  /// **'字号 {size}'**
  String terminalFontSizeValue(int size);

  /// No description provided for @terminalForbidden.
  ///
  /// In zh, this message translates to:
  /// **'没有终端权限'**
  String get terminalForbidden;

  /// No description provided for @terminalKeepAliveChannel.
  ///
  /// In zh, this message translates to:
  /// **'终端会话'**
  String get terminalKeepAliveChannel;

  /// No description provided for @terminalKeepAliveTitle.
  ///
  /// In zh, this message translates to:
  /// **'终端在后台保持连接'**
  String get terminalKeepAliveTitle;

  /// No description provided for @terminalKeptOnServer.
  ///
  /// In zh, this message translates to:
  /// **'连接已关闭，会话仍保留在主控'**
  String get terminalKeptOnServer;

  /// No description provided for @terminalKeyAlt.
  ///
  /// In zh, this message translates to:
  /// **'Alt（粘滞）'**
  String get terminalKeyAlt;

  /// No description provided for @terminalKeyCtrl.
  ///
  /// In zh, this message translates to:
  /// **'Ctrl（粘滞）'**
  String get terminalKeyCtrl;

  /// No description provided for @terminalKeyDown.
  ///
  /// In zh, this message translates to:
  /// **'下方向键'**
  String get terminalKeyDown;

  /// No description provided for @terminalKeyLeft.
  ///
  /// In zh, this message translates to:
  /// **'左方向键'**
  String get terminalKeyLeft;

  /// No description provided for @terminalKeyNewline.
  ///
  /// In zh, this message translates to:
  /// **'换行'**
  String get terminalKeyNewline;

  /// No description provided for @terminalKeyRight.
  ///
  /// In zh, this message translates to:
  /// **'右方向键'**
  String get terminalKeyRight;

  /// No description provided for @terminalKeyTmuxPrefix.
  ///
  /// In zh, this message translates to:
  /// **'tmux 前缀键'**
  String get terminalKeyTmuxPrefix;

  /// No description provided for @terminalKeyUp.
  ///
  /// In zh, this message translates to:
  /// **'上方向键'**
  String get terminalKeyUp;

  /// No description provided for @terminalManageSnippets.
  ///
  /// In zh, this message translates to:
  /// **'管理命令片段'**
  String get terminalManageSnippets;

  /// No description provided for @terminalNetworkError.
  ///
  /// In zh, this message translates to:
  /// **'网络错误：{message}'**
  String terminalNetworkError(String message);

  /// No description provided for @terminalNewSession.
  ///
  /// In zh, this message translates to:
  /// **'新建会话'**
  String get terminalNewSession;

  /// No description provided for @terminalNoSnippets.
  ///
  /// In zh, this message translates to:
  /// **'还没有保存的命令'**
  String get terminalNoSnippets;

  /// No description provided for @terminalNodeNotFound.
  ///
  /// In zh, this message translates to:
  /// **'节点不存在'**
  String get terminalNodeNotFound;

  /// No description provided for @terminalPasteMessage.
  ///
  /// In zh, this message translates to:
  /// **'将粘贴 {n} 行，每一行都可能被当作命令立即执行。'**
  String terminalPasteMessage(int n);

  /// No description provided for @terminalPasteTitle.
  ///
  /// In zh, this message translates to:
  /// **'粘贴多行文本？'**
  String get terminalPasteTitle;

  /// No description provided for @terminalReconnect.
  ///
  /// In zh, this message translates to:
  /// **'重新连接'**
  String get terminalReconnect;

  /// No description provided for @terminalReconnectingHint.
  ///
  /// In zh, this message translates to:
  /// **'连接中断，正在重连（第 {attempt} 次）…'**
  String terminalReconnectingHint(int attempt);

  /// No description provided for @terminalRecoverableManyOffline.
  ///
  /// In zh, this message translates to:
  /// **'该节点有 {count} 个断开的终端会话仍在主控保留，可以恢复最近的一个继续使用（被控端暂时离线）。'**
  String terminalRecoverableManyOffline(int count);

  /// No description provided for @terminalRecoverableManyOnline.
  ///
  /// In zh, this message translates to:
  /// **'该节点有 {count} 个断开的终端会话仍在主控保留，可以恢复最近的一个继续使用（被控端在线）。'**
  String terminalRecoverableManyOnline(int count);

  /// No description provided for @terminalRecoverableOneOffline.
  ///
  /// In zh, this message translates to:
  /// **'该节点有一个断开的终端会话仍在主控保留，可以恢复继续使用（被控端暂时离线）。'**
  String get terminalRecoverableOneOffline;

  /// No description provided for @terminalRecoverableOneOnline.
  ///
  /// In zh, this message translates to:
  /// **'该节点有一个断开的终端会话仍在主控保留，可以恢复继续使用（被控端在线）。'**
  String get terminalRecoverableOneOnline;

  /// No description provided for @terminalRecoverableTitle.
  ///
  /// In zh, this message translates to:
  /// **'发现可恢复的会话'**
  String get terminalRecoverableTitle;

  /// No description provided for @terminalResume.
  ///
  /// In zh, this message translates to:
  /// **'恢复会话'**
  String get terminalResume;

  /// No description provided for @terminalSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索'**
  String get terminalSearch;

  /// No description provided for @terminalSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'在输出中搜索'**
  String get terminalSearchHint;

  /// No description provided for @terminalSearchMatchCase.
  ///
  /// In zh, this message translates to:
  /// **'区分大小写'**
  String get terminalSearchMatchCase;

  /// No description provided for @terminalSearchNext.
  ///
  /// In zh, this message translates to:
  /// **'下一个'**
  String get terminalSearchNext;

  /// No description provided for @terminalSearchNoMatch.
  ///
  /// In zh, this message translates to:
  /// **'无结果'**
  String get terminalSearchNoMatch;

  /// No description provided for @terminalSearchPrevious.
  ///
  /// In zh, this message translates to:
  /// **'上一个'**
  String get terminalSearchPrevious;

  /// No description provided for @terminalSessionEnded.
  ///
  /// In zh, this message translates to:
  /// **'会话已结束'**
  String get terminalSessionEnded;

  /// No description provided for @terminalSessionExpired.
  ///
  /// In zh, this message translates to:
  /// **'会话已过期或已在其他设备打开'**
  String get terminalSessionExpired;

  /// No description provided for @terminalSnippetCommand.
  ///
  /// In zh, this message translates to:
  /// **'命令'**
  String get terminalSnippetCommand;

  /// No description provided for @terminalSnippetCommandRequired.
  ///
  /// In zh, this message translates to:
  /// **'命令不能为空'**
  String get terminalSnippetCommandRequired;

  /// No description provided for @terminalSnippetDeleteMessage.
  ///
  /// In zh, this message translates to:
  /// **'删除命令片段“{name}”？'**
  String terminalSnippetDeleteMessage(String name);

  /// No description provided for @terminalSnippetEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑命令'**
  String get terminalSnippetEdit;

  /// No description provided for @terminalSnippetName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get terminalSnippetName;

  /// No description provided for @terminalSnippetNameHint.
  ///
  /// In zh, this message translates to:
  /// **'可选'**
  String get terminalSnippetNameHint;

  /// No description provided for @terminalSnippetNew.
  ///
  /// In zh, this message translates to:
  /// **'新建命令'**
  String get terminalSnippetNew;

  /// No description provided for @terminalSnippets.
  ///
  /// In zh, this message translates to:
  /// **'命令片段'**
  String get terminalSnippets;

  /// No description provided for @terminalSnippetsFooter.
  ///
  /// In zh, this message translates to:
  /// **'点按运行。运行时会在命令末尾自动发送回车。'**
  String get terminalSnippetsFooter;

  /// No description provided for @terminalStatusConnected.
  ///
  /// In zh, this message translates to:
  /// **'已连接'**
  String get terminalStatusConnected;

  /// No description provided for @terminalStatusConnecting.
  ///
  /// In zh, this message translates to:
  /// **'连接中'**
  String get terminalStatusConnecting;

  /// No description provided for @terminalStatusDisconnected.
  ///
  /// In zh, this message translates to:
  /// **'已断开'**
  String get terminalStatusDisconnected;

  /// No description provided for @terminalStatusEnded.
  ///
  /// In zh, this message translates to:
  /// **'已结束'**
  String get terminalStatusEnded;

  /// No description provided for @terminalStatusFailed.
  ///
  /// In zh, this message translates to:
  /// **'连接失败'**
  String get terminalStatusFailed;

  /// No description provided for @terminalStatusReconnecting.
  ///
  /// In zh, this message translates to:
  /// **'重连中'**
  String get terminalStatusReconnecting;

  /// No description provided for @terminalStatusWaiting.
  ///
  /// In zh, this message translates to:
  /// **'等待被控端'**
  String get terminalStatusWaiting;

  /// No description provided for @terminalTimeout.
  ///
  /// In zh, this message translates to:
  /// **'连接超时'**
  String get terminalTimeout;

  /// No description provided for @terminalTitle.
  ///
  /// In zh, this message translates to:
  /// **'终端'**
  String get terminalTitle;

  /// No description provided for @terminalToggleKeyboard.
  ///
  /// In zh, this message translates to:
  /// **'显示或隐藏键盘'**
  String get terminalToggleKeyboard;

  /// No description provided for @terminalTooManyTwoFactor.
  ///
  /// In zh, this message translates to:
  /// **'两步验证失败次数过多，请稍后再试'**
  String get terminalTooManyTwoFactor;

  /// No description provided for @terminalTwoFactorFormat.
  ///
  /// In zh, this message translates to:
  /// **'请输入 6 位数字验证码'**
  String get terminalTwoFactorFormat;

  /// No description provided for @terminalTwoFactorInvalid.
  ///
  /// In zh, this message translates to:
  /// **'验证码无效或已过期，请重新输入'**
  String get terminalTwoFactorInvalid;

  /// No description provided for @terminalTwoFactorMessage.
  ///
  /// In zh, this message translates to:
  /// **'打开新的终端会话需要输入两步验证码'**
  String get terminalTwoFactorMessage;

  /// No description provided for @terminalTwoFactorNeeded.
  ///
  /// In zh, this message translates to:
  /// **'需要两步验证码才能打开新的终端会话'**
  String get terminalTwoFactorNeeded;

  /// No description provided for @terminalTwoFactorPlaceholder.
  ///
  /// In zh, this message translates to:
  /// **'6 位验证码'**
  String get terminalTwoFactorPlaceholder;

  /// No description provided for @terminalTwoFactorTitle.
  ///
  /// In zh, this message translates to:
  /// **'需要两步验证'**
  String get terminalTwoFactorTitle;

  /// No description provided for @terminalUnauthorized.
  ///
  /// In zh, this message translates to:
  /// **'登录已失效，请重新登录'**
  String get terminalUnauthorized;

  /// No description provided for @terminalWaitingAgentHint.
  ///
  /// In zh, this message translates to:
  /// **'等待被控端连接…'**
  String get terminalWaitingAgentHint;

  /// No description provided for @tmuxAttachSession.
  ///
  /// In zh, this message translates to:
  /// **'接入此会话'**
  String get tmuxAttachSession;

  /// No description provided for @tmuxAttachedElsewhere.
  ///
  /// In zh, this message translates to:
  /// **'有其他终端接入'**
  String get tmuxAttachedElsewhere;

  /// No description provided for @tmuxClosePane.
  ///
  /// In zh, this message translates to:
  /// **'关闭窗格'**
  String get tmuxClosePane;

  /// No description provided for @tmuxClosePaneMessage.
  ///
  /// In zh, this message translates to:
  /// **'这个窗格里运行的 {command} 会被关闭。'**
  String tmuxClosePaneMessage(String command);

  /// No description provided for @tmuxCloseWindow.
  ///
  /// In zh, this message translates to:
  /// **'关闭窗口'**
  String get tmuxCloseWindow;

  /// No description provided for @tmuxCloseWindowMessage.
  ///
  /// In zh, this message translates to:
  /// **'窗口 {name} 和里面运行的程序会被关闭。'**
  String tmuxCloseWindowMessage(String name);

  /// No description provided for @tmuxCurrent.
  ///
  /// In zh, this message translates to:
  /// **'当前'**
  String get tmuxCurrent;

  /// No description provided for @tmuxCurrentWindow.
  ///
  /// In zh, this message translates to:
  /// **'当前窗口'**
  String get tmuxCurrentWindow;

  /// No description provided for @tmuxDetach.
  ///
  /// In zh, this message translates to:
  /// **'分离（在后台继续运行）'**
  String get tmuxDetach;

  /// No description provided for @tmuxKillSession.
  ///
  /// In zh, this message translates to:
  /// **'结束会话'**
  String get tmuxKillSession;

  /// No description provided for @tmuxKillSessionMessage.
  ///
  /// In zh, this message translates to:
  /// **'会话 {name} 的 {windows} 个窗口和里面运行的程序都会被关闭。'**
  String tmuxKillSessionMessage(String name, int windows);

  /// No description provided for @tmuxLayout.
  ///
  /// In zh, this message translates to:
  /// **'换布局'**
  String get tmuxLayout;

  /// No description provided for @tmuxLegacyAgent.
  ///
  /// In zh, this message translates to:
  /// **'这个节点的被控端版本较旧，识别不了服务器上的 tmux。升级被控端后会自动显示会话、窗口和窗格；在此之前，下面的操作通过前缀键发送。'**
  String get tmuxLegacyAgent;

  /// No description provided for @tmuxLegacySsh.
  ///
  /// In zh, this message translates to:
  /// **'这台服务器不允许在同一条连接上再开通道，识别不了它的 tmux；下面的操作通过前缀键发送。'**
  String get tmuxLegacySsh;

  /// No description provided for @tmuxLegacyTitle.
  ///
  /// In zh, this message translates to:
  /// **'无法自动识别 tmux'**
  String get tmuxLegacyTitle;

  /// No description provided for @tmuxMenu.
  ///
  /// In zh, this message translates to:
  /// **'tmux'**
  String get tmuxMenu;

  /// No description provided for @tmuxMouse.
  ///
  /// In zh, this message translates to:
  /// **'开启触摸操作'**
  String get tmuxMouse;

  /// No description provided for @tmuxMouseHint.
  ///
  /// In zh, this message translates to:
  /// **'点按切换窗格和窗口，滑动滚动内容'**
  String get tmuxMouseHint;

  /// No description provided for @tmuxMouseToggle.
  ///
  /// In zh, this message translates to:
  /// **'触摸操作'**
  String get tmuxMouseToggle;

  /// No description provided for @tmuxNameInvalid.
  ///
  /// In zh, this message translates to:
  /// **'名称不能为空，也不能以 - 开头'**
  String get tmuxNameInvalid;

  /// No description provided for @tmuxNewSession.
  ///
  /// In zh, this message translates to:
  /// **'新建会话'**
  String get tmuxNewSession;

  /// No description provided for @tmuxNewWindow.
  ///
  /// In zh, this message translates to:
  /// **'新建窗口'**
  String get tmuxNewWindow;

  /// No description provided for @tmuxNextPane.
  ///
  /// In zh, this message translates to:
  /// **'切换窗格'**
  String get tmuxNextPane;

  /// No description provided for @tmuxNextWindow.
  ///
  /// In zh, this message translates to:
  /// **'下一个窗口'**
  String get tmuxNextWindow;

  /// No description provided for @tmuxNoSessions.
  ///
  /// In zh, this message translates to:
  /// **'没有正在运行的会话'**
  String get tmuxNoSessions;

  /// No description provided for @tmuxNoSessionsHint.
  ///
  /// In zh, this message translates to:
  /// **'在 tmux 会话里运行的程序，断开连接后仍在服务器上继续运行，下次连上可以接着用'**
  String get tmuxNoSessionsHint;

  /// No description provided for @tmuxNotAtShell.
  ///
  /// In zh, this message translates to:
  /// **'当前前台是 {process}，请先回到 Shell 再启动 tmux'**
  String tmuxNotAtShell(String process);

  /// No description provided for @tmuxNotAtShellUnknown.
  ///
  /// In zh, this message translates to:
  /// **'终端里正在运行全屏程序，请先回到 Shell 再接入 tmux'**
  String get tmuxNotAtShellUnknown;

  /// No description provided for @tmuxNotInstalled.
  ///
  /// In zh, this message translates to:
  /// **'服务器上没有安装 tmux'**
  String get tmuxNotInstalled;

  /// No description provided for @tmuxNotInstalledHint.
  ///
  /// In zh, this message translates to:
  /// **'装好以后这里会自动识别。Debian / Ubuntu：apt install tmux；CentOS / Rocky：dnf install tmux；Alpine：apk add tmux'**
  String get tmuxNotInstalledHint;

  /// No description provided for @tmuxOptions.
  ///
  /// In zh, this message translates to:
  /// **'选项'**
  String get tmuxOptions;

  /// No description provided for @tmuxPane.
  ///
  /// In zh, this message translates to:
  /// **'窗格'**
  String get tmuxPane;

  /// No description provided for @tmuxPaneCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个窗格'**
  String tmuxPaneCount(int count);

  /// No description provided for @tmuxPaneMapHint.
  ///
  /// In zh, this message translates to:
  /// **'点按窗格切换焦点，按钮作用于高亮的窗格'**
  String get tmuxPaneMapHint;

  /// No description provided for @tmuxPrefix.
  ///
  /// In zh, this message translates to:
  /// **'前缀键'**
  String get tmuxPrefix;

  /// No description provided for @tmuxPrevWindow.
  ///
  /// In zh, this message translates to:
  /// **'上一个窗口'**
  String get tmuxPrevWindow;

  /// No description provided for @tmuxRenameSession.
  ///
  /// In zh, this message translates to:
  /// **'重命名会话'**
  String get tmuxRenameSession;

  /// No description provided for @tmuxRenameWindow.
  ///
  /// In zh, this message translates to:
  /// **'重命名窗口'**
  String get tmuxRenameWindow;

  /// No description provided for @tmuxScroll.
  ///
  /// In zh, this message translates to:
  /// **'滚动查看（q 退出）'**
  String get tmuxScroll;

  /// No description provided for @tmuxScrollEnter.
  ///
  /// In zh, this message translates to:
  /// **'滚动查看'**
  String get tmuxScrollEnter;

  /// No description provided for @tmuxScrollExit.
  ///
  /// In zh, this message translates to:
  /// **'退出滚动'**
  String get tmuxScrollExit;

  /// No description provided for @tmuxSession.
  ///
  /// In zh, this message translates to:
  /// **'会话'**
  String get tmuxSession;

  /// No description provided for @tmuxSessionCurrent.
  ///
  /// In zh, this message translates to:
  /// **'当前会话'**
  String get tmuxSessionCurrent;

  /// No description provided for @tmuxSessionName.
  ///
  /// In zh, this message translates to:
  /// **'会话名称'**
  String get tmuxSessionName;

  /// No description provided for @tmuxSessionNameHint.
  ///
  /// In zh, this message translates to:
  /// **'已有同名会话时直接接入；断开后 Codex、Claude Code 等仍在服务器上运行'**
  String get tmuxSessionNameHint;

  /// No description provided for @tmuxSessionNameInvalid.
  ///
  /// In zh, this message translates to:
  /// **'只能用字母、数字、- 和 _'**
  String get tmuxSessionNameInvalid;

  /// No description provided for @tmuxSplitDown.
  ///
  /// In zh, this message translates to:
  /// **'上下分屏'**
  String get tmuxSplitDown;

  /// No description provided for @tmuxSplitRight.
  ///
  /// In zh, this message translates to:
  /// **'左右分屏'**
  String get tmuxSplitRight;

  /// No description provided for @tmuxStart.
  ///
  /// In zh, this message translates to:
  /// **'新建或接入会话…'**
  String get tmuxStart;

  /// No description provided for @tmuxStartTitle.
  ///
  /// In zh, this message translates to:
  /// **'tmux 会话'**
  String get tmuxStartTitle;

  /// No description provided for @tmuxStripAttach.
  ///
  /// In zh, this message translates to:
  /// **'接入 {name}'**
  String tmuxStripAttach(String name);

  /// No description provided for @tmuxStripHide.
  ///
  /// In zh, this message translates to:
  /// **'收起'**
  String get tmuxStripHide;

  /// No description provided for @tmuxSwitchSession.
  ///
  /// In zh, this message translates to:
  /// **'会话与窗口列表'**
  String get tmuxSwitchSession;

  /// No description provided for @tmuxSwitchSession2.
  ///
  /// In zh, this message translates to:
  /// **'切换到此会话'**
  String get tmuxSwitchSession2;

  /// No description provided for @tmuxTimeout.
  ///
  /// In zh, this message translates to:
  /// **'服务器上的 tmux 没有响应'**
  String get tmuxTimeout;

  /// No description provided for @tmuxUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'连接已断开，tmux 操作没有执行'**
  String get tmuxUnavailable;

  /// No description provided for @tmuxWindow.
  ///
  /// In zh, this message translates to:
  /// **'窗口'**
  String get tmuxWindow;

  /// No description provided for @tmuxWindowName.
  ///
  /// In zh, this message translates to:
  /// **'窗口名称'**
  String get tmuxWindowName;

  /// No description provided for @tmuxZoomIn.
  ///
  /// In zh, this message translates to:
  /// **'放大'**
  String get tmuxZoomIn;

  /// No description provided for @tmuxZoomOut.
  ///
  /// In zh, this message translates to:
  /// **'还原'**
  String get tmuxZoomOut;

  /// No description provided for @tmuxZoomPane.
  ///
  /// In zh, this message translates to:
  /// **'放大 / 还原窗格'**
  String get tmuxZoomPane;

  /// No description provided for @tmuxZoomedHint.
  ///
  /// In zh, this message translates to:
  /// **'窗格已放大，另有 {count} 个窗格被遮住'**
  String tmuxZoomedHint(int count);

  /// No description provided for @trafficActualDown.
  ///
  /// In zh, this message translates to:
  /// **'实际下载'**
  String get trafficActualDown;

  /// No description provided for @trafficActualTotal.
  ///
  /// In zh, this message translates to:
  /// **'实际总流量'**
  String get trafficActualTotal;

  /// No description provided for @trafficActualUp.
  ///
  /// In zh, this message translates to:
  /// **'实际上传'**
  String get trafficActualUp;

  /// No description provided for @trafficAdminOnly.
  ///
  /// In zh, this message translates to:
  /// **'流量管理需要管理员权限。'**
  String get trafficAdminOnly;

  /// No description provided for @trafficAgentModeHint.
  ///
  /// In zh, this message translates to:
  /// **'当前为跟随被控端模式，切换并保存为服务端统计周期后即可校准或重置。'**
  String get trafficAgentModeHint;

  /// No description provided for @trafficAgentMonthRotateWarning.
  ///
  /// In zh, this message translates to:
  /// **'检测到该节点被控端仍开启了 --month-rotate，建议关闭以免与服务端统计周期冲突。'**
  String get trafficAgentMonthRotateWarning;

  /// No description provided for @trafficAnchorDate.
  ///
  /// In zh, this message translates to:
  /// **'起始日期'**
  String get trafficAnchorDate;

  /// No description provided for @trafficApplyCalibration.
  ///
  /// In zh, this message translates to:
  /// **'应用校准'**
  String get trafficApplyCalibration;

  /// No description provided for @trafficAutofillHint.
  ///
  /// In zh, this message translates to:
  /// **'已检测到被控端 --month-rotate（每月 {day} 日），已自动填入对应日期。'**
  String trafficAutofillHint(int day);

  /// No description provided for @trafficCalByDeltas.
  ///
  /// In zh, this message translates to:
  /// **'按差值增减'**
  String get trafficCalByDeltas;

  /// No description provided for @trafficCalByTargets.
  ///
  /// In zh, this message translates to:
  /// **'按实际用量'**
  String get trafficCalByTargets;

  /// No description provided for @trafficCalByTotal.
  ///
  /// In zh, this message translates to:
  /// **'按总流量'**
  String get trafficCalByTotal;

  /// No description provided for @trafficCalibrate.
  ///
  /// In zh, this message translates to:
  /// **'流量校准'**
  String get trafficCalibrate;

  /// No description provided for @trafficCalibrateFailed.
  ///
  /// In zh, this message translates to:
  /// **'流量校准失败：{error}'**
  String trafficCalibrateFailed(String error);

  /// No description provided for @trafficCalibrated.
  ///
  /// In zh, this message translates to:
  /// **'流量校准已生效'**
  String get trafficCalibrated;

  /// No description provided for @trafficCalibratedBadge.
  ///
  /// In zh, this message translates to:
  /// **'已校准'**
  String get trafficCalibratedBadge;

  /// No description provided for @trafficCalibrationAndReset.
  ///
  /// In zh, this message translates to:
  /// **'校准与重置'**
  String get trafficCalibrationAndReset;

  /// No description provided for @trafficCalibrationCleared.
  ///
  /// In zh, this message translates to:
  /// **'已清除校准偏移'**
  String get trafficCalibrationCleared;

  /// No description provided for @trafficCalibrationPreview.
  ///
  /// In zh, this message translates to:
  /// **'校准后：上传 {up}（偏移 {offsetUp}）· 下载 {down}（偏移 {offsetDown}）'**
  String trafficCalibrationPreview(
    String up,
    String offsetUp,
    String down,
    String offsetDown,
  );

  /// No description provided for @trafficClearCalibration.
  ///
  /// In zh, this message translates to:
  /// **'清除校准'**
  String get trafficClearCalibration;

  /// No description provided for @trafficClearCalibrationMessage.
  ///
  /// In zh, this message translates to:
  /// **'用量将恢复为服务端实际统计的累计值。'**
  String get trafficClearCalibrationMessage;

  /// No description provided for @trafficConfigSaved.
  ///
  /// In zh, this message translates to:
  /// **'流量设置已保存'**
  String get trafficConfigSaved;

  /// No description provided for @trafficConfirmReset.
  ///
  /// In zh, this message translates to:
  /// **'确认重置'**
  String get trafficConfirmReset;

  /// No description provided for @trafficCurrentUsage.
  ///
  /// In zh, this message translates to:
  /// **'当期用量'**
  String get trafficCurrentUsage;

  /// No description provided for @trafficCycleAndLimit.
  ///
  /// In zh, this message translates to:
  /// **'周期与限额'**
  String get trafficCycleAndLimit;

  /// No description provided for @trafficCyclePeriod.
  ///
  /// In zh, this message translates to:
  /// **'统计周期'**
  String get trafficCyclePeriod;

  /// No description provided for @trafficCycleReset.
  ///
  /// In zh, this message translates to:
  /// **'当期流量已重置'**
  String get trafficCycleReset;

  /// No description provided for @trafficCycleTotal.
  ///
  /// In zh, this message translates to:
  /// **'当期总计'**
  String get trafficCycleTotal;

  /// No description provided for @trafficDailyFooter.
  ///
  /// In zh, this message translates to:
  /// **'按本地日期汇总历史指标中的上传 / 下载增量，仅供参考，以当期用量为准。'**
  String get trafficDailyFooter;

  /// No description provided for @trafficDailyTitle.
  ///
  /// In zh, this message translates to:
  /// **'每日流量'**
  String get trafficDailyTitle;

  /// No description provided for @trafficDayOfMonth.
  ///
  /// In zh, this message translates to:
  /// **'{day} 日'**
  String trafficDayOfMonth(int day);

  /// No description provided for @trafficDaysCount.
  ///
  /// In zh, this message translates to:
  /// **'{days} 天'**
  String trafficDaysCount(int days);

  /// No description provided for @trafficDeltaDown.
  ///
  /// In zh, this message translates to:
  /// **'下载增减'**
  String get trafficDeltaDown;

  /// No description provided for @trafficDeltaUp.
  ///
  /// In zh, this message translates to:
  /// **'上传增减'**
  String get trafficDeltaUp;

  /// No description provided for @trafficEditConfig.
  ///
  /// In zh, this message translates to:
  /// **'编辑周期与限额'**
  String get trafficEditConfig;

  /// No description provided for @trafficFillAtLeastOne.
  ///
  /// In zh, this message translates to:
  /// **'请至少填写一项'**
  String get trafficFillAtLeastOne;

  /// No description provided for @trafficFillBilling.
  ///
  /// In zh, this message translates to:
  /// **'填入账单周期'**
  String get trafficFillBilling;

  /// No description provided for @trafficFillBillingFooter.
  ///
  /// In zh, this message translates to:
  /// **'按节点的计费周期（{days} 天）与到期日设置为固定天数周期。'**
  String trafficFillBillingFooter(int days);

  /// No description provided for @trafficFollowAgent.
  ///
  /// In zh, this message translates to:
  /// **'跟随被控端上报'**
  String get trafficFollowAgent;

  /// No description provided for @trafficFollowGlobal.
  ///
  /// In zh, this message translates to:
  /// **'跟随全局设置'**
  String get trafficFollowGlobal;

  /// No description provided for @trafficIncludesOffset.
  ///
  /// In zh, this message translates to:
  /// **'含校准 {offset}'**
  String trafficIncludesOffset(String offset);

  /// No description provided for @trafficIntervalDays.
  ///
  /// In zh, this message translates to:
  /// **'周期天数'**
  String get trafficIntervalDays;

  /// No description provided for @trafficInvalidAnchor.
  ///
  /// In zh, this message translates to:
  /// **'起始日期无效'**
  String get trafficInvalidAnchor;

  /// No description provided for @trafficInvalidBytes.
  ///
  /// In zh, this message translates to:
  /// **'无法解析该数值，支持如 100 GB / 512 MiB / 2T（最大 PB）'**
  String get trafficInvalidBytes;

  /// No description provided for @trafficInvalidDown.
  ///
  /// In zh, this message translates to:
  /// **'下载数值无效'**
  String get trafficInvalidDown;

  /// No description provided for @trafficInvalidIntervalDays.
  ///
  /// In zh, this message translates to:
  /// **'周期天数须为 1~36500 的整数'**
  String get trafficInvalidIntervalDays;

  /// No description provided for @trafficInvalidResetDay.
  ///
  /// In zh, this message translates to:
  /// **'每月重置日须为 1~31 的整数'**
  String get trafficInvalidResetDay;

  /// No description provided for @trafficInvalidTimezone.
  ///
  /// In zh, this message translates to:
  /// **'时区无效，请填写 IANA 时区，如 Asia/Shanghai'**
  String get trafficInvalidTimezone;

  /// No description provided for @trafficInvalidTotal.
  ///
  /// In zh, this message translates to:
  /// **'实际总流量无效'**
  String get trafficInvalidTotal;

  /// No description provided for @trafficInvalidUp.
  ///
  /// In zh, this message translates to:
  /// **'上传数值无效'**
  String get trafficInvalidUp;

  /// No description provided for @trafficLast30Days.
  ///
  /// In zh, this message translates to:
  /// **'近 30 天合计'**
  String get trafficLast30Days;

  /// No description provided for @trafficLastCalibrated.
  ///
  /// In zh, this message translates to:
  /// **'最近校准'**
  String get trafficLastCalibrated;

  /// No description provided for @trafficLimit.
  ///
  /// In zh, this message translates to:
  /// **'流量上限'**
  String get trafficLimit;

  /// No description provided for @trafficLimitDown.
  ///
  /// In zh, this message translates to:
  /// **'仅下载'**
  String get trafficLimitDown;

  /// No description provided for @trafficLimitFooter.
  ///
  /// In zh, this message translates to:
  /// **'支持如 100 GB / 512 MiB / 2T（最大 PB），0 B 表示不限。'**
  String get trafficLimitFooter;

  /// No description provided for @trafficLimitMax.
  ///
  /// In zh, this message translates to:
  /// **'取最大'**
  String get trafficLimitMax;

  /// No description provided for @trafficLimitMin.
  ///
  /// In zh, this message translates to:
  /// **'取最小'**
  String get trafficLimitMin;

  /// No description provided for @trafficLimitSum.
  ///
  /// In zh, this message translates to:
  /// **'总和'**
  String get trafficLimitSum;

  /// No description provided for @trafficLimitType.
  ///
  /// In zh, this message translates to:
  /// **'计算方式'**
  String get trafficLimitType;

  /// No description provided for @trafficLimitUp.
  ///
  /// In zh, this message translates to:
  /// **'仅上传'**
  String get trafficLimitUp;

  /// No description provided for @trafficLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'加载流量数据失败：{error}'**
  String trafficLoadFailed(String error);

  /// No description provided for @trafficMode.
  ///
  /// In zh, this message translates to:
  /// **'统计方式'**
  String get trafficMode;

  /// No description provided for @trafficModeAgent.
  ///
  /// In zh, this message translates to:
  /// **'跟随被控端（默认）'**
  String get trafficModeAgent;

  /// No description provided for @trafficModeFixedDays.
  ///
  /// In zh, this message translates to:
  /// **'按固定天数'**
  String get trafficModeFixedDays;

  /// No description provided for @trafficModeManual.
  ///
  /// In zh, this message translates to:
  /// **'手动重置'**
  String get trafficModeManual;

  /// No description provided for @trafficModeMonthly.
  ///
  /// In zh, this message translates to:
  /// **'按月重置'**
  String get trafficModeMonthly;

  /// No description provided for @trafficMonthlyFooter.
  ///
  /// In zh, this message translates to:
  /// **'设为 29~31 日时，小月自动对齐当月最后一天。'**
  String get trafficMonthlyFooter;

  /// No description provided for @trafficNoAutoReset.
  ///
  /// In zh, this message translates to:
  /// **'不自动重置'**
  String get trafficNoAutoReset;

  /// No description provided for @trafficNoBillingCycle.
  ///
  /// In zh, this message translates to:
  /// **'该节点未设置账单周期'**
  String get trafficNoBillingCycle;

  /// No description provided for @trafficNoteHint.
  ///
  /// In zh, this message translates to:
  /// **'备注（可选，如：对齐商家后台）'**
  String get trafficNoteHint;

  /// No description provided for @trafficPreserveUsage.
  ///
  /// In zh, this message translates to:
  /// **'保留当前用量作为初始偏移（上传 {up} / 下载 {down}）'**
  String trafficPreserveUsage(String up, String down);

  /// No description provided for @trafficQuota.
  ///
  /// In zh, this message translates to:
  /// **'限额'**
  String get trafficQuota;

  /// No description provided for @trafficQuotaProgress.
  ///
  /// In zh, this message translates to:
  /// **'配额进度'**
  String get trafficQuotaProgress;

  /// No description provided for @trafficRemainingDays.
  ///
  /// In zh, this message translates to:
  /// **'剩余 {days} 天 {hours} 小时'**
  String trafficRemainingDays(int days, int hours);

  /// No description provided for @trafficRemainingHours.
  ///
  /// In zh, this message translates to:
  /// **'剩余 {hours} 小时 {minutes} 分钟'**
  String trafficRemainingHours(int hours, int minutes);

  /// No description provided for @trafficResetCycle.
  ///
  /// In zh, this message translates to:
  /// **'重置当期流量'**
  String get trafficResetCycle;

  /// No description provided for @trafficResetCycleMessage.
  ///
  /// In zh, this message translates to:
  /// **'将清空当前周期已统计的流量和校准值，此操作无法撤销。'**
  String get trafficResetCycleMessage;

  /// No description provided for @trafficResetDay.
  ///
  /// In zh, this message translates to:
  /// **'每月重置日'**
  String get trafficResetDay;

  /// No description provided for @trafficResetFailed.
  ///
  /// In zh, this message translates to:
  /// **'重置当期流量失败：{error}'**
  String trafficResetFailed(String error);

  /// No description provided for @trafficSaveConfig.
  ///
  /// In zh, this message translates to:
  /// **'保存设置'**
  String get trafficSaveConfig;

  /// No description provided for @trafficSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存流量设置失败：{error}'**
  String trafficSaveFailed(String error);

  /// No description provided for @trafficSuppressAlert.
  ///
  /// In zh, this message translates to:
  /// **'本次校准不触发流量告警'**
  String get trafficSuppressAlert;

  /// No description provided for @trafficTimezone.
  ///
  /// In zh, this message translates to:
  /// **'时区'**
  String get trafficTimezone;

  /// No description provided for @trafficTimezoneHint.
  ///
  /// In zh, this message translates to:
  /// **'留空跟随全局设置'**
  String get trafficTimezoneHint;

  /// No description provided for @trafficTitle.
  ///
  /// In zh, this message translates to:
  /// **'流量管理'**
  String get trafficTitle;

  /// No description provided for @trafficUnlimited.
  ///
  /// In zh, this message translates to:
  /// **'不限'**
  String get trafficUnlimited;

  /// No description provided for @trafficWaitingBaseline.
  ///
  /// In zh, this message translates to:
  /// **'等待节点首次上报，已保存的校准值会立即生效'**
  String get trafficWaitingBaseline;

  /// No description provided for @trafficWaitingReset.
  ///
  /// In zh, this message translates to:
  /// **'等待周期重置'**
  String get trafficWaitingReset;

  /// No description provided for @twoFactorRequired.
  ///
  /// In zh, this message translates to:
  /// **'需要两步验证码'**
  String get twoFactorRequired;

  /// No description provided for @updateAuto.
  ///
  /// In zh, this message translates to:
  /// **'自动检查更新'**
  String get updateAuto;

  /// No description provided for @updateAutoDesc.
  ///
  /// In zh, this message translates to:
  /// **'启动时检查 GitHub 上的新版本，每 12 小时最多一次'**
  String get updateAutoDesc;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In zh, this message translates to:
  /// **'发现新版本 {version}'**
  String updateAvailableTitle(String version);

  /// No description provided for @updateCheck.
  ///
  /// In zh, this message translates to:
  /// **'检查更新'**
  String get updateCheck;

  /// No description provided for @updateDownload.
  ///
  /// In zh, this message translates to:
  /// **'下载'**
  String get updateDownload;

  /// No description provided for @updateFailed.
  ///
  /// In zh, this message translates to:
  /// **'检查更新失败：{error}'**
  String updateFailed(String error);

  /// No description provided for @updateLater.
  ///
  /// In zh, this message translates to:
  /// **'以后再说'**
  String get updateLater;

  /// No description provided for @updateLatest.
  ///
  /// In zh, this message translates to:
  /// **'已是最新版本（{version}）'**
  String updateLatest(String version);

  /// No description provided for @updateSkip.
  ///
  /// In zh, this message translates to:
  /// **'跳过此版本'**
  String get updateSkip;

  /// No description provided for @upload.
  ///
  /// In zh, this message translates to:
  /// **'上传'**
  String get upload;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'添加你的 Komari 面板地址开始监控服务器。'**
  String get welcomeSubtitle;

  /// No description provided for @welcomeTitle.
  ///
  /// In zh, this message translates to:
  /// **'欢迎使用 Komari'**
  String get welcomeTitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
