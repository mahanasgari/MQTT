import 'package:flutter/widgets.dart';

/// Texts for the notification settings (en + fa), plain words.
class NotifyStrings {
  NotifyStrings._(this.fa);
  final bool fa;

  static NotifyStrings of(BuildContext context) =>
      NotifyStrings._(Localizations.localeOf(context).languageCode == 'fa');

  String _t(String en, String faText) => fa ? faText : en;

  String get title => _t('Notifications', 'اعلان‌ها');
  String get loadFailed => _t('Could not load your notification settings. Check the internet and try again.',
      'تنظیمات اعلان بارگذاری نشد. اینترنت را بررسی کنید و دوباره تلاش کنید.');
  String get retry => _t('Try again', 'تلاش دوباره');
  String get saveFailed => _t('Could not save. Check the internet.', 'ذخیره نشد. اینترنت را بررسی کنید.');

  String get phoneSection => _t('On this phone', 'روی این گوشی');
  String get permOk => _t('Notifications are allowed', 'اعلان‌ها مجاز است');
  String get permOff => _t('Notifications are blocked', 'اعلان‌ها مسدود است');
  String get permOffHint => _t('Allow them, or you will not see any alert.',
      'اجازه دهید، وگرنه هیچ اعلانی نمی‌بینید.');
  String get allow => _t('Allow', 'اجازه دادن');
  String get batteryOk => _t('Works in the background', 'در پس‌زمینه کار می‌کند');
  String get batteryOff => _t('May stop to save battery', 'ممکن است برای صرفه‌جویی باتری متوقف شود');
  String get batteryHint => _t(
      'Tap Allow and choose "Allow" so alerts keep coming when the app is closed. On Samsung also set Battery to "Unrestricted".',
      'روی «اجازه دادن» بزنید و «اجازه» را انتخاب کنید تا وقتی برنامه بسته است هم اعلان بیاید. در سامسونگ، باتری را روی «نامحدود» بگذارید.');

  String get whereSection => _t('Where to tell me', 'کجا خبرم کن');
  String get viaApp => _t('App notifications', 'اعلان برنامه');
  String get viaAppSub => _t('On your phone, right away', 'روی گوشی، همان لحظه');
  String get viaBale => _t('Bale messages', 'پیام در بله');
  String viaBaleSub(String? bot) => _t('From ${bot != null ? '@$bot' : 'our bot'} in Bale',
      'از ${bot != null ? '@$bot' : 'ربات ما'} در بله');
  String get baleNotLinked => _t(
      'Bale is not linked yet. Open the bot, tap Start and share your phone number.',
      'بله هنوز وصل نشده. ربات را باز کنید، «شروع» را بزنید و شماره‌تان را بفرستید.');
  String get openBale => _t('Open Bale', 'باز کردن بله');
  String get viaSms => _t('SMS for problems', 'پیامک برای خطا');
  String get viaSmsSub => _t('Only when a plug you own has a problem. Works even without internet on your phone.',
      'فقط وقتی سوکتِ خودتان خطا دارد. حتی بدون اینترنت گوشی هم می‌رسد.');

  String get whatSection => _t('What to tell me', 'از چه چیزی خبرم کن');
  String get evFault => _t('Problems (plug turned off for safety)', 'خطا (سوکت برای ایمنی خاموش شد)');
  String get evRecovered => _t('Problem cleared', 'رفع خطا');
  String get evOffline => _t('Plug offline / back online', 'آفلاین شدن / آنلاین شدن سوکت');
  String get evOfflineSub => _t('For example a power cut. Short Wi‑Fi blips are ignored.',
      'مثلاً قطع برق. قطعی‌های کوتاه وای‌فای نادیده گرفته می‌شود.');
  String get evPower => _t('Turned on or off by someone else', 'روشن یا خاموش شدن توسط دیگران');
  String get evPowerSub => _t('The button on the plug, or another person', 'دکمه روی سوکت یا شخص دیگر');

  String get plugsSection => _t('Plugs', 'سوکت‌ها');
  String get plugsHint => _t('Turn off a plug to get no alerts about it.',
      'برای هر سوکتی که نمی‌خواهید اعلانش را بگیرید، خاموشش کنید.');
  String get noPlugs => _t('No plugs yet.', 'هنوز سوکتی ندارید.');

  String get sendTest => _t('Send me a test notification', 'یک اعلان آزمایشی بفرست');
  String get testSent => _t('Sent. It should appear in a few seconds.', 'فرستاده شد. تا چند ثانیه دیگر باید برسد.');
  String get testNone => _t('Nothing sent: turn on App notifications or Bale first.',
      'چیزی فرستاده نشد: اول «اعلان برنامه» یا «بله» را روشن کنید.');

  String get noInternetTitle => _t('No internet on your phone?', 'گوشی اینترنت ندارد؟');
  String get noInternetBody => _t(
      'If your phone is on the same Wi‑Fi as your plugs, it still checks them itself and warns you about problems. SMS alerts reach you even with no internet.',
      'اگر گوشی به همان وای‌فای سوکت‌ها وصل باشد، خودش سوکت‌ها را بررسی می‌کند و خطا را خبر می‌دهد. پیامک خطا حتی بدون اینترنت هم می‌رسد.');
}
