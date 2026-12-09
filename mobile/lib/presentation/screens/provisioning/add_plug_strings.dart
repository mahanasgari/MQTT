import 'package:flutter/widgets.dart';

/// Copy for the Add-plug wizard (en + fa). Short, plain sentences that tell
/// the user exactly which button to press next.
class AddPlugStrings {
  AddPlugStrings._(this.fa);
  final bool fa;

  static AddPlugStrings of(BuildContext context) =>
      AddPlugStrings._(Localizations.localeOf(context).languageCode == 'fa');

  String _t(String en, String faText) => fa ? faText : en;

  // Shell
  String get title => _t('Add a plug', 'افزودن سوکت');
  String get back => _t('Back', 'بازگشت');
  String get startOver => _t('Start over', 'شروع مجدد');
  String get next => _t('Continue', 'ادامه');
  String get retry => _t('Try again', 'تلاش مجدد');
  String get cancel => _t('Cancel', 'انصراف');
  List<String> get stepLabels => fa
      ? ['آماده‌سازی', 'پیدا کردن', 'وای‌فای', 'اتصال', 'پایان']
      : ['Prepare', 'Find', 'Wi‑Fi', 'Connect', 'Done'];

  // Step 1 — prepare
  String get prepTitle => _t('Plug in your device', 'سوکت را به برق بزنید');
  String get prepBody => _t(
      'Plug the device into a power socket. You will hear one click and the light will start blinking fast.',
      'دستگاه را به برق بزنید. یک بار صدای قطع و وصل رله را می‌شنوید و چراغ شروع به چشمک زدن سریع می‌کند.');
  String get prepHave24 => _t(
      'Have your home Wi‑Fi name and password ready (2.4 GHz network).',
      'نام و رمز وای‌فای خانه (شبکه ۲.۴ گیگاهرتز) را آماده کنید.');
  String get prepBlinking => _t('The light is blinking fast', 'چراغ سریع چشمک می‌زند');
  String get prepNotBlinking => _t('The light is NOT blinking fast', 'چراغ سریع چشمک نمی‌زند');
  String get resetTitle => _t('Reset the plug', 'ریست کردن سوکت');
  String get resetBody => _t(
      'Press and hold the button on the plug for 5 seconds, then let go. The light will blink fast.',
      'دکمه روی سوکت را ۵ ثانیه نگه دارید و رها کنید. چراغ سریع چشمک می‌زند.');
  String get resetDone => _t('Done, it blinks fast now', 'انجام شد، الان سریع چشمک می‌زند');

  // Step 2 — find
  String get findTitle => _t('Find your plug', 'پیدا کردن سوکت');
  String get findSearching => _t('Searching for plugs nearby…', 'در حال جستجوی سوکت‌های اطراف…');
  String get searchAgain => _t('Search again', 'جستجوی دوباره');
  String get findFoundHint => _t('Tap your plug to connect.', 'روی سوکت خود بزنید تا وصل شوید.');
  String get findNone => _t(
      'No plug found yet. Keep the phone close to the plug.',
      'هنوز سوکتی پیدا نشد. گوشی را نزدیک سوکت نگه دارید.');
  String get connectShort => _t('Connect', 'اتصال');
  String get connectThis => _t('Connect', 'اتصال به این دستگاه');
  String get connecting => _t('Connecting to the plug…', 'در حال اتصال به سوکت…');
  String get approveDialog => _t(
      'If Android asks “Connect to device?”, tap Connect.',
      'اگر اندروید پرسید «اتصال به دستگاه؟»، دکمه اتصال را بزنید.');
  String get plugFound => _t('Plug found and connected', 'دستگاه یافت شد و به آن متصل شدیم');
  String get manualMethods => _t('Manual method', 'روش دستی');
  String get bySerial => _t('Search by serial', 'جستجو با سریال');
  String get serialHint => _t('Serial on the device, e.g. SP00B60632', 'سریال روی دستگاه، مثلاً SP00B60632');
  String get byName => _t('Search by network name', 'جستجو با نام شبکه');
  String get nameHint => _t('Network name on the device, e.g. SmartPlug-0632', 'نام شبکه روی دستگاه، مثلاً SmartPlug-0632');
  String get bySettings => _t('Connect from phone settings', 'اتصال دستی از تنظیمات گوشی');
  String get settingsBody => _t(
      'Open Wi‑Fi settings, join the network named SmartPlug-XXXX (no password), then come back here.',
      'تنظیمات وای‌فای را باز کنید، به شبکه SmartPlug-XXXX (بدون رمز) وصل شوید و به برنامه برگردید.');
  String get openSettings => _t('Open Wi‑Fi settings', 'باز کردن تنظیمات وای‌فای');
  String get iConnected => _t('I’m connected', 'وصل شدم');
  String get notReachable => _t(
      'Could not reach the plug. Make sure the phone is joined to SmartPlug-XXXX.',
      'به سوکت دسترسی نداریم. مطمئن شوید گوشی به شبکه SmartPlug-XXXX وصل است.');
  String get connectFailed => _t(
      'Could not connect to the plug. Try again, or use a manual method.',
      'اتصال به سوکت انجام نشد. دوباره تلاش کنید یا از روش دستی استفاده کنید.');
  String get needLocation => _t(
      'Turn on Location so the phone can see nearby Wi‑Fi.',
      'لوکیشن گوشی را روشن کنید تا شبکه‌های اطراف دیده شوند.');
  String get needWifi => _t('Turn on the phone’s Wi‑Fi.', 'وای‌فای گوشی را روشن کنید.');
  String get needPermission => _t(
      'Allow location permission so the app can find the plug.',
      'اجازه دسترسی به موقعیت را بدهید تا برنامه بتواند سوکت را پیدا کند.');
  String get openAppSettings => _t('Open app settings', 'تنظیمات برنامه');
  // Phone Wi‑Fi / Location off
  String get wifiOffTitle => _t('Your phone’s Wi‑Fi is off', 'وای‌فای گوشی شما خاموش است');
  String get wifiOffBody => _t(
      'The app finds and sets up the plug over Wi‑Fi. Turn Wi‑Fi on — you don’t need to connect to any network. We continue by ourselves as soon as it is on.',
      'برنامه سوکت را از طریق وای‌فای پیدا و راه‌اندازی می‌کند. وای‌فای را روشن کنید؛ لازم نیست به شبکه‌ای وصل شوید. به محض روشن شدن، خودمان ادامه می‌دهیم.');
  String get locationOffTitle => _t('Location is off', 'لوکیشن (موقعیت مکانی) خاموش است');
  String get locationOffBody => _t(
      'Android only shows nearby Wi‑Fi networks (like your plug) when Location is on. The app does not track where you are.',
      'اندروید فقط وقتی لوکیشن روشن باشد شبکه‌های وای‌فای اطراف (مثل سوکت شما) را نشان می‌دهد. برنامه موقعیت شما را ذخیره نمی‌کند.');
  String get turnOnWifi => _t('Turn on Wi‑Fi', 'روشن کردن وای‌فای');
  String get waitingForRadio => _t('Waiting for you to turn it on…', 'منتظر روشن شدن…');
  String get radiosOn => _t('Wi‑Fi is on. Searching for your plug…', 'وای‌فای روشن شد. در حال جستجوی سوکت…');
  String get later => _t('Later', 'بعداً');
  String get close => _t('Close', 'بستن');

  // Connect-to-plug pop-up
  String connectingTo(String ssid) => _t('Connecting to $ssid', 'در حال اتصال به $ssid');
  String get connStepApprove => _t('Joining the plug’s Wi‑Fi', 'اتصال به وای‌فای سوکت');
  String get connStepApproveHint => _t(
      'Android will show a window “Connect to device?”. Tap Connect.',
      'اندروید پنجره «اتصال به دستگاه؟» را نشان می‌دهد. دکمه «اتصال» را بزنید.');
  String get connStepTalk => _t('Talking to the plug', 'برقراری ارتباط با سوکت');
  String get connectedTitle => _t('Connected to the plug', 'به سوکت وصل شدیم');
  String get connectFailedTitle => _t('Could not connect to the plug', 'اتصال به سوکت انجام نشد');
  String get turnOnLocation => _t('Turn on Location', 'روشن کردن لوکیشن');

  String get vpnOn => _t(
      'A VPN is on. Turn off your VPN (e.g. v2ray) while adding the plug, then try again.',
      'وی‌پی‌ان روشن است. هنگام افزودن سوکت وی‌پی‌ان (مثل v2ray) را خاموش کنید و دوباره تلاش کنید.');
  String get vpnConnectFailed => _t(
      'Could not reach the plug because a VPN is on. Turn off the VPN and tap Connect again.',
      'به خاطر روشن بودن وی‌پی‌ان به سوکت دسترسی نداریم. وی‌پی‌ان را خاموش کنید و دوباره اتصال را بزنید.');

  // Step 3 — Wi-Fi
  String get wifiTitle => _t('Choose your home Wi‑Fi', 'وای‌فای خانه را انتخاب کنید');
  String get wifiBody => _t('The plug works only with 2.4 GHz networks.', 'سوکت فقط با شبکه ۲.۴ گیگاهرتز کار می‌کند.');
  String get wifiScanning => _t('Looking for Wi‑Fi networks…', 'در حال جستجوی شبکه‌ها…');
  String get wifiNone => _t('No networks found.', 'شبکه‌ای پیدا نشد.');
  String get showAll => _t('Show all networks', 'نمایش همه شبکه‌ها');
  String get wifiManual => _t('Type network name', 'ورود دستی نام شبکه');
  String get wifiName => _t('Wi‑Fi name', 'نام وای‌فای');
  String get wifiPassword => _t('Wi‑Fi password', 'رمز وای‌فای');
  String get wifiSaved => _t('Saved password filled in', 'رمز ذخیره‌شده وارد شد');
  String get band5 => _t('Seen as 5 GHz — works only if the router also has 2.4 GHz',
      'به صورت ۵ گیگاهرتز دیده شد — فقط اگر روتر ۲.۴ گیگاهرتز هم دارد کار می‌کند');
  String get band24 => _t('2.4 GHz', '۲.۴ گیگاهرتز');
  String get passwordShort => _t('Wi‑Fi passwords are at least 8 characters.', 'رمز وای‌فای حداقل ۸ کاراکتر است.');
  String get sendToPlug => _t('Send to plug', 'ارسال به دستگاه');
  String get sending => _t('Sending to the plug…', 'در حال ارسال به دستگاه…');
  String get sendFailed => _t(
      'The plug did not receive it. Stay close to the plug and try again.',
      'اطلاعات به سوکت نرسید. نزدیک سوکت بمانید و دوباره ارسال کنید.');
  String get errWrongPassword => _t(
      'The plug could not join: the Wi‑Fi password is wrong. Check it and send again.',
      'سوکت وصل نشد: رمز وای‌فای اشتباه است. رمز را بررسی و دوباره ارسال کنید.');
  String get errNoSsid => _t(
      'The plug could not find this network. Is it a 2.4 GHz network and close enough?',
      'سوکت این شبکه را پیدا نکرد. آیا شبکه ۲.۴ گیگاهرتز است و به اندازه کافی نزدیک است؟');
  String get errTimeout => _t(
      'The plug could not join this network. Check the name and password.',
      'سوکت به این شبکه وصل نشد. نام و رمز را بررسی کنید.');

  // Step 4 — connecting / verify
  String get joinTitle => _t('Connecting the plug to Wi‑Fi', 'دستگاه در حال اتصال به وای‌فای شماست');
  String get joinBody => _t(
      'The light blinks slower while it connects. This takes up to a minute.',
      'در این مدت چراغ آرام‌تر چشمک می‌زند. تا یک دقیقه طول می‌کشد.');
  String get stageInternet => _t('Bringing your phone back online', 'بازگرداندن اینترنت گوشی');
  String get stageRegister => _t('Adding the plug to your account', 'افزودن سوکت به حساب شما');
  String get stageOnline => _t('Waiting for the plug to come online', 'منتظر آنلاین شدن سوکت');
  String get failJoinTitle => _t('The plug could not join your Wi‑Fi', 'سوکت به وای‌فای شما وصل نشد');
  String get failJoinBody => _t(
      'Usually the password is wrong or the network is 5 GHz. We will reconnect to the plug so you can try again.',
      'معمولاً رمز اشتباه است یا شبکه ۵ گیگاهرتز است. دوباره به سوکت وصل می‌شویم تا اطلاعات را اصلاح کنید.');
  String get failCloudTitle => _t('The plug is on Wi‑Fi but not online yet', 'سوکت به وای‌فای وصل است اما هنوز آنلاین نشده');
  String get failCloudBody => _t(
      'Check that your router has internet. The light blinks twice every 2 seconds when the router has no internet.',
      'اینترنت روتر را بررسی کنید. اگر روتر اینترنت نداشته باشد چراغ هر ۲ ثانیه دو بار چشمک می‌زند.');
  String get checkAgain => _t('Check again', 'بررسی مجدد');
  String get fixWifi => _t('Fix Wi‑Fi details', 'اصلاح اطلاعات وای‌فای');
  String get noInternetPhone => _t(
      'Your phone has no internet. Connect it to your home Wi‑Fi or mobile data.',
      'گوشی اینترنت ندارد. آن را به وای‌فای خانه یا اینترنت همراه وصل کنید.');
  String get ownedTitle => _t('This plug belongs to another account', 'این سوکت متعلق به حساب دیگری است');
  String get ownedBody => _t(
      'The plug is connected to Wi‑Fi, but it is registered to someone else. Ask the owner to share it with your phone number, or to remove it so you can add it.',
      'سوکت به وای‌فای وصل شد، اما در حساب شخص دیگری ثبت شده است. از مالک بخواهید آن را با شماره شما به اشتراک بگذارد، یا حذفش کند تا بتوانید اضافه‌اش کنید.');
  String get backHome => _t('Back to my devices', 'بازگشت به دستگاه‌ها');
  String get alreadyOwned => _t(
      'This plug is already registered to another home. Ask its owner to remove it or share it with you.',
      'این سوکت قبلاً در خانه دیگری ثبت شده است. از مالک بخواهید آن را حذف یا با شما به اشتراک بگذارد.');

  // Step 5 — done
  String get doneTitle => _t('Plug added!', 'دستگاه با موفقیت اضافه شد');
  String get doneBody => _t('Give it a name so you can find it easily.', 'برای دستگاه یک نام انتخاب کنید.');
  String get nameLabel => _t('Name', 'نام دستگاه');
  String get defaultName => _t('Smart plug', 'سوکت هوشمند');
  List<String> get nameIdeas => fa
      ? ['لامپ اتاق', 'کولر', 'آبگرمکن', 'تلویزیون', 'پنکه']
      : ['Room lamp', 'Air cooler', 'Water heater', 'TV', 'Fan'];
  String get finish => _t('Finish', 'پایان');
  String get addAnother => _t('Add another plug', 'افزودن دستگاه دیگر');

  // Resume
  String get resumeTitle => _t('Continue where you left off?', 'ادامه از همان مرحله؟');
  String get resumeBody => _t('You were adding a plug. Check if it came online.', 'در حال افزودن یک سوکت بودید. بررسی کنیم آنلاین شده یا نه.');
  String get resumeYes => _t('Continue', 'ادامه');
  String get resumeNo => _t('Start a new setup', 'شروع از اول');
  String get myHome => _t('My home', 'خانه من');
  String get chooseHome => _t('Add the plug to which home?', 'سوکت به کدام خانه اضافه شود؟');
  String get prepAccountFailed => _t(
      'Could not reach the server. Check your internet and try again.',
      'به سرور دسترسی نداریم. اینترنت را بررسی کنید و دوباره تلاش کنید.');
}
