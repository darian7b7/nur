import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L
/// returned by `L.of(context)`.
///
/// Applications need to include `L.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L.localizationsDelegates,
///   supportedLocales: L.supportedLocales,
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
/// be consistent with the languages listed in the L.supportedLocales
/// property.
abstract class L {
  L(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L of(BuildContext context) {
    return Localizations.of<L>(context, L)!;
  }

  static const LocalizationsDelegate<L> delegate = _LDelegate();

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
    Locale('ar'),
    Locale('de'),
    Locale('en'),
    Locale('ru'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Nūr'**
  String get appTitle;

  /// No description provided for @unitM.
  ///
  /// In en, this message translates to:
  /// **'m'**
  String get unitM;

  /// No description provided for @unitKm.
  ///
  /// In en, this message translates to:
  /// **'km'**
  String get unitKm;

  /// No description provided for @todaysLight.
  ///
  /// In en, this message translates to:
  /// **'TODAY\'S LIGHT'**
  String get todaysLight;

  /// No description provided for @fullLightToday.
  ///
  /// In en, this message translates to:
  /// **'FULL LIGHT TODAY'**
  String get fullLightToday;

  /// No description provided for @hardDayHeading.
  ///
  /// In en, this message translates to:
  /// **'A HARD DAY · JUST STEP OUTSIDE'**
  String get hardDayHeading;

  /// No description provided for @ofGoal.
  ///
  /// In en, this message translates to:
  /// **'of {goal}'**
  String ofGoal(String goal);

  /// No description provided for @cardHardDay.
  ///
  /// In en, this message translates to:
  /// **'For a hard day'**
  String get cardHardDay;

  /// No description provided for @cardFoundAt.
  ///
  /// In en, this message translates to:
  /// **'Found today at {distance}'**
  String cardFoundAt(String distance);

  /// No description provided for @cardBeforeFirstStep.
  ///
  /// In en, this message translates to:
  /// **'Before the first step'**
  String get cardBeforeFirstStep;

  /// No description provided for @everyLightFound.
  ///
  /// In en, this message translates to:
  /// **'Every light of today found.'**
  String get everyLightFound;

  /// No description provided for @nextLightIn.
  ///
  /// In en, this message translates to:
  /// **'Next light in {distance}'**
  String nextLightIn(String distance);

  /// No description provided for @tooltipCollection.
  ///
  /// In en, this message translates to:
  /// **'The light you found'**
  String get tooltipCollection;

  /// No description provided for @tooltipSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tooltipSettings;

  /// No description provided for @tooltipAnotherWay.
  ///
  /// In en, this message translates to:
  /// **'Another way'**
  String get tooltipAnotherWay;

  /// No description provided for @goOut.
  ///
  /// In en, this message translates to:
  /// **'Go out'**
  String get goOut;

  /// No description provided for @walkMore.
  ///
  /// In en, this message translates to:
  /// **'Walk a little more'**
  String get walkMore;

  /// No description provided for @hardDay.
  ///
  /// In en, this message translates to:
  /// **'Hard day'**
  String get hardDay;

  /// No description provided for @newWay.
  ///
  /// In en, this message translates to:
  /// **'New way'**
  String get newWay;

  /// No description provided for @weather.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get weather;

  /// No description provided for @stepsOff.
  ///
  /// In en, this message translates to:
  /// **'Steps are off'**
  String get stepsOff;

  /// No description provided for @stepsOffBody.
  ///
  /// In en, this message translates to:
  /// **'Nūr can\'t see your walk until step counting is allowed.'**
  String get stepsOffBody;

  /// No description provided for @turnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOn;

  /// No description provided for @lightFound.
  ///
  /// In en, this message translates to:
  /// **'Light found'**
  String get lightFound;

  /// No description provided for @lightFoundMore.
  ///
  /// In en, this message translates to:
  /// **'Light found · more in your collection'**
  String get lightFoundMore;

  /// No description provided for @weatherQuestion.
  ///
  /// In en, this message translates to:
  /// **'What is it like outside?'**
  String get weatherQuestion;

  /// No description provided for @weatherRain.
  ///
  /// In en, this message translates to:
  /// **'Rain'**
  String get weatherRain;

  /// No description provided for @weatherCold.
  ///
  /// In en, this message translates to:
  /// **'Cold'**
  String get weatherCold;

  /// No description provided for @weatherHeat.
  ///
  /// In en, this message translates to:
  /// **'Heat'**
  String get weatherHeat;

  /// No description provided for @weatherDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get weatherDark;

  /// No description provided for @weatherGrey.
  ///
  /// In en, this message translates to:
  /// **'Grey'**
  String get weatherGrey;

  /// No description provided for @weatherRainTip.
  ///
  /// In en, this message translates to:
  /// **'A rain jacket or an umbrella, and shoes that can get wet. Rain clears the air and the mind.'**
  String get weatherRainTip;

  /// No description provided for @weatherColdTip.
  ///
  /// In en, this message translates to:
  /// **'Layers, a hat and gloves. Walk briskly for the first five minutes and you will be warm.'**
  String get weatherColdTip;

  /// No description provided for @weatherHeatTip.
  ///
  /// In en, this message translates to:
  /// **'Go early or late, in the shade. Water with you, a cap, light clothes.'**
  String get weatherHeatTip;

  /// No description provided for @weatherDarkTip.
  ///
  /// In en, this message translates to:
  /// **'Lit streets you know, something bright to wear, a light on your phone if you need it.'**
  String get weatherDarkTip;

  /// No description provided for @weatherGreyTip.
  ///
  /// In en, this message translates to:
  /// **'Grey days need the light most. Even ten minutes outside lifts the day.'**
  String get weatherGreyTip;

  /// No description provided for @rainIsMercy.
  ///
  /// In en, this message translates to:
  /// **'The rain is a mercy'**
  String get rainIsMercy;

  /// No description provided for @goOutInRain.
  ///
  /// In en, this message translates to:
  /// **'Go out in the rain'**
  String get goOutInRain;

  /// No description provided for @goOutAnyway.
  ///
  /// In en, this message translates to:
  /// **'Go out anyway'**
  String get goOutAnyway;

  /// No description provided for @newWay0.
  ///
  /// In en, this message translates to:
  /// **'Take a street you have never walked down.'**
  String get newWay0;

  /// No description provided for @newWay1.
  ///
  /// In en, this message translates to:
  /// **'At the first corner, turn the other way than you always do.'**
  String get newWay1;

  /// No description provided for @newWay2.
  ///
  /// In en, this message translates to:
  /// **'Walk until you have seen three trees, then choose a new direction.'**
  String get newWay2;

  /// No description provided for @newWay3.
  ///
  /// In en, this message translates to:
  /// **'Walk towards the brightest part of the sky.'**
  String get newWay3;

  /// No description provided for @newWay4.
  ///
  /// In en, this message translates to:
  /// **'Find a place you have never stood before, and stand there for a moment.'**
  String get newWay4;

  /// No description provided for @newWay5.
  ///
  /// In en, this message translates to:
  /// **'Walk to the nearest mosque, and back a different way.'**
  String get newWay5;

  /// No description provided for @newWay6.
  ///
  /// In en, this message translates to:
  /// **'Follow the first bird you see, as far as it goes.'**
  String get newWay6;

  /// No description provided for @newWay7.
  ///
  /// In en, this message translates to:
  /// **'Walk with the wind at your back, then turn into it on the way home.'**
  String get newWay7;

  /// No description provided for @newWay8.
  ///
  /// In en, this message translates to:
  /// **'Look up at every corner: notice a window, a roof, the sky.'**
  String get newWay8;

  /// No description provided for @newWay9.
  ///
  /// In en, this message translates to:
  /// **'Take every second turn to the right.'**
  String get newWay9;

  /// No description provided for @newWay10.
  ///
  /// In en, this message translates to:
  /// **'Walk to the edge of your neighbourhood, and look past it.'**
  String get newWay10;

  /// No description provided for @newWay11.
  ///
  /// In en, this message translates to:
  /// **'Choose the quietest street you can find.'**
  String get newWay11;

  /// No description provided for @walkingIntoLight.
  ///
  /// In en, this message translates to:
  /// **'WALKING INTO THE LIGHT'**
  String get walkingIntoLight;

  /// No description provided for @walkingInRain.
  ///
  /// In en, this message translates to:
  /// **'WALKING IN THE RAIN'**
  String get walkingInRain;

  /// No description provided for @walkSteps.
  ///
  /// In en, this message translates to:
  /// **'{steps} steps · {time}'**
  String walkSteps(String steps, String time);

  /// No description provided for @walkNoSensor.
  ///
  /// In en, this message translates to:
  /// **'{time} · steps are counted by your phone'**
  String walkNoSensor(String time);

  /// No description provided for @pocket.
  ///
  /// In en, this message translates to:
  /// **'The phone can go in your pocket.'**
  String get pocket;

  /// No description provided for @finishWalk.
  ///
  /// In en, this message translates to:
  /// **'Finish walk'**
  String get finishWalk;

  /// No description provided for @wentOut.
  ///
  /// In en, this message translates to:
  /// **'You went out.'**
  String get wentOut;

  /// No description provided for @steppedOut.
  ///
  /// In en, this message translates to:
  /// **'You stepped out.'**
  String get steppedOut;

  /// No description provided for @underMinute.
  ///
  /// In en, this message translates to:
  /// **'under a minute'**
  String get underMinute;

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'{n} min'**
  String minutes(String n);

  /// No description provided for @inTheRain.
  ///
  /// In en, this message translates to:
  /// **'in the rain'**
  String get inTheRain;

  /// No description provided for @lightsFound.
  ///
  /// In en, this message translates to:
  /// **'Lights found'**
  String get lightsFound;

  /// No description provided for @everyStepCounts.
  ///
  /// In en, this message translates to:
  /// **'Every step counts, the small ones too.'**
  String get everyStepCounts;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Walk into the light.'**
  String get tagline;

  /// No description provided for @begin.
  ///
  /// In en, this message translates to:
  /// **'Begin'**
  String get begin;

  /// No description provided for @everyStepBringsLight.
  ///
  /// In en, this message translates to:
  /// **'Every step\nbrings light'**
  String get everyStepBringsLight;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Your day starts at night. As you walk, the sun comes up over your path. Along the way you find verses and hadith about walking, hope and light.'**
  String get welcomeBody;

  /// No description provided for @welcomeHarder.
  ///
  /// In en, this message translates to:
  /// **'Rain, cold, a hard day, a place with old memories: Nūr has a small way out for each.'**
  String get welcomeHarder;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @yourDailyLight.
  ///
  /// In en, this message translates to:
  /// **'Your daily light'**
  String get yourDailyLight;

  /// No description provided for @dailyLightQuestion.
  ///
  /// In en, this message translates to:
  /// **'How far to full light each day? You can change it any time.'**
  String get dailyLightQuestion;

  /// No description provided for @yourStepsFromPhone.
  ///
  /// In en, this message translates to:
  /// **'Your steps, from your phone'**
  String get yourStepsFromPhone;

  /// No description provided for @onlyStepCount.
  ///
  /// In en, this message translates to:
  /// **'Your steps stay on this phone — nothing leaves it. Location is optional.'**
  String get onlyStepCount;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @allowStepCounting.
  ///
  /// In en, this message translates to:
  /// **'Allow step counting'**
  String get allowStepCounting;

  /// No description provided for @oneMoment.
  ///
  /// In en, this message translates to:
  /// **'One moment…'**
  String get oneMoment;

  /// No description provided for @counterTitle.
  ///
  /// In en, this message translates to:
  /// **'Step counter · needed'**
  String get counterTitle;

  /// No description provided for @counterOn.
  ///
  /// In en, this message translates to:
  /// **'Allowed. Your steps count, also the ones you take while Nūr is closed.'**
  String get counterOn;

  /// No description provided for @counterOff.
  ///
  /// In en, this message translates to:
  /// **'Nūr needs Android\'s \"Physical activity\" permission to count your steps. Without it, nothing moves.'**
  String get counterOff;

  /// No description provided for @healthConnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Health Connect · recommended'**
  String get healthConnectTitle;

  /// No description provided for @healthConnectOn.
  ///
  /// In en, this message translates to:
  /// **'Connected. When your phone or a fitness app saves steps there, Nūr also sees when you walked.'**
  String get healthConnectOn;

  /// No description provided for @healthConnectOff.
  ///
  /// In en, this message translates to:
  /// **'Lets Nūr see when you walked while it was closed, and the steps your phone\'s counter missed, such as before a restart.'**
  String get healthConnectOff;

  /// No description provided for @connectHealthConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect Health Connect'**
  String get connectHealthConnect;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languagePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone language'**
  String get languagePhone;

  /// No description provided for @dailyLightNote.
  ///
  /// In en, this message translates to:
  /// **'Full light when you reach it. Every step takes you closer.'**
  String get dailyLightNote;

  /// No description provided for @yourHeight.
  ///
  /// In en, this message translates to:
  /// **'Your height'**
  String get yourHeight;

  /// No description provided for @cm.
  ///
  /// In en, this message translates to:
  /// **'{n} cm'**
  String cm(String n);

  /// No description provided for @strideNote.
  ///
  /// In en, this message translates to:
  /// **'For your stride: {cm} cm a step.'**
  String strideNote(String cm);

  /// No description provided for @yourSteps.
  ///
  /// In en, this message translates to:
  /// **'Your steps'**
  String get yourSteps;

  /// No description provided for @dailyReminder.
  ///
  /// In en, this message translates to:
  /// **'Daily walk reminder'**
  String get dailyReminder;

  /// No description provided for @remindMe.
  ///
  /// In en, this message translates to:
  /// **'Remind me to walk'**
  String get remindMe;

  /// No description provided for @remindNote.
  ///
  /// In en, this message translates to:
  /// **'One quiet notification a day (no sound), only on days you haven\'t reached your light yet.'**
  String get remindNote;

  /// No description provided for @notificationsOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for Nūr in your phone\'s settings.'**
  String get notificationsOff;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// No description provided for @reminderToday.
  ///
  /// In en, this message translates to:
  /// **'Next: today around {time}.'**
  String reminderToday(String time);

  /// No description provided for @reminderPassed.
  ///
  /// In en, this message translates to:
  /// **'Next: tomorrow around {time}.'**
  String reminderPassed(String time);

  /// No description provided for @reminderFull.
  ///
  /// In en, this message translates to:
  /// **'Next: tomorrow around {time}. Today\'s light is already full, so none today.'**
  String reminderFull(String time);

  /// No description provided for @yourData.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get yourData;

  /// No description provided for @dataNote.
  ///
  /// In en, this message translates to:
  /// **'Everything stays on this phone. Nūr reads only what you allow, and the privacy policy says what, and why. No account, ever.'**
  String get dataNote;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @forgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Forget all walks?'**
  String get forgetTitle;

  /// No description provided for @forgetBody.
  ///
  /// In en, this message translates to:
  /// **'Your distances, the light you found and what Nūr kept about your walks. Your settings and places stay.'**
  String get forgetBody;

  /// No description provided for @keep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get keep;

  /// No description provided for @forget.
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get forget;

  /// No description provided for @forgetAllWalks.
  ///
  /// In en, this message translates to:
  /// **'Forget all walks'**
  String get forgetAllWalks;

  /// No description provided for @yourLight.
  ///
  /// In en, this message translates to:
  /// **'Your light'**
  String get yourLight;

  /// No description provided for @foundOf.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} found'**
  String foundOf(String count, String total);

  /// No description provided for @totals.
  ///
  /// In en, this message translates to:
  /// **'{all} in all · {week} this week'**
  String totals(String all, String week);

  /// No description provided for @alongEachDay.
  ///
  /// In en, this message translates to:
  /// **'ALONG EACH DAY'**
  String get alongEachDay;

  /// No description provided for @alongLongPath.
  ///
  /// In en, this message translates to:
  /// **'ALONG THE LONG PATH'**
  String get alongLongPath;

  /// No description provided for @harderDays.
  ///
  /// In en, this message translates to:
  /// **'ON THE HARDER DAYS'**
  String get harderDays;

  /// No description provided for @whyWeWalk.
  ///
  /// In en, this message translates to:
  /// **'WHY WE WALK'**
  String get whyWeWalk;

  /// No description provided for @waitingWalks.
  ///
  /// In en, this message translates to:
  /// **'{count} more waiting on your walks. Every day has a new path.'**
  String waitingWalks(String count);

  /// No description provided for @waitingHarder.
  ///
  /// In en, this message translates to:
  /// **'{count} more waiting for hard days and for walks in the rain.'**
  String waitingHarder(String count);

  /// No description provided for @walkKmInAll.
  ///
  /// In en, this message translates to:
  /// **'Walk {km} km in all'**
  String walkKmInAll(String km);

  /// No description provided for @fromQuran.
  ///
  /// In en, this message translates to:
  /// **'From the Quran'**
  String get fromQuran;

  /// No description provided for @fromSunnah.
  ///
  /// In en, this message translates to:
  /// **'From the Sunnah'**
  String get fromSunnah;

  /// No description provided for @couldNotOpen.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open {site}.'**
  String couldNotOpen(String site);

  /// No description provided for @reminder0.
  ///
  /// In en, this message translates to:
  /// **'Up for a little walk? Even 5 minutes counts.'**
  String get reminder0;

  /// No description provided for @reminder1.
  ///
  /// In en, this message translates to:
  /// **'Fresh air is waiting for you. Shall we go?'**
  String get reminder1;

  /// No description provided for @reminder2.
  ///
  /// In en, this message translates to:
  /// **'Your walk for today is ready whenever you are.'**
  String get reminder2;

  /// No description provided for @reminder3.
  ///
  /// In en, this message translates to:
  /// **'A short walk now, and the rest of the day feels lighter.'**
  String get reminder3;

  /// No description provided for @reminder4.
  ///
  /// In en, this message translates to:
  /// **'The sky looks different every day. Come see today\'s.'**
  String get reminder4;

  /// No description provided for @reminder5.
  ///
  /// In en, this message translates to:
  /// **'Today\'s light is still waiting to be found. A short walk?'**
  String get reminder5;

  /// No description provided for @reminder6.
  ///
  /// In en, this message translates to:
  /// **'Rain or sun, a few steps outside will do you good.'**
  String get reminder6;

  /// No description provided for @prayerWidgetOnHome.
  ///
  /// In en, this message translates to:
  /// **'Widget on home screen'**
  String get prayerWidgetOnHome;

  /// No description provided for @prayerWidgetAdd.
  ///
  /// In en, this message translates to:
  /// **'Add prayer times widget'**
  String get prayerWidgetAdd;

  /// No description provided for @prayerWidgetAdded.
  ///
  /// In en, this message translates to:
  /// **'The prayer times widget is already added.'**
  String get prayerWidgetAdded;

  /// No description provided for @prayerWidgetAddHint.
  ///
  /// In en, this message translates to:
  /// **'One tap puts the prayer times widget on your home screen.'**
  String get prayerWidgetAddHint;

  /// No description provided for @prayerWidgetPinManually.
  ///
  /// In en, this message translates to:
  /// **'Long-press your home screen, tap Widgets, pick Nūr.'**
  String get prayerWidgetPinManually;

  /// No description provided for @prayerFajr.
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get prayerFajr;

  /// No description provided for @prayerDhuhr.
  ///
  /// In en, this message translates to:
  /// **'Dhuhr'**
  String get prayerDhuhr;

  /// No description provided for @prayerJumuah.
  ///
  /// In en, this message translates to:
  /// **'Jumu\'ah'**
  String get prayerJumuah;

  /// No description provided for @prayerAsr.
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get prayerAsr;

  /// No description provided for @prayerMaghrib.
  ///
  /// In en, this message translates to:
  /// **'Maghrib'**
  String get prayerMaghrib;

  /// No description provided for @prayerIsha.
  ///
  /// In en, this message translates to:
  /// **'Isha'**
  String get prayerIsha;

  /// No description provided for @prayerNext.
  ///
  /// In en, this message translates to:
  /// **'NEXT PRAYER'**
  String get prayerNext;

  /// No description provided for @prayerNow.
  ///
  /// In en, this message translates to:
  /// **'NOW'**
  String get prayerNow;

  /// No description provided for @prayerCountdown.
  ///
  /// In en, this message translates to:
  /// **'in %s'**
  String get prayerCountdown;

  /// No description provided for @prayerWidgetOff.
  ///
  /// In en, this message translates to:
  /// **'Turn on prayer times in Nūr\'s settings to see them here.'**
  String get prayerWidgetOff;

  /// No description provided for @qibla.
  ///
  /// In en, this message translates to:
  /// **'Qibla'**
  String get qibla;

  /// No description provided for @qiblaTurn.
  ///
  /// In en, this message translates to:
  /// **'Turn until the arrow points straight up.'**
  String get qiblaTurn;

  /// No description provided for @qiblaNoCompass.
  ///
  /// In en, this message translates to:
  /// **'This device has no compass sensor, so Nūr can\'t point the way from here.'**
  String get qiblaNoCompass;

  /// No description provided for @updateLocation.
  ///
  /// In en, this message translates to:
  /// **'Update location'**
  String get updateLocation;

  /// No description provided for @locationFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read your location right now. Please try again.'**
  String get locationFailed;

  /// No description provided for @locationTitle.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get locationTitle;

  /// No description provided for @locationAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed. You can turn it off any time in your phone\'s settings.'**
  String get locationAllowed;

  /// No description provided for @locationOff.
  ///
  /// In en, this message translates to:
  /// **'Off. Nūr keeps using the place it last read, for the prayer times and the Qibla. Allow location again to update it after you move.'**
  String get locationOff;

  /// No description provided for @locationWhy.
  ///
  /// In en, this message translates to:
  /// **'Your approximate location, for the prayer times below, the Qibla and the Dhuhr reminder. When you travel, they follow you using the place your phone already knows, without tracking you. Only the current place is kept, on this phone. \"Only count outdoor walks\" also uses it, to check whether you are at one of your places. Off unless you allow it here.'**
  String get locationWhy;

  /// No description provided for @locationWhyQibla.
  ///
  /// In en, this message translates to:
  /// **'Your approximate location, for your Qibla direction and the prayer times. When you travel, they follow you using the place your phone already knows, without tracking you. Only the current place is kept, on this phone. Off unless you allow it here.'**
  String get locationWhyQibla;

  /// No description provided for @allowLocation.
  ///
  /// In en, this message translates to:
  /// **'Allow location'**
  String get allowLocation;

  /// No description provided for @forgetPlace.
  ///
  /// In en, this message translates to:
  /// **'Forget this place'**
  String get forgetPlace;

  /// No description provided for @qiblaInfo.
  ///
  /// In en, this message translates to:
  /// **'{degrees}° from true north · {distance} to the Kaaba'**
  String qiblaInfo(int degrees, String distance);

  /// No description provided for @shapeYourNur.
  ///
  /// In en, this message translates to:
  /// **'Shape your Nūr'**
  String get shapeYourNur;

  /// No description provided for @shapeBody.
  ///
  /// In en, this message translates to:
  /// **'Nūr walks beside everyone. Turn on what fits your days — all of this is in Settings too, and you can change any of it later.'**
  String get shapeBody;

  /// No description provided for @prayerTimes.
  ///
  /// In en, this message translates to:
  /// **'Prayer times'**
  String get prayerTimes;

  /// No description provided for @prayerTimesNote.
  ///
  /// In en, this message translates to:
  /// **'Calculated from where you are, not downloaded: the standard (Shafi\'i) convention for Asr. Not a replacement for a verified local timetable.'**
  String get prayerTimesNote;

  /// No description provided for @prayerLocationNote.
  ///
  /// In en, this message translates to:
  /// **'Prayer features use your approximate location. Nothing leaves the phone, and it stops being used the moment you turn them off.'**
  String get prayerLocationNote;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @stepsLowTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s steps seem low?'**
  String get stepsLowTitle;

  /// No description provided for @stepsLowHelp.
  ///
  /// In en, this message translates to:
  /// **'If today\'s steps seem low after a walk with Nūr closed: some phones (Oppo, Xiaomi, Huawei, Honor) stop the step sensor as soon as the screen turns off. In your phone\'s Settings → Battery, allow Nūr to run in the background and switch off any \"power save\" or \"sleep standby\" rule for it. Health Connect also helps: it is in your phone\'s Settings on Android 14 and newer, and in the Play Store on older phones.'**
  String get stepsLowHelp;

  /// No description provided for @moreGoal.
  ///
  /// In en, this message translates to:
  /// **'More…'**
  String get moreGoal;

  /// No description provided for @showPrayerTimes.
  ///
  /// In en, this message translates to:
  /// **'Show today\'s prayer times'**
  String get showPrayerTimes;

  /// No description provided for @prayerSunrise.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get prayerSunrise;

  /// No description provided for @angelsNote.
  ///
  /// In en, this message translates to:
  /// **'Fajr and Asr are also, by the hadith, when the night\'s and day\'s recording angels change over (Sahih Muslim 632).'**
  String get angelsNote;

  /// No description provided for @ishraqLine.
  ///
  /// In en, this message translates to:
  /// **'After Fajr until sunrise ({from}–{to}): stay seated in dhikr, then pray two rak\'ahs — the hadith promises the reward of a full Hajj and ʿUmrah (Jāmiʿ at-Tirmidhī 586, graded ḥasan).'**
  String ishraqLine(String from, String to);

  /// No description provided for @showHijriDate.
  ///
  /// In en, this message translates to:
  /// **'Show today\'s Hijri date'**
  String get showHijriDate;

  /// No description provided for @hijriNote.
  ///
  /// In en, this message translates to:
  /// **'The calculated (civil) Islamic calendar. May land a day off your mosque\'s own moon-sighting announcement — that\'s normal, not an error here.'**
  String get hijriNote;

  /// No description provided for @showIshraq.
  ///
  /// In en, this message translates to:
  /// **'Show Ishrāq note'**
  String get showIshraq;

  /// No description provided for @ishraqNote.
  ///
  /// In en, this message translates to:
  /// **'A small line under the prayer times: stay seated in dhikr after Fajr until sunrise, then pray two rak\'ahs.'**
  String get ishraqNote;

  /// No description provided for @widgetAppearance.
  ///
  /// In en, this message translates to:
  /// **'Widget appearance'**
  String get widgetAppearance;

  /// No description provided for @widgetBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get widgetBackground;

  /// No description provided for @widgetPanel.
  ///
  /// In en, this message translates to:
  /// **'Panel'**
  String get widgetPanel;

  /// No description provided for @themeNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get themeNight;

  /// No description provided for @themeAmber.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get themeAmber;

  /// No description provided for @themeSage.
  ///
  /// In en, this message translates to:
  /// **'Sage'**
  String get themeSage;

  /// No description provided for @themePlain.
  ///
  /// In en, this message translates to:
  /// **'Plain'**
  String get themePlain;

  /// No description provided for @nextPrayerCaps.
  ///
  /// In en, this message translates to:
  /// **'NEXT PRAYER'**
  String get nextPrayerCaps;

  /// No description provided for @onlyOutdoor.
  ///
  /// In en, this message translates to:
  /// **'Only count outdoor walks'**
  String get onlyOutdoor;

  /// No description provided for @onlyOutdoorNote.
  ///
  /// In en, this message translates to:
  /// **'When you are at a place you pinned, Nūr still counts your steps, but not toward today\'s outdoor walk. To tell, it checks your precise location while it is open, and Android\'s walk detection tells it when you walked while it was closed. Your places and walk data stay on this phone and can be deleted anytime.'**
  String get onlyOutdoorNote;

  /// No description provided for @placesNote.
  ///
  /// In en, this message translates to:
  /// **'Up to three. Steps at these places still count toward your total, but not toward today\'s light.'**
  String get placesNote;

  /// No description provided for @addThisPlace.
  ///
  /// In en, this message translates to:
  /// **'Add this place'**
  String get addThisPlace;

  /// No description provided for @saveUsualPlace.
  ///
  /// In en, this message translates to:
  /// **'Save as a usual place?'**
  String get saveUsualPlace;

  /// No description provided for @placeName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get placeName;

  /// No description provided for @placeRadius.
  ///
  /// In en, this message translates to:
  /// **'Radius'**
  String get placeRadius;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @yourUsualPlaces.
  ///
  /// In en, this message translates to:
  /// **'Your usual places'**
  String get yourUsualPlaces;

  /// No description provided for @maxPlaces.
  ///
  /// In en, this message translates to:
  /// **'Maximum 3 places. Remove one to add another.'**
  String get maxPlaces;

  /// No description provided for @placesNeedLocation.
  ///
  /// In en, this message translates to:
  /// **'Nūr needs location permission to pin usual places.'**
  String get placesNeedLocation;

  /// No description provided for @needPrecise.
  ///
  /// In en, this message translates to:
  /// **'This feature needs Precise location — Approximate is too fuzzy to tell your usual places apart. Tap Open settings, then switch Nūr\'s location to Precise.'**
  String get needPrecise;

  /// No description provided for @fixedTime.
  ///
  /// In en, this message translates to:
  /// **'Fixed time'**
  String get fixedTime;

  /// No description provided for @afterDhuhr.
  ///
  /// In en, this message translates to:
  /// **'After Dhuhr'**
  String get afterDhuhr;

  /// No description provided for @helpAndContact.
  ///
  /// In en, this message translates to:
  /// **'Help and contact'**
  String get helpAndContact;

  /// No description provided for @helpNote.
  ///
  /// In en, this message translates to:
  /// **'A question, an idea, or something not working? Write to us — every message is read.'**
  String get helpNote;

  /// No description provided for @visitWebsite.
  ///
  /// In en, this message translates to:
  /// **'Visit the website'**
  String get visitWebsite;

  /// No description provided for @contactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact support'**
  String get contactSupport;

  /// No description provided for @aboutNur.
  ///
  /// In en, this message translates to:
  /// **'About Nūr'**
  String get aboutNur;

  /// No description provided for @aboutNote.
  ///
  /// In en, this message translates to:
  /// **'Nūr is free, with no ads and no account. Nothing to sign up for, nothing to pay.'**
  String get aboutNote;

  /// No description provided for @tooltipQibla.
  ///
  /// In en, this message translates to:
  /// **'Qibla direction'**
  String get tooltipQibla;

  /// No description provided for @aSign.
  ///
  /// In en, this message translates to:
  /// **'A sign'**
  String get aSign;

  /// No description provided for @alongTheHours.
  ///
  /// In en, this message translates to:
  /// **'AT THE HOURS OF THE DAY'**
  String get alongTheHours;

  /// No description provided for @waitingHours.
  ///
  /// In en, this message translates to:
  /// **'{count} more waiting for walks at dawn, in the morning, before sunset, at dusk and at night.'**
  String waitingHours(String count);

  /// No description provided for @daysWalkedThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Days you walked this month'**
  String get daysWalkedThisMonth;

  /// No description provided for @bestDay.
  ///
  /// In en, this message translates to:
  /// **'Best day'**
  String get bestDay;

  /// No description provided for @bestWeek.
  ///
  /// In en, this message translates to:
  /// **'Best week'**
  String get bestWeek;

  /// No description provided for @beingCounted.
  ///
  /// In en, this message translates to:
  /// **'+{amount} being counted…'**
  String beingCounted(String amount);

  /// No description provided for @countingAnyway.
  ///
  /// In en, this message translates to:
  /// **'Counting anyway'**
  String get countingAnyway;

  /// No description provided for @placesHint.
  ///
  /// In en, this message translates to:
  /// **'At home now? Pin it, so steps around the house don\'t count as walks.'**
  String get placesHint;

  /// No description provided for @placesHintYes.
  ///
  /// In en, this message translates to:
  /// **'Pin this place'**
  String get placesHintYes;

  /// No description provided for @placesHintNo.
  ///
  /// In en, this message translates to:
  /// **'No thanks'**
  String get placesHintNo;

  /// No description provided for @askOutside.
  ///
  /// In en, this message translates to:
  /// **'{amount} between {from} and {to}, while Nūr was closed. Were you outside?'**
  String askOutside(String amount, String from, String to);

  /// No description provided for @askOutsideYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday, {amount} between {from} and {to}, while Nūr was closed. Were you outside?'**
  String askOutsideYesterday(String amount, String from, String to);

  /// No description provided for @askOutsideOn.
  ///
  /// In en, this message translates to:
  /// **'On {day}, {amount} between {from} and {to}, while Nūr was closed. Were you outside?'**
  String askOutsideOn(String amount, String day, String from, String to);

  /// No description provided for @askOutsideSinceYesterday.
  ///
  /// In en, this message translates to:
  /// **'{amount} since yesterday {from}, while Nūr was closed. Were you outside?'**
  String askOutsideSinceYesterday(String amount, String from);

  /// No description provided for @yesOutside.
  ///
  /// In en, this message translates to:
  /// **'Yes, outside'**
  String get yesOutside;

  /// No description provided for @noAtHome.
  ///
  /// In en, this message translates to:
  /// **'No, at home'**
  String get noAtHome;

  /// No description provided for @countingFromNow.
  ///
  /// In en, this message translates to:
  /// **'Counting from now. Connect Health Connect to include the steps you took earlier today.'**
  String get countingFromNow;

  /// No description provided for @readOwnOn.
  ///
  /// In en, this message translates to:
  /// **'Read in English on {site}'**
  String readOwnOn(String site);

  /// No description provided for @readEnglishOn.
  ///
  /// In en, this message translates to:
  /// **'Read in English on {site}'**
  String readEnglishOn(String site);

  /// No description provided for @noteQuran.
  ///
  /// In en, this message translates to:
  /// **'Translation of the meaning (Saheeh International).'**
  String get noteQuran;

  /// No description provided for @noteSunnah.
  ///
  /// In en, this message translates to:
  /// **'Translation of the meaning (sunnah.com).'**
  String get noteSunnah;

  /// No description provided for @noteSunnahEnglish.
  ///
  /// In en, this message translates to:
  /// **'Translation of the meaning (sunnah.com).'**
  String get noteSunnahEnglish;

  /// No description provided for @noteRussian.
  ///
  /// In en, this message translates to:
  /// **'Note for Russian readers: the Russian translation is provided in the app. Tap to open the original with Arabic and grading on sunnah.com.'**
  String get noteRussian;

  /// No description provided for @lastThird.
  ///
  /// In en, this message translates to:
  /// **'It\'s the night\'s last third, until {fajr} — many take this as the time a prayer is most readily answered (Sahih Muslim 758).'**
  String lastThird(String fajr);
}

class _LDelegate extends LocalizationsDelegate<L> {
  const _LDelegate();

  @override
  Future<L> load(Locale locale) {
    return SynchronousFuture<L>(lookupL(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'de', 'en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_LDelegate old) => false;
}

L lookupL(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return LAr();
    case 'de':
      return LDe();
    case 'en':
      return LEn();
    case 'ru':
      return LRu();
  }

  throw FlutterError(
    'L.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
