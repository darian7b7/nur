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

  /// The second tab of the collection: the 99 names of Allah.
  ///
  /// In en, this message translates to:
  /// **'Names of Allah'**
  String get namesOfAllah;

  /// Under the names: where their list and order come from. Tapped: a sheet about the 99 names and their sources.
  ///
  /// In en, this message translates to:
  /// **'In the order of Jami\' at-Tirmidhi 3507'**
  String get namesOrder;

  /// The heading of the sheet the "In the order of Jami' at-Tirmidhi 3507" line opens in the Names tab.
  ///
  /// In en, this message translates to:
  /// **'About the 99 names'**
  String get namesAbout;

  /// That the hadith of the 99 names is authentic (al-Bukhari 2736, Muslim 2677). Describes the hadith; not a quote of it.
  ///
  /// In en, this message translates to:
  /// **'The hadith that Allah has ninety-nine names, and that whoever knows them enters Paradise, is authentic: it is in Sahih al-Bukhari 2736 and Sahih Muslim 2677.'**
  String get namesAboutHadith;

  /// That the list itself is at-Tirmidhi's, held by many hadith scholars (Ibn Hajar, Fath al-Bari) to be a narrator's addition.
  ///
  /// In en, this message translates to:
  /// **'The list of the names itself is not the Prophet\'s ﷺ words. It comes only in Jami\' at-Tirmidhi 3507, and many hadith scholars, Ibn Hajar among them, held that a narrator added it. The scholars gathered the names from the Quran and the Sunnah, and their lists differ a little. Nūr follows at-Tirmidhi\'s, the one most books use.'**
  String get namesAboutList;

  /// That Allah's names are not limited to 99 (an-Nawawi, Sharh Sahih Muslim, on 2677: the scholars agree). The quote is 42:11 word for word in the published translation of each language (Saheeh International, Bubenheim & Elyas, Rwwad), as evidence of what it says.
  ///
  /// In en, this message translates to:
  /// **'Allah\'s names are not only these ninety-nine. An-Nawawi wrote that the scholars agree this hadith does not limit His names: it tells of the reward for these. And nothing in this world is like Him: “There is nothing like unto Him” (Ash-Shuraa 42:11).'**
  String get namesAboutMore;

  /// The heading of the list of sources under it.
  ///
  /// In en, this message translates to:
  /// **'References'**
  String get namesReferences;

  /// A source without a link: the book.
  ///
  /// In en, this message translates to:
  /// **'Ibn Hajar, Fath al-Bari'**
  String get namesRefIbnHajar;

  /// A source without a link: the book.
  ///
  /// In en, this message translates to:
  /// **'An-Nawawi, Sharh Sahih Muslim'**
  String get namesRefNawawi;

  /// Over the name of Allah on Today's card, once the day's full light is reached.
  ///
  /// In en, this message translates to:
  /// **'Today\'s name'**
  String get namesToday;

  /// At the top of the names: how many met, and that a new one comes each day (each day the full light is reached; kept short).
  ///
  /// In en, this message translates to:
  /// **'{count} of 99 · a new name each day'**
  String namesProgress(int count);

  /// On a name's page: a quiet button that opens its verses (and its hadith).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show the verse} other{Show the {count} verses}}'**
  String namesShowVerses(int count);

  /// The same, for a name with a hadith and no verse.
  ///
  /// In en, this message translates to:
  /// **'Show the hadith'**
  String get namesShowHadith;

  /// On the page of a name that the Quran has only as a verb or not at all.
  ///
  /// In en, this message translates to:
  /// **'This name is not in the Quran in this form. It comes in at-Tirmidhi\'s list of the names.'**
  String get namesNotInQuran;

  /// On the page of a name the Quran has only in another form (a verb, a plural): over its verses.
  ///
  /// In en, this message translates to:
  /// **'This name is not in the Quran in this form. In these verses the Quran says it of Allah in a word from the same root.'**
  String get namesByMeaning;

  /// On the page of the name Allah, over its verses.
  ///
  /// In en, this message translates to:
  /// **'Allah is named throughout the Quran. Here are the verses that say “I am Allah” and “He is Allah”.'**
  String get namesAllahVerses;

  /// Over a hadith that has the name only in another form (a verb).
  ///
  /// In en, this message translates to:
  /// **'The hadith says it of Allah in a word from the same root.'**
  String get namesHadithByMeaning;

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

  /// The Prayer times page (from Settings and the prayer widget): which calculation the times use.
  ///
  /// In en, this message translates to:
  /// **'Calculation method'**
  String get prayerMethod;

  /// Under the method when Nūr chose it from the phone's time zone; and the first choice in the list.
  ///
  /// In en, this message translates to:
  /// **'Chosen for your area'**
  String get prayerForArea;

  /// The heading over the rest of the methods in the list.
  ///
  /// In en, this message translates to:
  /// **'Other methods'**
  String get prayerOtherMethods;

  /// A calculation method (Fajr 18°, Isha 17°).
  ///
  /// In en, this message translates to:
  /// **'Muslim World League'**
  String get prayerMethodMwl;

  /// A calculation method (15°, 15°).
  ///
  /// In en, this message translates to:
  /// **'Islamic Society of North America'**
  String get prayerMethodIsna;

  /// A calculation method (19.5°, 17.5°).
  ///
  /// In en, this message translates to:
  /// **'Egyptian General Authority of Survey'**
  String get prayerMethodEgypt;

  /// A calculation method (Fajr 18.5°, Isha 90 minutes after Maghrib, 120 in Ramadan).
  ///
  /// In en, this message translates to:
  /// **'Umm al-Qura, Makkah'**
  String get prayerMethodMakkah;

  /// A calculation method (18°, 18°).
  ///
  /// In en, this message translates to:
  /// **'University of Islamic Sciences, Karachi'**
  String get prayerMethodKarachi;

  /// Turkey's Presidency of Religious Affairs' method.
  ///
  /// In en, this message translates to:
  /// **'Diyanet, Turkey'**
  String get prayerMethodTurkey;

  /// A calculation method.
  ///
  /// In en, this message translates to:
  /// **'Dubai'**
  String get prayerMethodDubai;

  /// A calculation method.
  ///
  /// In en, this message translates to:
  /// **'Qatar'**
  String get prayerMethodQatar;

  /// A calculation method.
  ///
  /// In en, this message translates to:
  /// **'Kuwait'**
  String get prayerMethodKuwait;

  /// The method of JAKIM, Kemenag and MUIS (20°, 18°).
  ///
  /// In en, this message translates to:
  /// **'Indonesia, Malaysia, Singapore'**
  String get prayerMethodSeasia;

  /// The earlier Asr: the Shafi'i, Maliki and Hanbali schools. Neutral: neither is called standard.
  ///
  /// In en, this message translates to:
  /// **'Shafi\'i, Maliki, Hanbali'**
  String get asrMajority;

  /// Under it: what it means.
  ///
  /// In en, this message translates to:
  /// **'When a shadow is as long as its object'**
  String get asrMajorityNote;

  /// The later Asr: the Hanafi school.
  ///
  /// In en, this message translates to:
  /// **'Hanafi'**
  String get asrHanafi;

  /// Under it: what it means.
  ///
  /// In en, this message translates to:
  /// **'When a shadow is twice as long'**
  String get asrHanafiNote;

  /// Under the times: each can be moved a few minutes.
  ///
  /// In en, this message translates to:
  /// **'Tap a time to move it to match your mosque.'**
  String get prayerTapToMove;

  /// No description provided for @prayerFromSunnah.
  ///
  /// In en, this message translates to:
  /// **'From the Sunnah'**
  String get prayerFromSunnah;

  /// How far a time is moved, with its sign: "+3 min".
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String prayerMinutes(String minutes);

  /// Takes back every time moved.
  ///
  /// In en, this message translates to:
  /// **'Back to the calculated times'**
  String get prayerReset;

  /// At the end of the page.
  ///
  /// In en, this message translates to:
  /// **'Calculated on your phone for where you are. Your mosque\'s timetable comes first.'**
  String get prayerCalculated;

  /// In Settings under the times: the method and the Asr chosen; tapped, the Prayer times page.
  ///
  /// In en, this message translates to:
  /// **'{method} · Asr: {asr}'**
  String prayerSettingsSummary(String method, String asr);

  /// In Settings, when the user moved a time.
  ///
  /// In en, this message translates to:
  /// **'Times moved for your mosque'**
  String get prayerMoved;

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

  /// The heading of the calibration hint on the Qibla screen, shown when Android rates the compass low (or the user asks).
  ///
  /// In en, this message translates to:
  /// **'Calibrate the compass'**
  String get qiblaCalibrate;

  /// How to calibrate: tilt the phone forward and back, then left and right, then turn it round lying flat (an animation shows the three moves).
  ///
  /// In en, this message translates to:
  /// **'Hold your phone in front of you. Tilt it forward and back, then left and right, then hold it flat and turn it all the way round. Slowly, twice.'**
  String get qiblaCalibrateHow;

  /// Under it: where to do it.
  ///
  /// In en, this message translates to:
  /// **'Do it away from metal and electronics, with the phone out of any magnetic case or holder.'**
  String get qiblaCalibrateAway;

  /// The heading when the field the phone measures is far from Earth's field there (in strength or direction): something near bends the compass.
  ///
  /// In en, this message translates to:
  /// **'The compass is disturbed here'**
  String get qiblaMagnetTitle;

  /// What bends the compass (often the building itself) and what to do.
  ///
  /// In en, this message translates to:
  /// **'Steel in walls and floors, a car, metal furniture, a magnetic case or holder, or electronics nearby bend the compass. Try another spot, near a window or outside, with the phone out of any magnetic case.'**
  String get qiblaMagnet;

  /// Android's own rating of the compass, live while calibrating.
  ///
  /// In en, this message translates to:
  /// **'Compass accuracy: low'**
  String get qiblaAccuracyLow;

  /// See qiblaAccuracyLow.
  ///
  /// In en, this message translates to:
  /// **'Compass accuracy: medium'**
  String get qiblaAccuracyMedium;

  /// See qiblaAccuracyLow.
  ///
  /// In en, this message translates to:
  /// **'Compass accuracy: high'**
  String get qiblaAccuracyHigh;

  /// For a few seconds once the compass is good again, before "Turn until the arrow points straight up."
  ///
  /// In en, this message translates to:
  /// **'The compass is ready.'**
  String get qiblaReady;

  /// A quiet button under the compass, to open the calibration hint by hand.
  ///
  /// In en, this message translates to:
  /// **'Arrow looks wrong? Calibrate the compass'**
  String get qiblaCheck;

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

  /// No description provided for @permissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get permissions;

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
  /// **'Your approximate location, for the prayer times below, the Qibla, the Dhuhr reminder, and so the sun and moon in the sky stand where they really are. When you travel, they follow you using the place your phone already knows, without tracking you. Only the current place is kept, on this phone. \"Only count outdoor walks\" also uses it, to check whether you are at one of your places. Off unless you allow it here.'**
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
  /// **'Calculated on your phone for where you are, nothing downloaded. Choose the method and Asr, or match your mosque\'s times.'**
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

  /// On the Prayer times page, under the times: a short description of the hadith (not a quote), with its source.
  ///
  /// In en, this message translates to:
  /// **'Fajr and Asr are also, by the hadith, when the night\'s and day\'s recording angels change over (Sahih Muslim 632).'**
  String get angelsNote;

  /// From the Sunnah sheet (Prayer times): over the hadith of sitting after Fajr. {times}: from Fajr until a quarter of an hour after sunrise, as "05:32–07:49", kept left to right in Arabic.
  ///
  /// In en, this message translates to:
  /// **'After Fajr · {times}'**
  String sunnahAfterFajr(String times);

  /// Sahih Muslim 670 quoted, never translated by hand: English sunnah.com; German has none published, so the English; Russian hadeethenc.com 65411 (its first narration); Arabic the hadith itself.
  ///
  /// In en, this message translates to:
  /// **'Simak narrated on the authority of Jabir b. Samura that when the Messenger of Allah (ﷺ) observed the dawn prayer, he sat at the place of worship till the sun had risen enough.'**
  String get sunnahAfterFajrHadith;

  /// Where the hadith above is.
  ///
  /// In en, this message translates to:
  /// **'Sahih Muslim 670'**
  String get sunnahAfterFajrSource;

  /// From the Sunnah sheet: over the hadith of the Ḍuḥā prayer, from a quarter of an hour after sunrise.
  ///
  /// In en, this message translates to:
  /// **'The Ḍuḥā prayer · from {from}'**
  String sunnahDuha(String from);

  /// Sahih al-Bukhari 1981 (also Sahih Muslim 721) quoted, never translated by hand: English sunnah.com; German and Russian hadeethenc.com 4538; Arabic the hadith itself.
  ///
  /// In en, this message translates to:
  /// **'Narrated Abu Huraira: My friend (the Prophet (ﷺ)) advised me to observe three things: (1) to fast three days a month; (2) to pray two rakʿat of Duha prayer (forenoon prayer); and (3) to pray witr before sleeping.'**
  String get sunnahDuhaHadith;

  /// Where the hadith above is: in both al-Bukhari and Muslim.
  ///
  /// In en, this message translates to:
  /// **'Sahih al-Bukhari 1981 · Sahih Muslim 721'**
  String get sunnahDuhaSource;

  /// On the Prayer times page, under the Hijri date at the top.
  ///
  /// In en, this message translates to:
  /// **'The calculated (civil) Islamic calendar. May land a day off your mosque\'s own moon-sighting announcement — that\'s normal, not an error here.'**
  String get hijriNote;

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

  /// No description provided for @themeDawn.
  ///
  /// In en, this message translates to:
  /// **'Dawn'**
  String get themeDawn;

  /// No description provided for @themeOasis.
  ///
  /// In en, this message translates to:
  /// **'Oasis'**
  String get themeOasis;

  /// No description provided for @themeLantern.
  ///
  /// In en, this message translates to:
  /// **'Lantern'**
  String get themeLantern;

  /// No description provided for @themeDune.
  ///
  /// In en, this message translates to:
  /// **'Dune'**
  String get themeDune;

  /// No description provided for @themeBosphorus.
  ///
  /// In en, this message translates to:
  /// **'Bosphorus'**
  String get themeBosphorus;

  /// No description provided for @themeRose.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get themeRose;

  /// No description provided for @themeOwn.
  ///
  /// In en, this message translates to:
  /// **'Your own'**
  String get themeOwn;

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
  /// **'Steps at places you pinned don\'t count toward today\'s outdoor walk.'**
  String get onlyOutdoorNote;

  /// No description provided for @onlyOutdoorHow.
  ///
  /// In en, this message translates to:
  /// **'Nūr still counts them, just not toward the walk. To tell, it checks your precise location while it is open, and Android\'s walk detection tells it when you walked while it was closed. Your places and walk data stay on this phone and can be deleted anytime.'**
  String get onlyOutdoorHow;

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

  /// Under a verse shown in English to a reader of another language, where it has no translation in theirs.
  ///
  /// In en, this message translates to:
  /// **'Translation of the meaning (Saheeh International).'**
  String get noteQuranEnglish;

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

  /// Under a hadith whose translation in the reader's language is HadeethEnc's.
  ///
  /// In en, this message translates to:
  /// **'Translation of the meaning (hadeethenc.com).'**
  String get noteHadeethEnc;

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

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @setAsWallpaper.
  ///
  /// In en, this message translates to:
  /// **'Set as wallpaper'**
  String get setAsWallpaper;

  /// No description provided for @wallpaperWhere.
  ///
  /// In en, this message translates to:
  /// **'Set the wallpaper on'**
  String get wallpaperWhere;

  /// No description provided for @wallpaperHome.
  ///
  /// In en, this message translates to:
  /// **'Home screen'**
  String get wallpaperHome;

  /// No description provided for @wallpaperLock.
  ///
  /// In en, this message translates to:
  /// **'Lock screen'**
  String get wallpaperLock;

  /// No description provided for @wallpaperBoth.
  ///
  /// In en, this message translates to:
  /// **'Home and lock screen'**
  String get wallpaperBoth;

  /// No description provided for @wallpaperSet.
  ///
  /// In en, this message translates to:
  /// **'Wallpaper set'**
  String get wallpaperSet;

  /// No description provided for @wallpaperFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t set the wallpaper.'**
  String get wallpaperFailed;

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open sharing.'**
  String get shareFailed;

  /// No description provided for @swipeForLights.
  ///
  /// In en, this message translates to:
  /// **'Swipe for the lights you found'**
  String get swipeForLights;

  /// No description provided for @cardFoundAgainAt.
  ///
  /// In en, this message translates to:
  /// **'Found again today at {distance}'**
  String cardFoundAgainAt(String distance);

  /// No description provided for @lightFoundAgain.
  ///
  /// In en, this message translates to:
  /// **'Light found again'**
  String get lightFoundAgain;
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
