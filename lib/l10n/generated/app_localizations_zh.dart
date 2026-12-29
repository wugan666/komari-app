// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get add => '添加';

  @override
  String get addInstance => '添加面板';

  @override
  String agoHours(int n) {
    return '$n 小时';
  }

  @override
  String agoMinutes(int n) {
    return '$n 分钟';
  }

  @override
  String agoSeconds(int n) {
    return '$n 秒';
  }

  @override
  String get alertChannel => '节点告警';

  @override
  String get alertChannelDescription => '离线、到期、流量提醒';

  @override
  String alertExpiry(String node, int days) {
    return '$node 将在 $days 天内到期';
  }

  @override
  String alertOffline(String node) {
    return '$node 离线';
  }

  @override
  String alertOnline(String node) {
    return '$node 已恢复在线';
  }

  @override
  String alertTraffic(String node, int percent) {
    return '$node 流量已用 $percent%';
  }

  @override
  String get appName => 'Komari';

  @override
  String get authApiKey => 'API Key';

  @override
  String get authGuest => '游客';

  @override
  String get authMode => '登录方式';

  @override
  String get authPassword => '账号密码';

  @override
  String get autostartHint => '小米、华为、OPPO、vivo 等系统还要允许 Komari 自启动、后台运行';

  @override
  String get autostartTitle => '自启动与后台管理';

  @override
  String get back => '返回';

  @override
  String get batchActions => '操作';

  @override
  String get batchAlertsOff => '关闭离线告警';

  @override
  String get batchAlertsOn => '开启离线告警';

  @override
  String batchDone(int n) {
    return '已更新 $n 个节点';
  }

  @override
  String batchFailed(int failed, int total, String error) {
    return '$total 个中有 $failed 个失败：$error';
  }

  @override
  String get batchFooter => '勾选节点后，从右上角选择操作。';

  @override
  String get batchGroupHint => '留空即移出分组';

  @override
  String get batchHiddenMark => '已隐藏';

  @override
  String get batchHide => '隐藏';

  @override
  String get batchNothingToUpgrade => '所选节点中没有可在线升级的 Agent';

  @override
  String get batchSelectAll => '全选';

  @override
  String get batchSelectNone => '全不选';

  @override
  String batchSelected(int n) {
    return '已选 $n 个';
  }

  @override
  String get batchSetGroup => '设置分组';

  @override
  String get batchShow => '取消隐藏';

  @override
  String get batchTitle => '批量操作';

  @override
  String batchUpgradeMessage(int n, int skipped) {
    return '向 $n 个节点下发升级？其余 $skipped 个已是最新、离线或版本过旧，将跳过。';
  }

  @override
  String get batteryAllowed => '已允许，不受电池优化限制';

  @override
  String get batteryPromptAction => '去允许';

  @override
  String get batteryPromptMessage =>
      '通知靠后台每 15 分钟检查一次。系统的电池优化会推迟甚至停掉检查，导致提醒延迟或收不到。';

  @override
  String get batteryPromptTitle => '允许后台运行？';

  @override
  String get batteryRestricted => '受电池优化限制，提醒可能延迟或收不到。点按解除';

  @override
  String get batteryTitle => '后台运行';

  @override
  String get cancel => '取消';

  @override
  String get clearSearch => '清除搜索';

  @override
  String get close => '关闭';

  @override
  String get confirmDelete => '确认删除';

  @override
  String get connect => '连接';

  @override
  String get copied => '已复制';

  @override
  String get copy => '复制';

  @override
  String get currentInstance => '当前';

  @override
  String get cut => '剪切';

  @override
  String dashAddCard(String name) {
    return '添加“$name”';
  }

  @override
  String get dashAddableSection => '添加卡片';

  @override
  String get dashAllOnline => '全部在线';

  @override
  String get dashCardCost => '费用';

  @override
  String get dashCardCostDesc => '按币种汇总每月、每年费用，以及 30 天内到期的节点';

  @override
  String get dashCardExpiring => '即将到期';

  @override
  String get dashCardExpiringDesc => '30 天内到期的节点';

  @override
  String get dashCardGroups => '分组统计';

  @override
  String get dashCardOffline => '离线节点';

  @override
  String get dashCardOnline => '在线状态';

  @override
  String get dashCardOnlineDesc => '在线与离线的节点数';

  @override
  String get dashCardPing => '延迟概览';

  @override
  String get dashCardPingDesc => '各节点近一小时的平均延迟和丢包，最差的排在前面';

  @override
  String get dashCardRegions => '地区分布';

  @override
  String get dashCardResources => '平均占用';

  @override
  String get dashCardResourcesDesc => '在线节点的平均 CPU、内存与磁盘占用';

  @override
  String get dashCardSpeed => '实时网速';

  @override
  String get dashCardSpeedDesc => '所有节点的总上传与下载速率';

  @override
  String get dashCardTopCpu => '高负载节点';

  @override
  String get dashCardTopCpuDesc => 'CPU 占用最高的节点';

  @override
  String get dashCardTraffic => '总流量';

  @override
  String get dashCardTrafficAlert => '流量告警';

  @override
  String get dashCardTrafficAlertDesc => '流量用量达到 80% 的节点';

  @override
  String get dashCardTrafficDesc => '所有节点的累计上传与下载';

  @override
  String get dashCardUptime => '运行时间';

  @override
  String get dashCardUptimeDesc => '24 小时内重启过的节点和运行最久的节点';

  @override
  String dashCostDue(int count) {
    return '$count 个节点 30 天内到期';
  }

  @override
  String get dashCostNone => '还没有节点设置价格';

  @override
  String dashCostPerMonth(String amount) {
    return '$amount/月';
  }

  @override
  String dashCostPerYear(String amount) {
    return '$amount/年';
  }

  @override
  String get dashCpu => 'CPU';

  @override
  String dashDays(int days) {
    return '$days 天';
  }

  @override
  String get dashDisk => '磁盘';

  @override
  String get dashDone => '完成';

  @override
  String get dashEditCards => '编辑卡片';

  @override
  String get dashLongestUptime => '运行最久';

  @override
  String get dashManagePanels => '管理面板';

  @override
  String get dashMemory => '内存';

  @override
  String dashMore(int count) {
    return '还有 $count 台';
  }

  @override
  String get dashNoExpiring => '30 天内没有到期的节点';

  @override
  String get dashNoNodes => '暂无节点';

  @override
  String get dashNoOnline => '没有在线节点';

  @override
  String get dashNoPing => '还没有延迟数据';

  @override
  String get dashNoReboots => '24 小时内没有节点重启';

  @override
  String get dashNoTrafficAlert => '没有节点用量超过 80%';

  @override
  String dashNodesCount(int count) {
    return '$count 台服务器';
  }

  @override
  String dashOfflineCount(int count) {
    return '$count 台离线';
  }

  @override
  String dashPeak(String value) {
    return '峰值 $value';
  }

  @override
  String dashPingLoss(String value) {
    return '丢包 $value';
  }

  @override
  String dashRebootedCount(int count) {
    return '$count 个节点 24 小时内重启过';
  }

  @override
  String dashRemoveCard(String name) {
    return '移除“$name”';
  }

  @override
  String get dashResetLayout => '恢复默认布局';

  @override
  String dashResizeCard(String name) {
    return '调整“$name”的大小';
  }

  @override
  String get dashTotalDown => '总下载';

  @override
  String get dashTotalUp => '总上传';

  @override
  String get dashUngrouped => '未分组';

  @override
  String get dashUnknownRegion => '未知';

  @override
  String daysLeft(int days) {
    return '$days 天后到期';
  }

  @override
  String get delete => '删除';

  @override
  String deleteInstanceMessage(String name) {
    return '删除面板「$name」？保存的登录信息也会删除。';
  }

  @override
  String get detailAgent => 'Agent';

  @override
  String get detailAggregation => '聚合方式';

  @override
  String get detailArch => '架构';

  @override
  String get detailAutoRenewal => '自动续费';

  @override
  String get detailAvg => '平均';

  @override
  String get detailBillingCycle => '计费周期';

  @override
  String get detailChartConnections => '连接数历史';

  @override
  String get detailChartCpu => 'CPU 历史';

  @override
  String get detailChartDisk => '磁盘历史';

  @override
  String get detailChartGpu => 'GPU 历史';

  @override
  String get detailChartGpuMemory => '显存历史';

  @override
  String get detailChartLoad => '负载历史';

  @override
  String get detailChartMemory => '内存历史';

  @override
  String get detailChartNetwork => '网络历史';

  @override
  String get detailChartPing => '延迟';

  @override
  String get detailChartPingDesc => '各探测任务的延迟曲线';

  @override
  String get detailChartProcesses => '进程数历史';

  @override
  String get detailChartTemperature => '温度历史';

  @override
  String get detailConnections => '连接数';

  @override
  String detailCores(int count) {
    return '$count 核';
  }

  @override
  String get detailCpu => 'CPU';

  @override
  String get detailCycleAnnually => '年付（365 天）';

  @override
  String get detailCycleBiennially => '两年付（730 天）';

  @override
  String detailCycleDays(int days) {
    return '$days 天';
  }

  @override
  String get detailCycleMonthly => '月付（30 天）';

  @override
  String get detailCycleOneTime => '一次性';

  @override
  String get detailCycleQuarterly => '季付（92 天）';

  @override
  String get detailCycleQuinquennially => '五年付（1825 天）';

  @override
  String get detailCycleSemiannually => '半年付（184 天）';

  @override
  String get detailCycleTriennially => '三年付（1095 天）';

  @override
  String get detailDisk => '磁盘';

  @override
  String get detailExpires => '到期';

  @override
  String get detailFiles => '文件';

  @override
  String get detailFree => '免费';

  @override
  String get detailGpu => 'GPU';

  @override
  String get detailGroup => '分组';

  @override
  String get detailKernel => '内核';

  @override
  String get detailLastReport => '最后上报';

  @override
  String get detailLatest => '最新';

  @override
  String get detailLiveCard => '实时数据';

  @override
  String get detailLiveCardDesc => '负载、进程、连接、温度、运行时间与流量';

  @override
  String get detailLoad => '负载';

  @override
  String get detailLoss => '丢包';

  @override
  String get detailMax => '最大';

  @override
  String get detailMemory => '内存';

  @override
  String get detailMin => '最小';

  @override
  String get detailNoData => '暂无数据';

  @override
  String get detailNotFound => '节点不存在';

  @override
  String get detailNote => '备注';

  @override
  String get detailOs => '系统';

  @override
  String get detailPingStats => '延迟统计';

  @override
  String get detailPrice => '价格';

  @override
  String get detailPrivateNote => '私有备注';

  @override
  String get detailProcesses => '进程';

  @override
  String get detailQuota => '流量配额';

  @override
  String get detailRange10m => '10分钟';

  @override
  String get detailRange1h => '1小时';

  @override
  String get detailRange24h => '24小时';

  @override
  String get detailRange30d => '30天';

  @override
  String get detailRange6h => '6小时';

  @override
  String get detailRange7d => '7天';

  @override
  String get detailRangeApply => '应用';

  @override
  String get detailRangeCustom => '自定义时间段';

  @override
  String get detailRangeEnd => '结束';

  @override
  String get detailRangeInvalid => '结束时间必须晚于开始时间';

  @override
  String get detailRangeOutside => '面板没有保留这段时间的历史';

  @override
  String detailRangeRetention(int days) {
    return '面板保留最近 $days 天的历史，更早的部分会被截掉';
  }

  @override
  String get detailRangeStart => '开始';

  @override
  String get detailRangeTimeInvalid => '请按 HH:mm 输入时间';

  @override
  String get detailReturnRoute => '三网回程';

  @override
  String get detailSpeedCard => '实时网速';

  @override
  String get detailSpeedCardDesc => '最近两分钟的上传与下载速率';

  @override
  String get detailSwap => '交换';

  @override
  String get detailSystemInfo => '系统信息';

  @override
  String get detailTags => '标签';

  @override
  String get detailTarget => '目标';

  @override
  String get detailTemperature => '温度';

  @override
  String get detailTemperatureSystem => '系统';

  @override
  String get detailTerminal => '终端';

  @override
  String get detailTotalDown => '总下载';

  @override
  String get detailTotalUp => '总上传';

  @override
  String get detailTraffic => '流量';

  @override
  String get detailUptime => '运行时间';

  @override
  String get detailUsageCard => '资源占用';

  @override
  String get detailUsageCardDesc => 'CPU、内存、磁盘与交换的占用';

  @override
  String get detailVirtualization => '虚拟化';

  @override
  String get dialog => '对话框';

  @override
  String get download => '下载';

  @override
  String get edit => '编辑';

  @override
  String get editInstance => '编辑面板';

  @override
  String get errorTitle => '出错了';

  @override
  String get execAdminOnly => '批量命令需要管理员账号';

  @override
  String get execAllGroups => '全部';

  @override
  String get execClearHistory => '清空历史';

  @override
  String get execCommand => '命令';

  @override
  String get execCommandHint => '输入要执行的命令，例如 uptime';

  @override
  String get execCopyOutput => '复制输出';

  @override
  String get execDeselectAll => '全不选';

  @override
  String execExitCode(int code) {
    return '退出码 $code';
  }

  @override
  String get execFailed => '执行失败';

  @override
  String get execFooter =>
      'Linux / macOS 使用 sh 执行，Windows 使用 PowerShell。超过超时时间仍未返回的节点标记为超时。';

  @override
  String get execGroup => '分组';

  @override
  String get execHistory => '历史命令';

  @override
  String execMinutes(int count) {
    return '$count 分钟';
  }

  @override
  String get execMissingTaskId => '主控没有返回任务 ID';

  @override
  String get execNoHistory => '暂无历史命令';

  @override
  String get execNoMatchingNodes => '没有匹配的节点';

  @override
  String get execNoNodes => '暂无节点';

  @override
  String get execNoOutput => '（无输出）';

  @override
  String get execOnlineOnly => '只显示在线节点';

  @override
  String get execOutputTruncated => '…（输出过长，仅显示前一部分，复制可获得完整内容）';

  @override
  String execResultsTitle(int done, int total) {
    return '执行结果（$done/$total）';
  }

  @override
  String get execRun => '执行';

  @override
  String get execRunning => '执行中…';

  @override
  String execSeconds(int count) {
    return '$count 秒';
  }

  @override
  String get execSelectOnline => '全选在线';

  @override
  String get execStatusFailed => '失败';

  @override
  String get execStatusRunning => '执行中';

  @override
  String get execStatusStopped => '未完成';

  @override
  String get execStatusTimedOut => '超时';

  @override
  String get execStopWaiting => '停止等待';

  @override
  String get execStoppedWaiting => '已停止等待';

  @override
  String execTargetNodes(int count) {
    return '目标节点（已选 $count）';
  }

  @override
  String execTaskId(String id) {
    return '任务 ID：$id';
  }

  @override
  String get execTasksCommand => '命令';

  @override
  String get execTasksEmpty => '面板上还没有执行记录';

  @override
  String execTasksExit(int code) {
    return '退出码 $code';
  }

  @override
  String execTasksLimit(int n) {
    return '只显示最近 $n 条';
  }

  @override
  String get execTasksNoResult => '没有结果（未执行或超时）';

  @override
  String get execTasksReuse => '再次执行';

  @override
  String execTasksSummary(int total, int ok, int failed) {
    return '$total 个节点 · 成功 $ok · 失败 $failed';
  }

  @override
  String get execTasksTitle => '服务器执行记录';

  @override
  String get execTimedOutNoResult => '超时未返回结果';

  @override
  String get execTimeout => '超时时间';

  @override
  String get execTitle => '批量命令';

  @override
  String get execTwoFactorHint => '6 位验证码';

  @override
  String get execTwoFactorInvalid => '验证码错误，请重新输入';

  @override
  String get execTwoFactorTitle => '远程执行属于敏感操作，请输入两步验证码';

  @override
  String get execWaitingOutput => '等待输出…';

  @override
  String get expired => '已过期';

  @override
  String get fieldApiKey => 'API Key';

  @override
  String get fieldName => '名称';

  @override
  String get fieldNameHint => '可选，默认用站点名';

  @override
  String get fieldOtp => '两步验证码';

  @override
  String get fieldPassword => '密码';

  @override
  String get fieldPasswordKeep => '留空则不修改';

  @override
  String get fieldUrl => '面板地址';

  @override
  String get fieldUsername => '用户名';

  @override
  String get filesAdminOnly => '文件管理需要管理员账号';

  @override
  String get filesCannotOpen => '无法打开';

  @override
  String get filesChmod => '修改权限';

  @override
  String filesChmodItemsMessage(int count) {
    return '修改选中的 $count 项的权限';
  }

  @override
  String get filesChown => '修改所有者';

  @override
  String filesChownMessage(String target) {
    return '修改“$target”的用户与用户组，可填名称或数字 ID';
  }

  @override
  String get filesCopyCurrentPath => '复制当前路径';

  @override
  String filesCopyMessage(String target) {
    return '将“$target”复制到输入的目录中';
  }

  @override
  String get filesCopyPath => '复制路径';

  @override
  String get filesCopyTitle => '复制到';

  @override
  String get filesCopyTo => '复制到…';

  @override
  String filesCurrentMode(String mode) {
    return '当前权限：$mode';
  }

  @override
  String filesDeleteFileMessage(String name) {
    return '将删除“$name”，无法恢复。';
  }

  @override
  String filesDeleteFolderMessage(String name) {
    return '将删除文件夹“$name”及其中的全部内容，无法恢复。';
  }

  @override
  String filesDeleteItemsMessage(int count) {
    return '将删除选中的 $count 项（文件夹连同其中的全部内容），无法恢复。';
  }

  @override
  String get filesDiscard => '放弃修改';

  @override
  String get filesDiscardMessage => '未保存的修改将会丢失。';

  @override
  String get filesDiscardTitle => '放弃未保存的修改？';

  @override
  String get filesDownloading => '下载中';

  @override
  String get filesEmptyDirectory => '此目录为空';

  @override
  String get filesErrorBinary => '这是二进制文件，无法以文本方式打开';

  @override
  String get filesErrorExists => '同名文件或文件夹已存在';

  @override
  String get filesErrorInvalidMode => '权限需为 3 到 4 位八进制数字，例如 0644';

  @override
  String get filesErrorInvalidName => '名称不能为空、不能包含 /，也不能是 . 或 ..';

  @override
  String get filesErrorInvalidResponse => '主控返回了无法识别的数据';

  @override
  String get filesErrorNotUtf8 => '文件不是 UTF-8 文本，无法在线编辑';

  @override
  String get filesErrorOwnerRequired => '请至少填写用户或用户组';

  @override
  String get filesErrorReadFailed => '读取本地文件失败';

  @override
  String get filesErrorSameLocation => '目标位置与原位置相同';

  @override
  String get filesErrorTooLarge => '文件超过 1 MB，无法在线编辑，请下载后查看';

  @override
  String get filesErrorTransferBusy => '已有传输任务正在进行';

  @override
  String get filesFileName => '文件名';

  @override
  String filesFolderCount(int folders, int files) {
    return '$folders 个文件夹，$files 个文件';
  }

  @override
  String get filesFolderName => '文件夹名称';

  @override
  String get filesGoToMessage => '输入要打开的目录或文件路径';

  @override
  String get filesGoToPath => '前往路径';

  @override
  String get filesGroup => '用户组';

  @override
  String get filesInThisDirectory => '当前目录中的匹配';

  @override
  String filesItemCount(int count) {
    return '$count 项';
  }

  @override
  String get filesModeHint => '八进制权限，如 0644';

  @override
  String filesMoveMessage(String target) {
    return '将“$target”移动到输入的目录中';
  }

  @override
  String get filesMoveTitle => '移动到';

  @override
  String get filesMoveTo => '移动到…';

  @override
  String get filesNewFile => '新建文件';

  @override
  String get filesNewFileMessage => '在当前目录中创建空文件';

  @override
  String get filesNewFolder => '新建文件夹';

  @override
  String get filesNewFolderMessage => '在当前目录中创建文件夹';

  @override
  String get filesNewName => '新名称';

  @override
  String get filesNoMatches => '没有找到匹配项';

  @override
  String get filesOpen => '打开';

  @override
  String get filesOpenEnclosing => '打开所在目录';

  @override
  String get filesOperationFailed => '操作失败';

  @override
  String get filesParentDirectory => '上级目录';

  @override
  String get filesPathHint => '路径，支持 ~';

  @override
  String get filesRename => '重命名';

  @override
  String filesRenameMessage(String name) {
    return '重命名“$name”';
  }

  @override
  String get filesSaveFailed => '保存失败';

  @override
  String get filesSaveTo => '选择保存位置';

  @override
  String get filesSaved => '已保存';

  @override
  String filesSavedTo(String path) {
    return '已保存到 $path';
  }

  @override
  String get filesSearchContent => '文件内容';

  @override
  String filesSearchFound(int count) {
    return '找到 $count 项';
  }

  @override
  String filesSearchLimited(int count) {
    return '结果过多，仅显示前 $count 项';
  }

  @override
  String get filesSearchName => '文件名';

  @override
  String filesSearchSubdirectories(String query) {
    return '在当前目录及子目录中搜索“$query”';
  }

  @override
  String get filesSearching => '正在搜索…';

  @override
  String filesSelectedCount(int count) {
    return '已选 $count 项';
  }

  @override
  String get filesSortAscending => '升序';

  @override
  String get filesSortDescending => '降序';

  @override
  String get filesSortModified => '修改时间';

  @override
  String get filesSortName => '名称';

  @override
  String get filesSortSize => '大小';

  @override
  String get filesTargetDirectory => '目标目录';

  @override
  String filesTooLargeMessage(String name) {
    return '“$name”超过 1 MB，无法在线编辑，可以下载后查看。';
  }

  @override
  String get filesTooLargeTitle => '文件过大';

  @override
  String get filesUnsaved => '未保存';

  @override
  String get filesUploadFile => '上传文件';

  @override
  String get filesUploading => '上传中';

  @override
  String get filesUser => '用户';

  @override
  String get filesViewEdit => '查看 / 编辑';

  @override
  String get fleetConflict => '连接冲突';

  @override
  String fleetConflictMessage(int n, String ip, String at) {
    return '最近有 $n 次连接被另一个 Agent 抢占（最后一次来自 $ip，$at）。可能有多台机器或多个进程在用同一个 Token。';
  }

  @override
  String get fleetFilter => '筛选';

  @override
  String get fleetFilterAll => '全部';

  @override
  String get fleetOutdated => '可升级';

  @override
  String get fleetTooOld => '版本过旧，需手动更新';

  @override
  String get fleetUpgrade => '升级 Agent';

  @override
  String fleetUpgradeMessage(String name, String from, String to) {
    return '把 $name 的 Agent 从 $from 升级到 $to？Agent 会下载新版本并自行重启，期间短暂离线。';
  }

  @override
  String fleetUpgradeQueued(String name) {
    return '已向 $name 下发升级';
  }

  @override
  String fleetUpgradeQueuedMany(int n) {
    return '已向 $n 个节点下发升级';
  }

  @override
  String fleetUpgradeTo(String version) {
    return '升级 Agent 到 $version';
  }

  @override
  String get guestFooter => '游客模式只能查看公开节点，不能使用终端、文件管理等管理功能。';

  @override
  String get hidePassword => '隐藏密码';

  @override
  String get instanceHttpWarning =>
      '这个面板使用 HTTP：密码和会话令牌以明文传输，同一网络中的人可以截获。建议改用 HTTPS。';

  @override
  String get instanceNewUrlSecret => '面板地址变了，请重新输入密码或 API Key';

  @override
  String get instancesTitle => '面板';

  @override
  String get invalidUrl => '地址无效';

  @override
  String get loading => '加载中…';

  @override
  String get manageAddClient => '添加节点';

  @override
  String get manageAddClientName => '名称 (可选)';

  @override
  String get manageAdvancedOptions => '高级选项';

  @override
  String get manageAuthApiKey => 'API Key';

  @override
  String get manageAuthGuest => '游客';

  @override
  String get manageAuthPassword => '账号密码';

  @override
  String get manageAutoRenewal => '自动续费';

  @override
  String get manageAutoRenewalFooter =>
      '开启自动续费后，如果服务器过期且当前在线，Komari 将自动把到期时间顺延一个计费周期。';

  @override
  String get manageBasicInfo => '基本信息';

  @override
  String get manageBilling => '账单';

  @override
  String get manageBillingCycle => '计费周期';

  @override
  String get manageBillingFooter =>
      '价格填 0 不显示，-1 表示免费。计费周期接近预设值时按日历周期续费，其他天数严格按天续费，-1 表示一次性付费。';

  @override
  String get manageClients => '节点管理';

  @override
  String manageClientsFooter(int count) {
    return '共 $count 个节点。点右上角的排序按钮后拖动可调整排序。';
  }

  @override
  String get manageClientsTitle => '节点管理';

  @override
  String get manageCommandTitle => '指令';

  @override
  String get manageConfirmDelete => '确认删除';

  @override
  String get manageCopyCommand => '复制指令';

  @override
  String get manageCopyToken => '复制 Token';

  @override
  String get manageCurrency => '货币';

  @override
  String get manageCycleCustom => '自定义天数';

  @override
  String get manageCycleDays => '天数';

  @override
  String get manageCycleFiveYears => '五年付（1825 天）';

  @override
  String get manageCycleHalfYear => '半年付（184 天）';

  @override
  String get manageCycleMonthly => '月付（30 天）';

  @override
  String get manageCycleOnce => '一次性';

  @override
  String get manageCycleQuarterly => '季付（92 天）';

  @override
  String get manageCycleThreeYears => '三年付（1095 天）';

  @override
  String get manageCycleTwoYears => '两年付（730 天）';

  @override
  String get manageCycleYearly => '年付（365 天）';

  @override
  String get manageDefaultOn => '默认开启';

  @override
  String get manageDefaultOnFooter => '开启后，新加入的服务器会自动启用此监测；已存在的服务器不受影响。';

  @override
  String get manageDeleteClient => '删除节点';

  @override
  String manageDeleteClientMessage(String name) {
    return '确定删除「$name」？节点的监控数据与流量记录会一并删除，这个操作将无法恢复！';
  }

  @override
  String get manageDeleteTask => '删除任务';

  @override
  String manageDeleteTaskMessage(String name) {
    return '确定删除「$name」？对应的延迟记录将不再更新。';
  }

  @override
  String manageDeleted(String name) {
    return '已删除 $name';
  }

  @override
  String get manageEditInfo => '编辑信息';

  @override
  String get manageExec => '批量命令';

  @override
  String get manageExpiry => '到期时间';

  @override
  String get manageFieldGroup => '分组';

  @override
  String get manageFieldName => '名称';

  @override
  String get manageFieldNameHint => '请输入名称';

  @override
  String get manageFieldTags => '标签';

  @override
  String get manageFiles => '文件';

  @override
  String get manageGuestHint =>
      '当前为游客模式，登录管理员账号或使用 API Key 后可管理节点。三网回程的已有结果仍可查看。';

  @override
  String get manageGuestTitle => '需要管理员权限';

  @override
  String get manageHiddenNode => '隐藏节点';

  @override
  String get manageInstallCommand => '一键部署指令';

  @override
  String get manageInstallOptions => '安装选项';

  @override
  String get manageInstallUnsupported =>
      '当前主控不支持在 App 中生成安装命令（主控没有提供 Agent 安装包）。原版 Komari 请在网页面板中复制安装命令。';

  @override
  String get manageInstanceAddress => '地址';

  @override
  String get manageInstanceAuth => '登录方式';

  @override
  String get manageInstanceInfo => '面板信息';

  @override
  String get manageInstanceName => '名称';

  @override
  String get manageInstanceNodes => '节点';

  @override
  String get manageInstanceVersion => '主控版本';

  @override
  String get manageInvalidCycle => '计费周期无效';

  @override
  String get manageInvalidPrice => '价格无效';

  @override
  String get manageNextMonth => '下个月';

  @override
  String get manageNextYear => '下一年';

  @override
  String get manageNoClients => '还没有任何服务器';

  @override
  String get manageNoClientsHint => '点击右上角的“添加节点”开始。';

  @override
  String get manageNoPingTasks => '暂无延迟监测任务';

  @override
  String get manageNoPingTasksHint => '点击右上角的“+”添加 ICMP、TCP 或 HTTP 监测。';

  @override
  String get manageNoServersAssigned => '未分配服务器';

  @override
  String get manageNodeLabel => '节点';

  @override
  String manageOnlineCount(int online, int total) {
    return '$online / $total 在线';
  }

  @override
  String get manageOptDir => '安装目录';

  @override
  String get manageOptDirHint => '安装目录，为空则使用默认目录(/opt/komari-agent)';

  @override
  String get manageOptDisableAutoUpdate => '禁用自动更新';

  @override
  String get manageOptDisableWebSsh => '禁用远程控制';

  @override
  String get manageOptExcludeNics => '排除特定网卡';

  @override
  String get manageOptGhproxy => 'GitHub 代理';

  @override
  String get manageOptGpu => '启用详细 GPU 监控';

  @override
  String get manageOptIgnoreUnsafeCert => '忽略不安全证书';

  @override
  String get manageOptIncludeMountpoints => '只监测特定挂载点';

  @override
  String get manageOptIncludeNics => '只监测特定网卡';

  @override
  String get manageOptInstallVersion => '指定安装版本';

  @override
  String get manageOptInterval => '采集间隔（秒）';

  @override
  String get manageOptIpFromNic => '从网卡获取 IP 地址';

  @override
  String get manageOptMemoryIncludeCache => '包含缓冲区内存';

  @override
  String get manageOptMemoryIncludeCacheHint =>
      'Agent 默认监测并上报已用内存，勾选此选项将上报已用内存+缓冲区内存。';

  @override
  String get manageOptMonthRotate => '网络统计月重置日';

  @override
  String get manageOptMonthRotateHint =>
      '由被控端在本地按月重置计数器。更推荐在节点「流量管理」中由服务端统一控制周期，可免重启修改并支持校准。';

  @override
  String get manageOptRustAgent => 'Rust 版 Agent';

  @override
  String get manageOptRustAgentHint => '仅 Linux。功能与 Go 版一致，内存占用更小。';

  @override
  String get manageOptServiceName => '服务名称';

  @override
  String get manageOptServiceNameHint => '服务名称，为空则使用默认名称(komari-agent)';

  @override
  String manageOrderFailed(String error) {
    return '排序保存失败：$error';
  }

  @override
  String get managePingTasks => '延迟监测';

  @override
  String get managePrevMonth => '上个月';

  @override
  String get managePrevYear => '上一年';

  @override
  String get managePrice => '价格';

  @override
  String get managePrivateRemark => '私有备注';

  @override
  String get managePrivateRemarkHint => '请输入私有备注';

  @override
  String get managePublicRemark => '公开备注';

  @override
  String get managePublicRemarkHint => '请输入公开备注';

  @override
  String get manageReturnRoute => '三网回程';

  @override
  String get manageRustLinuxOnly => 'Rust 版 Agent 只有 Linux 版本，其他平台会忽略该选项。';

  @override
  String manageSeconds(int seconds) {
    return '$seconds 秒';
  }

  @override
  String get manageSelectInvert => '反选';

  @override
  String get manageSelectNone => '全不选';

  @override
  String get manageSelectServers => '选择服务器';

  @override
  String manageSelectedCount(int selected, int total) {
    return '已选 $selected / 共 $total';
  }

  @override
  String get manageServers => '服务器';

  @override
  String manageServersCount(int count) {
    return '$count 台服务器';
  }

  @override
  String get manageSetExpiry => '设置到期时间';

  @override
  String get manageSetLongTerm => '设置为长期';

  @override
  String get manageShareCommand => '分享指令';

  @override
  String get manageSortFooter => '点右上角的排序按钮后拖动可调整排序。';

  @override
  String get manageTagsFooter =>
      '多个标签用“;”分隔，可在标签末尾加 <color> 指定颜色，如 1Gbps<green>。隐藏节点在未登录时不显示。';

  @override
  String get manageTaskInterval => '间隔（秒）';

  @override
  String get manageTaskInvalid => '名称、目标和间隔为必填项，间隔须为正整数';

  @override
  String get manageTaskName => '名称';

  @override
  String get manageTaskTarget => '目标';

  @override
  String get manageTerminal => '终端';

  @override
  String get manageTokenCopied => '已复制 Token';

  @override
  String get manageTokenCreatedFooter => '节点已创建，在服务器上执行下方指令即可接入。';

  @override
  String get manageTokenTitle => 'Token 令牌';

  @override
  String get manageTools => '工具';

  @override
  String get manageTraffic => '流量';

  @override
  String get manageTrafficManage => '流量管理';

  @override
  String get manageWeekdays => '日 一 二 三 四 五 六';

  @override
  String get more => '更多';

  @override
  String get navManage => '管理';

  @override
  String get navNodes => '节点';

  @override
  String get navOverview => '概览';

  @override
  String get navSettings => '设置';

  @override
  String get noData => '暂无数据';

  @override
  String get noSearchResults => '没有搜索结果';

  @override
  String get nodesAllGroups => '全部分组';

  @override
  String get nodesClearFilters => '清除筛选';

  @override
  String nodesCount(int count) {
    return '$count 个节点';
  }

  @override
  String get nodesCpu => 'CPU';

  @override
  String get nodesDensity => '布局';

  @override
  String get nodesDisk => '磁盘';

  @override
  String get nodesEmpty => '暂无节点';

  @override
  String get nodesExpiringFilter => '30 天内到期';

  @override
  String get nodesGridView => '网格';

  @override
  String get nodesHideOffline => '隐藏离线节点';

  @override
  String get nodesIconCode => '地区代码';

  @override
  String get nodesIconFlag => '国旗';

  @override
  String get nodesIconHidden => '隐藏';

  @override
  String get nodesIconStyle => '图标样式';

  @override
  String get nodesLayoutCards => '卡片';

  @override
  String get nodesLayoutCompact => '列表';

  @override
  String get nodesLoose => '宽松';

  @override
  String get nodesMemory => '内存';

  @override
  String get nodesNoMatch => '没有匹配的节点';

  @override
  String get nodesOnlineFirst => '在线优先';

  @override
  String nodesRegionFilter(String region) {
    return '地区 $region';
  }

  @override
  String get nodesSize => '尺寸';

  @override
  String get nodesSortCpu => 'CPU';

  @override
  String get nodesSortDefault => '默认';

  @override
  String get nodesSortExpiry => '到期时间';

  @override
  String get nodesSortMemory => '内存';

  @override
  String get nodesSortName => '名称';

  @override
  String get nodesSortNetwork => '网速';

  @override
  String get nodesSortTraffic => '流量';

  @override
  String get nodesStandard => '标准';

  @override
  String get nodesStyle => '风格';

  @override
  String get nodesTight => '紧凑';

  @override
  String get nodesTrafficAlertFilter => '流量用量 ≥ 80%';

  @override
  String get nodesUngrouped => '未分组';

  @override
  String get offline => '离线';

  @override
  String get ok => '确定';

  @override
  String get online => '在线';

  @override
  String panelAdminFooter(String name) {
    return '这些设置保存在 $name 的主控上，对所有设备生效。';
  }

  @override
  String get panelAdminTitle => '面板管理';

  @override
  String get panelAlertSwitch => '离线时通知';

  @override
  String get panelAuditLog => '审计日志';

  @override
  String get panelBatchActions => '批量操作';

  @override
  String panelBatchGraceTitle(int n) {
    return '$n 个节点的宽限期';
  }

  @override
  String get panelChannel => '通知渠道';

  @override
  String get panelChannelFooter => '通知渠道与消息模板请在网页后台设置。';

  @override
  String get panelChannelNone => '未设置';

  @override
  String panelDays(int n) {
    return '$n 天';
  }

  @override
  String panelDaysAgo(int n) {
    return '$n 天前';
  }

  @override
  String get panelDaysInvalid => '请输入不小于 0 的整数';

  @override
  String get panelDisableAlerts => '关闭离线通知';

  @override
  String get panelEnableAlerts => '开启离线通知';

  @override
  String get panelExpireEnabled => '到期前提醒';

  @override
  String get panelExpireLeadDays => '提前天数';

  @override
  String get panelExpireTitle => '到期提醒';

  @override
  String get panelGeneral => '通用';

  @override
  String get panelGraceFooter => '节点离线超过宽限期才发送通知，避免短暂断线误报。';

  @override
  String get panelGraceInvalid => '请输入大于 0 的整数';

  @override
  String get panelGracePeriod => '宽限期';

  @override
  String panelGraceValue(String value) {
    return '宽限 $value';
  }

  @override
  String panelHours(int n) {
    return '$n 小时';
  }

  @override
  String panelHoursAgo(int n) {
    return '$n 小时前';
  }

  @override
  String get panelJustNow => '刚刚';

  @override
  String panelLastAlert(String time) {
    return '上次通知 $time';
  }

  @override
  String get panelLoadMore => '加载更多';

  @override
  String panelLoadMoreFailed(String error) {
    return '加载失败：$error';
  }

  @override
  String get panelLogDetails => '日志详情';

  @override
  String get panelLogMessage => '内容';

  @override
  String get panelLogTime => '时间';

  @override
  String get panelLogType => '类型';

  @override
  String get panelLogTypeAll => '全部类型';

  @override
  String get panelLogTypeError => '错误';

  @override
  String get panelLogTypeInfo => '信息';

  @override
  String get panelLogTypeLogin => '登录';

  @override
  String get panelLogTypeLogout => '登出';

  @override
  String get panelLogTypeRenewal => '续费';

  @override
  String get panelLogTypeTerminal => '终端';

  @override
  String get panelLogTypeWarn => '警告';

  @override
  String get panelLogUser => '用户';

  @override
  String get panelLoginNotify => '登录通知';

  @override
  String get panelLoginNotifyDesc => '有人登录面板时通知';

  @override
  String panelLogsCount(int shown, int total) {
    return '已加载 $shown/$total 条';
  }

  @override
  String get panelLogsEmpty => '没有日志';

  @override
  String get panelLogsNoMatch => '没有匹配的日志';

  @override
  String panelMinutes(int n) {
    return '$n 分钟';
  }

  @override
  String panelMinutesAgo(int n) {
    return '$n 分钟前';
  }

  @override
  String panelMinutesSeconds(int m, int s) {
    return '$m 分 $s 秒';
  }

  @override
  String get panelNoClients => '还没有节点';

  @override
  String get panelNotifications => '通知设置';

  @override
  String get panelNotifyMaster => '发送通知';

  @override
  String get panelNotifyMasterDesc => '关闭后主控不再发送任何通知';

  @override
  String get panelOff => '关';

  @override
  String get panelOfflineAlerts => '离线通知';

  @override
  String panelOfflineFooter(int on, int total) {
    return '$on/$total 个节点开启了离线通知，通知经面板设置的渠道发送。';
  }

  @override
  String get panelOn => '开';

  @override
  String get panelOtherAlerts => '其他通知';

  @override
  String get panelPercentInvalid => '请输入 0 到 100 之间的数';

  @override
  String get panelPushDevices => '推送设备';

  @override
  String get panelPushEmpty => '没有登记推送的设备';

  @override
  String get panelPushEnvDev => '开发';

  @override
  String panelPushFailedItem(String name, String reason) {
    return '$name：$reason';
  }

  @override
  String get panelPushFooter =>
      'APNs 凭据请在网页后台设置。iPhone 上的 Komari 登录管理员账号后会自动登记。';

  @override
  String panelPushLastSeen(String time) {
    return '活跃于 $time';
  }

  @override
  String panelPushRegistered(String time) {
    return '登记于 $time';
  }

  @override
  String get panelPushRemove => '移除';

  @override
  String panelPushRemoveMessage(String name) {
    return '$name 将不再收到这个面板的推送。在 iPhone 上重新登记即可恢复。';
  }

  @override
  String get panelPushRemoveTitle => '移除推送设备';

  @override
  String get panelPushRemoved => '已移除';

  @override
  String panelPushResult(int ok, int total) {
    return '已送达 $ok/$total 台设备';
  }

  @override
  String get panelPushStatus => 'APNs 推送';

  @override
  String get panelPushTest => '发送测试推送';

  @override
  String get panelPushTestAll => '测试全部设备';

  @override
  String get panelPushThisDevice => '本机';

  @override
  String get panelRedactedFooter => '这个 API Key 开启了数据脱敏，被隐藏的条目无法操作。';

  @override
  String get panelSaved => '已保存';

  @override
  String panelScopeHint(String scope) {
    return '这个 API Key 没有 $scope 权限';
  }

  @override
  String panelSeconds(int n) {
    return '$n 秒';
  }

  @override
  String panelSelectedCount(int n) {
    return '已选 $n 项';
  }

  @override
  String get panelSendTest => '发送测试消息';

  @override
  String get panelSessionCreated => '登录时间';

  @override
  String get panelSessionCurrent => '当前会话';

  @override
  String get panelSessionDetails => '会话详情';

  @override
  String get panelSessionExpires => '过期时间';

  @override
  String get panelSessionId => '会话 ID';

  @override
  String get panelSessionIp => '登录 IP';

  @override
  String get panelSessionLastActive => '最近活跃';

  @override
  String get panelSessionLatestIp => '最近 IP';

  @override
  String get panelSessionLatestUa => '最近 User Agent';

  @override
  String get panelSessionMethod => '登录方式';

  @override
  String get panelSessionUa => '登录 User Agent';

  @override
  String get panelSessions => '登录会话';

  @override
  String get panelSessionsApiKeyFooter => '本应用通过 API Key 连接，没有自己的会话。';

  @override
  String get panelSessionsEmpty => '没有登录会话';

  @override
  String get panelSetGrace => '设置宽限期';

  @override
  String get panelSignOut => '注销';

  @override
  String get panelSignOutAll => '注销全部会话';

  @override
  String get panelSignOutAllApiKeyMessage =>
      '主控会删除所有用户的全部会话，所有人都要重新登录。本应用使用 API Key 连接，不受影响。';

  @override
  String get panelSignOutAllMessage =>
      '主控会删除所有用户的全部会话，包括本应用正在使用的这个，所有人都要重新登录。API Key 不受影响。';

  @override
  String get panelSignOutCurrentMessage => '这是本应用正在使用的会话，注销后需要重新登录。';

  @override
  String panelSignOutMessage(String device) {
    return '$device 需要重新登录。';
  }

  @override
  String get panelSignOutOthers => '注销其他会话';

  @override
  String panelSignOutOthersMessage(int n) {
    return '注销本应用以外的 $n 个会话，本应用保持登录。';
  }

  @override
  String get panelSignOutTitle => '注销会话';

  @override
  String get panelSignedOut => '已注销';

  @override
  String panelSignedOutCount(int n) {
    return '已注销 $n 个会话';
  }

  @override
  String get panelTestSent => '测试消息已发送';

  @override
  String get panelTrafficFooter => '节点用掉流量限额的这个比例时通知；节点需要设置流量限额。';

  @override
  String get panelTrafficThreshold => '流量提醒阈值';

  @override
  String get panelUnitMinutes => '分钟';

  @override
  String get panelUnitSeconds => '秒';

  @override
  String get panelUnknownDevice => '未知设备';

  @override
  String get panelUnsupportedHint => '升级主控后即可使用';

  @override
  String panelUpdatedCount(int n) {
    return '已更新 $n 个节点';
  }

  @override
  String get paste => '粘贴';

  @override
  String get permissionDenied => '没有权限';

  @override
  String get refresh => '刷新';

  @override
  String get reloginHint => '登录已过期，请重新登录。';

  @override
  String get reloginTitle => '重新登录';

  @override
  String get rememberPassword => '记住密码';

  @override
  String get rememberPasswordFooter => '记住密码后，登录过期时会自动重新登录。密码保存在系统钥匙串中。';

  @override
  String get requiredField => '必填';

  @override
  String get reset => '重置';

  @override
  String get retry => '重试';

  @override
  String get routeCarrierCM => '移动';

  @override
  String get routeCarrierCT => '电信';

  @override
  String get routeCarrierCU => '联通';

  @override
  String routeChangedFrom(String route) {
    return '上次：$route';
  }

  @override
  String get routeCityBeijing => '北京';

  @override
  String routeCityCarriers(String city) {
    return '$city三网';
  }

  @override
  String get routeCityGuangzhou => '广州';

  @override
  String get routeCityShanghai => '上海';

  @override
  String get routeCollectingFirst => '正在采集第一份回程记录';

  @override
  String get routeEmptyHint => '选择目标城市，检测后可查看三网线路和逐跳依据。';

  @override
  String get routeErrBusy => '检测正在执行，或四个采集名额已占满，请稍后再试。';

  @override
  String get routeErrCooldown => '同一节点、同一城市每两分钟可检测一次。';

  @override
  String get routeErrGeneric => '暂时无法读取回程数据，请稍后重试。';

  @override
  String get routeErrPermission => '登录已失效或没有权限，请重新登录。';

  @override
  String get routeErrUnsupported => '当前主控不支持三网回程（原版 Komari 没有这个功能）。';

  @override
  String get routeFailCollection => '节点采集没有完成，请检查 Agent 的运行状态。';

  @override
  String get routeFailInvalidReport => '节点返回的结果无法解析，未覆盖已有记录。';

  @override
  String get routeFailNetwork => '节点无法发出探测包，请检查网络和 ICMP 策略。';

  @override
  String get routeFailNoReply => '未收到有效跳点响应，暂时无法判定线路。';

  @override
  String get routeFailOffline => '节点当前离线，已保存的结果仍可查看。';

  @override
  String get routeFailPermission => '节点进程没有原始 ICMP 权限，需要 root 或 CAP_NET_RAW。';

  @override
  String get routeFailPlatform => '目前支持 Linux 节点的 IPv4 回程检测。';

  @override
  String get routeFailPythonMissing => '节点缺少 Python 3，安装后可重新检测。';

  @override
  String get routeFailRemoteDisabled => '此节点已关闭远程控制，无法通过 Agent 发起检测。';

  @override
  String get routeFailTimeout => '节点未在两分钟内回报结果，请确认 Agent 的连接状态。';

  @override
  String get routeFailUnknown => '本次采集没有完成，已保存的结果仍然保留。';

  @override
  String get routeFailUnreachable => '网络设备返回目标不可达，已保留此前收到的跳点。';

  @override
  String routeFooter(int count) {
    return '判定基于实测跳点及已知骨干 IP 段，不代表当前网络质量。* 表示该跳未回应，不等于业务丢包；不同城市可能经过不同线路。每个城市保留最近 $count 次有效采集。';
  }

  @override
  String get routeHistory => '历史记录';

  @override
  String get routeHistoryRecord => '历史采集';

  @override
  String get routeHopMasked => '已隐藏';

  @override
  String routeHopTarget(String target) {
    return '此 VPS → $target';
  }

  @override
  String get routeLatestValid => '最近有效采集';

  @override
  String get routeLatestValidResult => '最近有效结果';

  @override
  String get routeLinesFooter => '从此 VPS 出发，观察到国内电信、联通、移动的 IPv4 路径。';

  @override
  String get routeLinesTitle => '三网回程线路';

  @override
  String get routeLoadingRecords => '正在读取回程记录…';

  @override
  String get routeNoRecords => '暂无回程记录';

  @override
  String get routePartial => '部分路径';

  @override
  String routePendingHint(String city) {
    return '正在由节点采集 $city 三网路径，通常需要约 30 秒。已有结果会继续保留。';
  }

  @override
  String get routeProbe => '检测回程';

  @override
  String get routeProbing => '检测中';

  @override
  String get routeReached => '到达目标';

  @override
  String get routeRefresh => '刷新回程结果';

  @override
  String routeResponses(int count) {
    return '$count 个响应';
  }

  @override
  String routeRetryAfter(int seconds) {
    return '${seconds}s 后可重测';
  }

  @override
  String get routeShowHops => '查看逐跳路径';

  @override
  String get routeStale => '已超过 7 天';

  @override
  String get routeTitle => '三网回程';

  @override
  String get save => '保存';

  @override
  String get search => '搜索';

  @override
  String get securityAppLock => '应用锁';

  @override
  String get securityAppLockDesc => '打开 Komari 时需要指纹、面容或设备密码';

  @override
  String get securityEnableReason => '验证身份以开启应用锁';

  @override
  String get securityFooter => '开启后，最近任务里不再显示 Komari 的画面。锁定期间终端保持连接。';

  @override
  String get securityLockAfter => '自动锁定';

  @override
  String get securityLockImmediately => '离开后立即';

  @override
  String securityLockMinutes(int n) {
    return '离开 $n 分钟后';
  }

  @override
  String get securityLocked => 'Komari 已锁定';

  @override
  String get securityTitle => '安全';

  @override
  String get securityUnavailable => '这台设备没有设置锁屏密码或生物识别，无法开启应用锁';

  @override
  String get securityUnlock => '解锁';

  @override
  String get securityUnlockReason => '解锁 Komari';

  @override
  String get select => '选择';

  @override
  String get selectAll => '全选';

  @override
  String get serverUnsupported => '当前主控不支持此功能';

  @override
  String get settingsAbout => '关于';

  @override
  String get settingsAppearance => '外观';

  @override
  String get settingsColorStyle => '配色风格';

  @override
  String get settingsCredits => '致谢';

  @override
  String get settingsCreditsFooter =>
      '界面组件来自 FlClash 与 prism_ui（GPL-3.0），功能参考 Yanami。本应用以 GPL-3.0 开源。';

  @override
  String get settingsKomariProject => 'Komari 项目';

  @override
  String get settingsLanguage => '语言';

  @override
  String get settingsLanguageSystem => '跟随系统';

  @override
  String get settingsLiquidGlass => '液态玻璃效果';

  @override
  String get settingsManageInstances => '管理面板';

  @override
  String get settingsNotifications => '通知';

  @override
  String get settingsNotifyAllow => '去开启';

  @override
  String get settingsNotifyAndroidFooter =>
      '安卓版不依赖谷歌服务：后台大约每 15 分钟检查一次，系统可能因省电推迟。若收不到通知，请在系统设置里允许本应用后台运行、关闭电池优化。';

  @override
  String get settingsNotifyBlocked => '系统禁止了本应用的通知，提醒不会显示';

  @override
  String get settingsNotifyCheckNow => '立即检查';

  @override
  String get settingsNotifyEnabled => '为此面板发送通知';

  @override
  String get settingsNotifyExpiry => '即将到期（3 天、1 天）';

  @override
  String get settingsNotifyOffline => '节点离线 / 恢复';

  @override
  String get settingsNotifyTraffic => '流量达到 90% / 100%';

  @override
  String get settingsPanel => '面板';

  @override
  String get settingsPushIos => '推送通知';

  @override
  String get settingsPushIosFooter =>
      '离线、到期、流量等告警由面板通过 APNs 推送。需在面板「通知 → iOS 推送」中填写 APNs 密钥；未签名安装包无法接收推送。';

  @override
  String get settingsPushRegister => '注册此设备';

  @override
  String get settingsPushRegistered => '已注册';

  @override
  String settingsPushResult(int ok, int failed) {
    return '已发送 $ok 台，失败 $failed 台';
  }

  @override
  String get settingsPushTest => '发送测试推送';

  @override
  String get settingsPushUnavailable => '没有拿到推送令牌（未签名安装包或未授权通知）';

  @override
  String get settingsSeedColor => '主题色';

  @override
  String get settingsSourceCode => '源代码';

  @override
  String get settingsStyleMonochrome => '单色';

  @override
  String get settingsStyleSoft => '柔和';

  @override
  String get settingsStyleTinted => '着色';

  @override
  String get settingsStyleVivid => '鲜艳';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsThemeLight => '浅色';

  @override
  String get settingsThemeMode => '主题模式';

  @override
  String get settingsThemeSystem => '跟随系统';

  @override
  String get settingsVersion => '版本';

  @override
  String get showLess => '收起';

  @override
  String get showMore => '展开';

  @override
  String get showPassword => '显示密码';

  @override
  String get sort => '排序';

  @override
  String get sshAuthFailedHint => '用户名、密码或密钥不对。可以用 -i 指定密钥，或在“SSH 密钥”页导入密钥。';

  @override
  String sshCommandNotFound(String command) {
    return '$command：找不到命令，输入 help 查看可用命令';
  }

  @override
  String get sshConnectNode => 'SSH 连接';

  @override
  String sshConnecting(String host) {
    return '正在连接 $host…';
  }

  @override
  String sshConnectionClosed(String host) {
    return '与 $host 的连接已关闭。按 ↑ 回车可以重新连接。';
  }

  @override
  String sshConnectionLost(String host, String error) {
    return '与 $host 的连接已断开：$error。按 ↑ 回车可以重新连接。';
  }

  @override
  String sshCopyIdAdded(int count) {
    return '已添加 $count 把公钥到服务器。';
  }

  @override
  String get sshCopyIdAlready => '服务器上已经有这些公钥，无需添加。';

  @override
  String sshCopyIdFailed(String message) {
    return '安装公钥失败：$message';
  }

  @override
  String sshCopyIdNext(String target) {
    return '现在可以直接 ssh $target，不用再输密码。';
  }

  @override
  String get sshCopyIdNoKeys => 'App 里还没有密钥：先执行 ssh-keygen 生成一把';

  @override
  String get sshCopyPublicKey => '复制公钥';

  @override
  String get sshDisconnect => '断开连接';

  @override
  String get sshEntryHint => '空白终端，ssh 连接任意服务器 / VPS';

  @override
  String get sshHashedHost => '（已哈希的主机名）';

  @override
  String get sshHelpClear => '清屏';

  @override
  String get sshHelpCopyId => '把 App 里的公钥装到服务器上，之后免密码登录';

  @override
  String get sshHelpExit => '关闭终端';

  @override
  String get sshHelpHistory => '查看 / 清空命令历史';

  @override
  String get sshHelpKeygen => '生成 Ed25519 密钥，保存在 App 里';

  @override
  String get sshHelpKeygenList => '列出 App 里的密钥';

  @override
  String get sshHelpKeygenRemove => '删除已知主机记录（服务器重装后用）';

  @override
  String get sshHelpKeys => '快捷键：↑↓ 历史  Tab 补全  Ctrl+C 取消  Ctrl+L 清屏';

  @override
  String get sshHelpSsh => '连接服务器；不写用户名时用 root，-i 指定 App 里保存的密钥';

  @override
  String get sshHelpTitle => '可用命令：';

  @override
  String sshHostAdded(String host, String type) {
    return '已把 $host（$type）永久加入已知主机列表。';
  }

  @override
  String get sshHostConfirm => '确定要继续连接吗 (yes/no)? ';

  @override
  String get sshHostConfirmAgain => '请输入 yes 或 no：';

  @override
  String sshHostFingerprint(String type, String fingerprint) {
    return '$type 密钥指纹是 $fingerprint。';
  }

  @override
  String sshHostKeyChanged(String type, String fingerprint) {
    return '服务器发来的 $type 主机密钥与上次记录的不同：可能有人在窃听（中间人攻击），也可能是服务器重装过。\n服务器发来的指纹是 $fingerprint。\n为安全起见已拒绝连接。';
  }

  @override
  String sshHostKeyChangedFix(String host) {
    return '确认服务器重装过的话，执行 ssh-keygen -R $host 删除旧记录后再连接。';
  }

  @override
  String sshHostKeyRevoked(String type, String host) {
    return '$host 的 $type 主机密钥已被吊销，拒绝连接。';
  }

  @override
  String sshHostUnknown(String host) {
    return '无法确认主机 $host 的真实性（第一次连接）。';
  }

  @override
  String get sshKeyAdd => '添加密钥';

  @override
  String sshKeyDeleteMessage(String name) {
    return '删除后无法恢复，只认 $name 的服务器需要改用其他方式登录。';
  }

  @override
  String get sshKeyDeleteTitle => '删除密钥？';

  @override
  String get sshKeyEncrypted => '已加密';

  @override
  String sshKeyExists(String name) {
    return '已经有名为 $name 的密钥';
  }

  @override
  String get sshKeyGenerate => '生成 Ed25519 密钥';

  @override
  String sshKeyImportFailed(String error) {
    return '导入失败：$error';
  }

  @override
  String get sshKeyImportFile => '从文件导入';

  @override
  String sshKeyImported(String name) {
    return '已导入密钥 $name';
  }

  @override
  String sshKeyLoadFailed(String name) {
    return '无法读取密钥 $name：口令错误或格式不支持';
  }

  @override
  String get sshKeyName => '名称';

  @override
  String get sshKeyNameHint => '连接时用 ssh -i 名称 指定';

  @override
  String get sshKeyNameInvalid => '名称只能用字母、数字、点、下划线和减号，最多 40 个字符';

  @override
  String get sshKeyNameTitle => '密钥名称';

  @override
  String sshKeyNotFound(String name) {
    return '警告：App 里没有名为 $name 的密钥';
  }

  @override
  String get sshKeyNotPrivate => '没有找到私钥（应以 -----BEGIN … PRIVATE KEY----- 开头）';

  @override
  String get sshKeyPassphrase => '口令（只用来校验，不会保存）';

  @override
  String get sshKeyPassphraseTitle => '私钥口令';

  @override
  String get sshKeyPaste => '从剪贴板导入';

  @override
  String sshKeySaved(String name) {
    return '私钥已保存在 App 里，名称 $name（用 ssh -i $name 指定）';
  }

  @override
  String sshKeyStoreUnavailable(String error) {
    return '无法访问密钥存储，未做任何更改：$error';
  }

  @override
  String sshKeygenNext(String name) {
    return '执行 ssh-copy-id -i $name root@服务器IP 把公钥装到服务器';
  }

  @override
  String get sshKeygenOnlyEd25519 => '这里只能生成 ed25519 密钥；RSA 等密钥请在“SSH 密钥”页导入';

  @override
  String get sshKeysLoadFailed => '无法读取已保存的密钥';

  @override
  String get sshKeysLoadFailedHint => '为避免覆盖已保存的私钥，读取成功前不能添加或删除密钥。点按重试。';

  @override
  String get sshKeysSection => '密钥';

  @override
  String get sshKeysSecurityNote =>
      '私钥保存在系统钥匙串里（iOS Keychain / Android Keystore 加密），不会上传到任何地方；登录密码从不保存。已知主机记录每台服务器的公钥指纹，用来发现中间人攻击。';

  @override
  String get sshKeysTitle => 'SSH 密钥';

  @override
  String sshKnownHostDeleteMessage(String host) {
    return '下次连接 $host 时会重新询问是否信任它的主机密钥。';
  }

  @override
  String get sshKnownHostDeleteTitle => '删除已知主机？';

  @override
  String sshKnownHostNotFound(String host) {
    return '已知主机里没有 $host';
  }

  @override
  String sshKnownHostRemoved(String host) {
    return '已删除 $host 的主机密钥记录';
  }

  @override
  String get sshKnownHostsSection => '已知主机';

  @override
  String get sshLeaveMessage => '离开页面会断开与服务器的连接。服务器上用 tmux 运行的程序不受影响。';

  @override
  String get sshLeaveTitle => '断开 SSH 连接？';

  @override
  String get sshNoKeys => '还没有密钥';

  @override
  String get sshNoKeysHint => '生成或导入私钥后可以免密码登录；没有密钥也能用密码登录';

  @override
  String get sshNoKnownHosts => '还没有确认过的服务器';

  @override
  String get sshNoRecent => '还没有连接记录';

  @override
  String sshPassphrasePrompt(String name) {
    return '输入密钥 $name 的口令（留空跳过）：';
  }

  @override
  String sshPublicKeyHint(String name) {
    return '把公钥加到服务器的 ~/.ssh/authorized_keys，或在 SSH 终端执行 ssh-copy-id -i $name root@服务器IP。';
  }

  @override
  String get sshPublicKeyLabel => '公钥：';

  @override
  String get sshRecent => '最近连接';

  @override
  String sshStatusConnecting(String target) {
    return '正在连接 $target';
  }

  @override
  String get sshStatusLocal => '本地';

  @override
  String get sshTitle => 'SSH 终端';

  @override
  String get sshTmuxNeedsConnection => '连上服务器后可用';

  @override
  String get sshWelcomeHint => '输入 ssh root@服务器IP 连接服务器，help 查看全部命令';

  @override
  String get sshWelcomeTitle => 'Komari SSH 终端';

  @override
  String staleOffline(String ago) {
    return '连不上面板，显示的是 $ago前的数据';
  }

  @override
  String get staleRelogin => '重新登录';

  @override
  String get staleSessionLost => '面板已将此登录注销，数据不再更新';

  @override
  String get stepUpHint => '输入 6 位验证码，验证后 5 分钟内不再询问';

  @override
  String get stepUpInvalid => '验证码错误，请重新输入';

  @override
  String get stepUpTitle => '需要两步验证';

  @override
  String get submit => '提交';

  @override
  String get switchInstance => '切换面板';

  @override
  String get terminalAdminRequired => '终端需要管理员账号或带终端权限的 API Key';

  @override
  String get terminalAgentRejected => '被控端离线或拒绝了终端请求';

  @override
  String get terminalConnect => '连接';

  @override
  String get terminalConnectingHint => '正在连接…';

  @override
  String get terminalConnectionLost => '连接已断开';

  @override
  String get terminalDetach => '断开并保留会话';

  @override
  String get terminalEndConfirmMessage =>
      '远端 Shell 会被关闭，会话无法再恢复。关闭终端页面同样会结束会话；想稍后继续，请使用“断开并保留会话”。';

  @override
  String get terminalEndConfirmTitle => '结束终端会话？';

  @override
  String get terminalEndOldAndNew => '结束旧会话并新建';

  @override
  String get terminalEndSession => '结束会话';

  @override
  String get terminalExport => '导出输出';

  @override
  String get terminalExportEmpty => '没有可导出的内容';

  @override
  String terminalExportSaved(String path) {
    return '已保存到 $path';
  }

  @override
  String get terminalExportTitle => '导出终端输出';

  @override
  String get terminalFontDecrease => '减小字号';

  @override
  String get terminalFontIncrease => '增大字号';

  @override
  String get terminalFontReset => '恢复默认字号';

  @override
  String get terminalFontSize => '字号';

  @override
  String terminalFontSizeValue(int size) {
    return '字号 $size';
  }

  @override
  String get terminalForbidden => '没有终端权限';

  @override
  String get terminalKeepAliveChannel => '终端会话';

  @override
  String get terminalKeepAliveTitle => '终端在后台保持连接';

  @override
  String get terminalKeptOnServer => '连接已关闭，会话仍保留在主控';

  @override
  String get terminalKeyAlt => 'Alt（粘滞）';

  @override
  String get terminalKeyCtrl => 'Ctrl（粘滞）';

  @override
  String get terminalKeyDown => '下方向键';

  @override
  String get terminalKeyLeft => '左方向键';

  @override
  String get terminalKeyNewline => '换行';

  @override
  String get terminalKeyRight => '右方向键';

  @override
  String get terminalKeyTmuxPrefix => 'tmux 前缀键';

  @override
  String get terminalKeyUp => '上方向键';

  @override
  String get terminalManageSnippets => '管理命令片段';

  @override
  String terminalNetworkError(String message) {
    return '网络错误：$message';
  }

  @override
  String get terminalNewSession => '新建会话';

  @override
  String get terminalNoSnippets => '还没有保存的命令';

  @override
  String get terminalNodeNotFound => '节点不存在';

  @override
  String terminalPasteMessage(int n) {
    return '将粘贴 $n 行，每一行都可能被当作命令立即执行。';
  }

  @override
  String get terminalPasteTitle => '粘贴多行文本？';

  @override
  String get terminalReconnect => '重新连接';

  @override
  String terminalReconnectingHint(int attempt) {
    return '连接中断，正在重连（第 $attempt 次）…';
  }

  @override
  String terminalRecoverableManyOffline(int count) {
    return '该节点有 $count 个断开的终端会话仍在主控保留，可以恢复最近的一个继续使用（被控端暂时离线）。';
  }

  @override
  String terminalRecoverableManyOnline(int count) {
    return '该节点有 $count 个断开的终端会话仍在主控保留，可以恢复最近的一个继续使用（被控端在线）。';
  }

  @override
  String get terminalRecoverableOneOffline =>
      '该节点有一个断开的终端会话仍在主控保留，可以恢复继续使用（被控端暂时离线）。';

  @override
  String get terminalRecoverableOneOnline =>
      '该节点有一个断开的终端会话仍在主控保留，可以恢复继续使用（被控端在线）。';

  @override
  String get terminalRecoverableTitle => '发现可恢复的会话';

  @override
  String get terminalResume => '恢复会话';

  @override
  String get terminalSearch => '搜索';

  @override
  String get terminalSearchHint => '在输出中搜索';

  @override
  String get terminalSearchMatchCase => '区分大小写';

  @override
  String get terminalSearchNext => '下一个';

  @override
  String get terminalSearchNoMatch => '无结果';

  @override
  String get terminalSearchPrevious => '上一个';

  @override
  String get terminalSessionEnded => '会话已结束';

  @override
  String get terminalSessionExpired => '会话已过期或已在其他设备打开';

  @override
  String get terminalSnippetCommand => '命令';

  @override
  String get terminalSnippetCommandRequired => '命令不能为空';

  @override
  String terminalSnippetDeleteMessage(String name) {
    return '删除命令片段“$name”？';
  }

  @override
  String get terminalSnippetEdit => '编辑命令';

  @override
  String get terminalSnippetName => '名称';

  @override
  String get terminalSnippetNameHint => '可选';

  @override
  String get terminalSnippetNew => '新建命令';

  @override
  String get terminalSnippets => '命令片段';

  @override
  String get terminalSnippetsFooter => '点按运行。运行时会在命令末尾自动发送回车。';

  @override
  String get terminalStatusConnected => '已连接';

  @override
  String get terminalStatusConnecting => '连接中';

  @override
  String get terminalStatusDisconnected => '已断开';

  @override
  String get terminalStatusEnded => '已结束';

  @override
  String get terminalStatusFailed => '连接失败';

  @override
  String get terminalStatusReconnecting => '重连中';

  @override
  String get terminalStatusWaiting => '等待被控端';

  @override
  String get terminalTimeout => '连接超时';

  @override
  String get terminalTitle => '终端';

  @override
  String get terminalToggleKeyboard => '显示或隐藏键盘';

  @override
  String get terminalTooManyTwoFactor => '两步验证失败次数过多，请稍后再试';

  @override
  String get terminalTwoFactorFormat => '请输入 6 位数字验证码';

  @override
  String get terminalTwoFactorInvalid => '验证码无效或已过期，请重新输入';

  @override
  String get terminalTwoFactorMessage => '打开新的终端会话需要输入两步验证码';

  @override
  String get terminalTwoFactorNeeded => '需要两步验证码才能打开新的终端会话';

  @override
  String get terminalTwoFactorPlaceholder => '6 位验证码';

  @override
  String get terminalTwoFactorTitle => '需要两步验证';

  @override
  String get terminalUnauthorized => '登录已失效，请重新登录';

  @override
  String get terminalWaitingAgentHint => '等待被控端连接…';

  @override
  String get tmuxAttachSession => '接入此会话';

  @override
  String get tmuxAttachedElsewhere => '有其他终端接入';

  @override
  String get tmuxClosePane => '关闭窗格';

  @override
  String tmuxClosePaneMessage(String command) {
    return '这个窗格里运行的 $command 会被关闭。';
  }

  @override
  String get tmuxCloseWindow => '关闭窗口';

  @override
  String tmuxCloseWindowMessage(String name) {
    return '窗口 $name 和里面运行的程序会被关闭。';
  }

  @override
  String get tmuxCurrent => '当前';

  @override
  String get tmuxCurrentWindow => '当前窗口';

  @override
  String get tmuxDetach => '分离（在后台继续运行）';

  @override
  String get tmuxKillSession => '结束会话';

  @override
  String tmuxKillSessionMessage(String name, int windows) {
    return '会话 $name 的 $windows 个窗口和里面运行的程序都会被关闭。';
  }

  @override
  String get tmuxLayout => '换布局';

  @override
  String get tmuxLegacyAgent =>
      '这个节点的被控端版本较旧，识别不了服务器上的 tmux。升级被控端后会自动显示会话、窗口和窗格；在此之前，下面的操作通过前缀键发送。';

  @override
  String get tmuxLegacySsh => '这台服务器不允许在同一条连接上再开通道，识别不了它的 tmux；下面的操作通过前缀键发送。';

  @override
  String get tmuxLegacyTitle => '无法自动识别 tmux';

  @override
  String get tmuxMenu => 'tmux';

  @override
  String get tmuxMouse => '开启触摸操作';

  @override
  String get tmuxMouseHint => '点按切换窗格和窗口，滑动滚动内容';

  @override
  String get tmuxMouseToggle => '触摸操作';

  @override
  String get tmuxNameInvalid => '名称不能为空，也不能以 - 开头';

  @override
  String get tmuxNewSession => '新建会话';

  @override
  String get tmuxNewWindow => '新建窗口';

  @override
  String get tmuxNextPane => '切换窗格';

  @override
  String get tmuxNextWindow => '下一个窗口';

  @override
  String get tmuxNoSessions => '没有正在运行的会话';

  @override
  String get tmuxNoSessionsHint => '在 tmux 会话里运行的程序，断开连接后仍在服务器上继续运行，下次连上可以接着用';

  @override
  String tmuxNotAtShell(String process) {
    return '当前前台是 $process，请先回到 Shell 再启动 tmux';
  }

  @override
  String get tmuxNotAtShellUnknown => '终端里正在运行全屏程序，请先回到 Shell 再接入 tmux';

  @override
  String get tmuxNotInstalled => '服务器上没有安装 tmux';

  @override
  String get tmuxNotInstalledHint =>
      '装好以后这里会自动识别。Debian / Ubuntu：apt install tmux；CentOS / Rocky：dnf install tmux；Alpine：apk add tmux';

  @override
  String get tmuxOptions => '选项';

  @override
  String get tmuxPane => '窗格';

  @override
  String tmuxPaneCount(int count) {
    return '$count 个窗格';
  }

  @override
  String get tmuxPaneMapHint => '点按窗格切换焦点，按钮作用于高亮的窗格';

  @override
  String get tmuxPrefix => '前缀键';

  @override
  String get tmuxPrevWindow => '上一个窗口';

  @override
  String get tmuxRenameSession => '重命名会话';

  @override
  String get tmuxRenameWindow => '重命名窗口';

  @override
  String get tmuxScroll => '滚动查看（q 退出）';

  @override
  String get tmuxScrollEnter => '滚动查看';

  @override
  String get tmuxScrollExit => '退出滚动';

  @override
  String get tmuxSession => '会话';

  @override
  String get tmuxSessionCurrent => '当前会话';

  @override
  String get tmuxSessionName => '会话名称';

  @override
  String get tmuxSessionNameHint =>
      '已有同名会话时直接接入；断开后 Codex、Claude Code 等仍在服务器上运行';

  @override
  String get tmuxSessionNameInvalid => '只能用字母、数字、- 和 _';

  @override
  String get tmuxSplitDown => '上下分屏';

  @override
  String get tmuxSplitRight => '左右分屏';

  @override
  String get tmuxStart => '新建或接入会话…';

  @override
  String get tmuxStartTitle => 'tmux 会话';

  @override
  String tmuxStripAttach(String name) {
    return '接入 $name';
  }

  @override
  String get tmuxStripHide => '收起';

  @override
  String get tmuxSwitchSession => '会话与窗口列表';

  @override
  String get tmuxSwitchSession2 => '切换到此会话';

  @override
  String get tmuxTimeout => '服务器上的 tmux 没有响应';

  @override
  String get tmuxUnavailable => '连接已断开，tmux 操作没有执行';

  @override
  String get tmuxWindow => '窗口';

  @override
  String get tmuxWindowName => '窗口名称';

  @override
  String get tmuxZoomIn => '放大';

  @override
  String get tmuxZoomOut => '还原';

  @override
  String get tmuxZoomPane => '放大 / 还原窗格';

  @override
  String tmuxZoomedHint(int count) {
    return '窗格已放大，另有 $count 个窗格被遮住';
  }

  @override
  String get trafficActualDown => '实际下载';

  @override
  String get trafficActualTotal => '实际总流量';

  @override
  String get trafficActualUp => '实际上传';

  @override
  String get trafficAdminOnly => '流量管理需要管理员权限。';

  @override
  String get trafficAgentModeHint => '当前为跟随被控端模式，切换并保存为服务端统计周期后即可校准或重置。';

  @override
  String get trafficAgentMonthRotateWarning =>
      '检测到该节点被控端仍开启了 --month-rotate，建议关闭以免与服务端统计周期冲突。';

  @override
  String get trafficAnchorDate => '起始日期';

  @override
  String get trafficApplyCalibration => '应用校准';

  @override
  String trafficAutofillHint(int day) {
    return '已检测到被控端 --month-rotate（每月 $day 日），已自动填入对应日期。';
  }

  @override
  String get trafficCalByDeltas => '按差值增减';

  @override
  String get trafficCalByTargets => '按实际用量';

  @override
  String get trafficCalByTotal => '按总流量';

  @override
  String get trafficCalibrate => '流量校准';

  @override
  String trafficCalibrateFailed(String error) {
    return '流量校准失败：$error';
  }

  @override
  String get trafficCalibrated => '流量校准已生效';

  @override
  String get trafficCalibratedBadge => '已校准';

  @override
  String get trafficCalibrationAndReset => '校准与重置';

  @override
  String get trafficCalibrationCleared => '已清除校准偏移';

  @override
  String trafficCalibrationPreview(
    String up,
    String offsetUp,
    String down,
    String offsetDown,
  ) {
    return '校准后：上传 $up（偏移 $offsetUp）· 下载 $down（偏移 $offsetDown）';
  }

  @override
  String get trafficClearCalibration => '清除校准';

  @override
  String get trafficClearCalibrationMessage => '用量将恢复为服务端实际统计的累计值。';

  @override
  String get trafficConfigSaved => '流量设置已保存';

  @override
  String get trafficConfirmReset => '确认重置';

  @override
  String get trafficCurrentUsage => '当期用量';

  @override
  String get trafficCycleAndLimit => '周期与限额';

  @override
  String get trafficCyclePeriod => '统计周期';

  @override
  String get trafficCycleReset => '当期流量已重置';

  @override
  String get trafficCycleTotal => '当期总计';

  @override
  String get trafficDailyFooter => '按本地日期汇总历史指标中的上传 / 下载增量，仅供参考，以当期用量为准。';

  @override
  String get trafficDailyTitle => '每日流量';

  @override
  String trafficDayOfMonth(int day) {
    return '$day 日';
  }

  @override
  String trafficDaysCount(int days) {
    return '$days 天';
  }

  @override
  String get trafficDeltaDown => '下载增减';

  @override
  String get trafficDeltaUp => '上传增减';

  @override
  String get trafficEditConfig => '编辑周期与限额';

  @override
  String get trafficFillAtLeastOne => '请至少填写一项';

  @override
  String get trafficFillBilling => '填入账单周期';

  @override
  String trafficFillBillingFooter(int days) {
    return '按节点的计费周期（$days 天）与到期日设置为固定天数周期。';
  }

  @override
  String get trafficFollowAgent => '跟随被控端上报';

  @override
  String get trafficFollowGlobal => '跟随全局设置';

  @override
  String trafficIncludesOffset(String offset) {
    return '含校准 $offset';
  }

  @override
  String get trafficIntervalDays => '周期天数';

  @override
  String get trafficInvalidAnchor => '起始日期无效';

  @override
  String get trafficInvalidBytes => '无法解析该数值，支持如 100 GB / 512 MiB / 2T（最大 PB）';

  @override
  String get trafficInvalidDown => '下载数值无效';

  @override
  String get trafficInvalidIntervalDays => '周期天数须为 1~36500 的整数';

  @override
  String get trafficInvalidResetDay => '每月重置日须为 1~31 的整数';

  @override
  String get trafficInvalidTimezone => '时区无效，请填写 IANA 时区，如 Asia/Shanghai';

  @override
  String get trafficInvalidTotal => '实际总流量无效';

  @override
  String get trafficInvalidUp => '上传数值无效';

  @override
  String get trafficLast30Days => '近 30 天合计';

  @override
  String get trafficLastCalibrated => '最近校准';

  @override
  String get trafficLimit => '流量上限';

  @override
  String get trafficLimitDown => '仅下载';

  @override
  String get trafficLimitFooter => '支持如 100 GB / 512 MiB / 2T（最大 PB），0 B 表示不限。';

  @override
  String get trafficLimitMax => '取最大';

  @override
  String get trafficLimitMin => '取最小';

  @override
  String get trafficLimitSum => '总和';

  @override
  String get trafficLimitType => '计算方式';

  @override
  String get trafficLimitUp => '仅上传';

  @override
  String trafficLoadFailed(String error) {
    return '加载流量数据失败：$error';
  }

  @override
  String get trafficMode => '统计方式';

  @override
  String get trafficModeAgent => '跟随被控端（默认）';

  @override
  String get trafficModeFixedDays => '按固定天数';

  @override
  String get trafficModeManual => '手动重置';

  @override
  String get trafficModeMonthly => '按月重置';

  @override
  String get trafficMonthlyFooter => '设为 29~31 日时，小月自动对齐当月最后一天。';

  @override
  String get trafficNoAutoReset => '不自动重置';

  @override
  String get trafficNoBillingCycle => '该节点未设置账单周期';

  @override
  String get trafficNoteHint => '备注（可选，如：对齐商家后台）';

  @override
  String trafficPreserveUsage(String up, String down) {
    return '保留当前用量作为初始偏移（上传 $up / 下载 $down）';
  }

  @override
  String get trafficQuota => '限额';

  @override
  String get trafficQuotaProgress => '配额进度';

  @override
  String trafficRemainingDays(int days, int hours) {
    return '剩余 $days 天 $hours 小时';
  }

  @override
  String trafficRemainingHours(int hours, int minutes) {
    return '剩余 $hours 小时 $minutes 分钟';
  }

  @override
  String get trafficResetCycle => '重置当期流量';

  @override
  String get trafficResetCycleMessage => '将清空当前周期已统计的流量和校准值，此操作无法撤销。';

  @override
  String get trafficResetDay => '每月重置日';

  @override
  String trafficResetFailed(String error) {
    return '重置当期流量失败：$error';
  }

  @override
  String get trafficSaveConfig => '保存设置';

  @override
  String trafficSaveFailed(String error) {
    return '保存流量设置失败：$error';
  }

  @override
  String get trafficSuppressAlert => '本次校准不触发流量告警';

  @override
  String get trafficTimezone => '时区';

  @override
  String get trafficTimezoneHint => '留空跟随全局设置';

  @override
  String get trafficTitle => '流量管理';

  @override
  String get trafficUnlimited => '不限';

  @override
  String get trafficWaitingBaseline => '等待节点首次上报，已保存的校准值会立即生效';

  @override
  String get trafficWaitingReset => '等待周期重置';

  @override
  String get twoFactorRequired => '需要两步验证码';

  @override
  String get updateAuto => '自动检查更新';

  @override
  String get updateAutoDesc => '启动时检查 GitHub 上的新版本，每 12 小时最多一次';

  @override
  String updateAvailableTitle(String version) {
    return '发现新版本 $version';
  }

  @override
  String get updateCheck => '检查更新';

  @override
  String get updateDownload => '下载';

  @override
  String updateFailed(String error) {
    return '检查更新失败：$error';
  }

  @override
  String get updateLater => '以后再说';

  @override
  String updateLatest(String version) {
    return '已是最新版本（$version）';
  }

  @override
  String get updateSkip => '跳过此版本';

  @override
  String get upload => '上传';

  @override
  String get welcomeSubtitle => '添加你的 Komari 面板地址开始监控服务器。';

  @override
  String get welcomeTitle => '欢迎使用 Komari';
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get add => '新增';

  @override
  String get addInstance => '新增面板';

  @override
  String agoHours(int n) {
    return '$n 小時';
  }

  @override
  String agoMinutes(int n) {
    return '$n 分鐘';
  }

  @override
  String agoSeconds(int n) {
    return '$n 秒';
  }

  @override
  String get alertChannel => '節點告警';

  @override
  String get alertChannelDescription => '離線、到期、流量提醒';

  @override
  String alertExpiry(String node, int days) {
    return '$node 將在 $days 天內到期';
  }

  @override
  String alertOffline(String node) {
    return '$node 離線';
  }

  @override
  String alertOnline(String node) {
    return '$node 已恢復在線';
  }

  @override
  String alertTraffic(String node, int percent) {
    return '$node 流量已用 $percent%';
  }

  @override
  String get appName => 'Komari';

  @override
  String get authApiKey => 'API Key';

  @override
  String get authGuest => '訪客';

  @override
  String get authMode => '登入方式';

  @override
  String get authPassword => '帳號密碼';

  @override
  String get autostartHint => '小米、華為、OPPO、vivo 等系統還要允許 Komari 自動啟動、背景執行';

  @override
  String get autostartTitle => '自動啟動與背景管理';

  @override
  String get back => '返回';

  @override
  String get batchActions => '操作';

  @override
  String get batchAlertsOff => '關閉離線告警';

  @override
  String get batchAlertsOn => '開啟離線告警';

  @override
  String batchDone(int n) {
    return '已更新 $n 個節點';
  }

  @override
  String batchFailed(int failed, int total, String error) {
    return '$total 個中有 $failed 個失敗：$error';
  }

  @override
  String get batchFooter => '勾選節點後，從右上角選擇操作。';

  @override
  String get batchGroupHint => '留空即移出分組';

  @override
  String get batchHiddenMark => '已隱藏';

  @override
  String get batchHide => '隱藏';

  @override
  String get batchNothingToUpgrade => '所選節點中沒有可線上升級的 Agent';

  @override
  String get batchSelectAll => '全選';

  @override
  String get batchSelectNone => '全不選';

  @override
  String batchSelected(int n) {
    return '已選 $n 個';
  }

  @override
  String get batchSetGroup => '設定分組';

  @override
  String get batchShow => '取消隱藏';

  @override
  String get batchTitle => '批次操作';

  @override
  String batchUpgradeMessage(int n, int skipped) {
    return '向 $n 個節點下發升級？其餘 $skipped 個已是最新、離線或版本過舊，將略過。';
  }

  @override
  String get batteryAllowed => '已允許，不受電池最佳化限制';

  @override
  String get batteryPromptAction => '前往允許';

  @override
  String get batteryPromptMessage =>
      '通知靠背景每 15 分鐘檢查一次。系統的電池最佳化會延後甚至停止檢查，導致提醒延遲或收不到。';

  @override
  String get batteryPromptTitle => '允許背景執行？';

  @override
  String get batteryRestricted => '受電池最佳化限制，提醒可能延遲或收不到。點按解除';

  @override
  String get batteryTitle => '背景執行';

  @override
  String get cancel => '取消';

  @override
  String get clearSearch => '清除搜尋';

  @override
  String get close => '關閉';

  @override
  String get confirmDelete => '確認刪除';

  @override
  String get connect => '連線';

  @override
  String get copied => '已複製';

  @override
  String get copy => '複製';

  @override
  String get currentInstance => '目前';

  @override
  String get cut => '剪下';

  @override
  String dashAddCard(String name) {
    return '新增「$name」';
  }

  @override
  String get dashAddableSection => '新增卡片';

  @override
  String get dashAllOnline => '全部線上';

  @override
  String get dashCardCost => '費用';

  @override
  String get dashCardCostDesc => '按幣別彙總每月、每年費用，以及 30 天內到期的節點';

  @override
  String get dashCardExpiring => '即將到期';

  @override
  String get dashCardExpiringDesc => '30 天內到期的節點';

  @override
  String get dashCardGroups => '群組統計';

  @override
  String get dashCardOffline => '離線節點';

  @override
  String get dashCardOnline => '線上狀態';

  @override
  String get dashCardOnlineDesc => '線上與離線的節點數';

  @override
  String get dashCardPing => '延遲概覽';

  @override
  String get dashCardPingDesc => '各節點近一小時的平均延遲和丟包，最差的排在前面';

  @override
  String get dashCardRegions => '地區分佈';

  @override
  String get dashCardResources => '平均佔用';

  @override
  String get dashCardResourcesDesc => '線上節點的平均 CPU、記憶體與磁碟佔用';

  @override
  String get dashCardSpeed => '即時網速';

  @override
  String get dashCardSpeedDesc => '所有節點的總上傳與下載速率';

  @override
  String get dashCardTopCpu => '高負載節點';

  @override
  String get dashCardTopCpuDesc => 'CPU 佔用最高的節點';

  @override
  String get dashCardTraffic => '總流量';

  @override
  String get dashCardTrafficAlert => '流量警示';

  @override
  String get dashCardTrafficAlertDesc => '流量用量達到 80% 的節點';

  @override
  String get dashCardTrafficDesc => '所有節點的累計上傳與下載';

  @override
  String get dashCardUptime => '運行時間';

  @override
  String get dashCardUptimeDesc => '24 小時內重啟過的節點和運行最久的節點';

  @override
  String dashCostDue(int count) {
    return '$count 個節點 30 天內到期';
  }

  @override
  String get dashCostNone => '還沒有節點設定價格';

  @override
  String dashCostPerMonth(String amount) {
    return '$amount/月';
  }

  @override
  String dashCostPerYear(String amount) {
    return '$amount/年';
  }

  @override
  String get dashCpu => 'CPU';

  @override
  String dashDays(int days) {
    return '$days 天';
  }

  @override
  String get dashDisk => '磁碟';

  @override
  String get dashDone => '完成';

  @override
  String get dashEditCards => '編輯卡片';

  @override
  String get dashLongestUptime => '運行最久';

  @override
  String get dashManagePanels => '管理面板';

  @override
  String get dashMemory => '記憶體';

  @override
  String dashMore(int count) {
    return '還有 $count 台';
  }

  @override
  String get dashNoExpiring => '30 天內沒有到期的節點';

  @override
  String get dashNoNodes => '暫無節點';

  @override
  String get dashNoOnline => '沒有線上節點';

  @override
  String get dashNoPing => '還沒有延遲資料';

  @override
  String get dashNoReboots => '24 小時內沒有節點重啟';

  @override
  String get dashNoTrafficAlert => '沒有節點用量超過 80%';

  @override
  String dashNodesCount(int count) {
    return '$count 台伺服器';
  }

  @override
  String dashOfflineCount(int count) {
    return '$count 台離線';
  }

  @override
  String dashPeak(String value) {
    return '峰值 $value';
  }

  @override
  String dashPingLoss(String value) {
    return '丟包 $value';
  }

  @override
  String dashRebootedCount(int count) {
    return '$count 個節點 24 小時內重啟過';
  }

  @override
  String dashRemoveCard(String name) {
    return '移除「$name」';
  }

  @override
  String get dashResetLayout => '恢復預設版面';

  @override
  String dashResizeCard(String name) {
    return '調整「$name」的大小';
  }

  @override
  String get dashTotalDown => '總下載';

  @override
  String get dashTotalUp => '總上傳';

  @override
  String get dashUngrouped => '未分組';

  @override
  String get dashUnknownRegion => '未知';

  @override
  String daysLeft(int days) {
    return '$days 天後到期';
  }

  @override
  String get delete => '刪除';

  @override
  String deleteInstanceMessage(String name) {
    return '刪除面板「$name」？儲存的登入資訊也會刪除。';
  }

  @override
  String get detailAgent => 'Agent';

  @override
  String get detailAggregation => '聚合方式';

  @override
  String get detailArch => '架構';

  @override
  String get detailAutoRenewal => '自動續費';

  @override
  String get detailAvg => '平均';

  @override
  String get detailBillingCycle => '計費週期';

  @override
  String get detailChartConnections => '連線數歷史';

  @override
  String get detailChartCpu => 'CPU 歷史';

  @override
  String get detailChartDisk => '磁碟歷史';

  @override
  String get detailChartGpu => 'GPU 歷史';

  @override
  String get detailChartGpuMemory => '顯示記憶體歷史';

  @override
  String get detailChartLoad => '負載歷史';

  @override
  String get detailChartMemory => '記憶體歷史';

  @override
  String get detailChartNetwork => '網路歷史';

  @override
  String get detailChartPing => '延遲';

  @override
  String get detailChartPingDesc => '各探測任務的延遲曲線';

  @override
  String get detailChartProcesses => '處理程序數歷史';

  @override
  String get detailChartTemperature => '溫度歷史';

  @override
  String get detailConnections => '連線數';

  @override
  String detailCores(int count) {
    return '$count 核心';
  }

  @override
  String get detailCpu => 'CPU';

  @override
  String get detailCycleAnnually => '年繳（365 天）';

  @override
  String get detailCycleBiennially => '兩年繳（730 天）';

  @override
  String detailCycleDays(int days) {
    return '$days 天';
  }

  @override
  String get detailCycleMonthly => '月繳（30 天）';

  @override
  String get detailCycleOneTime => '一次性';

  @override
  String get detailCycleQuarterly => '季繳（92 天）';

  @override
  String get detailCycleQuinquennially => '五年繳（1825 天）';

  @override
  String get detailCycleSemiannually => '半年繳（184 天）';

  @override
  String get detailCycleTriennially => '三年繳（1095 天）';

  @override
  String get detailDisk => '磁碟';

  @override
  String get detailExpires => '到期';

  @override
  String get detailFiles => '檔案';

  @override
  String get detailFree => '免費';

  @override
  String get detailGpu => 'GPU';

  @override
  String get detailGroup => '群組';

  @override
  String get detailKernel => '核心';

  @override
  String get detailLastReport => '最後回報';

  @override
  String get detailLatest => '最新';

  @override
  String get detailLiveCard => '即時資料';

  @override
  String get detailLiveCardDesc => '負載、處理程序、連線、溫度、運作時間與流量';

  @override
  String get detailLoad => '負載';

  @override
  String get detailLoss => '掉包';

  @override
  String get detailMax => '最大';

  @override
  String get detailMemory => '記憶體';

  @override
  String get detailMin => '最小';

  @override
  String get detailNoData => '暫無資料';

  @override
  String get detailNotFound => '節點不存在';

  @override
  String get detailNote => '備註';

  @override
  String get detailOs => '系統';

  @override
  String get detailPingStats => '延遲統計';

  @override
  String get detailPrice => '價格';

  @override
  String get detailPrivateNote => '私有備註';

  @override
  String get detailProcesses => '處理程序';

  @override
  String get detailQuota => '流量配額';

  @override
  String get detailRange10m => '10分鐘';

  @override
  String get detailRange1h => '1小時';

  @override
  String get detailRange24h => '24小時';

  @override
  String get detailRange30d => '30天';

  @override
  String get detailRange6h => '6小時';

  @override
  String get detailRange7d => '7天';

  @override
  String get detailRangeApply => '套用';

  @override
  String get detailRangeCustom => '自訂時間範圍';

  @override
  String get detailRangeEnd => '結束';

  @override
  String get detailRangeInvalid => '結束時間必須晚於開始時間';

  @override
  String get detailRangeOutside => '面板沒有保留這段時間的歷史';

  @override
  String detailRangeRetention(int days) {
    return '面板保留最近 $days 天的歷史，更早的部分會被截掉';
  }

  @override
  String get detailRangeStart => '開始';

  @override
  String get detailRangeTimeInvalid => '請以 HH:mm 輸入時間';

  @override
  String get detailReturnRoute => '三網回程';

  @override
  String get detailSpeedCard => '即時網速';

  @override
  String get detailSpeedCardDesc => '最近兩分鐘的上傳與下載速率';

  @override
  String get detailSwap => '置換';

  @override
  String get detailSystemInfo => '系統資訊';

  @override
  String get detailTags => '標籤';

  @override
  String get detailTarget => '目標';

  @override
  String get detailTemperature => '溫度';

  @override
  String get detailTemperatureSystem => '系統';

  @override
  String get detailTerminal => '終端機';

  @override
  String get detailTotalDown => '總下載';

  @override
  String get detailTotalUp => '總上傳';

  @override
  String get detailTraffic => '流量';

  @override
  String get detailUptime => '運作時間';

  @override
  String get detailUsageCard => '資源佔用';

  @override
  String get detailUsageCardDesc => 'CPU、記憶體、磁碟與置換的佔用';

  @override
  String get detailVirtualization => '虛擬化';

  @override
  String get dialog => '對話框';

  @override
  String get download => '下載';

  @override
  String get edit => '編輯';

  @override
  String get editInstance => '編輯面板';

  @override
  String get errorTitle => '發生錯誤';

  @override
  String get execAdminOnly => '批次命令需要管理員帳號';

  @override
  String get execAllGroups => '全部';

  @override
  String get execClearHistory => '清除歷史';

  @override
  String get execCommand => '命令';

  @override
  String get execCommandHint => '輸入要執行的命令，例如 uptime';

  @override
  String get execCopyOutput => '複製輸出';

  @override
  String get execDeselectAll => '取消全選';

  @override
  String execExitCode(int code) {
    return '結束代碼 $code';
  }

  @override
  String get execFailed => '執行失敗';

  @override
  String get execFooter =>
      'Linux / macOS 使用 sh 執行，Windows 使用 PowerShell。超過逾時時間仍未回應的節點會標記為逾時。';

  @override
  String get execGroup => '群組';

  @override
  String get execHistory => '歷史命令';

  @override
  String execMinutes(int count) {
    return '$count 分鐘';
  }

  @override
  String get execMissingTaskId => '主控沒有傳回任務 ID';

  @override
  String get execNoHistory => '暫無歷史命令';

  @override
  String get execNoMatchingNodes => '沒有符合的節點';

  @override
  String get execNoNodes => '暫無節點';

  @override
  String get execNoOutput => '（無輸出）';

  @override
  String get execOnlineOnly => '只顯示線上節點';

  @override
  String get execOutputTruncated => '…（輸出過長，僅顯示前一部分，複製可獲得完整內容）';

  @override
  String execResultsTitle(int done, int total) {
    return '執行結果（$done/$total）';
  }

  @override
  String get execRun => '執行';

  @override
  String get execRunning => '執行中…';

  @override
  String execSeconds(int count) {
    return '$count 秒';
  }

  @override
  String get execSelectOnline => '全選線上節點';

  @override
  String get execStatusFailed => '失敗';

  @override
  String get execStatusRunning => '執行中';

  @override
  String get execStatusStopped => '未完成';

  @override
  String get execStatusTimedOut => '逾時';

  @override
  String get execStopWaiting => '停止等待';

  @override
  String get execStoppedWaiting => '已停止等待';

  @override
  String execTargetNodes(int count) {
    return '目標節點（已選 $count）';
  }

  @override
  String execTaskId(String id) {
    return '任務 ID：$id';
  }

  @override
  String get execTasksCommand => '命令';

  @override
  String get execTasksEmpty => '面板上還沒有執行記錄';

  @override
  String execTasksExit(int code) {
    return '結束碼 $code';
  }

  @override
  String execTasksLimit(int n) {
    return '只顯示最近 $n 筆';
  }

  @override
  String get execTasksNoResult => '沒有結果（未執行或逾時）';

  @override
  String get execTasksReuse => '再次執行';

  @override
  String execTasksSummary(int total, int ok, int failed) {
    return '$total 個節點 · 成功 $ok · 失敗 $failed';
  }

  @override
  String get execTasksTitle => '伺服器執行記錄';

  @override
  String get execTimedOutNoResult => '逾時未傳回結果';

  @override
  String get execTimeout => '逾時時間';

  @override
  String get execTitle => '批次命令';

  @override
  String get execTwoFactorHint => '6 位數驗證碼';

  @override
  String get execTwoFactorInvalid => '驗證碼錯誤，請重新輸入';

  @override
  String get execTwoFactorTitle => '遠端執行屬於敏感操作，請輸入兩步驟驗證碼';

  @override
  String get execWaitingOutput => '等待輸出…';

  @override
  String get expired => '已過期';

  @override
  String get fieldApiKey => 'API Key';

  @override
  String get fieldName => '名稱';

  @override
  String get fieldNameHint => '選填，預設使用站點名稱';

  @override
  String get fieldOtp => '兩步驟驗證碼';

  @override
  String get fieldPassword => '密碼';

  @override
  String get fieldPasswordKeep => '留空則不修改';

  @override
  String get fieldUrl => '面板位址';

  @override
  String get fieldUsername => '使用者名稱';

  @override
  String get filesAdminOnly => '檔案管理需要管理員帳號';

  @override
  String get filesCannotOpen => '無法開啟';

  @override
  String get filesChmod => '修改權限';

  @override
  String filesChmodItemsMessage(int count) {
    return '修改選取的 $count 個項目的權限';
  }

  @override
  String get filesChown => '修改擁有者';

  @override
  String filesChownMessage(String target) {
    return '修改「$target」的使用者與群組，可填名稱或數字 ID';
  }

  @override
  String get filesCopyCurrentPath => '複製目前路徑';

  @override
  String filesCopyMessage(String target) {
    return '將「$target」複製到輸入的目錄中';
  }

  @override
  String get filesCopyPath => '複製路徑';

  @override
  String get filesCopyTitle => '複製到';

  @override
  String get filesCopyTo => '複製到…';

  @override
  String filesCurrentMode(String mode) {
    return '目前權限：$mode';
  }

  @override
  String filesDeleteFileMessage(String name) {
    return '將刪除「$name」，無法恢復。';
  }

  @override
  String filesDeleteFolderMessage(String name) {
    return '將刪除資料夾「$name」及其中的全部內容，無法恢復。';
  }

  @override
  String filesDeleteItemsMessage(int count) {
    return '將刪除選取的 $count 個項目（資料夾連同其中的全部內容），無法恢復。';
  }

  @override
  String get filesDiscard => '捨棄修改';

  @override
  String get filesDiscardMessage => '未儲存的修改將會遺失。';

  @override
  String get filesDiscardTitle => '捨棄未儲存的修改？';

  @override
  String get filesDownloading => '下載中';

  @override
  String get filesEmptyDirectory => '此目錄為空';

  @override
  String get filesErrorBinary => '這是二進位檔案，無法以文字方式開啟';

  @override
  String get filesErrorExists => '同名檔案或資料夾已存在';

  @override
  String get filesErrorInvalidMode => '權限需為 3 到 4 位八進位數字，例如 0644';

  @override
  String get filesErrorInvalidName => '名稱不能為空、不能包含 /，也不能是 . 或 ..';

  @override
  String get filesErrorInvalidResponse => '主控傳回了無法識別的資料';

  @override
  String get filesErrorNotUtf8 => '檔案不是 UTF-8 文字，無法線上編輯';

  @override
  String get filesErrorOwnerRequired => '請至少填寫使用者或群組';

  @override
  String get filesErrorReadFailed => '讀取本機檔案失敗';

  @override
  String get filesErrorSameLocation => '目標位置與原位置相同';

  @override
  String get filesErrorTooLarge => '檔案超過 1 MB，無法線上編輯，請下載後檢視';

  @override
  String get filesErrorTransferBusy => '已有傳輸任務正在進行';

  @override
  String get filesFileName => '檔名';

  @override
  String filesFolderCount(int folders, int files) {
    return '$folders 個資料夾，$files 個檔案';
  }

  @override
  String get filesFolderName => '資料夾名稱';

  @override
  String get filesGoToMessage => '輸入要開啟的目錄或檔案路徑';

  @override
  String get filesGoToPath => '前往路徑';

  @override
  String get filesGroup => '群組';

  @override
  String get filesInThisDirectory => '目前目錄中的符合項目';

  @override
  String filesItemCount(int count) {
    return '$count 項';
  }

  @override
  String get filesModeHint => '八進位權限，如 0644';

  @override
  String filesMoveMessage(String target) {
    return '將「$target」移動到輸入的目錄中';
  }

  @override
  String get filesMoveTitle => '移動到';

  @override
  String get filesMoveTo => '移動到…';

  @override
  String get filesNewFile => '新增檔案';

  @override
  String get filesNewFileMessage => '在目前目錄中建立空檔案';

  @override
  String get filesNewFolder => '新增資料夾';

  @override
  String get filesNewFolderMessage => '在目前目錄中建立資料夾';

  @override
  String get filesNewName => '新名稱';

  @override
  String get filesNoMatches => '找不到符合的項目';

  @override
  String get filesOpen => '開啟';

  @override
  String get filesOpenEnclosing => '開啟所在目錄';

  @override
  String get filesOperationFailed => '操作失敗';

  @override
  String get filesParentDirectory => '上層目錄';

  @override
  String get filesPathHint => '路徑，支援 ~';

  @override
  String get filesRename => '重新命名';

  @override
  String filesRenameMessage(String name) {
    return '重新命名「$name」';
  }

  @override
  String get filesSaveFailed => '儲存失敗';

  @override
  String get filesSaveTo => '選擇儲存位置';

  @override
  String get filesSaved => '已儲存';

  @override
  String filesSavedTo(String path) {
    return '已儲存到 $path';
  }

  @override
  String get filesSearchContent => '檔案內容';

  @override
  String filesSearchFound(int count) {
    return '找到 $count 項';
  }

  @override
  String filesSearchLimited(int count) {
    return '結果過多，僅顯示前 $count 項';
  }

  @override
  String get filesSearchName => '檔名';

  @override
  String filesSearchSubdirectories(String query) {
    return '在目前目錄及子目錄中搜尋「$query」';
  }

  @override
  String get filesSearching => '正在搜尋…';

  @override
  String filesSelectedCount(int count) {
    return '已選 $count 項';
  }

  @override
  String get filesSortAscending => '遞增';

  @override
  String get filesSortDescending => '遞減';

  @override
  String get filesSortModified => '修改時間';

  @override
  String get filesSortName => '名稱';

  @override
  String get filesSortSize => '大小';

  @override
  String get filesTargetDirectory => '目標目錄';

  @override
  String filesTooLargeMessage(String name) {
    return '「$name」超過 1 MB，無法線上編輯，可以下載後檢視。';
  }

  @override
  String get filesTooLargeTitle => '檔案過大';

  @override
  String get filesUnsaved => '未儲存';

  @override
  String get filesUploadFile => '上傳檔案';

  @override
  String get filesUploading => '上傳中';

  @override
  String get filesUser => '使用者';

  @override
  String get filesViewEdit => '檢視 / 編輯';

  @override
  String get fleetConflict => '連線衝突';

  @override
  String fleetConflictMessage(int n, String ip, String at) {
    return '最近有 $n 次連線被另一個 Agent 搶占（最後一次來自 $ip，$at）。可能有多台機器或多個行程在用同一個 Token。';
  }

  @override
  String get fleetFilter => '篩選';

  @override
  String get fleetFilterAll => '全部';

  @override
  String get fleetOutdated => '可升級';

  @override
  String get fleetTooOld => '版本過舊，需手動更新';

  @override
  String get fleetUpgrade => '升級 Agent';

  @override
  String fleetUpgradeMessage(String name, String from, String to) {
    return '把 $name 的 Agent 從 $from 升級到 $to？Agent 會下載新版本並自行重啟，期間短暫離線。';
  }

  @override
  String fleetUpgradeQueued(String name) {
    return '已向 $name 下發升級';
  }

  @override
  String fleetUpgradeQueuedMany(int n) {
    return '已向 $n 個節點下發升級';
  }

  @override
  String fleetUpgradeTo(String version) {
    return '升級 Agent 到 $version';
  }

  @override
  String get guestFooter => '訪客模式只能查看公開節點，無法使用終端機、檔案管理等管理功能。';

  @override
  String get hidePassword => '隱藏密碼';

  @override
  String get instanceHttpWarning =>
      '這個面板使用 HTTP：密碼和工作階段權杖以明文傳輸，同一網路中的人可以攔截。建議改用 HTTPS。';

  @override
  String get instanceNewUrlSecret => '面板位址變了，請重新輸入密碼或 API Key';

  @override
  String get instancesTitle => '面板';

  @override
  String get invalidUrl => '位址無效';

  @override
  String get loading => '載入中…';

  @override
  String get manageAddClient => '新增節點';

  @override
  String get manageAddClientName => '名稱 (選填)';

  @override
  String get manageAdvancedOptions => '進階選項';

  @override
  String get manageAuthApiKey => 'API Key';

  @override
  String get manageAuthGuest => '訪客';

  @override
  String get manageAuthPassword => '帳號密碼';

  @override
  String get manageAutoRenewal => '自動續費';

  @override
  String get manageAutoRenewalFooter =>
      '開啟自動續費後，如果伺服器過期且目前線上，Komari 將自動把到期時間順延一個計費週期。';

  @override
  String get manageBasicInfo => '基本資訊';

  @override
  String get manageBilling => '帳單';

  @override
  String get manageBillingCycle => '計費週期';

  @override
  String get manageBillingFooter =>
      '價格填 0 不顯示，-1 表示免費。計費週期接近預設值時按日曆週期續費，其他天數嚴格按天續費，-1 表示一次性付費。';

  @override
  String get manageClients => '節點管理';

  @override
  String manageClientsFooter(int count) {
    return '共 $count 個節點。點右上角的排序按鈕後拖移可調整排序。';
  }

  @override
  String get manageClientsTitle => '節點管理';

  @override
  String get manageCommandTitle => '指令';

  @override
  String get manageConfirmDelete => '確認刪除';

  @override
  String get manageCopyCommand => '複製指令';

  @override
  String get manageCopyToken => '複製 Token';

  @override
  String get manageCurrency => '幣別';

  @override
  String get manageCycleCustom => '自訂天數';

  @override
  String get manageCycleDays => '天數';

  @override
  String get manageCycleFiveYears => '五年繳（1825 天）';

  @override
  String get manageCycleHalfYear => '半年繳（184 天）';

  @override
  String get manageCycleMonthly => '月繳（30 天）';

  @override
  String get manageCycleOnce => '一次性';

  @override
  String get manageCycleQuarterly => '季繳（92 天）';

  @override
  String get manageCycleThreeYears => '三年繳（1095 天）';

  @override
  String get manageCycleTwoYears => '兩年繳（730 天）';

  @override
  String get manageCycleYearly => '年繳（365 天）';

  @override
  String get manageDefaultOn => '預設開啟';

  @override
  String get manageDefaultOnFooter => '開啟後，新加入的伺服器會自動啟用此監測；已存在的伺服器不受影響。';

  @override
  String get manageDeleteClient => '刪除節點';

  @override
  String manageDeleteClientMessage(String name) {
    return '確定刪除「$name」？節點的監控資料與流量記錄會一併刪除，這個操作將無法恢復！';
  }

  @override
  String get manageDeleteTask => '刪除任務';

  @override
  String manageDeleteTaskMessage(String name) {
    return '確定刪除「$name」？對應的延遲記錄將不再更新。';
  }

  @override
  String manageDeleted(String name) {
    return '已刪除 $name';
  }

  @override
  String get manageEditInfo => '編輯資訊';

  @override
  String get manageExec => '批次命令';

  @override
  String get manageExpiry => '到期時間';

  @override
  String get manageFieldGroup => '群組';

  @override
  String get manageFieldName => '名稱';

  @override
  String get manageFieldNameHint => '請輸入名稱';

  @override
  String get manageFieldTags => '標籤';

  @override
  String get manageFiles => '檔案';

  @override
  String get manageGuestHint =>
      '目前為訪客模式，登入管理員帳號或使用 API Key 後可管理節點。三網回程的既有結果仍可查看。';

  @override
  String get manageGuestTitle => '需要管理員權限';

  @override
  String get manageHiddenNode => '隱藏節點';

  @override
  String get manageInstallCommand => '一鍵部署指令';

  @override
  String get manageInstallOptions => '安裝選項';

  @override
  String get manageInstallUnsupported =>
      '目前主控不支援在 App 中產生安裝指令（主控沒有提供 Agent 安裝包）。原版 Komari 請在網頁面板中複製安裝指令。';

  @override
  String get manageInstanceAddress => '位址';

  @override
  String get manageInstanceAuth => '登入方式';

  @override
  String get manageInstanceInfo => '面板資訊';

  @override
  String get manageInstanceName => '名稱';

  @override
  String get manageInstanceNodes => '節點';

  @override
  String get manageInstanceVersion => '主控版本';

  @override
  String get manageInvalidCycle => '計費週期無效';

  @override
  String get manageInvalidPrice => '價格無效';

  @override
  String get manageNextMonth => '下個月';

  @override
  String get manageNextYear => '下一年';

  @override
  String get manageNoClients => '還沒有任何伺服器';

  @override
  String get manageNoClientsHint => '點選右上角的「新增節點」開始。';

  @override
  String get manageNoPingTasks => '暫無延遲監測任務';

  @override
  String get manageNoPingTasksHint => '點選右上角的「+」新增 ICMP、TCP 或 HTTP 監測。';

  @override
  String get manageNoServersAssigned => '未分配伺服器';

  @override
  String get manageNodeLabel => '節點';

  @override
  String manageOnlineCount(int online, int total) {
    return '$online / $total 在線';
  }

  @override
  String get manageOptDir => '安裝目錄';

  @override
  String get manageOptDirHint => '安裝目錄，為空則使用預設目錄(/opt/komari-agent)';

  @override
  String get manageOptDisableAutoUpdate => '停用自動更新';

  @override
  String get manageOptDisableWebSsh => '停用遠端控制';

  @override
  String get manageOptExcludeNics => '排除特定網路卡';

  @override
  String get manageOptGhproxy => 'GitHub 代理';

  @override
  String get manageOptGpu => '啟用詳細 GPU 監控';

  @override
  String get manageOptIgnoreUnsafeCert => '忽略不安全的憑證';

  @override
  String get manageOptIncludeMountpoints => '只監測特定掛載點';

  @override
  String get manageOptIncludeNics => '只監測特定網路卡';

  @override
  String get manageOptInstallVersion => '指定安裝版本';

  @override
  String get manageOptInterval => '採集間隔（秒）';

  @override
  String get manageOptIpFromNic => '從網路卡取得 IP 位址';

  @override
  String get manageOptMemoryIncludeCache => '包含緩衝區記憶體';

  @override
  String get manageOptMemoryIncludeCacheHint =>
      'Agent 預設監測並回報已用記憶體，勾選此選項將回報已用記憶體+緩衝區記憶體。';

  @override
  String get manageOptMonthRotate => '網路統計月重設日';

  @override
  String get manageOptMonthRotateHint =>
      '由被控端在本機按月重設計數器。更推薦在節點「流量管理」中由伺服器端統一控制週期，可免重新啟動修改並支援校準。';

  @override
  String get manageOptRustAgent => 'Rust 版 Agent';

  @override
  String get manageOptRustAgentHint => '僅 Linux。功能與 Go 版一致，記憶體佔用更小。';

  @override
  String get manageOptServiceName => '服務名稱';

  @override
  String get manageOptServiceNameHint => '服務名稱，為空則使用預設名稱(komari-agent)';

  @override
  String manageOrderFailed(String error) {
    return '排序儲存失敗：$error';
  }

  @override
  String get managePingTasks => '延遲監測';

  @override
  String get managePrevMonth => '上個月';

  @override
  String get managePrevYear => '上一年';

  @override
  String get managePrice => '價格';

  @override
  String get managePrivateRemark => '私有備註';

  @override
  String get managePrivateRemarkHint => '請輸入私有備註';

  @override
  String get managePublicRemark => '公開備註';

  @override
  String get managePublicRemarkHint => '請輸入公開備註';

  @override
  String get manageReturnRoute => '三網回程';

  @override
  String get manageRustLinuxOnly => 'Rust 版 Agent 只有 Linux 版本，其他平台會忽略該選項。';

  @override
  String manageSeconds(int seconds) {
    return '$seconds 秒';
  }

  @override
  String get manageSelectInvert => '反向選取';

  @override
  String get manageSelectNone => '取消全選';

  @override
  String get manageSelectServers => '選擇伺服器';

  @override
  String manageSelectedCount(int selected, int total) {
    return '已選 $selected / 共 $total';
  }

  @override
  String get manageServers => '伺服器';

  @override
  String manageServersCount(int count) {
    return '$count 台伺服器';
  }

  @override
  String get manageSetExpiry => '設定到期時間';

  @override
  String get manageSetLongTerm => '設定為長期';

  @override
  String get manageShareCommand => '分享指令';

  @override
  String get manageSortFooter => '點右上角的排序按鈕後拖移可調整排序。';

  @override
  String get manageTagsFooter =>
      '多個標籤用「;」分隔，可在標籤末尾加 <color> 指定顏色，如 1Gbps<green>。隱藏節點在未登入時不顯示。';

  @override
  String get manageTaskInterval => '間隔（秒）';

  @override
  String get manageTaskInvalid => '名稱、目標和間隔為必填項，間隔須為正整數';

  @override
  String get manageTaskName => '名稱';

  @override
  String get manageTaskTarget => '目標';

  @override
  String get manageTerminal => '終端機';

  @override
  String get manageTokenCopied => '已複製 Token';

  @override
  String get manageTokenCreatedFooter => '節點已建立，在伺服器上執行下方指令即可加入。';

  @override
  String get manageTokenTitle => 'Token 權杖';

  @override
  String get manageTools => '工具';

  @override
  String get manageTraffic => '流量';

  @override
  String get manageTrafficManage => '流量管理';

  @override
  String get manageWeekdays => '日 一 二 三 四 五 六';

  @override
  String get more => '更多';

  @override
  String get navManage => '管理';

  @override
  String get navNodes => '節點';

  @override
  String get navOverview => '概覽';

  @override
  String get navSettings => '設定';

  @override
  String get noData => '暫無資料';

  @override
  String get noSearchResults => '沒有搜尋結果';

  @override
  String get nodesAllGroups => '全部群組';

  @override
  String get nodesClearFilters => '清除篩選';

  @override
  String nodesCount(int count) {
    return '$count 個節點';
  }

  @override
  String get nodesCpu => 'CPU';

  @override
  String get nodesDensity => '版面';

  @override
  String get nodesDisk => '磁碟';

  @override
  String get nodesEmpty => '暫無節點';

  @override
  String get nodesExpiringFilter => '30 天內到期';

  @override
  String get nodesGridView => '網格';

  @override
  String get nodesHideOffline => '隱藏離線節點';

  @override
  String get nodesIconCode => '地區代碼';

  @override
  String get nodesIconFlag => '國旗';

  @override
  String get nodesIconHidden => '隱藏';

  @override
  String get nodesIconStyle => '圖示樣式';

  @override
  String get nodesLayoutCards => '卡片';

  @override
  String get nodesLayoutCompact => '列表';

  @override
  String get nodesLoose => '寬鬆';

  @override
  String get nodesMemory => '記憶體';

  @override
  String get nodesNoMatch => '沒有符合的節點';

  @override
  String get nodesOnlineFirst => '線上優先';

  @override
  String nodesRegionFilter(String region) {
    return '地區 $region';
  }

  @override
  String get nodesSize => '尺寸';

  @override
  String get nodesSortCpu => 'CPU';

  @override
  String get nodesSortDefault => '預設';

  @override
  String get nodesSortExpiry => '到期時間';

  @override
  String get nodesSortMemory => '記憶體';

  @override
  String get nodesSortName => '名稱';

  @override
  String get nodesSortNetwork => '網速';

  @override
  String get nodesSortTraffic => '流量';

  @override
  String get nodesStandard => '標準';

  @override
  String get nodesStyle => '風格';

  @override
  String get nodesTight => '緊湊';

  @override
  String get nodesTrafficAlertFilter => '流量用量 ≥ 80%';

  @override
  String get nodesUngrouped => '未分組';

  @override
  String get offline => '離線';

  @override
  String get ok => '確定';

  @override
  String get online => '在線';

  @override
  String panelAdminFooter(String name) {
    return '這些設定儲存在 $name 的主控上，對所有裝置生效。';
  }

  @override
  String get panelAdminTitle => '面板管理';

  @override
  String get panelAlertSwitch => '離線時通知';

  @override
  String get panelAuditLog => '稽核日誌';

  @override
  String get panelBatchActions => '批次操作';

  @override
  String panelBatchGraceTitle(int n) {
    return '$n 個節點的寬限期';
  }

  @override
  String get panelChannel => '通知管道';

  @override
  String get panelChannelFooter => '通知管道與訊息範本請在網頁後台設定。';

  @override
  String get panelChannelNone => '未設定';

  @override
  String panelDays(int n) {
    return '$n 天';
  }

  @override
  String panelDaysAgo(int n) {
    return '$n 天前';
  }

  @override
  String get panelDaysInvalid => '請輸入不小於 0 的整數';

  @override
  String get panelDisableAlerts => '關閉離線通知';

  @override
  String get panelEnableAlerts => '開啟離線通知';

  @override
  String get panelExpireEnabled => '到期前提醒';

  @override
  String get panelExpireLeadDays => '提前天數';

  @override
  String get panelExpireTitle => '到期提醒';

  @override
  String get panelGeneral => '一般';

  @override
  String get panelGraceFooter => '節點離線超過寬限期才傳送通知，避免短暫斷線誤報。';

  @override
  String get panelGraceInvalid => '請輸入大於 0 的整數';

  @override
  String get panelGracePeriod => '寬限期';

  @override
  String panelGraceValue(String value) {
    return '寬限 $value';
  }

  @override
  String panelHours(int n) {
    return '$n 小時';
  }

  @override
  String panelHoursAgo(int n) {
    return '$n 小時前';
  }

  @override
  String get panelJustNow => '剛剛';

  @override
  String panelLastAlert(String time) {
    return '上次通知 $time';
  }

  @override
  String get panelLoadMore => '載入更多';

  @override
  String panelLoadMoreFailed(String error) {
    return '載入失敗：$error';
  }

  @override
  String get panelLogDetails => '日誌詳情';

  @override
  String get panelLogMessage => '內容';

  @override
  String get panelLogTime => '時間';

  @override
  String get panelLogType => '類型';

  @override
  String get panelLogTypeAll => '全部類型';

  @override
  String get panelLogTypeError => '錯誤';

  @override
  String get panelLogTypeInfo => '資訊';

  @override
  String get panelLogTypeLogin => '登入';

  @override
  String get panelLogTypeLogout => '登出';

  @override
  String get panelLogTypeRenewal => '續費';

  @override
  String get panelLogTypeTerminal => '終端機';

  @override
  String get panelLogTypeWarn => '警告';

  @override
  String get panelLogUser => '使用者';

  @override
  String get panelLoginNotify => '登入通知';

  @override
  String get panelLoginNotifyDesc => '有人登入面板時通知';

  @override
  String panelLogsCount(int shown, int total) {
    return '已載入 $shown/$total 筆';
  }

  @override
  String get panelLogsEmpty => '沒有日誌';

  @override
  String get panelLogsNoMatch => '沒有符合的日誌';

  @override
  String panelMinutes(int n) {
    return '$n 分鐘';
  }

  @override
  String panelMinutesAgo(int n) {
    return '$n 分鐘前';
  }

  @override
  String panelMinutesSeconds(int m, int s) {
    return '$m 分 $s 秒';
  }

  @override
  String get panelNoClients => '還沒有節點';

  @override
  String get panelNotifications => '通知設定';

  @override
  String get panelNotifyMaster => '傳送通知';

  @override
  String get panelNotifyMasterDesc => '關閉後主控不再傳送任何通知';

  @override
  String get panelOff => '關';

  @override
  String get panelOfflineAlerts => '離線通知';

  @override
  String panelOfflineFooter(int on, int total) {
    return '$on/$total 個節點開啟了離線通知，通知經面板設定的管道傳送。';
  }

  @override
  String get panelOn => '開';

  @override
  String get panelOtherAlerts => '其他通知';

  @override
  String get panelPercentInvalid => '請輸入 0 到 100 之間的數';

  @override
  String get panelPushDevices => '推播裝置';

  @override
  String get panelPushEmpty => '沒有登記推播的裝置';

  @override
  String get panelPushEnvDev => '開發';

  @override
  String panelPushFailedItem(String name, String reason) {
    return '$name：$reason';
  }

  @override
  String get panelPushFooter =>
      'APNs 憑證請在網頁後台設定。iPhone 上的 Komari 登入管理員帳號後會自動登記。';

  @override
  String panelPushLastSeen(String time) {
    return '活躍於 $time';
  }

  @override
  String panelPushRegistered(String time) {
    return '登記於 $time';
  }

  @override
  String get panelPushRemove => '移除';

  @override
  String panelPushRemoveMessage(String name) {
    return '$name 將不再收到這個面板的推播。在 iPhone 上重新登記即可恢復。';
  }

  @override
  String get panelPushRemoveTitle => '移除推播裝置';

  @override
  String get panelPushRemoved => '已移除';

  @override
  String panelPushResult(int ok, int total) {
    return '已送達 $ok/$total 台裝置';
  }

  @override
  String get panelPushStatus => 'APNs 推播';

  @override
  String get panelPushTest => '傳送測試推播';

  @override
  String get panelPushTestAll => '測試全部裝置';

  @override
  String get panelPushThisDevice => '本機';

  @override
  String get panelRedactedFooter => '這個 API Key 開啟了資料遮罩，被隱藏的項目無法操作。';

  @override
  String get panelSaved => '已儲存';

  @override
  String panelScopeHint(String scope) {
    return '這個 API Key 沒有 $scope 權限';
  }

  @override
  String panelSeconds(int n) {
    return '$n 秒';
  }

  @override
  String panelSelectedCount(int n) {
    return '已選 $n 項';
  }

  @override
  String get panelSendTest => '傳送測試訊息';

  @override
  String get panelSessionCreated => '登入時間';

  @override
  String get panelSessionCurrent => '目前工作階段';

  @override
  String get panelSessionDetails => '工作階段詳情';

  @override
  String get panelSessionExpires => '到期時間';

  @override
  String get panelSessionId => '工作階段 ID';

  @override
  String get panelSessionIp => '登入 IP';

  @override
  String get panelSessionLastActive => '最近活躍';

  @override
  String get panelSessionLatestIp => '最近 IP';

  @override
  String get panelSessionLatestUa => '最近 User Agent';

  @override
  String get panelSessionMethod => '登入方式';

  @override
  String get panelSessionUa => '登入 User Agent';

  @override
  String get panelSessions => '登入工作階段';

  @override
  String get panelSessionsApiKeyFooter => '本應用程式透過 API Key 連線，沒有自己的工作階段。';

  @override
  String get panelSessionsEmpty => '沒有登入工作階段';

  @override
  String get panelSetGrace => '設定寬限期';

  @override
  String get panelSignOut => '登出';

  @override
  String get panelSignOutAll => '登出全部工作階段';

  @override
  String get panelSignOutAllApiKeyMessage =>
      '主控會刪除所有使用者的全部工作階段，所有人都要重新登入。本應用程式使用 API Key 連線，不受影響。';

  @override
  String get panelSignOutAllMessage =>
      '主控會刪除所有使用者的全部工作階段，包括本應用程式正在使用的這個，所有人都要重新登入。API Key 不受影響。';

  @override
  String get panelSignOutCurrentMessage => '這是本應用程式正在使用的工作階段，登出後需要重新登入。';

  @override
  String panelSignOutMessage(String device) {
    return '$device 需要重新登入。';
  }

  @override
  String get panelSignOutOthers => '登出其他工作階段';

  @override
  String panelSignOutOthersMessage(int n) {
    return '登出本應用程式以外的 $n 個工作階段，本應用程式保持登入。';
  }

  @override
  String get panelSignOutTitle => '登出工作階段';

  @override
  String get panelSignedOut => '已登出';

  @override
  String panelSignedOutCount(int n) {
    return '已登出 $n 個工作階段';
  }

  @override
  String get panelTestSent => '測試訊息已傳送';

  @override
  String get panelTrafficFooter => '節點用掉流量限額的這個比例時通知；節點需要設定流量限額。';

  @override
  String get panelTrafficThreshold => '流量提醒門檻';

  @override
  String get panelUnitMinutes => '分鐘';

  @override
  String get panelUnitSeconds => '秒';

  @override
  String get panelUnknownDevice => '未知裝置';

  @override
  String get panelUnsupportedHint => '升級主控後即可使用';

  @override
  String panelUpdatedCount(int n) {
    return '已更新 $n 個節點';
  }

  @override
  String get paste => '貼上';

  @override
  String get permissionDenied => '沒有權限';

  @override
  String get refresh => '重新整理';

  @override
  String get reloginHint => '登入已過期，請重新登入。';

  @override
  String get reloginTitle => '重新登入';

  @override
  String get rememberPassword => '記住密碼';

  @override
  String get rememberPasswordFooter => '記住密碼後，登入過期時會自動重新登入。密碼儲存在系統鑰匙圈中。';

  @override
  String get requiredField => '必填';

  @override
  String get reset => '重設';

  @override
  String get retry => '重試';

  @override
  String get routeCarrierCM => '移動';

  @override
  String get routeCarrierCT => '電信';

  @override
  String get routeCarrierCU => '聯通';

  @override
  String routeChangedFrom(String route) {
    return '上次：$route';
  }

  @override
  String get routeCityBeijing => '北京';

  @override
  String routeCityCarriers(String city) {
    return '$city三網';
  }

  @override
  String get routeCityGuangzhou => '廣州';

  @override
  String get routeCityShanghai => '上海';

  @override
  String get routeCollectingFirst => '正在採集第一份回程記錄';

  @override
  String get routeEmptyHint => '選擇目標城市，檢測後可檢視三網線路和逐跳依據。';

  @override
  String get routeErrBusy => '檢測正在執行，或四個採集名額已佔滿，請稍後再試。';

  @override
  String get routeErrCooldown => '同一節點、同一城市每兩分鐘可檢測一次。';

  @override
  String get routeErrGeneric => '暫時無法讀取回程資料，請稍後重試。';

  @override
  String get routeErrPermission => '登入已失效或沒有權限，請重新登入。';

  @override
  String get routeErrUnsupported => '目前主控不支援三網回程（原版 Komari 沒有這個功能）。';

  @override
  String get routeFailCollection => '節點採集沒有完成，請檢查 Agent 的執行狀態。';

  @override
  String get routeFailInvalidReport => '節點傳回的結果無法解析，未覆寫已有記錄。';

  @override
  String get routeFailNetwork => '節點無法發出探測封包，請檢查網路和 ICMP 策略。';

  @override
  String get routeFailNoReply => '未收到有效跳點回應，暫時無法判定線路。';

  @override
  String get routeFailOffline => '節點目前離線，已儲存的結果仍可檢視。';

  @override
  String get routeFailPermission => '節點處理程序沒有原始 ICMP 權限，需要 root 或 CAP_NET_RAW。';

  @override
  String get routeFailPlatform => '目前支援 Linux 節點的 IPv4 回程檢測。';

  @override
  String get routeFailPythonMissing => '節點缺少 Python 3，安裝後可重新檢測。';

  @override
  String get routeFailRemoteDisabled => '此節點已關閉遠端控制，無法透過 Agent 發起檢測。';

  @override
  String get routeFailTimeout => '節點未在兩分鐘內回報結果，請確認 Agent 的連線狀態。';

  @override
  String get routeFailUnknown => '本次採集沒有完成，已儲存的結果仍然保留。';

  @override
  String get routeFailUnreachable => '網路裝置回報目標無法連線，已保留先前收到的跳點。';

  @override
  String routeFooter(int count) {
    return '判定基於實測跳點及已知骨幹 IP 段，不代表目前網路品質。* 表示該跳未回應，不等於業務掉包；不同城市可能經過不同線路。每個城市保留最近 $count 次有效採集。';
  }

  @override
  String get routeHistory => '歷史記錄';

  @override
  String get routeHistoryRecord => '歷史採集';

  @override
  String get routeHopMasked => '已隱藏';

  @override
  String routeHopTarget(String target) {
    return '此 VPS → $target';
  }

  @override
  String get routeLatestValid => '最近有效採集';

  @override
  String get routeLatestValidResult => '最近有效結果';

  @override
  String get routeLinesFooter => '從此 VPS 出發，觀察到中國大陸電信、聯通、移動的 IPv4 路徑。';

  @override
  String get routeLinesTitle => '三網回程線路';

  @override
  String get routeLoadingRecords => '正在讀取回程記錄…';

  @override
  String get routeNoRecords => '暫無回程記錄';

  @override
  String get routePartial => '部分路徑';

  @override
  String routePendingHint(String city) {
    return '正在由節點採集 $city 三網路徑，通常需要約 30 秒。已有結果會繼續保留。';
  }

  @override
  String get routeProbe => '檢測回程';

  @override
  String get routeProbing => '檢測中';

  @override
  String get routeReached => '到達目標';

  @override
  String get routeRefresh => '重新整理回程結果';

  @override
  String routeResponses(int count) {
    return '$count 個回應';
  }

  @override
  String routeRetryAfter(int seconds) {
    return '${seconds}s 後可重測';
  }

  @override
  String get routeShowHops => '檢視逐跳路徑';

  @override
  String get routeStale => '已超過 7 天';

  @override
  String get routeTitle => '三網回程';

  @override
  String get save => '儲存';

  @override
  String get search => '搜尋';

  @override
  String get securityAppLock => '應用程式鎖';

  @override
  String get securityAppLockDesc => '開啟 Komari 時需要指紋、臉孔或裝置密碼';

  @override
  String get securityEnableReason => '驗證身分以開啟應用程式鎖';

  @override
  String get securityFooter => '開啟後，最近使用的應用程式中不再顯示 Komari 的畫面。鎖定期間終端機保持連線。';

  @override
  String get securityLockAfter => '自動鎖定';

  @override
  String get securityLockImmediately => '離開後立即';

  @override
  String securityLockMinutes(int n) {
    return '離開 $n 分鐘後';
  }

  @override
  String get securityLocked => 'Komari 已鎖定';

  @override
  String get securityTitle => '安全';

  @override
  String get securityUnavailable => '這台裝置沒有設定螢幕鎖定密碼或生物辨識，無法開啟應用程式鎖';

  @override
  String get securityUnlock => '解鎖';

  @override
  String get securityUnlockReason => '解鎖 Komari';

  @override
  String get select => '選擇';

  @override
  String get selectAll => '全選';

  @override
  String get serverUnsupported => '目前主控不支援此功能';

  @override
  String get settingsAbout => '關於';

  @override
  String get settingsAppearance => '外觀';

  @override
  String get settingsColorStyle => '配色風格';

  @override
  String get settingsCredits => '致謝';

  @override
  String get settingsCreditsFooter =>
      '介面元件來自 FlClash 與 prism_ui（GPL-3.0），功能參考 Yanami。本應用程式以 GPL-3.0 開源。';

  @override
  String get settingsKomariProject => 'Komari 專案';

  @override
  String get settingsLanguage => '語言';

  @override
  String get settingsLanguageSystem => '跟隨系統';

  @override
  String get settingsLiquidGlass => '液態玻璃效果';

  @override
  String get settingsManageInstances => '管理面板';

  @override
  String get settingsNotifications => '通知';

  @override
  String get settingsNotifyAllow => '去開啟';

  @override
  String get settingsNotifyAndroidFooter =>
      '安卓版不依賴 Google 服務：背景大約每 15 分鐘檢查一次，系統可能因省電延後。若收不到通知，請在系統設定中允許本應用程式背景執行、關閉電池最佳化。';

  @override
  String get settingsNotifyBlocked => '系統禁止了本應用程式的通知，提醒不會顯示';

  @override
  String get settingsNotifyCheckNow => '立即檢查';

  @override
  String get settingsNotifyEnabled => '為此面板傳送通知';

  @override
  String get settingsNotifyExpiry => '即將到期（3 天、1 天）';

  @override
  String get settingsNotifyOffline => '節點離線 / 恢復';

  @override
  String get settingsNotifyTraffic => '流量達到 90% / 100%';

  @override
  String get settingsPanel => '面板';

  @override
  String get settingsPushIos => '推播通知';

  @override
  String get settingsPushIosFooter =>
      '離線、到期、流量等告警由面板透過 APNs 推播。需在面板「通知 → iOS 推播」中填寫 APNs 金鑰；未簽名安裝包無法接收推播。';

  @override
  String get settingsPushRegister => '註冊此裝置';

  @override
  String get settingsPushRegistered => '已註冊';

  @override
  String settingsPushResult(int ok, int failed) {
    return '已傳送 $ok 台，失敗 $failed 台';
  }

  @override
  String get settingsPushTest => '傳送測試推播';

  @override
  String get settingsPushUnavailable => '沒有取得推播權杖（未簽名安裝包或未授權通知）';

  @override
  String get settingsSeedColor => '主題色';

  @override
  String get settingsSourceCode => '原始碼';

  @override
  String get settingsStyleMonochrome => '單色';

  @override
  String get settingsStyleSoft => '柔和';

  @override
  String get settingsStyleTinted => '著色';

  @override
  String get settingsStyleVivid => '鮮豔';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsThemeLight => '淺色';

  @override
  String get settingsThemeMode => '主題模式';

  @override
  String get settingsThemeSystem => '跟隨系統';

  @override
  String get settingsVersion => '版本';

  @override
  String get showLess => '收起';

  @override
  String get showMore => '展開';

  @override
  String get showPassword => '顯示密碼';

  @override
  String get sort => '排序';

  @override
  String get sshAuthFailedHint => '使用者名稱、密碼或金鑰不對。可以用 -i 指定金鑰，或在「SSH 金鑰」頁匯入金鑰。';

  @override
  String sshCommandNotFound(String command) {
    return '$command：找不到指令，輸入 help 查看可用指令';
  }

  @override
  String get sshConnectNode => 'SSH 連線';

  @override
  String sshConnecting(String host) {
    return '正在連線 $host…';
  }

  @override
  String sshConnectionClosed(String host) {
    return '與 $host 的連線已關閉。按 ↑ Enter 可以重新連線。';
  }

  @override
  String sshConnectionLost(String host, String error) {
    return '與 $host 的連線已中斷：$error。按 ↑ Enter 可以重新連線。';
  }

  @override
  String sshCopyIdAdded(int count) {
    return '已新增 $count 把公開金鑰到伺服器。';
  }

  @override
  String get sshCopyIdAlready => '伺服器上已經有這些公開金鑰，無需新增。';

  @override
  String sshCopyIdFailed(String message) {
    return '安裝公開金鑰失敗：$message';
  }

  @override
  String sshCopyIdNext(String target) {
    return '現在可以直接 ssh $target，不用再輸入密碼。';
  }

  @override
  String get sshCopyIdNoKeys => 'App 裡還沒有金鑰：先執行 ssh-keygen 產生一把';

  @override
  String get sshCopyPublicKey => '複製公開金鑰';

  @override
  String get sshDisconnect => '中斷連線';

  @override
  String get sshEntryHint => '空白終端機，ssh 連線任意伺服器 / VPS';

  @override
  String get sshHashedHost => '（已雜湊的主機名稱）';

  @override
  String get sshHelpClear => '清除畫面';

  @override
  String get sshHelpCopyId => '把 App 裡的公開金鑰裝到伺服器上，之後免密碼登入';

  @override
  String get sshHelpExit => '關閉終端機';

  @override
  String get sshHelpHistory => '查看 / 清空指令歷史';

  @override
  String get sshHelpKeygen => '產生 Ed25519 金鑰，儲存在 App 裡';

  @override
  String get sshHelpKeygenList => '列出 App 裡的金鑰';

  @override
  String get sshHelpKeygenRemove => '刪除已知主機記錄（伺服器重灌後用）';

  @override
  String get sshHelpKeys => '快速鍵：↑↓ 歷史  Tab 補全  Ctrl+C 取消  Ctrl+L 清除畫面';

  @override
  String get sshHelpSsh => '連線伺服器；不寫使用者名稱時用 root，-i 指定 App 裡儲存的金鑰';

  @override
  String get sshHelpTitle => '可用指令：';

  @override
  String sshHostAdded(String host, String type) {
    return '已把 $host（$type）永久加入已知主機列表。';
  }

  @override
  String get sshHostConfirm => '確定要繼續連線嗎 (yes/no)? ';

  @override
  String get sshHostConfirmAgain => '請輸入 yes 或 no：';

  @override
  String sshHostFingerprint(String type, String fingerprint) {
    return '$type 金鑰指紋是 $fingerprint。';
  }

  @override
  String sshHostKeyChanged(String type, String fingerprint) {
    return '伺服器傳來的 $type 主機金鑰與上次記錄的不同：可能有人在竊聽（中間人攻擊），也可能是伺服器重灌過。\n伺服器傳來的指紋是 $fingerprint。\n為安全起見已拒絕連線。';
  }

  @override
  String sshHostKeyChangedFix(String host) {
    return '確認伺服器重灌過的話，執行 ssh-keygen -R $host 刪除舊記錄後再連線。';
  }

  @override
  String sshHostKeyRevoked(String type, String host) {
    return '$host 的 $type 主機金鑰已被撤銷，拒絕連線。';
  }

  @override
  String sshHostUnknown(String host) {
    return '無法確認主機 $host 的真實性（第一次連線）。';
  }

  @override
  String get sshKeyAdd => '新增金鑰';

  @override
  String sshKeyDeleteMessage(String name) {
    return '刪除後無法復原，只認 $name 的伺服器需要改用其他方式登入。';
  }

  @override
  String get sshKeyDeleteTitle => '刪除金鑰？';

  @override
  String get sshKeyEncrypted => '已加密';

  @override
  String sshKeyExists(String name) {
    return '已經有名為 $name 的金鑰';
  }

  @override
  String get sshKeyGenerate => '產生 Ed25519 金鑰';

  @override
  String sshKeyImportFailed(String error) {
    return '匯入失敗：$error';
  }

  @override
  String get sshKeyImportFile => '從檔案匯入';

  @override
  String sshKeyImported(String name) {
    return '已匯入金鑰 $name';
  }

  @override
  String sshKeyLoadFailed(String name) {
    return '無法讀取金鑰 $name：密碼錯誤或格式不支援';
  }

  @override
  String get sshKeyName => '名稱';

  @override
  String get sshKeyNameHint => '連線時用 ssh -i 名稱 指定';

  @override
  String get sshKeyNameInvalid => '名稱只能用字母、數字、點、底線和減號，最多 40 個字元';

  @override
  String get sshKeyNameTitle => '金鑰名稱';

  @override
  String sshKeyNotFound(String name) {
    return '警告：App 裡沒有名為 $name 的金鑰';
  }

  @override
  String get sshKeyNotPrivate => '沒有找到私鑰（應以 -----BEGIN … PRIVATE KEY----- 開頭）';

  @override
  String get sshKeyPassphrase => '密碼（只用來驗證，不會儲存）';

  @override
  String get sshKeyPassphraseTitle => '私鑰密碼';

  @override
  String get sshKeyPaste => '從剪貼簿匯入';

  @override
  String sshKeySaved(String name) {
    return '私鑰已儲存在 App 裡，名稱 $name（用 ssh -i $name 指定）';
  }

  @override
  String sshKeyStoreUnavailable(String error) {
    return '無法存取金鑰儲存區，未做任何變更：$error';
  }

  @override
  String sshKeygenNext(String name) {
    return '執行 ssh-copy-id -i $name root@伺服器IP 把公開金鑰裝到伺服器';
  }

  @override
  String get sshKeygenOnlyEd25519 => '這裡只能產生 ed25519 金鑰；RSA 等金鑰請在「SSH 金鑰」頁匯入';

  @override
  String get sshKeysLoadFailed => '無法讀取已儲存的金鑰';

  @override
  String get sshKeysLoadFailedHint => '為避免覆蓋已儲存的私鑰，讀取成功前不能新增或刪除金鑰。點按重試。';

  @override
  String get sshKeysSection => '金鑰';

  @override
  String get sshKeysSecurityNote =>
      '私鑰儲存在系統鑰匙圈裡（iOS Keychain / Android Keystore 加密），不會上傳到任何地方；登入密碼從不儲存。已知主機記錄每台伺服器的公開金鑰指紋，用來發現中間人攻擊。';

  @override
  String get sshKeysTitle => 'SSH 金鑰';

  @override
  String sshKnownHostDeleteMessage(String host) {
    return '下次連線 $host 時會重新詢問是否信任它的主機金鑰。';
  }

  @override
  String get sshKnownHostDeleteTitle => '刪除已知主機？';

  @override
  String sshKnownHostNotFound(String host) {
    return '已知主機裡沒有 $host';
  }

  @override
  String sshKnownHostRemoved(String host) {
    return '已刪除 $host 的主機金鑰記錄';
  }

  @override
  String get sshKnownHostsSection => '已知主機';

  @override
  String get sshLeaveMessage => '離開頁面會中斷與伺服器的連線。伺服器上用 tmux 執行的程式不受影響。';

  @override
  String get sshLeaveTitle => '中斷 SSH 連線？';

  @override
  String get sshNoKeys => '還沒有金鑰';

  @override
  String get sshNoKeysHint => '產生或匯入私鑰後可以免密碼登入；沒有金鑰也能用密碼登入';

  @override
  String get sshNoKnownHosts => '還沒有確認過的伺服器';

  @override
  String get sshNoRecent => '還沒有連線記錄';

  @override
  String sshPassphrasePrompt(String name) {
    return '輸入金鑰 $name 的密碼（留空跳過）：';
  }

  @override
  String sshPublicKeyHint(String name) {
    return '把公開金鑰加到伺服器的 ~/.ssh/authorized_keys，或在 SSH 終端機執行 ssh-copy-id -i $name root@伺服器IP。';
  }

  @override
  String get sshPublicKeyLabel => '公開金鑰：';

  @override
  String get sshRecent => '最近連線';

  @override
  String sshStatusConnecting(String target) {
    return '正在連線 $target';
  }

  @override
  String get sshStatusLocal => '本機';

  @override
  String get sshTitle => 'SSH 終端機';

  @override
  String get sshTmuxNeedsConnection => '連上伺服器後可用';

  @override
  String get sshWelcomeHint => '輸入 ssh root@伺服器IP 連線伺服器，help 查看全部指令';

  @override
  String get sshWelcomeTitle => 'Komari SSH 終端機';

  @override
  String staleOffline(String ago) {
    return '連不上面板，顯示的是 $ago前的資料';
  }

  @override
  String get staleRelogin => '重新登入';

  @override
  String get staleSessionLost => '面板已將此登入登出，資料不再更新';

  @override
  String get stepUpHint => '輸入 6 位數驗證碼，驗證後 5 分鐘內不再詢問';

  @override
  String get stepUpInvalid => '驗證碼錯誤，請重新輸入';

  @override
  String get stepUpTitle => '需要兩步驟驗證';

  @override
  String get submit => '送出';

  @override
  String get switchInstance => '切換面板';

  @override
  String get terminalAdminRequired => '終端機需要管理員帳號或帶終端機權限的 API Key';

  @override
  String get terminalAgentRejected => '被控端離線或拒絕了終端機請求';

  @override
  String get terminalConnect => '連線';

  @override
  String get terminalConnectingHint => '正在連線…';

  @override
  String get terminalConnectionLost => '連線已中斷';

  @override
  String get terminalDetach => '中斷並保留工作階段';

  @override
  String get terminalEndConfirmMessage =>
      '遠端 Shell 會被關閉，工作階段無法再恢復。關閉終端機頁面同樣會結束工作階段；想稍後繼續，請使用「中斷並保留工作階段」。';

  @override
  String get terminalEndConfirmTitle => '結束終端機工作階段？';

  @override
  String get terminalEndOldAndNew => '結束舊工作階段並建立新的';

  @override
  String get terminalEndSession => '結束工作階段';

  @override
  String get terminalExport => '匯出輸出';

  @override
  String get terminalExportEmpty => '沒有可匯出的內容';

  @override
  String terminalExportSaved(String path) {
    return '已儲存到 $path';
  }

  @override
  String get terminalExportTitle => '匯出終端機輸出';

  @override
  String get terminalFontDecrease => '縮小字體';

  @override
  String get terminalFontIncrease => '放大字體';

  @override
  String get terminalFontReset => '恢復預設字體大小';

  @override
  String get terminalFontSize => '字體大小';

  @override
  String terminalFontSizeValue(int size) {
    return '字體大小 $size';
  }

  @override
  String get terminalForbidden => '沒有終端機權限';

  @override
  String get terminalKeepAliveChannel => '終端機工作階段';

  @override
  String get terminalKeepAliveTitle => '終端機在背景保持連線';

  @override
  String get terminalKeptOnServer => '連線已關閉，工作階段仍保留在主控';

  @override
  String get terminalKeyAlt => 'Alt（黏滯）';

  @override
  String get terminalKeyCtrl => 'Ctrl（黏滯）';

  @override
  String get terminalKeyDown => '下方向鍵';

  @override
  String get terminalKeyLeft => '左方向鍵';

  @override
  String get terminalKeyNewline => '換行';

  @override
  String get terminalKeyRight => '右方向鍵';

  @override
  String get terminalKeyTmuxPrefix => 'tmux 前綴鍵';

  @override
  String get terminalKeyUp => '上方向鍵';

  @override
  String get terminalManageSnippets => '管理命令片段';

  @override
  String terminalNetworkError(String message) {
    return '網路錯誤：$message';
  }

  @override
  String get terminalNewSession => '新增工作階段';

  @override
  String get terminalNoSnippets => '還沒有儲存的命令';

  @override
  String get terminalNodeNotFound => '節點不存在';

  @override
  String terminalPasteMessage(int n) {
    return '將貼上 $n 行，每一行都可能被當作指令立即執行。';
  }

  @override
  String get terminalPasteTitle => '貼上多行文字？';

  @override
  String get terminalReconnect => '重新連線';

  @override
  String terminalReconnectingHint(int attempt) {
    return '連線中斷，正在重新連線（第 $attempt 次）…';
  }

  @override
  String terminalRecoverableManyOffline(int count) {
    return '該節點有 $count 個中斷的終端機工作階段仍在主控保留，可以恢復最近的一個繼續使用（被控端暫時離線）。';
  }

  @override
  String terminalRecoverableManyOnline(int count) {
    return '該節點有 $count 個中斷的終端機工作階段仍在主控保留，可以恢復最近的一個繼續使用（被控端線上）。';
  }

  @override
  String get terminalRecoverableOneOffline =>
      '該節點有一個中斷的終端機工作階段仍在主控保留，可以恢復繼續使用（被控端暫時離線）。';

  @override
  String get terminalRecoverableOneOnline =>
      '該節點有一個中斷的終端機工作階段仍在主控保留，可以恢復繼續使用（被控端線上）。';

  @override
  String get terminalRecoverableTitle => '發現可恢復的工作階段';

  @override
  String get terminalResume => '恢復工作階段';

  @override
  String get terminalSearch => '搜尋';

  @override
  String get terminalSearchHint => '在輸出中搜尋';

  @override
  String get terminalSearchMatchCase => '區分大小寫';

  @override
  String get terminalSearchNext => '下一個';

  @override
  String get terminalSearchNoMatch => '無結果';

  @override
  String get terminalSearchPrevious => '上一個';

  @override
  String get terminalSessionEnded => '工作階段已結束';

  @override
  String get terminalSessionExpired => '工作階段已過期或已在其他裝置開啟';

  @override
  String get terminalSnippetCommand => '命令';

  @override
  String get terminalSnippetCommandRequired => '命令不能為空';

  @override
  String terminalSnippetDeleteMessage(String name) {
    return '刪除命令片段「$name」？';
  }

  @override
  String get terminalSnippetEdit => '編輯命令';

  @override
  String get terminalSnippetName => '名稱';

  @override
  String get terminalSnippetNameHint => '選填';

  @override
  String get terminalSnippetNew => '新增命令';

  @override
  String get terminalSnippets => '命令片段';

  @override
  String get terminalSnippetsFooter => '點一下即可執行。執行時會在命令結尾自動送出 Return。';

  @override
  String get terminalStatusConnected => '已連線';

  @override
  String get terminalStatusConnecting => '連線中';

  @override
  String get terminalStatusDisconnected => '已中斷連線';

  @override
  String get terminalStatusEnded => '已結束';

  @override
  String get terminalStatusFailed => '連線失敗';

  @override
  String get terminalStatusReconnecting => '重新連線中';

  @override
  String get terminalStatusWaiting => '等待被控端';

  @override
  String get terminalTimeout => '連線逾時';

  @override
  String get terminalTitle => '終端機';

  @override
  String get terminalToggleKeyboard => '顯示或隱藏鍵盤';

  @override
  String get terminalTooManyTwoFactor => '兩步驟驗證失敗次數過多，請稍後再試';

  @override
  String get terminalTwoFactorFormat => '請輸入 6 位數字驗證碼';

  @override
  String get terminalTwoFactorInvalid => '驗證碼無效或已過期，請重新輸入';

  @override
  String get terminalTwoFactorMessage => '開啟新的終端機工作階段需要輸入兩步驟驗證碼';

  @override
  String get terminalTwoFactorNeeded => '需要兩步驟驗證碼才能開啟新的終端機工作階段';

  @override
  String get terminalTwoFactorPlaceholder => '6 位數驗證碼';

  @override
  String get terminalTwoFactorTitle => '需要兩步驟驗證';

  @override
  String get terminalUnauthorized => '登入已失效，請重新登入';

  @override
  String get terminalWaitingAgentHint => '等待被控端連線…';

  @override
  String get tmuxAttachSession => '接入此工作階段';

  @override
  String get tmuxAttachedElsewhere => '有其他終端機接入';

  @override
  String get tmuxClosePane => '關閉窗格';

  @override
  String tmuxClosePaneMessage(String command) {
    return '這個窗格裡執行的 $command 會被關閉。';
  }

  @override
  String get tmuxCloseWindow => '關閉視窗';

  @override
  String tmuxCloseWindowMessage(String name) {
    return '視窗 $name 和裡面執行的程式會被關閉。';
  }

  @override
  String get tmuxCurrent => '目前';

  @override
  String get tmuxCurrentWindow => '目前視窗';

  @override
  String get tmuxDetach => '分離（在背景繼續執行）';

  @override
  String get tmuxKillSession => '結束工作階段';

  @override
  String tmuxKillSessionMessage(String name, int windows) {
    return '工作階段 $name 的 $windows 個視窗和裡面執行的程式都會被關閉。';
  }

  @override
  String get tmuxLayout => '換版面';

  @override
  String get tmuxLegacyAgent =>
      '這個節點的被控端版本較舊，識別不了伺服器上的 tmux。升級被控端後會自動顯示工作階段、視窗和窗格；在此之前，下面的操作透過前綴鍵傳送。';

  @override
  String get tmuxLegacySsh => '這台伺服器不允許在同一條連線上再開通道，識別不了它的 tmux；下面的操作透過前綴鍵傳送。';

  @override
  String get tmuxLegacyTitle => '無法自動識別 tmux';

  @override
  String get tmuxMenu => 'tmux';

  @override
  String get tmuxMouse => '開啟觸控操作';

  @override
  String get tmuxMouseHint => '點按切換窗格和視窗，滑動捲動內容';

  @override
  String get tmuxMouseToggle => '觸控操作';

  @override
  String get tmuxNameInvalid => '名稱不能為空，也不能以 - 開頭';

  @override
  String get tmuxNewSession => '新增工作階段';

  @override
  String get tmuxNewWindow => '新增視窗';

  @override
  String get tmuxNextPane => '切換窗格';

  @override
  String get tmuxNextWindow => '下一個視窗';

  @override
  String get tmuxNoSessions => '沒有正在執行的工作階段';

  @override
  String get tmuxNoSessionsHint => '在 tmux 工作階段裡執行的程式，斷線後仍在伺服器上繼續執行，下次連上可以接著用';

  @override
  String tmuxNotAtShell(String process) {
    return '目前前景是 $process，請先回到 Shell 再啟動 tmux';
  }

  @override
  String get tmuxNotAtShellUnknown => '終端機裡正在執行全螢幕程式，請先回到 Shell 再接入 tmux';

  @override
  String get tmuxNotInstalled => '伺服器上沒有安裝 tmux';

  @override
  String get tmuxNotInstalledHint =>
      '裝好以後這裡會自動識別。Debian / Ubuntu：apt install tmux；CentOS / Rocky：dnf install tmux；Alpine：apk add tmux';

  @override
  String get tmuxOptions => '選項';

  @override
  String get tmuxPane => '窗格';

  @override
  String tmuxPaneCount(int count) {
    return '$count 個窗格';
  }

  @override
  String get tmuxPaneMapHint => '點按窗格切換焦點，按鈕作用於醒目提示的窗格';

  @override
  String get tmuxPrefix => '前綴鍵';

  @override
  String get tmuxPrevWindow => '上一個視窗';

  @override
  String get tmuxRenameSession => '重新命名工作階段';

  @override
  String get tmuxRenameWindow => '重新命名視窗';

  @override
  String get tmuxScroll => '捲動檢視（q 離開）';

  @override
  String get tmuxScrollEnter => '捲動檢視';

  @override
  String get tmuxScrollExit => '離開捲動';

  @override
  String get tmuxSession => '工作階段';

  @override
  String get tmuxSessionCurrent => '目前工作階段';

  @override
  String get tmuxSessionName => '工作階段名稱';

  @override
  String get tmuxSessionNameHint =>
      '已有同名工作階段時直接接入；斷線後 Codex、Claude Code 等仍在伺服器上執行';

  @override
  String get tmuxSessionNameInvalid => '只能用字母、數字、- 和 _';

  @override
  String get tmuxSplitDown => '上下分割';

  @override
  String get tmuxSplitRight => '左右分割';

  @override
  String get tmuxStart => '新建或接入工作階段…';

  @override
  String get tmuxStartTitle => 'tmux 工作階段';

  @override
  String tmuxStripAttach(String name) {
    return '接入 $name';
  }

  @override
  String get tmuxStripHide => '收合';

  @override
  String get tmuxSwitchSession => '工作階段與視窗列表';

  @override
  String get tmuxSwitchSession2 => '切換到此工作階段';

  @override
  String get tmuxTimeout => '伺服器上的 tmux 沒有回應';

  @override
  String get tmuxUnavailable => '連線已中斷，tmux 操作沒有執行';

  @override
  String get tmuxWindow => '視窗';

  @override
  String get tmuxWindowName => '視窗名稱';

  @override
  String get tmuxZoomIn => '放大';

  @override
  String get tmuxZoomOut => '還原';

  @override
  String get tmuxZoomPane => '放大 / 還原窗格';

  @override
  String tmuxZoomedHint(int count) {
    return '窗格已放大，另有 $count 個窗格被遮住';
  }

  @override
  String get trafficActualDown => '實際下載';

  @override
  String get trafficActualTotal => '實際總流量';

  @override
  String get trafficActualUp => '實際上傳';

  @override
  String get trafficAdminOnly => '流量管理需要管理員權限。';

  @override
  String get trafficAgentModeHint => '目前為跟隨被控端模式，切換並儲存為伺服器端統計週期後即可校準或重設。';

  @override
  String get trafficAgentMonthRotateWarning =>
      '檢測到該節點被控端仍開啟了 --month-rotate，建議關閉以免與伺服器端統計週期衝突。';

  @override
  String get trafficAnchorDate => '起始日期';

  @override
  String get trafficApplyCalibration => '套用校準';

  @override
  String trafficAutofillHint(int day) {
    return '已檢測到被控端 --month-rotate（每月 $day 日），已自動填入對應日期。';
  }

  @override
  String get trafficCalByDeltas => '按差值增減';

  @override
  String get trafficCalByTargets => '按實際用量';

  @override
  String get trafficCalByTotal => '按總流量';

  @override
  String get trafficCalibrate => '流量校準';

  @override
  String trafficCalibrateFailed(String error) {
    return '流量校準失敗：$error';
  }

  @override
  String get trafficCalibrated => '流量校準已生效';

  @override
  String get trafficCalibratedBadge => '已校準';

  @override
  String get trafficCalibrationAndReset => '校準與重設';

  @override
  String get trafficCalibrationCleared => '已清除校準偏移';

  @override
  String trafficCalibrationPreview(
    String up,
    String offsetUp,
    String down,
    String offsetDown,
  ) {
    return '校準後：上傳 $up（偏移 $offsetUp）· 下載 $down（偏移 $offsetDown）';
  }

  @override
  String get trafficClearCalibration => '清除校準';

  @override
  String get trafficClearCalibrationMessage => '用量將恢復為伺服器端實際統計的累計值。';

  @override
  String get trafficConfigSaved => '流量設定已儲存';

  @override
  String get trafficConfirmReset => '確認重設';

  @override
  String get trafficCurrentUsage => '當期用量';

  @override
  String get trafficCycleAndLimit => '週期與限額';

  @override
  String get trafficCyclePeriod => '統計週期';

  @override
  String get trafficCycleReset => '當期流量已重設';

  @override
  String get trafficCycleTotal => '當期總計';

  @override
  String get trafficDailyFooter => '按本機日期彙總歷史指標中的上傳 / 下載增量，僅供參考，以當期用量為準。';

  @override
  String get trafficDailyTitle => '每日流量';

  @override
  String trafficDayOfMonth(int day) {
    return '$day 日';
  }

  @override
  String trafficDaysCount(int days) {
    return '$days 天';
  }

  @override
  String get trafficDeltaDown => '下載增減';

  @override
  String get trafficDeltaUp => '上傳增減';

  @override
  String get trafficEditConfig => '編輯週期與限額';

  @override
  String get trafficFillAtLeastOne => '請至少填寫一項';

  @override
  String get trafficFillBilling => '填入帳單週期';

  @override
  String trafficFillBillingFooter(int days) {
    return '按節點的計費週期（$days 天）與到期日設定為固定天數週期。';
  }

  @override
  String get trafficFollowAgent => '跟隨被控端回報';

  @override
  String get trafficFollowGlobal => '跟隨全域設定';

  @override
  String trafficIncludesOffset(String offset) {
    return '含校準 $offset';
  }

  @override
  String get trafficIntervalDays => '週期天數';

  @override
  String get trafficInvalidAnchor => '起始日期無效';

  @override
  String get trafficInvalidBytes => '無法解析該數值，支援如 100 GB / 512 MiB / 2T（最大 PB）';

  @override
  String get trafficInvalidDown => '下載數值無效';

  @override
  String get trafficInvalidIntervalDays => '週期天數須為 1~36500 的整數';

  @override
  String get trafficInvalidResetDay => '每月重設日須為 1~31 的整數';

  @override
  String get trafficInvalidTimezone => '時區無效，請填寫 IANA 時區，如 Asia/Shanghai';

  @override
  String get trafficInvalidTotal => '實際總流量無效';

  @override
  String get trafficInvalidUp => '上傳數值無效';

  @override
  String get trafficLast30Days => '近 30 天合計';

  @override
  String get trafficLastCalibrated => '最近校準';

  @override
  String get trafficLimit => '流量上限';

  @override
  String get trafficLimitDown => '僅下載';

  @override
  String get trafficLimitFooter => '支援如 100 GB / 512 MiB / 2T（最大 PB），0 B 表示不限。';

  @override
  String get trafficLimitMax => '取最大';

  @override
  String get trafficLimitMin => '取最小';

  @override
  String get trafficLimitSum => '總和';

  @override
  String get trafficLimitType => '計算方式';

  @override
  String get trafficLimitUp => '僅上傳';

  @override
  String trafficLoadFailed(String error) {
    return '載入流量資料失敗：$error';
  }

  @override
  String get trafficMode => '統計方式';

  @override
  String get trafficModeAgent => '跟隨被控端（預設）';

  @override
  String get trafficModeFixedDays => '按固定天數';

  @override
  String get trafficModeManual => '手動重設';

  @override
  String get trafficModeMonthly => '按月重設';

  @override
  String get trafficMonthlyFooter => '設為 29~31 日時，小月自動對齊當月最後一天。';

  @override
  String get trafficNoAutoReset => '不自動重設';

  @override
  String get trafficNoBillingCycle => '該節點未設定帳單週期';

  @override
  String get trafficNoteHint => '備註（選填，如：對齊商家後台）';

  @override
  String trafficPreserveUsage(String up, String down) {
    return '保留目前用量作為初始偏移（上傳 $up / 下載 $down）';
  }

  @override
  String get trafficQuota => '限額';

  @override
  String get trafficQuotaProgress => '配額進度';

  @override
  String trafficRemainingDays(int days, int hours) {
    return '剩餘 $days 天 $hours 小時';
  }

  @override
  String trafficRemainingHours(int hours, int minutes) {
    return '剩餘 $hours 小時 $minutes 分鐘';
  }

  @override
  String get trafficResetCycle => '重設當期流量';

  @override
  String get trafficResetCycleMessage => '將清除目前週期已統計的流量和校準值，此操作無法復原。';

  @override
  String get trafficResetDay => '每月重設日';

  @override
  String trafficResetFailed(String error) {
    return '重設當期流量失敗：$error';
  }

  @override
  String get trafficSaveConfig => '儲存設定';

  @override
  String trafficSaveFailed(String error) {
    return '儲存流量設定失敗：$error';
  }

  @override
  String get trafficSuppressAlert => '本次校準不觸發流量警報';

  @override
  String get trafficTimezone => '時區';

  @override
  String get trafficTimezoneHint => '留空跟隨全域設定';

  @override
  String get trafficTitle => '流量管理';

  @override
  String get trafficUnlimited => '不限';

  @override
  String get trafficWaitingBaseline => '等待節點首次回報，已儲存的校準值會立即生效';

  @override
  String get trafficWaitingReset => '等待週期重設';

  @override
  String get twoFactorRequired => '需要兩步驟驗證碼';

  @override
  String get updateAuto => '自動檢查更新';

  @override
  String get updateAutoDesc => '啟動時檢查 GitHub 上的新版本，每 12 小時最多一次';

  @override
  String updateAvailableTitle(String version) {
    return '發現新版本 $version';
  }

  @override
  String get updateCheck => '檢查更新';

  @override
  String get updateDownload => '下載';

  @override
  String updateFailed(String error) {
    return '檢查更新失敗：$error';
  }

  @override
  String get updateLater => '以後再說';

  @override
  String updateLatest(String version) {
    return '已是最新版本（$version）';
  }

  @override
  String get updateSkip => '略過此版本';

  @override
  String get upload => '上傳';

  @override
  String get welcomeSubtitle => '新增你的 Komari 面板位址開始監控伺服器。';

  @override
  String get welcomeTitle => '歡迎使用 Komari';
}
