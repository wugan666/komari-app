import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/l10n.dart';

import 'generated/app_localizations.dart';

export 'generated/app_localizations.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// prism_ui 组件自己显示的几个字符串
class AppUiLocalizations implements UiLocalizations {
  const AppUiLocalizations(this._l);

  static const LocalizationsDelegate<UiLocalizations> delegate = _AppUiLocalizationsDelegate();

  final AppLocalizations _l;

  @override
  String get back => _l.back;
  @override
  String get cancel => _l.cancel;
  @override
  String get clearSearch => _l.clearSearch;
  @override
  String get close => _l.close;
  @override
  String get copy => _l.copy;
  @override
  String get cut => _l.cut;
  @override
  String get dialog => _l.dialog;
  @override
  String get hidePassword => _l.hidePassword;
  @override
  String get more => _l.more;
  @override
  String get noSearchResults => _l.noSearchResults;
  @override
  String get paste => _l.paste;
  @override
  String get reset => _l.reset;
  @override
  String get search => _l.search;
  @override
  String get select => _l.select;
  @override
  String get selectAll => _l.selectAll;
  @override
  String get showLess => _l.showLess;
  @override
  String get showMore => _l.showMore;
  @override
  String get showPassword => _l.showPassword;
  @override
  String get sort => _l.sort;
  @override
  String get submit => _l.submit;
}

class _AppUiLocalizationsDelegate extends LocalizationsDelegate<UiLocalizations> {
  const _AppUiLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => AppLocalizations.delegate.isSupported(locale);

  @override
  Future<UiLocalizations> load(Locale locale) =>
      SynchronousFuture(AppUiLocalizations(lookupAppLocalizations(locale)));

  @override
  bool shouldReload(_AppUiLocalizationsDelegate old) => false;
}
