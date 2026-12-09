import 'package:flutter/widgets.dart';

/// Extra copy for the device screen (en + fa), plain words for non-technical users.
class DeviceStrings {
  DeviceStrings._(this.fa);
  final bool fa;

  static DeviceStrings of(BuildContext context) =>
      DeviceStrings._(Localizations.localeOf(context).languageCode == 'fa');

  String _t(String en, String faText) => fa ? faText : en;

  String get addPlug => _t('Add plug', 'افزودن سوکت');
  String get tapToTurnOn => _t('Tap to turn on', 'برای روشن کردن بزنید');
  String get tapToTurnOff => _t('Tap to turn off', 'برای خاموش کردن بزنید');
  String get advanced => _t('Advanced', 'تنظیمات پیشرفته');
  String get pathHelp => _t(
      'How the app reaches the plug. Leave on Automatic unless support asks you.',
      'روش ارتباط برنامه با سوکت. اگر پشتیبانی نخواسته، روی «خودکار» بماند.');
  String get history => _t('History', 'تاریخچه');
  String get share => _t('Share', 'اشتراک‌گذاری');

  String get sectionDevice => _t('Device', 'دستگاه');
  String get sectionNetwork => _t('Network', 'شبکه');
  String get sectionStatus => _t('Status', 'وضعیت');
  String get sectionActions => _t('Actions', 'عملیات');
  String get ipAddress => _t('IP address', 'آدرس IP');
  String get wifiNetwork => _t('Wi‑Fi', 'وای‌فای');
  String get copied => _t('Copied', 'کپی شد');
  String get unknown => _t('Unknown', 'نامشخص');

  String get noMeterTitle => _t('This plug does not measure electricity',
      'این سوکت مصرف برق را اندازه نمی‌گیرد');
  String get noMeterBody => _t(
      'Below is how long it was on and its latest on/off activity.',
      'در ادامه مدت روشن بودن و آخرین روشن و خاموش شدن‌ها را می‌بینید.');
  String get onToday => _t('On today', 'روشن در امروز');
  String get switchesToday => _t('Switched today', 'دفعات تغییر امروز');
  String get recentActivity => _t('Recent activity', 'فعالیت‌های اخیر');
  String get noActivity => _t('No activity yet.', 'هنوز فعالیتی ثبت نشده.');
  String get seeAll => _t('See all', 'مشاهده همه');
  String get turnedOnEv => _t('Turned on', 'روشن شد');
  String get turnedOffEv => _t('Turned off', 'خاموش شد');
  String get cameOnline => _t('Came online', 'آنلاین شد');
  String get wentOffline => _t('Went offline', 'آفلاین شد');
  String get faultTitle => _t('Problem found – plug turned off', 'خطا – سوکت خاموش شد');
  String get faultBody => _t(
      'The plug\'s safety check found a problem, so it turned itself off. It cannot be turned on from the app or its button until the problem is gone. Check the device connected to it. If this stays, contact support.',
      'بررسی ایمنی سوکت مشکلی پیدا کرد و سوکت خودش را خاموش کرد. تا وقتی مشکل برطرف نشود، نه از برنامه و نه با دکمه روشن نمی‌شود. وسیله وصل‌شده به آن را بررسی کنید. اگر برطرف نشد با پشتیبانی تماس بگیرید.');
  String get recoveringTitle => _t('Problem gone – checking for 20 seconds', 'خطا برطرف شد – ۲۰ ثانیه بررسی');
  String get recoveringBody => _t(
      'The plug waits 20 seconds to make sure it is safe. Then it goes back to how it was before the problem.',
      'سوکت ۲۰ ثانیه صبر می‌کند تا مطمئن شود ایمن است. بعد به حالت قبل از خطا برمی‌گردد.');
  String get lockedHint => _t('Locked off because of a problem', 'به خاطر خطا قفل و خاموش است');
  String get healthRecovering => _t('Checking…', 'در حال بررسی…');
  String get faultRecoveringEv => _t('Problem gone, checking', 'خطا برطرف شد، در حال بررسی');
  String get offByFault => _t('Because of a problem', 'به خاطر خطا');
  String get onAfterFault => _t('Back on after the problem cleared', 'پس از رفع خطا دوباره روشن شد');
  String get health => _t('Health', 'سلامت دستگاه');
  String get healthOk => _t('OK', 'سالم');
  String get healthError => _t('Problem', 'خطا');
  String get faultEv => _t('Reported a problem', 'خطا گزارش داد');
  String get faultClearedEv => _t('Problem cleared', 'خطا برطرف شد');
  String get healthUnknown => _t('Unknown while offline', 'نامشخص (آفلاین)');

  /// Offline explanation by reason, in plain words.
  String offlineTitle(String? reason) => switch (reason) {
        'reset' => _t('The plug was reset', 'سوکت ریست شد'),
        'wifi' => _t('The plug can\'t reach your Wi‑Fi', 'سوکت به وای‌فای وصل نمی‌شود'),
        _ => _t('No power or no internet', 'برق یا اینترنت سوکت قطع است'),
      };
  String offlineBody(String? reason) => switch (reason) {
        'reset' => _t(
            'It forgot its Wi‑Fi and is waiting to be added again. Tap + to set it up.',
            'سوکت وای‌فای را فراموش کرده و منتظر افزودن دوباره است. برای راه‌اندازی + را بزنید.'),
        'wifi' => _t(
            'Check that your router is on and the Wi‑Fi password has not changed. If it changed, use Change Wi‑Fi.',
            'روشن بودن مودم را بررسی کنید و اینکه رمز وای‌فای عوض نشده باشد. اگر عوض شده، «تغییر وای‌فای» را بزنید.'),
        _ => _t(
            'The plug stopped answering. Usually the power was cut (power outage or unplugged) or the home internet is down. It comes back by itself when power and internet return.',
            'سوکت دیگر پاسخ نمی‌دهد. معمولاً برق قطع شده (قطعی برق یا از پریز کشیده شده) یا اینترنت خانه قطع است. با برگشتن برق و اینترنت، خودش دوباره وصل می‌شود.'),
      };
  String get offlineShort => _t('no power or internet', 'قطع برق یا اینترنت');
  String offlineSince(String when) => _t('Offline since $when', 'آفلاین از $when');

  String offlineWhy(String? reason) => switch (reason) {
        'reset' => _t('reset on the plug', 'ریست روی سوکت'),
        'wifi' => _t('lost Wi‑Fi', 'قطع وای‌فای'),
        'timeout' => _t('stopped answering', 'بدون پاسخ'),
        'lost' => _t('power or internet cut', 'قطع برق یا اینترنت'),
        _ => '',
      };
  String backWhy(String? resetReason) => switch (resetReason) {
        'power_on' => _t('after a power cut', 'پس از قطع برق'),
        'reconnect' => _t('after an internet drop', 'پس از قطع اینترنت'),
        'crash' => _t('after an automatic restart', 'پس از راه‌اندازی مجدد خودکار'),
        'restart' => _t('after an update/restart', 'پس از به‌روزرسانی یا راه‌اندازی مجدد'),
        'reset_pin' => _t('after a restart', 'پس از راه‌اندازی مجدد'),
        _ => '',
      };
  String byWho(String initiator) => switch (initiator) {
        'user' => _t('from the app', 'از برنامه'),
        'device' => _t('on the plug', 'روی سوکت'),
        'system' => _t('automatic', 'خودکار'),
        _ => '',
      };
}
