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
  String get faultTitle => _t('The plug reports a problem', 'سوکت خطا گزارش می‌دهد');
  String get faultBody => _t(
      'The plug\'s safety check says something is wrong. Unplug it, check the device connected to it, then plug it in again. If this stays, contact support.',
      'بررسی ایمنی سوکت مشکلی را نشان می‌دهد. سوکت را از برق بکشید، وسیله وصل‌شده به آن را بررسی کنید و دوباره وصل کنید. اگر برطرف نشد با پشتیبانی تماس بگیرید.');
  String get health => _t('Health', 'سلامت دستگاه');
  String get healthOk => _t('OK', 'سالم');
  String get healthError => _t('Problem', 'خطا');
  String get faultEv => _t('Reported a problem', 'خطا گزارش داد');
  String get faultClearedEv => _t('Problem cleared', 'خطا برطرف شد');
  String byWho(String initiator) => switch (initiator) {
        'user' => _t('from the app', 'از برنامه'),
        'device' => _t('on the plug', 'روی سوکت'),
        'system' => _t('automatic', 'خودکار'),
        _ => '',
      };
}
