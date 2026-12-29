// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get add => 'Add';

  @override
  String get addInstance => 'Add panel';

  @override
  String agoHours(int n) {
    return '$n h';
  }

  @override
  String agoMinutes(int n) {
    return '$n min';
  }

  @override
  String agoSeconds(int n) {
    return '${n}s';
  }

  @override
  String get alertChannel => 'Node alerts';

  @override
  String get alertChannelDescription => 'Offline, expiry and traffic alerts';

  @override
  String alertExpiry(String node, int days) {
    return '$node expires within $days days';
  }

  @override
  String alertOffline(String node) {
    return '$node is offline';
  }

  @override
  String alertOnline(String node) {
    return '$node is back online';
  }

  @override
  String alertTraffic(String node, int percent) {
    return '$node has used $percent% of its traffic';
  }

  @override
  String get appName => 'Komari';

  @override
  String get authApiKey => 'API key';

  @override
  String get authGuest => 'Guest';

  @override
  String get authMode => 'Sign-in method';

  @override
  String get authPassword => 'Password';

  @override
  String get autostartHint =>
      'Xiaomi, Huawei, OPPO, vivo and similar systems also need Komari allowed to auto-start and run in the background';

  @override
  String get autostartTitle => 'Auto-start and background';

  @override
  String get back => 'Back';

  @override
  String get batchActions => 'Actions';

  @override
  String get batchAlertsOff => 'Offline alerts off';

  @override
  String get batchAlertsOn => 'Offline alerts on';

  @override
  String batchDone(int n) {
    return 'Updated $n nodes';
  }

  @override
  String batchFailed(int failed, int total, String error) {
    return '$failed of $total failed: $error';
  }

  @override
  String get batchFooter => 'Tick nodes, then pick an action at the top right.';

  @override
  String get batchGroupHint => 'Leave empty to ungroup';

  @override
  String get batchHiddenMark => 'Hidden';

  @override
  String get batchHide => 'Hide';

  @override
  String get batchNothingToUpgrade =>
      'None of the selected agents can be upgraded remotely';

  @override
  String get batchSelectAll => 'Select all';

  @override
  String get batchSelectNone => 'Select none';

  @override
  String batchSelected(int n) {
    return '$n selected';
  }

  @override
  String get batchSetGroup => 'Set group';

  @override
  String get batchShow => 'Show';

  @override
  String get batchTitle => 'Batch actions';

  @override
  String batchUpgradeMessage(int n, int skipped) {
    return 'Send the upgrade to $n nodes? The other $skipped are current, offline or too old, and are skipped.';
  }

  @override
  String get batteryAllowed => 'Allowed, not limited by battery optimization';

  @override
  String get batteryPromptAction => 'Allow';

  @override
  String get batteryPromptMessage =>
      'Alerts come from a background check every 15 minutes. Battery optimization can delay or stop it, so alerts arrive late or not at all.';

  @override
  String get batteryPromptTitle => 'Allow background running?';

  @override
  String get batteryRestricted =>
      'Limited by battery optimization: alerts may come late or not at all. Tap to allow';

  @override
  String get batteryTitle => 'Background running';

  @override
  String get cancel => 'Cancel';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get close => 'Close';

  @override
  String get confirmDelete => 'Confirm delete';

  @override
  String get connect => 'Connect';

  @override
  String get copied => 'Copied';

  @override
  String get copy => 'Copy';

  @override
  String get currentInstance => 'Current';

  @override
  String get cut => 'Cut';

  @override
  String dashAddCard(String name) {
    return 'Add $name';
  }

  @override
  String get dashAddableSection => 'Add cards';

  @override
  String get dashAllOnline => 'All online';

  @override
  String get dashCardCost => 'Cost';

  @override
  String get dashCardCostDesc =>
      'Monthly and yearly totals per currency, and nodes due within 30 days';

  @override
  String get dashCardExpiring => 'Expiring soon';

  @override
  String get dashCardExpiringDesc => 'Nodes that expire within 30 days';

  @override
  String get dashCardGroups => 'Groups';

  @override
  String get dashCardOffline => 'Offline nodes';

  @override
  String get dashCardOnline => 'Online status';

  @override
  String get dashCardOnlineDesc => 'Nodes online and offline';

  @override
  String get dashCardPing => 'Ping overview';

  @override
  String get dashCardPingDesc =>
      'Average latency and loss of each node over the last hour, worst first';

  @override
  String get dashCardRegions => 'Regions';

  @override
  String get dashCardResources => 'Average usage';

  @override
  String get dashCardResourcesDesc =>
      'Average CPU, memory and disk of online nodes';

  @override
  String get dashCardSpeed => 'Live speed';

  @override
  String get dashCardSpeedDesc => 'Total upload and download of all nodes';

  @override
  String get dashCardTopCpu => 'Busiest nodes';

  @override
  String get dashCardTopCpuDesc => 'Nodes with the highest CPU usage';

  @override
  String get dashCardTraffic => 'Total traffic';

  @override
  String get dashCardTrafficAlert => 'Traffic alerts';

  @override
  String get dashCardTrafficAlertDesc => 'Nodes that used 80% of their traffic';

  @override
  String get dashCardTrafficDesc => 'Uploaded and downloaded by all nodes';

  @override
  String get dashCardUptime => 'Uptime';

  @override
  String get dashCardUptimeDesc =>
      'Nodes restarted within 24 hours, and the longest running one';

  @override
  String dashCostDue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nodes due within 30 days',
      one: '1 node due within 30 days',
    );
    return '$_temp0';
  }

  @override
  String get dashCostNone => 'No node has a price set';

  @override
  String dashCostPerMonth(String amount) {
    return '$amount/mo';
  }

  @override
  String dashCostPerYear(String amount) {
    return '$amount/yr';
  }

  @override
  String get dashCpu => 'CPU';

  @override
  String dashDays(int days) {
    return '$days d';
  }

  @override
  String get dashDisk => 'Disk';

  @override
  String get dashDone => 'Done';

  @override
  String get dashEditCards => 'Edit cards';

  @override
  String get dashLongestUptime => 'Longest uptime';

  @override
  String get dashManagePanels => 'Manage panels';

  @override
  String get dashMemory => 'Memory';

  @override
  String dashMore(int count) {
    return '$count more';
  }

  @override
  String get dashNoExpiring => 'Nothing expires within 30 days';

  @override
  String get dashNoNodes => 'No nodes';

  @override
  String get dashNoOnline => 'No node is online';

  @override
  String get dashNoPing => 'No ping data yet';

  @override
  String get dashNoReboots => 'No node restarted in the last 24 hours';

  @override
  String get dashNoTrafficAlert => 'No node is above 80% of its quota';

  @override
  String dashNodesCount(int count) {
    return '$count servers';
  }

  @override
  String dashOfflineCount(int count) {
    return '$count offline';
  }

  @override
  String dashPeak(String value) {
    return 'Peak $value';
  }

  @override
  String dashPingLoss(String value) {
    return '$value loss';
  }

  @override
  String dashRebootedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nodes restarted within 24 hours',
      one: '1 node restarted within 24 hours',
    );
    return '$_temp0';
  }

  @override
  String dashRemoveCard(String name) {
    return 'Remove $name';
  }

  @override
  String get dashResetLayout => 'Reset layout';

  @override
  String dashResizeCard(String name) {
    return 'Resize $name';
  }

  @override
  String get dashTotalDown => 'Total download';

  @override
  String get dashTotalUp => 'Total upload';

  @override
  String get dashUngrouped => 'Ungrouped';

  @override
  String get dashUnknownRegion => 'Unknown';

  @override
  String daysLeft(int days) {
    return 'Expires in $days d';
  }

  @override
  String get delete => 'Delete';

  @override
  String deleteInstanceMessage(String name) {
    return 'Delete panel \"$name\"? Saved credentials are removed too.';
  }

  @override
  String get detailAgent => 'Agent';

  @override
  String get detailAggregation => 'Aggregation';

  @override
  String get detailArch => 'Architecture';

  @override
  String get detailAutoRenewal => 'Auto-renew';

  @override
  String get detailAvg => 'Avg';

  @override
  String get detailBillingCycle => 'Billing cycle';

  @override
  String get detailChartConnections => 'Connections history';

  @override
  String get detailChartCpu => 'CPU history';

  @override
  String get detailChartDisk => 'Disk history';

  @override
  String get detailChartGpu => 'GPU history';

  @override
  String get detailChartGpuMemory => 'GPU memory history';

  @override
  String get detailChartLoad => 'Load history';

  @override
  String get detailChartMemory => 'Memory history';

  @override
  String get detailChartNetwork => 'Network history';

  @override
  String get detailChartPing => 'Latency';

  @override
  String get detailChartPingDesc => 'Latency of each ping task';

  @override
  String get detailChartProcesses => 'Processes history';

  @override
  String get detailChartTemperature => 'Temperature history';

  @override
  String get detailConnections => 'Connections';

  @override
  String detailCores(int count) {
    return '$count cores';
  }

  @override
  String get detailCpu => 'CPU';

  @override
  String get detailCycleAnnually => 'Annually (365 days)';

  @override
  String get detailCycleBiennially => 'Biennially (730 days)';

  @override
  String detailCycleDays(int days) {
    return '$days days';
  }

  @override
  String get detailCycleMonthly => 'Monthly (30 days)';

  @override
  String get detailCycleOneTime => 'One-time';

  @override
  String get detailCycleQuarterly => 'Quarterly (92 days)';

  @override
  String get detailCycleQuinquennially => 'Every 5 years (1825 days)';

  @override
  String get detailCycleSemiannually => 'Semiannually (184 days)';

  @override
  String get detailCycleTriennially => 'Triennially (1095 days)';

  @override
  String get detailDisk => 'Disk';

  @override
  String get detailExpires => 'Expires';

  @override
  String get detailFiles => 'Files';

  @override
  String get detailFree => 'Free';

  @override
  String get detailGpu => 'GPU';

  @override
  String get detailGroup => 'Group';

  @override
  String get detailKernel => 'Kernel';

  @override
  String get detailLastReport => 'Last report';

  @override
  String get detailLatest => 'Latest';

  @override
  String get detailLiveCard => 'Live data';

  @override
  String get detailLiveCardDesc =>
      'Load, processes, connections, temperature, uptime and traffic';

  @override
  String get detailLoad => 'Load';

  @override
  String get detailLoss => 'Loss';

  @override
  String get detailMax => 'Max';

  @override
  String get detailMemory => 'Memory';

  @override
  String get detailMin => 'Min';

  @override
  String get detailNoData => 'No data';

  @override
  String get detailNotFound => 'Node not found';

  @override
  String get detailNote => 'Note';

  @override
  String get detailOs => 'OS';

  @override
  String get detailPingStats => 'Latency stats';

  @override
  String get detailPrice => 'Price';

  @override
  String get detailPrivateNote => 'Private note';

  @override
  String get detailProcesses => 'Processes';

  @override
  String get detailQuota => 'Traffic quota';

  @override
  String get detailRange10m => '10m';

  @override
  String get detailRange1h => '1h';

  @override
  String get detailRange24h => '24h';

  @override
  String get detailRange30d => '30d';

  @override
  String get detailRange6h => '6h';

  @override
  String get detailRange7d => '7d';

  @override
  String get detailRangeApply => 'Apply';

  @override
  String get detailRangeCustom => 'Custom range';

  @override
  String get detailRangeEnd => 'End';

  @override
  String get detailRangeInvalid => 'The end must be after the start';

  @override
  String get detailRangeOutside => 'The panel keeps no history for this range';

  @override
  String detailRangeRetention(int days) {
    return 'The panel keeps the last $days days; anything earlier is cut off';
  }

  @override
  String get detailRangeStart => 'Start';

  @override
  String get detailRangeTimeInvalid => 'Enter times as HH:mm';

  @override
  String get detailReturnRoute => 'Return routes';

  @override
  String get detailSpeedCard => 'Live speed';

  @override
  String get detailSpeedCardDesc =>
      'Upload and download over the last two minutes';

  @override
  String get detailSwap => 'Swap';

  @override
  String get detailSystemInfo => 'System info';

  @override
  String get detailTags => 'Tags';

  @override
  String get detailTarget => 'Target';

  @override
  String get detailTemperature => 'Temperature';

  @override
  String get detailTemperatureSystem => 'System';

  @override
  String get detailTerminal => 'Terminal';

  @override
  String get detailTotalDown => 'Total download';

  @override
  String get detailTotalUp => 'Total upload';

  @override
  String get detailTraffic => 'Traffic';

  @override
  String get detailUptime => 'Uptime';

  @override
  String get detailUsageCard => 'Usage';

  @override
  String get detailUsageCardDesc => 'CPU, memory, disk and swap in use';

  @override
  String get detailVirtualization => 'Virtualization';

  @override
  String get dialog => 'Dialog';

  @override
  String get download => 'Download';

  @override
  String get edit => 'Edit';

  @override
  String get editInstance => 'Edit panel';

  @override
  String get errorTitle => 'Something went wrong';

  @override
  String get execAdminOnly => 'Batch commands require an admin account';

  @override
  String get execAllGroups => 'All';

  @override
  String get execClearHistory => 'Clear history';

  @override
  String get execCommand => 'Command';

  @override
  String get execCommandHint => 'Enter a command to run, e.g. uptime';

  @override
  String get execCopyOutput => 'Copy output';

  @override
  String get execDeselectAll => 'Deselect all';

  @override
  String execExitCode(int code) {
    return 'Exit code $code';
  }

  @override
  String get execFailed => 'Execution failed';

  @override
  String get execFooter =>
      'Linux and macOS run commands with sh; Windows uses PowerShell. Nodes that don\'t respond before the timeout are marked as timed out.';

  @override
  String get execGroup => 'Group';

  @override
  String get execHistory => 'Command history';

  @override
  String execMinutes(int count) {
    return '$count min';
  }

  @override
  String get execMissingTaskId => 'The panel didn\'t return a task ID';

  @override
  String get execNoHistory => 'No command history';

  @override
  String get execNoMatchingNodes => 'No matching nodes';

  @override
  String get execNoNodes => 'No nodes';

  @override
  String get execNoOutput => '(No output)';

  @override
  String get execOnlineOnly => 'Online nodes only';

  @override
  String get execOutputTruncated =>
      '…(Output truncated. Copy to get the full output.)';

  @override
  String execResultsTitle(int done, int total) {
    return 'Results ($done/$total)';
  }

  @override
  String get execRun => 'Run';

  @override
  String get execRunning => 'Running…';

  @override
  String execSeconds(int count) {
    return '$count sec';
  }

  @override
  String get execSelectOnline => 'Select online';

  @override
  String get execStatusFailed => 'Failed';

  @override
  String get execStatusRunning => 'Running';

  @override
  String get execStatusStopped => 'Incomplete';

  @override
  String get execStatusTimedOut => 'Timed out';

  @override
  String get execStopWaiting => 'Stop waiting';

  @override
  String get execStoppedWaiting => 'Stopped waiting';

  @override
  String execTargetNodes(int count) {
    return 'Target nodes ($count selected)';
  }

  @override
  String execTaskId(String id) {
    return 'Task ID: $id';
  }

  @override
  String get execTasksCommand => 'Command';

  @override
  String get execTasksEmpty => 'The panel has no commands on record';

  @override
  String execTasksExit(int code) {
    return 'Exit $code';
  }

  @override
  String execTasksLimit(int n) {
    return 'Showing the latest $n';
  }

  @override
  String get execTasksNoResult => 'No result (not run or timed out)';

  @override
  String get execTasksReuse => 'Run again';

  @override
  String execTasksSummary(int total, int ok, int failed) {
    return '$total nodes · $ok ok · $failed failed';
  }

  @override
  String get execTasksTitle => 'Panel command history';

  @override
  String get execTimedOutNoResult => 'Timed out without a result';

  @override
  String get execTimeout => 'Timeout';

  @override
  String get execTitle => 'Batch commands';

  @override
  String get execTwoFactorHint => '6-digit code';

  @override
  String get execTwoFactorInvalid => 'Incorrect code. Please try again.';

  @override
  String get execTwoFactorTitle =>
      'Remote execution is a sensitive operation. Enter your 2FA code.';

  @override
  String get execWaitingOutput => 'Waiting for output…';

  @override
  String get expired => 'Expired';

  @override
  String get fieldApiKey => 'API key';

  @override
  String get fieldName => 'Name';

  @override
  String get fieldNameHint => 'Optional, defaults to site name';

  @override
  String get fieldOtp => '2FA code';

  @override
  String get fieldPassword => 'Password';

  @override
  String get fieldPasswordKeep => 'Leave empty to keep';

  @override
  String get fieldUrl => 'Panel URL';

  @override
  String get fieldUsername => 'Username';

  @override
  String get filesAdminOnly => 'The file manager requires an admin account';

  @override
  String get filesCannotOpen => 'Can\'t open';

  @override
  String get filesChmod => 'Change permissions';

  @override
  String filesChmodItemsMessage(int count) {
    return 'Change the permissions of $count selected items';
  }

  @override
  String get filesChown => 'Change owner';

  @override
  String filesChownMessage(String target) {
    return 'Change the user and group of “$target”. Use names or numeric IDs.';
  }

  @override
  String get filesCopyCurrentPath => 'Copy current path';

  @override
  String filesCopyMessage(String target) {
    return 'Copy “$target” to the directory you enter';
  }

  @override
  String get filesCopyPath => 'Copy path';

  @override
  String get filesCopyTitle => 'Copy to';

  @override
  String get filesCopyTo => 'Copy to…';

  @override
  String filesCurrentMode(String mode) {
    return 'Current permissions: $mode';
  }

  @override
  String filesDeleteFileMessage(String name) {
    return '“$name” will be deleted. This can\'t be undone.';
  }

  @override
  String filesDeleteFolderMessage(String name) {
    return 'The folder “$name” and everything in it will be deleted. This can\'t be undone.';
  }

  @override
  String filesDeleteItemsMessage(int count) {
    return 'The $count selected items (including everything inside folders) will be deleted. This can\'t be undone.';
  }

  @override
  String get filesDiscard => 'Discard changes';

  @override
  String get filesDiscardMessage => 'Your unsaved changes will be lost.';

  @override
  String get filesDiscardTitle => 'Discard unsaved changes?';

  @override
  String get filesDownloading => 'Downloading';

  @override
  String get filesEmptyDirectory => 'This directory is empty';

  @override
  String get filesErrorBinary =>
      'This is a binary file and can\'t be opened as text';

  @override
  String get filesErrorExists =>
      'A file or folder with this name already exists';

  @override
  String get filesErrorInvalidMode =>
      'Permissions must be 3 or 4 octal digits, e.g. 0644';

  @override
  String get filesErrorInvalidName =>
      'Names can\'t be empty, contain /, or be . or ..';

  @override
  String get filesErrorInvalidResponse =>
      'The panel returned unrecognized data';

  @override
  String get filesErrorNotUtf8 =>
      'The file isn\'t UTF-8 text and can\'t be edited here';

  @override
  String get filesErrorOwnerRequired => 'Enter at least a user or a group';

  @override
  String get filesErrorReadFailed => 'Couldn\'t read the local file';

  @override
  String get filesErrorSameLocation =>
      'The destination is the same as the current location';

  @override
  String get filesErrorTooLarge =>
      'The file is larger than 1 MB and can\'t be edited here. Download it to view.';

  @override
  String get filesErrorTransferBusy => 'Another transfer is in progress';

  @override
  String get filesFileName => 'File name';

  @override
  String filesFolderCount(int folders, int files) {
    return '$folders folders, $files files';
  }

  @override
  String get filesFolderName => 'Folder name';

  @override
  String get filesGoToMessage =>
      'Enter the path of a directory or file to open';

  @override
  String get filesGoToPath => 'Go to path';

  @override
  String get filesGroup => 'Group';

  @override
  String get filesInThisDirectory => 'Matches in this directory';

  @override
  String filesItemCount(int count) {
    return '$count items';
  }

  @override
  String get filesModeHint => 'Octal permissions, e.g. 0644';

  @override
  String filesMoveMessage(String target) {
    return 'Move “$target” to the directory you enter';
  }

  @override
  String get filesMoveTitle => 'Move to';

  @override
  String get filesMoveTo => 'Move to…';

  @override
  String get filesNewFile => 'New file';

  @override
  String get filesNewFileMessage =>
      'Create an empty file in the current directory';

  @override
  String get filesNewFolder => 'New folder';

  @override
  String get filesNewFolderMessage =>
      'Create a folder in the current directory';

  @override
  String get filesNewName => 'New name';

  @override
  String get filesNoMatches => 'No matches found';

  @override
  String get filesOpen => 'Open';

  @override
  String get filesOpenEnclosing => 'Open enclosing directory';

  @override
  String get filesOperationFailed => 'Operation failed';

  @override
  String get filesParentDirectory => 'Parent directory';

  @override
  String get filesPathHint => 'Path (~ supported)';

  @override
  String get filesRename => 'Rename';

  @override
  String filesRenameMessage(String name) {
    return 'Rename “$name”';
  }

  @override
  String get filesSaveFailed => 'Couldn\'t save';

  @override
  String get filesSaveTo => 'Choose where to save';

  @override
  String get filesSaved => 'Saved';

  @override
  String filesSavedTo(String path) {
    return 'Saved to $path';
  }

  @override
  String get filesSearchContent => 'File contents';

  @override
  String filesSearchFound(int count) {
    return 'Found $count items';
  }

  @override
  String filesSearchLimited(int count) {
    return 'Too many results. Showing the first $count.';
  }

  @override
  String get filesSearchName => 'File name';

  @override
  String filesSearchSubdirectories(String query) {
    return 'Search “$query” in this directory and subdirectories';
  }

  @override
  String get filesSearching => 'Searching…';

  @override
  String filesSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get filesSortAscending => 'Ascending';

  @override
  String get filesSortDescending => 'Descending';

  @override
  String get filesSortModified => 'Date modified';

  @override
  String get filesSortName => 'Name';

  @override
  String get filesSortSize => 'Size';

  @override
  String get filesTargetDirectory => 'Destination directory';

  @override
  String filesTooLargeMessage(String name) {
    return '“$name” is larger than 1 MB and can\'t be edited here. Download it to view.';
  }

  @override
  String get filesTooLargeTitle => 'File too large';

  @override
  String get filesUnsaved => 'Unsaved';

  @override
  String get filesUploadFile => 'Upload file';

  @override
  String get filesUploading => 'Uploading';

  @override
  String get filesUser => 'User';

  @override
  String get filesViewEdit => 'View / Edit';

  @override
  String get fleetConflict => 'Connection conflict';

  @override
  String fleetConflictMessage(int n, String ip, String at) {
    return 'Another agent took over this node\'s connection $n times recently (last from $ip at $at). Several machines or processes may share one token.';
  }

  @override
  String get fleetFilter => 'Filter';

  @override
  String get fleetFilterAll => 'All';

  @override
  String get fleetOutdated => 'Outdated';

  @override
  String get fleetTooOld => 'Too old: update by hand';

  @override
  String get fleetUpgrade => 'Upgrade agent';

  @override
  String fleetUpgradeMessage(String name, String from, String to) {
    return 'Upgrade the agent on $name from $from to $to? It downloads the new version and restarts itself, going offline briefly.';
  }

  @override
  String fleetUpgradeQueued(String name) {
    return 'Upgrade sent to $name';
  }

  @override
  String fleetUpgradeQueuedMany(int n) {
    return 'Upgrade sent to $n nodes';
  }

  @override
  String fleetUpgradeTo(String version) {
    return 'Upgrade agent to $version';
  }

  @override
  String get guestFooter =>
      'Guest mode only shows public nodes; admin features such as terminal and files are unavailable.';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get instanceHttpWarning =>
      'This panel uses HTTP: passwords and session tokens travel in plain text and anyone on the network can read them. Use HTTPS if you can.';

  @override
  String get instanceNewUrlSecret =>
      'The panel address changed: enter the password or API key again';

  @override
  String get instancesTitle => 'Panels';

  @override
  String get invalidUrl => 'Invalid URL';

  @override
  String get loading => 'Loading…';

  @override
  String get manageAddClient => 'Add node';

  @override
  String get manageAddClientName => 'Name (optional)';

  @override
  String get manageAdvancedOptions => 'Advanced options';

  @override
  String get manageAuthApiKey => 'API key';

  @override
  String get manageAuthGuest => 'Guest';

  @override
  String get manageAuthPassword => 'Username and password';

  @override
  String get manageAutoRenewal => 'Auto-renew';

  @override
  String get manageAutoRenewalFooter =>
      'With auto-renew on, if the server expires while online, Komari automatically extends its expiration date by one billing cycle.';

  @override
  String get manageBasicInfo => 'Basic info';

  @override
  String get manageBilling => 'Billing';

  @override
  String get manageBillingCycle => 'Billing cycle';

  @override
  String get manageBillingFooter =>
      'A price of 0 is hidden; -1 means free. Billing cycles close to a preset renew by calendar period, other values renew strictly by day, and -1 means a one-time payment.';

  @override
  String get manageClients => 'Node management';

  @override
  String manageClientsFooter(int count) {
    return '$count nodes. Tap the sort button at the top right, then drag to reorder.';
  }

  @override
  String get manageClientsTitle => 'Node management';

  @override
  String get manageCommandTitle => 'Command';

  @override
  String get manageConfirmDelete => 'Confirm delete';

  @override
  String get manageCopyCommand => 'Copy command';

  @override
  String get manageCopyToken => 'Copy token';

  @override
  String get manageCurrency => 'Currency';

  @override
  String get manageCycleCustom => 'Custom days';

  @override
  String get manageCycleDays => 'Days';

  @override
  String get manageCycleFiveYears => 'Every 5 years (1825 days)';

  @override
  String get manageCycleHalfYear => 'Semiannually (184 days)';

  @override
  String get manageCycleMonthly => 'Monthly (30 days)';

  @override
  String get manageCycleOnce => 'One-time';

  @override
  String get manageCycleQuarterly => 'Quarterly (92 days)';

  @override
  String get manageCycleThreeYears => 'Triennially (1095 days)';

  @override
  String get manageCycleTwoYears => 'Biennially (730 days)';

  @override
  String get manageCycleYearly => 'Annually (365 days)';

  @override
  String get manageDefaultOn => 'On by default';

  @override
  String get manageDefaultOnFooter =>
      'When on, newly added servers use this monitor automatically. Existing servers aren\'t affected.';

  @override
  String get manageDeleteClient => 'Delete node';

  @override
  String manageDeleteClientMessage(String name) {
    return 'Delete “$name”? The node\'s monitoring data and traffic records will also be deleted. This can\'t be undone!';
  }

  @override
  String get manageDeleteTask => 'Delete task';

  @override
  String manageDeleteTaskMessage(String name) {
    return 'Delete “$name”? Its latency records will no longer be updated.';
  }

  @override
  String manageDeleted(String name) {
    return 'Deleted $name';
  }

  @override
  String get manageEditInfo => 'Edit info';

  @override
  String get manageExec => 'Batch commands';

  @override
  String get manageExpiry => 'Expiration date';

  @override
  String get manageFieldGroup => 'Group';

  @override
  String get manageFieldName => 'Name';

  @override
  String get manageFieldNameHint => 'Enter a name';

  @override
  String get manageFieldTags => 'Tags';

  @override
  String get manageFiles => 'Files';

  @override
  String get manageGuestHint =>
      'You\'re in guest mode. Sign in as an administrator or use an API key to manage nodes. Existing return route results can still be viewed.';

  @override
  String get manageGuestTitle => 'Administrator access required';

  @override
  String get manageHiddenNode => 'Hidden node';

  @override
  String get manageInstallCommand => 'Install command';

  @override
  String get manageInstallOptions => 'Install options';

  @override
  String get manageInstallUnsupported =>
      'This panel does not support install commands in the app (it serves no agent packages). On the original Komari, copy the command from the web panel.';

  @override
  String get manageInstanceAddress => 'Address';

  @override
  String get manageInstanceAuth => 'Sign-in method';

  @override
  String get manageInstanceInfo => 'Panel info';

  @override
  String get manageInstanceName => 'Name';

  @override
  String get manageInstanceNodes => 'Nodes';

  @override
  String get manageInstanceVersion => 'Server version';

  @override
  String get manageInvalidCycle => 'Invalid billing cycle';

  @override
  String get manageInvalidPrice => 'Invalid price';

  @override
  String get manageNextMonth => 'Next month';

  @override
  String get manageNextYear => 'Next year';

  @override
  String get manageNoClients => 'No servers yet';

  @override
  String get manageNoClientsHint =>
      'Tap “Add node” in the top-right corner to get started.';

  @override
  String get manageNoPingTasks => 'No latency monitors';

  @override
  String get manageNoPingTasksHint =>
      'Tap “+” in the top-right corner to add an ICMP, TCP, or HTTP monitor.';

  @override
  String get manageNoServersAssigned => 'No servers assigned';

  @override
  String get manageNodeLabel => 'Nodes';

  @override
  String manageOnlineCount(int online, int total) {
    return '$online / $total online';
  }

  @override
  String get manageOptDir => 'Install directory';

  @override
  String get manageOptDirHint =>
      'Install directory (default: /opt/komari-agent)';

  @override
  String get manageOptDisableAutoUpdate => 'Disable auto-update';

  @override
  String get manageOptDisableWebSsh => 'Disable remote control';

  @override
  String get manageOptExcludeNics => 'Exclude specific interfaces';

  @override
  String get manageOptGhproxy => 'GitHub proxy';

  @override
  String get manageOptGpu => 'Enable detailed GPU monitoring';

  @override
  String get manageOptIgnoreUnsafeCert => 'Ignore insecure certificates';

  @override
  String get manageOptIncludeMountpoints =>
      'Monitor only specific mount points';

  @override
  String get manageOptIncludeNics => 'Monitor only specific interfaces';

  @override
  String get manageOptInstallVersion => 'Install a specific version';

  @override
  String get manageOptInterval => 'Collection interval (seconds)';

  @override
  String get manageOptIpFromNic => 'Get IP address from network interface';

  @override
  String get manageOptMemoryIncludeCache => 'Include buffer memory';

  @override
  String get manageOptMemoryIncludeCacheHint =>
      'By default, the agent reports used memory. Turn this on to report used memory plus buffers.';

  @override
  String get manageOptMonthRotate => 'Monthly network stats reset day';

  @override
  String get manageOptMonthRotateHint =>
      'The agent resets its counters locally each month. Managing the cycle on the server in the node\'s “Traffic management” is recommended: changes don\'t require a restart and calibration is supported.';

  @override
  String get manageOptRustAgent => 'Rust agent';

  @override
  String get manageOptRustAgentHint =>
      'Linux only. Same features as the Go version with a smaller memory footprint.';

  @override
  String get manageOptServiceName => 'Service name';

  @override
  String get manageOptServiceNameHint => 'Service name (default: komari-agent)';

  @override
  String manageOrderFailed(String error) {
    return 'Couldn\'t save order: $error';
  }

  @override
  String get managePingTasks => 'Latency monitoring';

  @override
  String get managePrevMonth => 'Previous month';

  @override
  String get managePrevYear => 'Previous year';

  @override
  String get managePrice => 'Price';

  @override
  String get managePrivateRemark => 'Private note';

  @override
  String get managePrivateRemarkHint => 'Enter a private note';

  @override
  String get managePublicRemark => 'Public note';

  @override
  String get managePublicRemarkHint => 'Enter a public note';

  @override
  String get manageReturnRoute => 'Return routes';

  @override
  String get manageRustLinuxOnly =>
      'The Rust agent is Linux only; this option is ignored on other platforms.';

  @override
  String manageSeconds(int seconds) {
    return '$seconds sec';
  }

  @override
  String get manageSelectInvert => 'Invert selection';

  @override
  String get manageSelectNone => 'Deselect all';

  @override
  String get manageSelectServers => 'Select servers';

  @override
  String manageSelectedCount(int selected, int total) {
    return '$selected of $total selected';
  }

  @override
  String get manageServers => 'Servers';

  @override
  String manageServersCount(int count) {
    return '$count servers';
  }

  @override
  String get manageSetExpiry => 'Set expiration date';

  @override
  String get manageSetLongTerm => 'Set to long-term';

  @override
  String get manageShareCommand => 'Share command';

  @override
  String get manageSortFooter =>
      'Tap the sort button at the top right, then drag to reorder.';

  @override
  String get manageTagsFooter =>
      'Separate tags with “;”. Add <color> to the end of a tag to set its color, e.g. 1Gbps<green>. Hidden nodes aren\'t shown to signed-out visitors.';

  @override
  String get manageTaskInterval => 'Interval (seconds)';

  @override
  String get manageTaskInvalid =>
      'Name, target, and interval are required. The interval must be a positive integer.';

  @override
  String get manageTaskName => 'Name';

  @override
  String get manageTaskTarget => 'Target';

  @override
  String get manageTerminal => 'Terminal';

  @override
  String get manageTokenCopied => 'Token copied';

  @override
  String get manageTokenCreatedFooter =>
      'Node created. Run the command below on the server to connect it.';

  @override
  String get manageTokenTitle => 'Token';

  @override
  String get manageTools => 'Tools';

  @override
  String get manageTraffic => 'Traffic';

  @override
  String get manageTrafficManage => 'Traffic management';

  @override
  String get manageWeekdays => 'Su Mo Tu We Th Fr Sa';

  @override
  String get more => 'More';

  @override
  String get navManage => 'Manage';

  @override
  String get navNodes => 'Nodes';

  @override
  String get navOverview => 'Overview';

  @override
  String get navSettings => 'Settings';

  @override
  String get noData => 'No data';

  @override
  String get noSearchResults => 'No results';

  @override
  String get nodesAllGroups => 'All groups';

  @override
  String get nodesClearFilters => 'Clear filters';

  @override
  String nodesCount(int count) {
    return '$count nodes';
  }

  @override
  String get nodesCpu => 'CPU';

  @override
  String get nodesDensity => 'Layout';

  @override
  String get nodesDisk => 'Disk';

  @override
  String get nodesEmpty => 'No nodes';

  @override
  String get nodesExpiringFilter => 'Expiring in 30 days';

  @override
  String get nodesGridView => 'Grid';

  @override
  String get nodesHideOffline => 'Hide offline nodes';

  @override
  String get nodesIconCode => 'Region code';

  @override
  String get nodesIconFlag => 'Flag';

  @override
  String get nodesIconHidden => 'Hidden';

  @override
  String get nodesIconStyle => 'Icon style';

  @override
  String get nodesLayoutCards => 'Cards';

  @override
  String get nodesLayoutCompact => 'List';

  @override
  String get nodesLoose => 'Loose';

  @override
  String get nodesMemory => 'RAM';

  @override
  String get nodesNoMatch => 'No matching nodes';

  @override
  String get nodesOnlineFirst => 'Online first';

  @override
  String nodesRegionFilter(String region) {
    return 'Region $region';
  }

  @override
  String get nodesSize => 'Size';

  @override
  String get nodesSortCpu => 'CPU';

  @override
  String get nodesSortDefault => 'Default';

  @override
  String get nodesSortExpiry => 'Expiration date';

  @override
  String get nodesSortMemory => 'Memory';

  @override
  String get nodesSortName => 'Name';

  @override
  String get nodesSortNetwork => 'Network speed';

  @override
  String get nodesSortTraffic => 'Traffic';

  @override
  String get nodesStandard => 'Standard';

  @override
  String get nodesStyle => 'Style';

  @override
  String get nodesTight => 'Compact';

  @override
  String get nodesTrafficAlertFilter => 'Traffic ≥ 80%';

  @override
  String get nodesUngrouped => 'Ungrouped';

  @override
  String get offline => 'Offline';

  @override
  String get ok => 'OK';

  @override
  String get online => 'Online';

  @override
  String panelAdminFooter(String name) {
    return 'These settings live on $name and apply to every device.';
  }

  @override
  String get panelAdminTitle => 'Panel administration';

  @override
  String get panelAlertSwitch => 'Alert when offline';

  @override
  String get panelAuditLog => 'Audit log';

  @override
  String get panelBatchActions => 'Batch actions';

  @override
  String panelBatchGraceTitle(int n) {
    return 'Grace period for $n nodes';
  }

  @override
  String get panelChannel => 'Channel';

  @override
  String get panelChannelFooter =>
      'Set up the channel and message template in the web panel.';

  @override
  String get panelChannelNone => 'Not set';

  @override
  String panelDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String panelDaysAgo(int n) {
    return '$n d ago';
  }

  @override
  String get panelDaysInvalid => 'Enter a whole number, 0 or more';

  @override
  String get panelDisableAlerts => 'Turn alerts off';

  @override
  String get panelEnableAlerts => 'Turn alerts on';

  @override
  String get panelExpireEnabled => 'Remind before expiry';

  @override
  String get panelExpireLeadDays => 'Days ahead';

  @override
  String get panelExpireTitle => 'Expiry reminders';

  @override
  String get panelGeneral => 'General';

  @override
  String get panelGraceFooter =>
      'A node must stay offline for the grace period before the alert goes out, so brief drops stay quiet.';

  @override
  String get panelGraceInvalid => 'Enter a whole number above 0';

  @override
  String get panelGracePeriod => 'Grace period';

  @override
  String panelGraceValue(String value) {
    return 'Grace $value';
  }

  @override
  String panelHours(int n) {
    return '$n h';
  }

  @override
  String panelHoursAgo(int n) {
    return '$n h ago';
  }

  @override
  String get panelJustNow => 'just now';

  @override
  String panelLastAlert(String time) {
    return 'Last alert $time';
  }

  @override
  String get panelLoadMore => 'Load more';

  @override
  String panelLoadMoreFailed(String error) {
    return 'Couldn\'t load more: $error';
  }

  @override
  String get panelLogDetails => 'Log entry';

  @override
  String get panelLogMessage => 'Message';

  @override
  String get panelLogTime => 'Time';

  @override
  String get panelLogType => 'Type';

  @override
  String get panelLogTypeAll => 'All types';

  @override
  String get panelLogTypeError => 'Error';

  @override
  String get panelLogTypeInfo => 'Info';

  @override
  String get panelLogTypeLogin => 'Sign-in';

  @override
  String get panelLogTypeLogout => 'Sign-out';

  @override
  String get panelLogTypeRenewal => 'Renewal';

  @override
  String get panelLogTypeTerminal => 'Terminal';

  @override
  String get panelLogTypeWarn => 'Warning';

  @override
  String get panelLogUser => 'User';

  @override
  String get panelLoginNotify => 'Sign-in alerts';

  @override
  String get panelLoginNotifyDesc =>
      'Notify when someone signs in to the panel';

  @override
  String panelLogsCount(int shown, int total) {
    return '$shown of $total entries';
  }

  @override
  String get panelLogsEmpty => 'No log entries';

  @override
  String get panelLogsNoMatch => 'No matching entries';

  @override
  String panelMinutes(int n) {
    return '$n min';
  }

  @override
  String panelMinutesAgo(int n) {
    return '$n min ago';
  }

  @override
  String panelMinutesSeconds(int m, int s) {
    return '$m min $s s';
  }

  @override
  String get panelNoClients => 'No nodes yet';

  @override
  String get panelNotifications => 'Notification settings';

  @override
  String get panelNotifyMaster => 'Send notifications';

  @override
  String get panelNotifyMasterDesc =>
      'When off, the panel sends no notifications at all';

  @override
  String get panelOff => 'Off';

  @override
  String get panelOfflineAlerts => 'Offline alerts';

  @override
  String panelOfflineFooter(int on, int total) {
    return 'Alerts are on for $on of $total nodes and go out through the panel\'s notification channel.';
  }

  @override
  String get panelOn => 'On';

  @override
  String get panelOtherAlerts => 'Other alerts';

  @override
  String get panelPercentInvalid => 'Enter a number from 0 to 100';

  @override
  String get panelPushDevices => 'Push devices';

  @override
  String get panelPushEmpty => 'No devices registered for push';

  @override
  String get panelPushEnvDev => 'Development';

  @override
  String panelPushFailedItem(String name, String reason) {
    return '$name: $reason';
  }

  @override
  String get panelPushFooter =>
      'APNs credentials are set in the web panel. Komari on an iPhone registers itself once signed in as an admin.';

  @override
  String panelPushLastSeen(String time) {
    return 'Active $time';
  }

  @override
  String panelPushRegistered(String time) {
    return 'Registered $time';
  }

  @override
  String get panelPushRemove => 'Remove';

  @override
  String panelPushRemoveMessage(String name) {
    return '$name will stop getting push from this panel. Register it again on the iPhone to undo.';
  }

  @override
  String get panelPushRemoveTitle => 'Remove push device';

  @override
  String get panelPushRemoved => 'Removed';

  @override
  String panelPushResult(int ok, int total) {
    return 'Delivered to $ok of $total';
  }

  @override
  String get panelPushStatus => 'APNs push';

  @override
  String get panelPushTest => 'Send a test push';

  @override
  String get panelPushTestAll => 'Test all devices';

  @override
  String get panelPushThisDevice => 'This device';

  @override
  String get panelRedactedFooter =>
      'This API key masks data, so masked entries can\'t be changed.';

  @override
  String get panelSaved => 'Saved';

  @override
  String panelScopeHint(String scope) {
    return 'This API key lacks the $scope scope';
  }

  @override
  String panelSeconds(int n) {
    return '$n s';
  }

  @override
  String panelSelectedCount(int n) {
    return '$n selected';
  }

  @override
  String get panelSendTest => 'Send a test message';

  @override
  String get panelSessionCreated => 'Signed in';

  @override
  String get panelSessionCurrent => 'This session';

  @override
  String get panelSessionDetails => 'Session';

  @override
  String get panelSessionExpires => 'Expires';

  @override
  String get panelSessionId => 'Session ID';

  @override
  String get panelSessionIp => 'Sign-in IP';

  @override
  String get panelSessionLastActive => 'Last active';

  @override
  String get panelSessionLatestIp => 'Latest IP';

  @override
  String get panelSessionLatestUa => 'Latest user agent';

  @override
  String get panelSessionMethod => 'Sign-in method';

  @override
  String get panelSessionUa => 'Sign-in user agent';

  @override
  String get panelSessions => 'Sessions';

  @override
  String get panelSessionsApiKeyFooter =>
      'This app connects with an API key and has no session of its own.';

  @override
  String get panelSessionsEmpty => 'No sessions';

  @override
  String get panelSetGrace => 'Set grace period';

  @override
  String get panelSignOut => 'Sign out';

  @override
  String get panelSignOutAll => 'Sign out all sessions';

  @override
  String get panelSignOutAllApiKeyMessage =>
      'The panel deletes every session of every user, so everyone has to sign in again. This app connects with an API key and stays connected.';

  @override
  String get panelSignOutAllMessage =>
      'The panel deletes every session of every user, including the one this app uses, so everyone has to sign in again. API keys keep working.';

  @override
  String get panelSignOutCurrentMessage =>
      'This is the session this app uses. You\'ll have to sign in again.';

  @override
  String panelSignOutMessage(String device) {
    return '$device will have to sign in again.';
  }

  @override
  String get panelSignOutOthers => 'Sign out other sessions';

  @override
  String panelSignOutOthersMessage(int n) {
    return 'Sign out $n other sessions. This app stays signed in.';
  }

  @override
  String get panelSignOutTitle => 'Sign out session';

  @override
  String get panelSignedOut => 'Signed out';

  @override
  String panelSignedOutCount(int n) {
    return 'Signed out $n sessions';
  }

  @override
  String get panelTestSent => 'Test message sent';

  @override
  String get panelTrafficFooter =>
      'Notify when a node has used this share of its traffic limit. Nodes need a limit set.';

  @override
  String get panelTrafficThreshold => 'Traffic alert threshold';

  @override
  String get panelUnitMinutes => 'Minutes';

  @override
  String get panelUnitSeconds => 'Seconds';

  @override
  String get panelUnknownDevice => 'Unknown device';

  @override
  String get panelUnsupportedHint => 'Update the panel to use this';

  @override
  String panelUpdatedCount(int n) {
    return 'Updated $n nodes';
  }

  @override
  String get paste => 'Paste';

  @override
  String get permissionDenied => 'Permission denied';

  @override
  String get refresh => 'Refresh';

  @override
  String get reloginHint => 'Your session has expired. Please sign in again.';

  @override
  String get reloginTitle => 'Sign in again';

  @override
  String get rememberPassword => 'Remember password';

  @override
  String get rememberPasswordFooter =>
      'When remembered, the app signs in again automatically after the session expires. The password is stored in the system keychain.';

  @override
  String get requiredField => 'Required';

  @override
  String get reset => 'Reset';

  @override
  String get retry => 'Retry';

  @override
  String get routeCarrierCM => 'China Mobile';

  @override
  String get routeCarrierCT => 'China Telecom';

  @override
  String get routeCarrierCU => 'China Unicom';

  @override
  String routeChangedFrom(String route) {
    return 'Previously: $route';
  }

  @override
  String get routeCityBeijing => 'Beijing';

  @override
  String routeCityCarriers(String city) {
    return '$city · 3 ISPs';
  }

  @override
  String get routeCityGuangzhou => 'Guangzhou';

  @override
  String get routeCityShanghai => 'Shanghai';

  @override
  String get routeCollectingFirst => 'Collecting the first return route record';

  @override
  String get routeEmptyHint =>
      'Choose a target city and run a test to see routes for all three carriers with hop-by-hop evidence.';

  @override
  String get routeErrBusy =>
      'A test is already running, or all four collection slots are in use. Try again later.';

  @override
  String get routeErrCooldown =>
      'Each node can test the same city once every two minutes.';

  @override
  String get routeErrGeneric =>
      'Can\'t load return route data right now. Try again later.';

  @override
  String get routeErrPermission =>
      'Your session expired or you don\'t have permission. Please sign in again.';

  @override
  String get routeErrUnsupported =>
      'This panel does not support return route tests (the original Komari has no such feature).';

  @override
  String get routeFailCollection =>
      'The node didn\'t finish collecting. Check that the agent is running.';

  @override
  String get routeFailInvalidReport =>
      'The node\'s result couldn\'t be parsed. Existing records weren\'t overwritten.';

  @override
  String get routeFailNetwork =>
      'The node can\'t send probe packets. Check its network and ICMP policy.';

  @override
  String get routeFailNoReply =>
      'No valid hop responses were received, so the route can\'t be classified yet.';

  @override
  String get routeFailOffline =>
      'The node is offline. Saved results are still available.';

  @override
  String get routeFailPermission =>
      'The node process lacks raw ICMP permission. It needs root or CAP_NET_RAW.';

  @override
  String get routeFailPlatform =>
      'Only IPv4 return route tests on Linux nodes are currently supported.';

  @override
  String get routeFailPythonMissing =>
      'Python 3 is missing on the node. Install it and test again.';

  @override
  String get routeFailRemoteDisabled =>
      'Remote control is disabled on this node, so the agent can\'t run the test.';

  @override
  String get routeFailTimeout =>
      'The node didn\'t report a result within two minutes. Check the agent\'s connection.';

  @override
  String get routeFailUnknown =>
      'This collection didn\'t finish. Saved results are kept.';

  @override
  String get routeFailUnreachable =>
      'A network device reported the destination as unreachable. Hops received so far were kept.';

  @override
  String routeFooter(int count) {
    return 'Classification is based on measured hops and known backbone IP ranges and doesn\'t reflect current network quality. * means the hop didn\'t respond, which isn\'t the same as packet loss. Different cities may take different routes. The latest $count valid samples are kept for each city.';
  }

  @override
  String get routeHistory => 'History';

  @override
  String get routeHistoryRecord => 'Past sample';

  @override
  String get routeHopMasked => 'Hidden';

  @override
  String routeHopTarget(String target) {
    return 'This VPS → $target';
  }

  @override
  String get routeLatestValid => 'Latest valid sample';

  @override
  String get routeLatestValidResult => 'Latest valid result';

  @override
  String get routeLinesFooter =>
      'IPv4 paths from this VPS to China Telecom, China Unicom, and China Mobile.';

  @override
  String get routeLinesTitle => 'Return routes to China\'s carriers';

  @override
  String get routeLoadingRecords => 'Loading return route records…';

  @override
  String get routeNoRecords => 'No return route records';

  @override
  String get routePartial => 'Partial path';

  @override
  String routePendingHint(String city) {
    return 'The node is collecting routes to $city for all three carriers. This usually takes about 30 seconds. Existing results are kept.';
  }

  @override
  String get routeProbe => 'Test return route';

  @override
  String get routeProbing => 'Testing';

  @override
  String get routeReached => 'Reached target';

  @override
  String get routeRefresh => 'Refresh return route results';

  @override
  String routeResponses(int count) {
    return '$count responses';
  }

  @override
  String routeRetryAfter(int seconds) {
    return 'Retest in ${seconds}s';
  }

  @override
  String get routeShowHops => 'View hop-by-hop path';

  @override
  String get routeStale => 'Over 7 days old';

  @override
  String get routeTitle => 'Return routes';

  @override
  String get save => 'Save';

  @override
  String get search => 'Search';

  @override
  String get securityAppLock => 'App lock';

  @override
  String get securityAppLockDesc =>
      'Open Komari with your fingerprint, face or device passcode';

  @override
  String get securityEnableReason =>
      'Confirm it is you to turn on the app lock';

  @override
  String get securityFooter =>
      'While on, the app switcher shows no snapshot of Komari. Terminals stay connected while locked.';

  @override
  String get securityLockAfter => 'Lock';

  @override
  String get securityLockImmediately => 'Immediately after leaving';

  @override
  String securityLockMinutes(int n) {
    return '$n min after leaving';
  }

  @override
  String get securityLocked => 'Komari is locked';

  @override
  String get securityTitle => 'Security';

  @override
  String get securityUnavailable =>
      'Set up a screen lock or biometrics on this device to use the app lock';

  @override
  String get securityUnlock => 'Unlock';

  @override
  String get securityUnlockReason => 'Unlock Komari';

  @override
  String get select => 'Select';

  @override
  String get selectAll => 'Select all';

  @override
  String get serverUnsupported => 'This panel does not support this feature';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsColorStyle => 'Color style';

  @override
  String get settingsCredits => 'Credits';

  @override
  String get settingsCreditsFooter =>
      'UI components from FlClash and prism_ui (GPL-3.0); features inspired by Yanami. This app is open source under GPL-3.0.';

  @override
  String get settingsKomariProject => 'Komari project';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSystem => 'System';

  @override
  String get settingsLiquidGlass => 'Liquid glass';

  @override
  String get settingsManageInstances => 'Manage panels';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsNotifyAllow => 'Allow';

  @override
  String get settingsNotifyAndroidFooter =>
      'No Google services needed: the app checks in the background about every 15 minutes, which the system may delay to save power. If notifications do not arrive, allow background activity and disable battery optimization for this app.';

  @override
  String get settingsNotifyBlocked =>
      'Android blocks notifications from this app; alerts will not show';

  @override
  String get settingsNotifyCheckNow => 'Check now';

  @override
  String get settingsNotifyEnabled => 'Notify for this panel';

  @override
  String get settingsNotifyExpiry => 'Expiring soon (3 days, 1 day)';

  @override
  String get settingsNotifyOffline => 'Node offline / back online';

  @override
  String get settingsNotifyTraffic => 'Traffic reaches 90% / 100%';

  @override
  String get settingsPanel => 'Panel';

  @override
  String get settingsPushIos => 'Push notifications';

  @override
  String get settingsPushIosFooter =>
      'Offline, expiry and traffic alerts are pushed by the panel via APNs. Configure the APNs key under Notifications → iOS push in the panel; unsigned builds cannot receive pushes.';

  @override
  String get settingsPushRegister => 'Register this device';

  @override
  String get settingsPushRegistered => 'Registered';

  @override
  String settingsPushResult(int ok, int failed) {
    return 'Sent to $ok, failed $failed';
  }

  @override
  String get settingsPushTest => 'Send test push';

  @override
  String get settingsPushUnavailable =>
      'No push token (unsigned build or notifications not allowed)';

  @override
  String get settingsSeedColor => 'Accent color';

  @override
  String get settingsSourceCode => 'Source code';

  @override
  String get settingsStyleMonochrome => 'Monochrome';

  @override
  String get settingsStyleSoft => 'Soft';

  @override
  String get settingsStyleTinted => 'Tinted';

  @override
  String get settingsStyleVivid => 'Vivid';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeMode => 'Theme';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsVersion => 'Version';

  @override
  String get showLess => 'Show less';

  @override
  String get showMore => 'Show more';

  @override
  String get showPassword => 'Show password';

  @override
  String get sort => 'Sort';

  @override
  String get sshAuthFailedHint =>
      'Wrong user, password or key. Pick a key with -i, or import one on the SSH keys page.';

  @override
  String sshCommandNotFound(String command) {
    return '$command: command not found (type help for the list)';
  }

  @override
  String get sshConnectNode => 'SSH connect';

  @override
  String sshConnecting(String host) {
    return 'Connecting to $host…';
  }

  @override
  String sshConnectionClosed(String host) {
    return 'Connection to $host closed. Press ↑ and Enter to reconnect.';
  }

  @override
  String sshConnectionLost(String host, String error) {
    return 'Connection to $host lost: $error. Press ↑ and Enter to reconnect.';
  }

  @override
  String sshCopyIdAdded(int count) {
    return 'Number of key(s) added: $count.';
  }

  @override
  String get sshCopyIdAlready =>
      'The keys are already installed on the server.';

  @override
  String sshCopyIdFailed(String message) {
    return 'Could not install the keys: $message';
  }

  @override
  String sshCopyIdNext(String target) {
    return 'Now try ssh $target: no password needed.';
  }

  @override
  String get sshCopyIdNoKeys => 'No keys in the app yet: run ssh-keygen first';

  @override
  String get sshCopyPublicKey => 'Copy public key';

  @override
  String get sshDisconnect => 'Disconnect';

  @override
  String get sshEntryHint => 'A blank terminal to ssh into any server or VPS';

  @override
  String get sshHashedHost => '(hashed host name)';

  @override
  String get sshHelpClear => 'Clear the screen';

  @override
  String get sshHelpCopyId =>
      'Install the app\'s public keys on a server for password-less login';

  @override
  String get sshHelpExit => 'Close the terminal';

  @override
  String get sshHelpHistory => 'Show or clear the command history';

  @override
  String get sshHelpKeygen => 'Generate an Ed25519 key, saved in the app';

  @override
  String get sshHelpKeygenList => 'List the keys saved in the app';

  @override
  String get sshHelpKeygenRemove =>
      'Forget a host\'s key (after reinstalling the server)';

  @override
  String get sshHelpKeys =>
      'Keys: ↑↓ history  Tab complete  Ctrl+C cancel  Ctrl+L clear';

  @override
  String get sshHelpSsh =>
      'Connect to a server; the user defaults to root, -i picks a key saved in the app';

  @override
  String get sshHelpTitle => 'Commands:';

  @override
  String sshHostAdded(String host, String type) {
    return 'Permanently added \'$host\' ($type) to the list of known hosts.';
  }

  @override
  String get sshHostConfirm =>
      'Are you sure you want to continue connecting (yes/no)? ';

  @override
  String get sshHostConfirmAgain => 'Please type \'yes\' or \'no\': ';

  @override
  String sshHostFingerprint(String type, String fingerprint) {
    return '$type key fingerprint is $fingerprint.';
  }

  @override
  String sshHostKeyChanged(String type, String fingerprint) {
    return 'The $type host key sent by the server differs from the one recorded earlier. Someone could be eavesdropping (a man-in-the-middle attack), or the server was reinstalled.\nThe fingerprint the server sent is $fingerprint.\nThe connection was refused for safety.';
  }

  @override
  String sshHostKeyChangedFix(String host) {
    return 'If you know the server was reinstalled, run ssh-keygen -R $host and connect again.';
  }

  @override
  String sshHostKeyRevoked(String type, String host) {
    return 'The $type host key for $host has been revoked.';
  }

  @override
  String sshHostUnknown(String host) {
    return 'The authenticity of host \'$host\' can\'t be established (first connection).';
  }

  @override
  String get sshKeyAdd => 'Add key';

  @override
  String sshKeyDeleteMessage(String name) {
    return 'This can\'t be undone. Servers that only accept $name will need another way to log in.';
  }

  @override
  String get sshKeyDeleteTitle => 'Delete key?';

  @override
  String get sshKeyEncrypted => 'encrypted';

  @override
  String sshKeyExists(String name) {
    return 'A key named $name already exists';
  }

  @override
  String get sshKeyGenerate => 'Generate Ed25519 key';

  @override
  String sshKeyImportFailed(String error) {
    return 'Import failed: $error';
  }

  @override
  String get sshKeyImportFile => 'Import from file';

  @override
  String sshKeyImported(String name) {
    return 'Imported key $name';
  }

  @override
  String sshKeyLoadFailed(String name) {
    return 'Load key \'$name\': incorrect passphrase or unsupported format';
  }

  @override
  String get sshKeyName => 'Name';

  @override
  String get sshKeyNameHint => 'Used as ssh -i NAME';

  @override
  String get sshKeyNameInvalid =>
      'Use letters, digits, dots, underscores or hyphens, up to 40 characters';

  @override
  String get sshKeyNameTitle => 'Key name';

  @override
  String sshKeyNotFound(String name) {
    return 'Warning: no key named $name in the app';
  }

  @override
  String get sshKeyNotPrivate =>
      'No private key found (it should start with -----BEGIN … PRIVATE KEY-----)';

  @override
  String get sshKeyPassphrase => 'Passphrase (only checked, never saved)';

  @override
  String get sshKeyPassphraseTitle => 'Key passphrase';

  @override
  String get sshKeyPaste => 'Import from clipboard';

  @override
  String sshKeySaved(String name) {
    return 'The private key is saved in the app as $name (pick it with ssh -i $name)';
  }

  @override
  String sshKeyStoreUnavailable(String error) {
    return 'Key storage is unavailable; nothing was changed: $error';
  }

  @override
  String sshKeygenNext(String name) {
    return 'Run ssh-copy-id -i $name root@SERVER_IP to install it on a server';
  }

  @override
  String get sshKeygenOnlyEd25519 =>
      'Only ed25519 keys can be generated here; import RSA and other keys on the SSH keys page';

  @override
  String get sshKeysLoadFailed => 'Couldn\'t read saved keys';

  @override
  String get sshKeysLoadFailedHint =>
      'To avoid overwriting saved keys, keys can\'t be added or deleted until they are read. Tap to retry.';

  @override
  String get sshKeysSection => 'Keys';

  @override
  String get sshKeysSecurityNote =>
      'Private keys are kept in the system keychain (iOS Keychain / Android Keystore encryption) and never uploaded; login passwords are never saved. Known hosts record each server\'s key fingerprint to detect man-in-the-middle attacks.';

  @override
  String get sshKeysTitle => 'SSH keys';

  @override
  String sshKnownHostDeleteMessage(String host) {
    return 'You will be asked to trust the host key of $host on the next connection.';
  }

  @override
  String get sshKnownHostDeleteTitle => 'Forget host?';

  @override
  String sshKnownHostNotFound(String host) {
    return '$host is not in the known hosts';
  }

  @override
  String sshKnownHostRemoved(String host) {
    return 'Removed the host key of $host';
  }

  @override
  String get sshKnownHostsSection => 'Known hosts';

  @override
  String get sshLeaveMessage =>
      'Leaving closes the connection. Programs running in tmux on the server keep running.';

  @override
  String get sshLeaveTitle => 'Disconnect SSH?';

  @override
  String get sshNoKeys => 'No keys yet';

  @override
  String get sshNoKeysHint =>
      'Generate or import a key for password-less login; passwords work without one';

  @override
  String get sshNoKnownHosts => 'No servers confirmed yet';

  @override
  String get sshNoRecent => 'No recent connections';

  @override
  String sshPassphrasePrompt(String name) {
    return 'Enter passphrase for key \'$name\' (empty to skip): ';
  }

  @override
  String sshPublicKeyHint(String name) {
    return 'Add the public key to ~/.ssh/authorized_keys on a server, or run ssh-copy-id -i $name root@SERVER_IP in the SSH terminal.';
  }

  @override
  String get sshPublicKeyLabel => 'Public key:';

  @override
  String get sshRecent => 'Recent';

  @override
  String sshStatusConnecting(String target) {
    return 'Connecting to $target';
  }

  @override
  String get sshStatusLocal => 'Local';

  @override
  String get sshTitle => 'SSH terminal';

  @override
  String get sshTmuxNeedsConnection => 'Available once connected';

  @override
  String get sshWelcomeHint =>
      'Type ssh root@SERVER_IP to connect, or help for all commands';

  @override
  String get sshWelcomeTitle => 'Komari SSH terminal';

  @override
  String staleOffline(String ago) {
    return 'Can\'t reach the panel; showing data from $ago ago';
  }

  @override
  String get staleRelogin => 'Sign in';

  @override
  String get staleSessionLost =>
      'The panel signed this login out; data is no longer updating';

  @override
  String get stepUpHint =>
      '6-digit code; you won\'t be asked again for 5 minutes';

  @override
  String get stepUpInvalid => 'Wrong code, try again';

  @override
  String get stepUpTitle => 'Two-factor verification';

  @override
  String get submit => 'Submit';

  @override
  String get switchInstance => 'Switch panel';

  @override
  String get terminalAdminRequired =>
      'The terminal requires an admin account or an API Key with terminal permission';

  @override
  String get terminalAgentRejected =>
      'The agent is offline or refused the terminal request';

  @override
  String get terminalConnect => 'Connect';

  @override
  String get terminalConnectingHint => 'Connecting…';

  @override
  String get terminalConnectionLost => 'Connection lost';

  @override
  String get terminalDetach => 'Detach and keep session';

  @override
  String get terminalEndConfirmMessage =>
      'The remote shell will be closed and the session can\'t be resumed. Closing the terminal page also ends the session; to continue later, use \"Detach and keep session\".';

  @override
  String get terminalEndConfirmTitle => 'End terminal session?';

  @override
  String get terminalEndOldAndNew => 'End old session and start new';

  @override
  String get terminalEndSession => 'End session';

  @override
  String get terminalExport => 'Export output';

  @override
  String get terminalExportEmpty => 'Nothing to export';

  @override
  String terminalExportSaved(String path) {
    return 'Saved to $path';
  }

  @override
  String get terminalExportTitle => 'Export terminal output';

  @override
  String get terminalFontDecrease => 'Decrease font size';

  @override
  String get terminalFontIncrease => 'Increase font size';

  @override
  String get terminalFontReset => 'Reset font size';

  @override
  String get terminalFontSize => 'Font size';

  @override
  String terminalFontSizeValue(int size) {
    return 'Font size $size';
  }

  @override
  String get terminalForbidden => 'No terminal permission';

  @override
  String get terminalKeepAliveChannel => 'Terminal sessions';

  @override
  String get terminalKeepAliveTitle =>
      'Terminal stays connected in the background';

  @override
  String get terminalKeptOnServer =>
      'Connection closed. The session is still kept on the panel.';

  @override
  String get terminalKeyAlt => 'Alt (sticky)';

  @override
  String get terminalKeyCtrl => 'Ctrl (sticky)';

  @override
  String get terminalKeyDown => 'Down arrow';

  @override
  String get terminalKeyLeft => 'Left arrow';

  @override
  String get terminalKeyNewline => 'Newline';

  @override
  String get terminalKeyRight => 'Right arrow';

  @override
  String get terminalKeyTmuxPrefix => 'tmux prefix';

  @override
  String get terminalKeyUp => 'Up arrow';

  @override
  String get terminalManageSnippets => 'Manage snippets';

  @override
  String terminalNetworkError(String message) {
    return 'Network error: $message';
  }

  @override
  String get terminalNewSession => 'New session';

  @override
  String get terminalNoSnippets => 'No saved commands yet';

  @override
  String get terminalNodeNotFound => 'Node not found';

  @override
  String terminalPasteMessage(int n) {
    return '$n lines will be pasted, and each may run as a command at once.';
  }

  @override
  String get terminalPasteTitle => 'Paste several lines?';

  @override
  String get terminalReconnect => 'Reconnect';

  @override
  String terminalReconnectingHint(int attempt) {
    return 'Connection lost. Reconnecting (attempt $attempt)…';
  }

  @override
  String terminalRecoverableManyOffline(int count) {
    return 'This node has $count disconnected terminal sessions kept on the panel. You can resume the most recent one (agent temporarily offline).';
  }

  @override
  String terminalRecoverableManyOnline(int count) {
    return 'This node has $count disconnected terminal sessions kept on the panel. You can resume the most recent one (agent online).';
  }

  @override
  String get terminalRecoverableOneOffline =>
      'This node has a disconnected terminal session kept on the panel. You can resume it (agent temporarily offline).';

  @override
  String get terminalRecoverableOneOnline =>
      'This node has a disconnected terminal session kept on the panel. You can resume it (agent online).';

  @override
  String get terminalRecoverableTitle => 'Recoverable session found';

  @override
  String get terminalResume => 'Resume session';

  @override
  String get terminalSearch => 'Search';

  @override
  String get terminalSearchHint => 'Search output';

  @override
  String get terminalSearchMatchCase => 'Match case';

  @override
  String get terminalSearchNext => 'Next match';

  @override
  String get terminalSearchNoMatch => 'No matches';

  @override
  String get terminalSearchPrevious => 'Previous match';

  @override
  String get terminalSessionEnded => 'Session ended';

  @override
  String get terminalSessionExpired =>
      'The session expired or is open on another device';

  @override
  String get terminalSnippetCommand => 'Command';

  @override
  String get terminalSnippetCommandRequired => 'The command can\'t be empty';

  @override
  String terminalSnippetDeleteMessage(String name) {
    return 'Delete the snippet \"$name\"?';
  }

  @override
  String get terminalSnippetEdit => 'Edit command';

  @override
  String get terminalSnippetName => 'Name';

  @override
  String get terminalSnippetNameHint => 'Optional';

  @override
  String get terminalSnippetNew => 'New command';

  @override
  String get terminalSnippets => 'Snippets';

  @override
  String get terminalSnippetsFooter =>
      'Tap to run. Return is sent automatically after the command.';

  @override
  String get terminalStatusConnected => 'Connected';

  @override
  String get terminalStatusConnecting => 'Connecting';

  @override
  String get terminalStatusDisconnected => 'Disconnected';

  @override
  String get terminalStatusEnded => 'Ended';

  @override
  String get terminalStatusFailed => 'Connection failed';

  @override
  String get terminalStatusReconnecting => 'Reconnecting';

  @override
  String get terminalStatusWaiting => 'Waiting for agent';

  @override
  String get terminalTimeout => 'Connection timed out';

  @override
  String get terminalTitle => 'Terminal';

  @override
  String get terminalToggleKeyboard => 'Show or hide keyboard';

  @override
  String get terminalTooManyTwoFactor =>
      'Too many failed 2FA attempts. Try again later.';

  @override
  String get terminalTwoFactorFormat => 'Enter the 6-digit code';

  @override
  String get terminalTwoFactorInvalid =>
      'The code is invalid or expired. Please enter it again.';

  @override
  String get terminalTwoFactorMessage =>
      'Enter your 2FA code to open a new terminal session';

  @override
  String get terminalTwoFactorNeeded =>
      'A 2FA code is required to open a new terminal session';

  @override
  String get terminalTwoFactorPlaceholder => '6-digit code';

  @override
  String get terminalTwoFactorTitle => 'Two-factor authentication required';

  @override
  String get terminalUnauthorized => 'Session expired. Please sign in again.';

  @override
  String get terminalWaitingAgentHint => 'Waiting for the agent to connect…';

  @override
  String get tmuxAttachSession => 'Attach to this session';

  @override
  String get tmuxAttachedElsewhere => 'Attached elsewhere';

  @override
  String get tmuxClosePane => 'Close pane';

  @override
  String tmuxClosePaneMessage(String command) {
    return '$command, running in this pane, will be closed.';
  }

  @override
  String get tmuxCloseWindow => 'Close window';

  @override
  String tmuxCloseWindowMessage(String name) {
    return 'Window $name and the programs running in it will be closed.';
  }

  @override
  String get tmuxCurrent => 'Current';

  @override
  String get tmuxCurrentWindow => 'Current window';

  @override
  String get tmuxDetach => 'Detach (keeps running)';

  @override
  String get tmuxKillSession => 'Kill session';

  @override
  String tmuxKillSessionMessage(String name, int windows) {
    String _temp0 = intl.Intl.pluralLogic(
      windows,
      locale: localeName,
      other: 'All $windows windows',
      one: 'The window',
    );
    String _temp1 = intl.Intl.pluralLogic(
      windows,
      locale: localeName,
      other: 'them',
      one: 'it',
    );
    return '$_temp0 of session $name and the programs running in $_temp1 will be closed.';
  }

  @override
  String get tmuxLayout => 'Next layout';

  @override
  String get tmuxLegacyAgent =>
      'The agent on this node is too old to report tmux. Update it to see sessions, windows and panes here; until then the actions below are sent with the prefix key.';

  @override
  String get tmuxLegacySsh =>
      'This server allows no second channel on the connection, so its tmux cannot be detected; the actions below are sent with the prefix key.';

  @override
  String get tmuxLegacyTitle => 'tmux is not detected';

  @override
  String get tmuxMenu => 'tmux';

  @override
  String get tmuxMouse => 'Turn on touch';

  @override
  String get tmuxMouseHint => 'Tap panes and windows, swipe to scroll';

  @override
  String get tmuxMouseToggle => 'Touch';

  @override
  String get tmuxNameInvalid => 'The name cannot be empty or start with -';

  @override
  String get tmuxNewSession => 'New session';

  @override
  String get tmuxNewWindow => 'New window';

  @override
  String get tmuxNextPane => 'Next pane';

  @override
  String get tmuxNextWindow => 'Next window';

  @override
  String get tmuxNoSessions => 'No sessions running';

  @override
  String get tmuxNoSessionsHint =>
      'Programs started inside a tmux session keep running on the server after you disconnect, ready to pick up next time';

  @override
  String tmuxNotAtShell(String process) {
    return '$process is in the foreground: go back to the shell to start tmux';
  }

  @override
  String get tmuxNotAtShellUnknown =>
      'A full-screen program is running in the terminal: go back to the shell to attach tmux';

  @override
  String get tmuxNotInstalled => 'tmux is not installed on the server';

  @override
  String get tmuxNotInstalledHint =>
      'It is picked up here once installed. Debian / Ubuntu: apt install tmux; CentOS / Rocky: dnf install tmux; Alpine: apk add tmux';

  @override
  String get tmuxOptions => 'Options';

  @override
  String get tmuxPane => 'Pane';

  @override
  String tmuxPaneCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count panes',
      one: '1 pane',
    );
    return '$_temp0';
  }

  @override
  String get tmuxPaneMapHint =>
      'Tap a pane to focus it. The buttons act on the highlighted pane.';

  @override
  String get tmuxPrefix => 'Prefix key';

  @override
  String get tmuxPrevWindow => 'Previous window';

  @override
  String get tmuxRenameSession => 'Rename session';

  @override
  String get tmuxRenameWindow => 'Rename window';

  @override
  String get tmuxScroll => 'Scroll back (q to quit)';

  @override
  String get tmuxScrollEnter => 'Scroll back';

  @override
  String get tmuxScrollExit => 'Stop scrolling';

  @override
  String get tmuxSession => 'Session';

  @override
  String get tmuxSessionCurrent => 'Current session';

  @override
  String get tmuxSessionName => 'Session name';

  @override
  String get tmuxSessionNameHint =>
      'Attaches if it exists; Codex, Claude Code and the like keep running on the server when you disconnect';

  @override
  String get tmuxSessionNameInvalid => 'Letters, digits, - and _ only';

  @override
  String get tmuxSplitDown => 'Split top / bottom';

  @override
  String get tmuxSplitRight => 'Split left / right';

  @override
  String get tmuxStart => 'New or attach session…';

  @override
  String get tmuxStartTitle => 'tmux session';

  @override
  String tmuxStripAttach(String name) {
    return 'Attach to $name';
  }

  @override
  String get tmuxStripHide => 'Hide';

  @override
  String get tmuxSwitchSession => 'Sessions and windows';

  @override
  String get tmuxSwitchSession2 => 'Switch to this session';

  @override
  String get tmuxTimeout => 'tmux on the server did not respond';

  @override
  String get tmuxUnavailable =>
      'The connection dropped, so the tmux action did not run';

  @override
  String get tmuxWindow => 'Window';

  @override
  String get tmuxWindowName => 'Window name';

  @override
  String get tmuxZoomIn => 'Zoom';

  @override
  String get tmuxZoomOut => 'Unzoom';

  @override
  String get tmuxZoomPane => 'Zoom / unzoom pane';

  @override
  String tmuxZoomedHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count other panes are',
      one: '1 other pane is',
    );
    return 'The pane is zoomed; $_temp0 hidden';
  }

  @override
  String get trafficActualDown => 'Actual download';

  @override
  String get trafficActualTotal => 'Actual total traffic';

  @override
  String get trafficActualUp => 'Actual upload';

  @override
  String get trafficAdminOnly =>
      'Traffic management requires administrator access.';

  @override
  String get trafficAgentModeHint =>
      'Currently following the agent. Switch to a server-side tracking cycle and save to enable calibration and reset.';

  @override
  String get trafficAgentMonthRotateWarning =>
      'This node\'s agent still has --month-rotate enabled. Turning it off is recommended to avoid conflicts with the server\'s tracking cycle.';

  @override
  String get trafficAnchorDate => 'Start date';

  @override
  String get trafficApplyCalibration => 'Apply calibration';

  @override
  String trafficAutofillHint(int day) {
    return 'Detected agent --month-rotate (day $day of each month) and filled in that date.';
  }

  @override
  String get trafficCalByDeltas => 'By adjustment';

  @override
  String get trafficCalByTargets => 'By actual usage';

  @override
  String get trafficCalByTotal => 'By total traffic';

  @override
  String get trafficCalibrate => 'Traffic calibration';

  @override
  String trafficCalibrateFailed(String error) {
    return 'Traffic calibration failed: $error';
  }

  @override
  String get trafficCalibrated => 'Traffic calibration applied';

  @override
  String get trafficCalibratedBadge => 'Calibrated';

  @override
  String get trafficCalibrationAndReset => 'Calibration and reset';

  @override
  String get trafficCalibrationCleared => 'Calibration offset cleared';

  @override
  String trafficCalibrationPreview(
    String up,
    String offsetUp,
    String down,
    String offsetDown,
  ) {
    return 'After calibration: upload $up (offset $offsetUp) · download $down (offset $offsetDown)';
  }

  @override
  String get trafficClearCalibration => 'Clear calibration';

  @override
  String get trafficClearCalibrationMessage =>
      'Usage will revert to the cumulative total measured by the server.';

  @override
  String get trafficConfigSaved => 'Traffic settings saved';

  @override
  String get trafficConfirmReset => 'Confirm reset';

  @override
  String get trafficCurrentUsage => 'Current cycle usage';

  @override
  String get trafficCycleAndLimit => 'Cycle and limit';

  @override
  String get trafficCyclePeriod => 'Tracking cycle';

  @override
  String get trafficCycleReset => 'Current cycle traffic reset';

  @override
  String get trafficCycleTotal => 'Current cycle total';

  @override
  String get trafficDailyFooter =>
      'Upload and download increments from historical metrics, summed by local date. For reference only; the current cycle usage is authoritative.';

  @override
  String get trafficDailyTitle => 'Daily traffic';

  @override
  String trafficDayOfMonth(int day) {
    return 'Day $day';
  }

  @override
  String trafficDaysCount(int days) {
    return '$days days';
  }

  @override
  String get trafficDeltaDown => 'Download adjustment';

  @override
  String get trafficDeltaUp => 'Upload adjustment';

  @override
  String get trafficEditConfig => 'Edit cycle and limit';

  @override
  String get trafficFillAtLeastOne => 'Fill in at least one field';

  @override
  String get trafficFillBilling => 'Use billing cycle';

  @override
  String trafficFillBillingFooter(int days) {
    return 'Set a fixed-length cycle from the node\'s billing cycle ($days days) and expiration date.';
  }

  @override
  String get trafficFollowAgent => 'Follows agent reports';

  @override
  String get trafficFollowGlobal => 'Use global setting';

  @override
  String trafficIncludesOffset(String offset) {
    return 'Includes calibration $offset';
  }

  @override
  String get trafficIntervalDays => 'Cycle length (days)';

  @override
  String get trafficInvalidAnchor => 'Invalid start date';

  @override
  String get trafficInvalidBytes =>
      'Can\'t parse this value. Use values like 100 GB, 512 MiB, or 2T (up to PB).';

  @override
  String get trafficInvalidDown => 'Invalid download value';

  @override
  String get trafficInvalidIntervalDays =>
      'Cycle length must be an integer from 1 to 36500';

  @override
  String get trafficInvalidResetDay =>
      'Monthly reset day must be an integer from 1 to 31';

  @override
  String get trafficInvalidTimezone =>
      'Invalid time zone. Enter an IANA time zone such as Asia/Shanghai.';

  @override
  String get trafficInvalidTotal => 'Invalid actual total traffic';

  @override
  String get trafficInvalidUp => 'Invalid upload value';

  @override
  String get trafficLast30Days => 'Last 30 days total';

  @override
  String get trafficLastCalibrated => 'Last calibration';

  @override
  String get trafficLimit => 'Traffic limit';

  @override
  String get trafficLimitDown => 'Download only';

  @override
  String get trafficLimitFooter =>
      'Accepts values like 100 GB, 512 MiB, or 2T (up to PB). 0 B means unlimited.';

  @override
  String get trafficLimitMax => 'Max';

  @override
  String get trafficLimitMin => 'Min';

  @override
  String get trafficLimitSum => 'Sum';

  @override
  String get trafficLimitType => 'Calculation';

  @override
  String get trafficLimitUp => 'Upload only';

  @override
  String trafficLoadFailed(String error) {
    return 'Couldn\'t load traffic data: $error';
  }

  @override
  String get trafficMode => 'Tracking mode';

  @override
  String get trafficModeAgent => 'Follow agent (default)';

  @override
  String get trafficModeFixedDays => 'Fixed number of days';

  @override
  String get trafficModeManual => 'Manual reset';

  @override
  String get trafficModeMonthly => 'Monthly reset';

  @override
  String get trafficMonthlyFooter =>
      'If set to the 29th–31st, shorter months use their last day.';

  @override
  String get trafficNoAutoReset => 'No automatic reset';

  @override
  String get trafficNoBillingCycle => 'This node has no billing cycle set';

  @override
  String get trafficNoteHint =>
      'Note (optional, e.g. match provider dashboard)';

  @override
  String trafficPreserveUsage(String up, String down) {
    return 'Keep current usage as the initial offset (upload $up / download $down)';
  }

  @override
  String get trafficQuota => 'Limit';

  @override
  String get trafficQuotaProgress => 'Quota usage';

  @override
  String trafficRemainingDays(int days, int hours) {
    return '$days d $hours h left';
  }

  @override
  String trafficRemainingHours(int hours, int minutes) {
    return '$hours h $minutes min left';
  }

  @override
  String get trafficResetCycle => 'Reset current cycle traffic';

  @override
  String get trafficResetCycleMessage =>
      'Traffic counted in the current cycle and calibration values will be cleared. This can\'t be undone.';

  @override
  String get trafficResetDay => 'Monthly reset day';

  @override
  String trafficResetFailed(String error) {
    return 'Couldn\'t reset current cycle traffic: $error';
  }

  @override
  String get trafficSaveConfig => 'Save settings';

  @override
  String trafficSaveFailed(String error) {
    return 'Couldn\'t save traffic settings: $error';
  }

  @override
  String get trafficSuppressAlert =>
      'Don\'t trigger traffic alerts for this calibration';

  @override
  String get trafficTimezone => 'Time zone';

  @override
  String get trafficTimezoneHint => 'Leave empty to use the global setting';

  @override
  String get trafficTitle => 'Traffic management';

  @override
  String get trafficUnlimited => 'Unlimited';

  @override
  String get trafficWaitingBaseline =>
      'Waiting for the node\'s first report. Saved calibration values will take effect immediately.';

  @override
  String get trafficWaitingReset => 'Waiting for cycle reset';

  @override
  String get twoFactorRequired => 'A 2FA code is required';

  @override
  String get updateAuto => 'Check for updates automatically';

  @override
  String get updateAutoDesc =>
      'Looks for a new GitHub release at launch, at most every 12 hours';

  @override
  String updateAvailableTitle(String version) {
    return 'Version $version is available';
  }

  @override
  String get updateCheck => 'Check for updates';

  @override
  String get updateDownload => 'Download';

  @override
  String updateFailed(String error) {
    return 'Could not check for updates: $error';
  }

  @override
  String get updateLater => 'Later';

  @override
  String updateLatest(String version) {
    return 'You are on the latest version ($version)';
  }

  @override
  String get updateSkip => 'Skip this version';

  @override
  String get upload => 'Upload';

  @override
  String get welcomeSubtitle =>
      'Add your Komari panel to start monitoring your servers.';

  @override
  String get welcomeTitle => 'Welcome to Komari';
}
