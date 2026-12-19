// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class LAr extends L {
  LAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'نور';

  @override
  String get unitM => 'م';

  @override
  String get unitKm => 'كم';

  @override
  String get todaysLight => 'نور اليوم';

  @override
  String get fullLightToday => 'اكتمل نور اليوم';

  @override
  String get hardDayHeading => 'يوم صعب · اخرج من الباب فقط';

  @override
  String ofGoal(String goal) {
    return 'من $goal';
  }

  @override
  String get cardHardDay => 'ليوم صعب';

  @override
  String cardFoundAt(String distance) {
    return 'وجدته اليوم عند $distance';
  }

  @override
  String get cardBeforeFirstStep => 'قبل الخطوة الأولى';

  @override
  String get everyLightFound => 'وجدت كل أنوار اليوم.';

  @override
  String nextLightIn(String distance) {
    return 'النور التالي بعد $distance';
  }

  @override
  String get tooltipCollection => 'النور الذي وجدته';

  @override
  String get tooltipSettings => 'الإعدادات';

  @override
  String get tooltipAnotherWay => 'طريق آخر';

  @override
  String get goOut => 'اخرج';

  @override
  String get walkMore => 'امشِ قليلًا بعد';

  @override
  String get hardDay => 'يوم صعب';

  @override
  String get newWay => 'طريق جديد';

  @override
  String get weather => 'الطقس';

  @override
  String get stepsOff => 'عدّ الخطوات متوقف';

  @override
  String get stepsOffBody => 'لا يرى نور مشيك حتى تسمح بعدّ الخطوات.';

  @override
  String get turnOn => 'تشغيل';

  @override
  String get lightFound => 'وجدت نورًا';

  @override
  String get weatherQuestion => 'كيف الجو في الخارج؟';

  @override
  String get weatherRain => 'مطر';

  @override
  String get weatherCold => 'برد';

  @override
  String get weatherHeat => 'حر';

  @override
  String get weatherDark => 'ظلام';

  @override
  String get weatherGrey => 'غائم';

  @override
  String get weatherRainTip =>
      'سترة للمطر أو مظلة، وحذاء لا يضره البلل. المطر يصفّي الهواء والذهن.';

  @override
  String get weatherColdTip =>
      'طبقات من الملابس، وقبعة وقفازان. امشِ بخطى سريعة في الدقائق الخمس الأولى وستدفأ.';

  @override
  String get weatherHeatTip =>
      'اخرج باكرًا أو متأخرًا، وفي الظل. خذ معك ماء، وقبعة، والبس ثيابًا خفيفة.';

  @override
  String get weatherDarkTip =>
      'شوارع مضاءة تعرفها، وشيء فاتح اللون تلبسه، ومصباح الهاتف إن احتجت إليه.';

  @override
  String get weatherGreyTip =>
      'الأيام الغائمة أحوج ما تكون إلى النور. عشر دقائق في الخارج ترفع اليوم كله.';

  @override
  String get rainIsMercy => 'المطر رحمة';

  @override
  String get goOutInRain => 'اخرج تحت المطر';

  @override
  String get goOutAnyway => 'اخرج على كل حال';

  @override
  String get newWay0 => 'اسلك شارعًا لم تمشِ فيه من قبل.';

  @override
  String get newWay1 =>
      'عند أول منعطف، انعطف إلى غير الجهة التي تنعطف إليها دائمًا.';

  @override
  String get newWay2 => 'امشِ حتى ترى ثلاث أشجار، ثم اختر اتجاهًا جديدًا.';

  @override
  String get newWay3 => 'امشِ نحو أشد أجزاء السماء ضياءً.';

  @override
  String get newWay4 => 'ابحث عن مكان لم تقف فيه من قبل، وقف فيه لحظة.';

  @override
  String get newWay5 => 'امشِ إلى أقرب مسجد، وارجع من طريق آخر.';

  @override
  String get newWay6 => 'اتبع أول طائر تراه، ما استطعت.';

  @override
  String get newWay7 => 'امشِ والريح خلفك، ثم استقبلها في طريق العودة.';

  @override
  String get newWay8 => 'ارفع بصرك عند كل منعطف: نافذة، سقف، السماء.';

  @override
  String get newWay9 => 'انعطف يمينًا عند كل منعطف ثانٍ.';

  @override
  String get newWay10 => 'امشِ إلى طرف حيّك، وانظر إلى ما بعده.';

  @override
  String get newWay11 => 'اختر أهدأ شارع تجده.';

  @override
  String get walkingIntoLight => 'تمشي نحو النور';

  @override
  String get walkingInRain => 'تمشي تحت المطر';

  @override
  String walkSteps(String steps, String time) {
    return '$steps خطوة · $time';
  }

  @override
  String walkNoSensor(String time) {
    return '$time · هاتفك يعدّ الخطوات';
  }

  @override
  String get pocket => 'يمكنك وضع الهاتف في جيبك.';

  @override
  String get finishWalk => 'إنهاء المشي';

  @override
  String get wentOut => 'لقد خرجت.';

  @override
  String get steppedOut => 'خطوت إلى الخارج.';

  @override
  String get underMinute => 'أقل من دقيقة';

  @override
  String minutes(String n) {
    return '$n دقيقة';
  }

  @override
  String get inTheRain => 'تحت المطر';

  @override
  String get lightsFound => 'وجدت أنوارًا';

  @override
  String get everyStepCounts => 'كل خطوة تُحسب، حتى الصغيرة.';

  @override
  String get done => 'تم';

  @override
  String get tagline => 'امشِ نحو النور.';

  @override
  String get begin => 'ابدأ';

  @override
  String get everyStepBringsLight => 'كل خطوة\nتجلب نورًا';

  @override
  String get welcomeBody =>
      'يبدأ يومك في الليل. وكلما مشيت، أشرقت الشمس على طريقك. وفي الطريق تجد آيات وأحاديث عن المشي والأمل والنور.';

  @override
  String get welcomeHarder =>
      'مطر، برد، يوم صعب، مكان فيه ذكريات قديمة: لكلٍّ منها في نور مخرج صغير.';

  @override
  String get next => 'التالي';

  @override
  String get yourDailyLight => 'نورك اليومي';

  @override
  String get dailyLightQuestion =>
      'كم تمشي كل يوم حتى يكتمل النور؟ يمكنك تغييره متى شئت.';

  @override
  String get yourStepsFromPhone => 'خطواتك، من هاتفك';

  @override
  String get onlyStepCount =>
      'خطواتك تبقى على هذا الهاتف، ولا شيء يغادره. الموقع اختياري.';

  @override
  String get start => 'لنبدأ';

  @override
  String get allowStepCounting => 'السماح بعدّ الخطوات';

  @override
  String get oneMoment => 'لحظة…';

  @override
  String get counterTitle => 'عدّ الخطوات · ضروري';

  @override
  String get counterOn => 'مسموح. تُحسب خطواتك، حتى التي تمشيها ونور مغلق.';

  @override
  String get counterOff =>
      'يحتاج نور إلى إذن «النشاط البدني» في أندرويد ليعدّ خطواتك. وبدونه لا يتحرك شيء.';

  @override
  String get healthConnectTitle => 'Health Connect · مُستحسن';

  @override
  String get healthConnectOn =>
      'متصل. حين يحفظ هاتفك أو تطبيق لياقة خطواتك فيه، يرى نور أيضًا متى مشيت.';

  @override
  String get healthConnectOff =>
      'يتيح لنور أن يرى متى مشيت وهو مغلق، والخطوات التي فاتت عدّاد هاتفك، كما قبل إعادة التشغيل.';

  @override
  String get connectHealthConnect => 'ربط Health Connect';

  @override
  String get settings => 'الإعدادات';

  @override
  String get language => 'اللغة';

  @override
  String get languagePhone => 'لغة الهاتف';

  @override
  String get dailyLightNote => 'يكتمل النور حين تبلغه، وكل خطوة تقرّبك منه.';

  @override
  String get yourHeight => 'طولك';

  @override
  String cm(String n) {
    return '$n سم';
  }

  @override
  String strideNote(String cm) {
    return 'لطول خطوتك: $cm سم للخطوة.';
  }

  @override
  String get dailyReminder => 'تذكير يومي بالمشي';

  @override
  String get remindMe => 'ذكّرني بالمشي';

  @override
  String get remindNote =>
      'إشعار هادئ واحد في اليوم (بلا صوت)، فقط في الأيام التي لم تبلغ فيها نورك بعد.';

  @override
  String get notificationsOff => 'الإشعارات متوقفة لنور في إعدادات هاتفك.';

  @override
  String get openSettings => 'فتح الإعدادات';

  @override
  String get time => 'الوقت';

  @override
  String reminderToday(String time) {
    return 'التالي: اليوم نحو الساعة $time.';
  }

  @override
  String reminderPassed(String time) {
    return 'التالي: غدًا نحو الساعة $time.';
  }

  @override
  String reminderFull(String time) {
    return 'التالي: غدًا نحو الساعة $time. اكتمل نور اليوم، فلا تذكير اليوم.';
  }

  @override
  String get yourData => 'بياناتك';

  @override
  String get dataNote =>
      'كل شيء يبقى على هذا الهاتف. لا يقرأ نور إلا ما تأذن به، وسياسة الخصوصية تبيّن ماذا ولماذا. لا حساب أبدًا.';

  @override
  String get privacyPolicy => 'سياسة الخصوصية';

  @override
  String get forgetTitle => 'حذف كل المشي؟';

  @override
  String get forgetBody =>
      'مسافاتك والنور الذي وجدته وما حفظه نور عن مشيك. وتبقى إعداداتك وأماكنك.';

  @override
  String get keep => 'إبقاء';

  @override
  String get forget => 'حذف';

  @override
  String get forgetAllWalks => 'حذف كل المشي';

  @override
  String get yourLight => 'نورك';

  @override
  String get namesOfAllah => 'أسماء الله الحسنى';

  @override
  String get namesOrder => 'بترتيب جامع الترمذي ٣٥٠٧';

  @override
  String get namesAbout => 'عن الأسماء التسعة والتسعين';

  @override
  String get namesAboutHadith =>
      'الحديث الذي فيه أن لله تسعة وتسعين اسمًا من أحصاها دخل الجنة صحيح: في صحيح البخاري ٢٧٣٦ وصحيح مسلم ٢٦٧٧.';

  @override
  String get namesAboutList =>
      'أما سرد الأسماء نفسه فليس من كلام النبي ﷺ، وإنما جاء في جامع الترمذي ٣٥٠٧، ورأى كثير من أهل الحديث، ومنهم ابن حجر، أنه مُدرج من بعض الرواة. وقد جمع العلماء الأسماء من القرآن والسنة، وتختلف قوائمهم قليلًا. ونور يتبع قائمة الترمذي، وهي التي عليها أكثر الكتب.';

  @override
  String get namesAboutMore =>
      'وأسماء الله ليست محصورة في هذه التسعة والتسعين. قال النووي إن العلماء اتفقوا على أن هذا الحديث ليس فيه حصر لأسمائه سبحانه، وإنما المقصود الإخبار عن ثواب هذه. وليس في هذا العالم شيء يشبهه: ﴿لَيْسَ كَمِثْلِهِۦ شَىْءٌ﴾ (الشورى ١١).';

  @override
  String get namesReferences => 'المراجع';

  @override
  String get namesRefIbnHajar => 'ابن حجر، فتح الباري';

  @override
  String get namesRefNawawi => 'النووي، شرح صحيح مسلم';

  @override
  String get namesToday => 'اسم اليوم';

  @override
  String namesProgress(int count) {
    return '$count من ٩٩ · اسم جديد كل يوم';
  }

  @override
  String namesShowVerses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اعرض الآيات الـ$count',
      few: 'اعرض الآيات الـ$count',
      two: 'اعرض الآيتين',
      one: 'اعرض الآية',
    );
    return '$_temp0';
  }

  @override
  String get namesShowHadith => 'اعرض الحديث';

  @override
  String get namesNotInQuran =>
      'لم يرد هذا الاسم بلفظه في القرآن، وورد في سرد الأسماء عند الترمذي.';

  @override
  String get namesByMeaning =>
      'لم يرد هذا الاسم بلفظه في القرآن، وفي هذه الآيات معناه منسوبًا إلى الله بلفظ من جذره.';

  @override
  String get namesAllahVerses =>
      'يُذكر اسم الله في القرآن كله، وهذه الآيات التي فيها: «أنا الله» و«هو الله».';

  @override
  String get namesHadithByMeaning =>
      'وفي هذا الحديث معناه منسوبًا إلى الله بلفظ من جذره.';

  @override
  String foundOf(String count, String total) {
    return 'وجدت $count من $total';
  }

  @override
  String totals(String all, String week) {
    return '$all إجمالًا · $week هذا الأسبوع';
  }

  @override
  String get alongEachDay => 'في طريق كل يوم';

  @override
  String get alongLongPath => 'في الطريق الطويل';

  @override
  String get harderDays => 'في الأيام الأصعب';

  @override
  String get whyWeWalk => 'لماذا نمشي';

  @override
  String waitingWalks(String count) {
    return '$count أخرى تنتظرك في مشيك. لكل يوم طريق جديد.';
  }

  @override
  String waitingHarder(String count) {
    return '$count أخرى تنتظرك في الأيام الصعبة وفي المشي تحت المطر.';
  }

  @override
  String walkKmInAll(String km) {
    return 'امشِ $km كم إجمالًا';
  }

  @override
  String get fromQuran => 'من القرآن';

  @override
  String get fromSunnah => 'من السنة';

  @override
  String couldNotOpen(String site) {
    return 'تعذّر فتح $site.';
  }

  @override
  String get reminder0 => 'ما رأيك بمشي قصير؟ حتى خمس دقائق تُحتسب.';

  @override
  String get reminder1 => 'الهواء النقي بانتظارك. هيا بنا؟';

  @override
  String get reminder2 => 'مشيك لهذا اليوم بانتظارك متى كنت مستعدًا.';

  @override
  String get reminder3 => 'مشي قصير الآن، ويصبح باقي اليوم أخفّ.';

  @override
  String get reminder4 => 'السماء مختلفة كل يوم. تعالَ وانظر إلى سماء اليوم.';

  @override
  String get reminder5 => 'نور اليوم ما زال ينتظر أن تجده. جولة قصيرة؟';

  @override
  String get reminder6 => 'مطرًا كان أو شمسًا، خطوات قليلة في الخارج تفيدك.';

  @override
  String get prayerWidgetOnHome => 'الودجت على الشاشة الرئيسية';

  @override
  String get prayerWidgetAdd => 'أضف ودجت أوقات الصلاة';

  @override
  String get prayerWidgetAdded => 'ودجت أوقات الصلاة مُضاف بالفعل.';

  @override
  String get prayerWidgetAddHint =>
      'بضغطة واحدة يظهر ودجت أوقات الصلاة على شاشتك الرئيسية.';

  @override
  String get prayerWidgetPinManually =>
      'اضغط مطولًا على الشاشة الرئيسية، ثم على «الودجات»، ثم اختر Nūr.';

  @override
  String get prayerMethod => 'طريقة الحساب';

  @override
  String get prayerForArea => 'مختارة لمنطقتك';

  @override
  String get prayerOtherMethods => 'طرق أخرى';

  @override
  String get prayerMethodMwl => 'رابطة العالم الإسلامي';

  @override
  String get prayerMethodIsna => 'الجمعية الإسلامية لأمريكا الشمالية';

  @override
  String get prayerMethodEgypt => 'الهيئة المصرية العامة للمساحة';

  @override
  String get prayerMethodMakkah => 'أم القرى، مكة المكرمة';

  @override
  String get prayerMethodKarachi => 'جامعة العلوم الإسلامية، كراتشي';

  @override
  String get prayerMethodTurkey => 'رئاسة الشؤون الدينية، تركيا';

  @override
  String get prayerMethodDubai => 'دبي';

  @override
  String get prayerMethodQatar => 'قطر';

  @override
  String get prayerMethodKuwait => 'الكويت';

  @override
  String get prayerMethodSeasia => 'إندونيسيا، ماليزيا، سنغافورة';

  @override
  String get asrMajority => 'الشافعية والمالكية والحنابلة';

  @override
  String get asrMajorityNote => 'حين يصير ظل الشيء مثله';

  @override
  String get asrHanafi => 'الحنفية';

  @override
  String get asrHanafiNote => 'حين يصير ظل الشيء مثليه';

  @override
  String get prayerTapToMove => 'اضغط على الوقت لتعديله حسب مسجدك.';

  @override
  String get prayerFromSunnah => 'من السنة';

  @override
  String prayerMinutes(String minutes) {
    return '$minutes د';
  }

  @override
  String get prayerReset => 'العودة إلى الأوقات المحسوبة';

  @override
  String get prayerCalculated =>
      'محسوبة على هاتفك لمكانك. جدول مسجدك هو المقدَّم.';

  @override
  String prayerSettingsSummary(String method, String asr) {
    return '$method · العصر: $asr';
  }

  @override
  String get prayerMoved => 'أوقات معدّلة حسب مسجدك';

  @override
  String get prayerFajr => 'الفجر';

  @override
  String get prayerDhuhr => 'الظهر';

  @override
  String get prayerJumuah => 'الجمعة';

  @override
  String get prayerAsr => 'العصر';

  @override
  String get prayerMaghrib => 'المغرب';

  @override
  String get prayerIsha => 'العشاء';

  @override
  String get prayerNext => 'الصلاة القادمة';

  @override
  String get prayerNow => 'الآن';

  @override
  String get prayerCountdown => 'خلال %s';

  @override
  String get prayerWidgetOff => 'فعّل مواقيت الصلاة في إعدادات نور لتراها هنا.';

  @override
  String get qibla => 'القبلة';

  @override
  String get qiblaTurn => 'استدر حتى يشير السهم إلى الأعلى مباشرة.';

  @override
  String get qiblaCalibrate => 'معايرة البوصلة';

  @override
  String get qiblaCalibrateHow =>
      'أمسك هاتفك أمامك. أمِله إلى الأمام والخلف، ثم إلى اليمين واليسار، ثم أمسكه مستويًا وأدِره دورة كاملة. ببطء، مرتين.';

  @override
  String get qiblaCalibrateAway =>
      'افعل ذلك بعيدًا عن المعادن والأجهزة الإلكترونية، بعد إخراج الهاتف من أي غطاء أو حامل مغناطيسي.';

  @override
  String get qiblaMagnetTitle => 'البوصلة مضطربة هنا';

  @override
  String get qiblaMagnet =>
      'الحديد في الجدران والأرضيات، أو سيارة، أو أثاث معدني، أو غطاء أو حامل مغناطيسي، أو أجهزة إلكترونية قريبة، كلها تُضلّل البوصلة. جرّب مكانًا آخر، قرب نافذة أو في الخارج، بعد إخراج الهاتف من أي غطاء مغناطيسي.';

  @override
  String get qiblaAccuracyLow => 'دقة البوصلة: منخفضة';

  @override
  String get qiblaAccuracyMedium => 'دقة البوصلة: متوسطة';

  @override
  String get qiblaAccuracyHigh => 'دقة البوصلة: عالية';

  @override
  String get qiblaReady => 'البوصلة جاهزة.';

  @override
  String get qiblaCheck => 'هل يبدو السهم خاطئًا؟ عايِر البوصلة';

  @override
  String get qiblaNoCompass =>
      'لا يحتوي هذا الهاتف على حساس بوصلة، فلا يمكن لنور تحديد الاتجاه من هنا.';

  @override
  String get updateLocation => 'تحديث الموقع';

  @override
  String get locationFailed => 'تعذّر تحديد موقعك الآن. حاول مرة أخرى.';

  @override
  String get locationTitle => 'الموقع';

  @override
  String get permissions => 'الأذونات';

  @override
  String get locationAllowed =>
      'مسموح بها. يمكنك إيقافها في أي وقت من إعدادات هاتفك.';

  @override
  String get locationOff =>
      'متوقف. يواصل نور استخدام آخر مكان قرأه لمواقيت الصلاة والقبلة. اسمح بالموقع من جديد لتحديثه بعد انتقالك.';

  @override
  String get locationWhy =>
      'موقعك التقريبي، لمواقيت الصلاة أدناه والقبلة وتذكير الظهر، ولتظهر الشمس والقمر في السماء حيث هما فعلًا. في السفر تتبعك عبر المكان الذي يعرفه هاتفك أصلًا، دون تتبّعك. لا يُحفَظ إلا المكان الحالي، على هذا الهاتف. ويستخدمه أيضًا «احتساب التمشية في الخارج فقط» ليتحقق مما إذا كنت في أحد أماكنك. متوقف إلا أن تسمح به هنا.';

  @override
  String get locationWhyQibla =>
      'موقعك التقريبي، لاتجاه القبلة ومواقيت الصلاة. في السفر تتبعك عبر المكان الذي يعرفه هاتفك أصلًا، دون تتبّعك. لا يُحفَظ إلا المكان الحالي، على هذا الهاتف. متوقف إلا أن تسمح به هنا.';

  @override
  String get allowLocation => 'السماح بالموقع';

  @override
  String get forgetPlace => 'انسَ هذا المكان';

  @override
  String qiblaInfo(int degrees, String distance) {
    return '$degrees° من الشمال الحقيقي · $distance إلى الكعبة';
  }

  @override
  String get shapeYourNur => 'اضبط نور كما يناسبك';

  @override
  String get shapeBody =>
      'نور يرافق الجميع. فعّل ما يلائم يومك — كلّ هذا موجود في الإعدادات أيضًا، ويمكنك تغييره لاحقًا.';

  @override
  String get prayerTimes => 'مواقيت الصلاة';

  @override
  String get prayerTimesNote =>
      'تُحسب على هاتفك لمكانك دون تنزيل أي شيء. اختر طريقة الحساب ووقت العصر، أو عدّل الأوقات حسب مسجدك.';

  @override
  String get prayerLocationNote =>
      'تستخدم ميزات الصلاة موقعك التقريبي. لا شيء يغادر الهاتف، ويتوقّف استخدامه بمجرّد إيقافها.';

  @override
  String get skip => 'تخطّي';

  @override
  String get stepsLowTitle => 'خطوات اليوم تبدو قليلة؟';

  @override
  String get stepsLowHelp =>
      'إذا بدت خطوات اليوم قليلة بعد مشي ونور مغلق: بعض الهواتف (Oppo وXiaomi وHuawei وHonor) تُوقف مستشعر الخطوات بمجرد إطفاء الشاشة. في إعدادات الهاتف ← البطارية، اسمح لنور بالعمل في الخلفية، وأوقف أي قاعدة «توفير طاقة» أو «وضع السكون» عنه. ويساعد Health Connect أيضًا: تجده في إعدادات هاتفك منذ أندرويد 14، وفي Play Store على الهواتف الأقدم.';

  @override
  String get moreGoal => 'أكثر…';

  @override
  String get showPrayerTimes => 'إظهار مواقيت الصلاة اليوم';

  @override
  String get prayerSunrise => 'الشروق';

  @override
  String get angelsNote =>
      'الفجر والعصر أيضًا، كما جاء في الحديث، وقت تعاقب ملائكة الليل وملائكة النهار (صحيح مسلم ٦٣٢).';

  @override
  String sunnahAfterFajr(String times) {
    return 'بعد الفجر · $times';
  }

  @override
  String get sunnahAfterFajrHadith =>
      'عَنْ جَابِرِ بْنِ سَمُرَةَ، أَنَّ النَّبِيَّ صلى الله عليه وسلم كَانَ إِذَا صَلَّى الْفَجْرَ جَلَسَ فِي مُصَلاَّهُ حَتَّى تَطْلُعَ الشَّمْسُ حَسَنًا';

  @override
  String get sunnahAfterFajrSource => 'صحيح مسلم ٦٧٠';

  @override
  String sunnahDuha(String from) {
    return 'صلاة الضحى · من $from';
  }

  @override
  String get sunnahDuhaHadith =>
      'عَنْ أَبِي هُرَيْرَةَ ـ رضى الله عنه ـ قَالَ أَوْصَانِي خَلِيلِي صلى الله عليه وسلم بِثَلاَثٍ صِيَامِ ثَلاَثَةِ أَيَّامٍ مِنْ كُلِّ شَهْرٍ، وَرَكْعَتَىِ الضُّحَى، وَأَنْ أُوتِرَ قَبْلَ أَنْ أَنَامَ';

  @override
  String get sunnahDuhaSource => 'صحيح البخاري ١٩٨١ · صحيح مسلم ٧٢١';

  @override
  String get hijriNote =>
      'التقويم الهجري المحسوب (المدني). قد يختلف بيوم عن إعلان رؤية الهلال في مسجدك — هذا طبيعي، ولا يعني خطأ هنا.';

  @override
  String get widgetAppearance => 'مظهر الودجت';

  @override
  String get widgetBackground => 'الخلفية';

  @override
  String get widgetPanel => 'اللوحة';

  @override
  String get themeNight => 'ليلي';

  @override
  String get themeAmber => 'كهرماني';

  @override
  String get themeSage => 'مريمية';

  @override
  String get themePlain => 'بسيط';

  @override
  String get themeDawn => 'فجري';

  @override
  String get themeOasis => 'واحة';

  @override
  String get themeLantern => 'فانوس';

  @override
  String get themeDune => 'كثبان';

  @override
  String get themeBosphorus => 'البوسفور';

  @override
  String get themeRose => 'وردي';

  @override
  String get themeOwn => 'ألوانك';

  @override
  String get nextPrayerCaps => 'الصلاة القادمة';

  @override
  String get onlyOutdoor => 'احتساب التمشية في الخارج فقط';

  @override
  String get onlyOutdoorNote =>
      'الخطوات في الأماكن التي حدّدتها لا تُحتسب ضمن تمشية اليوم.';

  @override
  String get onlyOutdoorHow =>
      'يظل نور يحصيها، لكن لا يحتسبها ضمن التمشية. ولمعرفة ذلك يتحقق من موقعك الدقيق ما دام مفتوحًا، ويرسل إليه أندرويد متى مشيت وهو مغلق. تبقى أماكنك وبيانات مشيك على هذا الهاتف ويمكن حذفها في أي وقت.';

  @override
  String get placesNote =>
      'ما يصل إلى ثلاثة أماكن. الخطوات في هذه الأماكن تُحتسب ضمن مجموعك، لكن ليس ضمن نور اليوم.';

  @override
  String get addThisPlace => 'إضافة هذا المكان';

  @override
  String get saveUsualPlace => 'حفظه كمكان معتاد؟';

  @override
  String get placeName => 'الاسم';

  @override
  String get placeRadius => 'النطاق';

  @override
  String get cancel => 'إلغاء';

  @override
  String get save => 'حفظ';

  @override
  String get delete => 'حذف';

  @override
  String get yourUsualPlaces => 'أماكنك المعتادة';

  @override
  String get maxPlaces => 'الحد الأقصى 3 أماكن. احذف واحدًا لإضافة آخر.';

  @override
  String get placesNeedLocation =>
      'يحتاج نور إلى إذن الموقع لتثبيت الأماكن المعتادة.';

  @override
  String get needPrecise =>
      'تحتاج هذه الميزة إلى الموقع الدقيق — الموقع التقريبي غير كافٍ للتمييز بين أماكنك. اضغط فتح الإعدادات ثم اختر «دقيق» لموقع نور.';

  @override
  String get fixedTime => 'وقت ثابت';

  @override
  String get afterDhuhr => 'بعد الظهر';

  @override
  String get helpAndContact => 'المساعدة والتواصل';

  @override
  String get helpNote =>
      'سؤال أو فكرة أو شيء لا يعمل؟ راسلنا، فكل رسالة تُقرأ.';

  @override
  String get visitWebsite => 'زيارة الموقع';

  @override
  String get contactSupport => 'التواصل مع الدعم';

  @override
  String get aboutNur => 'عن نور';

  @override
  String get aboutNote =>
      'نور مجاني، بلا إعلانات وبلا حساب. لا تسجيلَ ولا دفعَ شيء.';

  @override
  String get tooltipQibla => 'اتجاه القبلة';

  @override
  String get aSign => 'آية';

  @override
  String get alongTheHours => 'في ساعات اليوم';

  @override
  String waitingHours(String count) {
    return '$count أخرى تنتظر مشيك عند الفجر وفي الضحى وقبل الغروب وعند المغرب وفي الليل.';
  }

  @override
  String get daysWalkedThisMonth => 'أيام خرجت فيها هذا الشهر';

  @override
  String get bestDay => 'أفضل يوم';

  @override
  String get bestWeek => 'أفضل أسبوع';

  @override
  String beingCounted(String amount) {
    return 'جارٍ احتساب $amount…';
  }

  @override
  String get countingAnyway => 'العدّ جارٍ على أي حال';

  @override
  String get placesHint =>
      'هل أنت في البيت الآن؟ ثبّته كي لا تُحسب خطواتك داخل البيت مشيًا.';

  @override
  String get placesHintYes => 'ثبّت هذا المكان';

  @override
  String get placesHintNo => 'لا، شكرًا';

  @override
  String askOutside(String amount, String from, String to) {
    return '$amount بين $from و$to بينما كان نور مغلقًا. هل كان ذلك في الخارج؟';
  }

  @override
  String askOutsideYesterday(String amount, String from, String to) {
    return 'أمس، $amount بين $from و$to بينما كان نور مغلقًا. هل كان ذلك في الخارج؟';
  }

  @override
  String askOutsideOn(String amount, String day, String from, String to) {
    return 'في $day، $amount بين $from و$to بينما كان نور مغلقًا. هل كان ذلك في الخارج؟';
  }

  @override
  String askOutsideSinceYesterday(String amount, String from) {
    return '$amount منذ أمس الساعة $from بينما كان نور مغلقًا. هل كان ذلك في الخارج؟';
  }

  @override
  String get yesOutside => 'نعم، في الخارج';

  @override
  String get noAtHome => 'لا، في البيت';

  @override
  String get countingFromNow =>
      'يبدأ العدّ من الآن. اربط Health Connect لتُحتسب خطواتك السابقة اليوم أيضًا.';

  @override
  String readOwnOn(String site) {
    return 'اقرأ على $site';
  }

  @override
  String readEnglishOn(String site) {
    return 'اقرأ على $site';
  }

  @override
  String get noteQuran => 'ترجمة المعنى (Saheeh International).';

  @override
  String get noteQuranEnglish =>
      'ترجمة المعنى بالإنجليزية (Saheeh International).';

  @override
  String get noteSunnah => 'ترجمة المعنى (sunnah.com).';

  @override
  String get noteSunnahEnglish => 'ترجمة المعنى (sunnah.com).';

  @override
  String get noteHadeethEnc => 'ترجمة المعنى (hadeethenc.com).';

  @override
  String get noteRussian =>
      'ملاحظة للقراء بالروسية: الترجمة الروسية ضمن التطبيق. اضغط لفتح الأصل مع العربية وحكم الحديث على sunnah.com.';

  @override
  String lastThird(String fajr) {
    return 'إنه الثلث الأخير من الليل، حتى $fajr — يراه كثيرون أقرب وقت لإجابة الدعاء (صحيح مسلم ٧٥٨).';
  }

  @override
  String get share => 'مشاركة';

  @override
  String get setAsWallpaper => 'تعيين كخلفية';

  @override
  String get wallpaperWhere => 'تعيين الخلفية على';

  @override
  String get wallpaperHome => 'الشاشة الرئيسية';

  @override
  String get wallpaperLock => 'شاشة القفل';

  @override
  String get wallpaperBoth => 'الشاشة الرئيسية وشاشة القفل';

  @override
  String get wallpaperSet => 'تم تعيين الخلفية';

  @override
  String get wallpaperFailed => 'تعذّر تعيين الخلفية.';

  @override
  String get shareFailed => 'تعذّر فتح المشاركة.';

  @override
  String get swipeForLights => 'اسحب لترى النور الذي وجدته';

  @override
  String cardFoundAgainAt(String distance) {
    return 'وجدته مرة أخرى اليوم عند $distance';
  }

  @override
  String get lightFoundAgain => 'وجدت نورًا مرة أخرى';
}
