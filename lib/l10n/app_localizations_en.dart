// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class LEn extends L {
  LEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Nūr';

  @override
  String get unitM => 'm';

  @override
  String get unitKm => 'km';

  @override
  String get todaysLight => 'TODAY\'S LIGHT';

  @override
  String get fullLightToday => 'FULL LIGHT TODAY';

  @override
  String get hardDayHeading => 'A HARD DAY · JUST STEP OUTSIDE';

  @override
  String ofGoal(String goal) {
    return 'of $goal';
  }

  @override
  String get cardHardDay => 'For a hard day';

  @override
  String cardFoundAt(String distance) {
    return 'Found today at $distance';
  }

  @override
  String get cardBeforeFirstStep => 'Before the first step';

  @override
  String get everyLightFound => 'Every light of today found.';

  @override
  String nextLightIn(String distance) {
    return 'Next light in $distance';
  }

  @override
  String get tooltipCollection => 'The light you found';

  @override
  String get tooltipSettings => 'Settings';

  @override
  String get tooltipAnotherWay => 'Another way';

  @override
  String get goOut => 'Go out';

  @override
  String get walkMore => 'Walk a little more';

  @override
  String get hardDay => 'Hard day';

  @override
  String get newWay => 'New way';

  @override
  String get weather => 'Weather';

  @override
  String get stepsOff => 'Steps are off';

  @override
  String get stepsOffBody =>
      'Nūr can\'t see your walk until step counting is allowed.';

  @override
  String get turnOn => 'Turn on';

  @override
  String get lightFound => 'Light found';

  @override
  String get lightFoundMore => 'Light found · more in your collection';

  @override
  String get weatherQuestion => 'What is it like outside?';

  @override
  String get weatherRain => 'Rain';

  @override
  String get weatherCold => 'Cold';

  @override
  String get weatherHeat => 'Heat';

  @override
  String get weatherDark => 'Dark';

  @override
  String get weatherGrey => 'Grey';

  @override
  String get weatherRainTip =>
      'A rain jacket or an umbrella, and shoes that can get wet. Rain clears the air and the mind.';

  @override
  String get weatherColdTip =>
      'Layers, a hat and gloves. Walk briskly for the first five minutes and you will be warm.';

  @override
  String get weatherHeatTip =>
      'Go early or late, in the shade. Water with you, a cap, light clothes.';

  @override
  String get weatherDarkTip =>
      'Lit streets you know, something bright to wear, a light on your phone if you need it.';

  @override
  String get weatherGreyTip =>
      'Grey days need the light most. Even ten minutes outside lifts the day.';

  @override
  String get rainIsMercy => 'The rain is a mercy';

  @override
  String get goOutInRain => 'Go out in the rain';

  @override
  String get goOutAnyway => 'Go out anyway';

  @override
  String get newWay0 => 'Take a street you have never walked down.';

  @override
  String get newWay1 =>
      'At the first corner, turn the other way than you always do.';

  @override
  String get newWay2 =>
      'Walk until you have seen three trees, then choose a new direction.';

  @override
  String get newWay3 => 'Walk towards the brightest part of the sky.';

  @override
  String get newWay4 =>
      'Find a place you have never stood before, and stand there for a moment.';

  @override
  String get newWay5 => 'Walk to the nearest mosque, and back a different way.';

  @override
  String get newWay6 => 'Follow the first bird you see, as far as it goes.';

  @override
  String get newWay7 =>
      'Walk with the wind at your back, then turn into it on the way home.';

  @override
  String get newWay8 =>
      'Look up at every corner: notice a window, a roof, the sky.';

  @override
  String get newWay9 => 'Take every second turn to the right.';

  @override
  String get newWay10 =>
      'Walk to the edge of your neighbourhood, and look past it.';

  @override
  String get newWay11 => 'Choose the quietest street you can find.';

  @override
  String get walkingIntoLight => 'WALKING INTO THE LIGHT';

  @override
  String get walkingInRain => 'WALKING IN THE RAIN';

  @override
  String walkSteps(String steps, String time) {
    return '$steps steps · $time';
  }

  @override
  String walkNoSensor(String time) {
    return '$time · steps are counted by your phone';
  }

  @override
  String get pocket => 'The phone can go in your pocket.';

  @override
  String get finishWalk => 'Finish walk';

  @override
  String get wentOut => 'You went out.';

  @override
  String get steppedOut => 'You stepped out.';

  @override
  String get underMinute => 'under a minute';

  @override
  String minutes(String n) {
    return '$n min';
  }

  @override
  String get inTheRain => 'in the rain';

  @override
  String get lightsFound => 'Lights found';

  @override
  String get everyStepCounts => 'Every step counts, the small ones too.';

  @override
  String get done => 'Done';

  @override
  String get tagline => 'Walk into the light.';

  @override
  String get begin => 'Begin';

  @override
  String get everyStepBringsLight => 'Every step\nbrings light';

  @override
  String get welcomeBody =>
      'Your day starts at night. As you walk, the sun comes up over your path. Along the way you find verses and hadith about walking, hope and light.';

  @override
  String get welcomeHarder =>
      'Rain, cold, a hard day, a place with old memories: Nūr has a small way out for each.';

  @override
  String get next => 'Next';

  @override
  String get yourDailyLight => 'Your daily light';

  @override
  String get dailyLightQuestion =>
      'How far to full light each day? You can change it any time.';

  @override
  String get yourStepsFromPhone => 'Your steps, from your phone';

  @override
  String get onlyStepCount =>
      'Your steps stay on this phone — nothing leaves it. Location is optional.';

  @override
  String get start => 'Start';

  @override
  String get allowStepCounting => 'Allow step counting';

  @override
  String get oneMoment => 'One moment…';

  @override
  String get counterTitle => 'Step counter · needed';

  @override
  String get counterOn =>
      'Allowed. Your steps count, also the ones you take while Nūr is closed.';

  @override
  String get counterOff =>
      'Nūr needs Android\'s \"Physical activity\" permission to count your steps. Without it, nothing moves.';

  @override
  String get healthConnectTitle => 'Health Connect · recommended';

  @override
  String get healthConnectOn =>
      'Connected. When your phone or a fitness app saves steps there, Nūr also sees when you walked.';

  @override
  String get healthConnectOff =>
      'Lets Nūr see when you walked while it was closed, and the steps your phone\'s counter missed, such as before a restart.';

  @override
  String get connectHealthConnect => 'Connect Health Connect';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get languagePhone => 'Phone language';

  @override
  String get dailyLightNote =>
      'Full light when you reach it. Every step takes you closer.';

  @override
  String get yourHeight => 'Your height';

  @override
  String cm(String n) {
    return '$n cm';
  }

  @override
  String strideNote(String cm) {
    return 'For your stride: $cm cm a step.';
  }

  @override
  String get yourSteps => 'Your steps';

  @override
  String get dailyReminder => 'Daily walk reminder';

  @override
  String get remindMe => 'Remind me to walk';

  @override
  String get remindNote =>
      'One quiet notification a day (no sound), only on days you haven\'t reached your light yet.';

  @override
  String get notificationsOff =>
      'Notifications are off for Nūr in your phone\'s settings.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get time => 'Time';

  @override
  String reminderToday(String time) {
    return 'Next: today around $time.';
  }

  @override
  String reminderPassed(String time) {
    return 'Next: tomorrow around $time.';
  }

  @override
  String reminderFull(String time) {
    return 'Next: tomorrow around $time. Today\'s light is already full, so none today.';
  }

  @override
  String get yourData => 'Your data';

  @override
  String get dataNote =>
      'Everything stays on this phone. Nūr reads only what you allow, and the privacy policy says what, and why. No account, ever.';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get forgetTitle => 'Forget all walks?';

  @override
  String get forgetBody =>
      'Your distances, the light you found and what Nūr kept about your walks. Your settings and places stay.';

  @override
  String get keep => 'Keep';

  @override
  String get forget => 'Forget';

  @override
  String get forgetAllWalks => 'Forget all walks';

  @override
  String get yourLight => 'Your light';

  @override
  String foundOf(String count, String total) {
    return '$count of $total found';
  }

  @override
  String totals(String all, String week) {
    return '$all in all · $week this week';
  }

  @override
  String get alongEachDay => 'ALONG EACH DAY';

  @override
  String get alongLongPath => 'ALONG THE LONG PATH';

  @override
  String get harderDays => 'ON THE HARDER DAYS';

  @override
  String get whyWeWalk => 'WHY WE WALK';

  @override
  String waitingWalks(String count) {
    return '$count more waiting on your walks. Every day has a new path.';
  }

  @override
  String waitingHarder(String count) {
    return '$count more waiting for hard days and for walks in the rain.';
  }

  @override
  String walkKmInAll(String km) {
    return 'Walk $km km in all';
  }

  @override
  String get fromQuran => 'From the Quran';

  @override
  String get fromSunnah => 'From the Sunnah';

  @override
  String couldNotOpen(String site) {
    return 'Couldn\'t open $site.';
  }

  @override
  String get reminder0 => 'Up for a little walk? Even 5 minutes counts.';

  @override
  String get reminder1 => 'Fresh air is waiting for you. Shall we go?';

  @override
  String get reminder2 => 'Your walk for today is ready whenever you are.';

  @override
  String get reminder3 =>
      'A short walk now, and the rest of the day feels lighter.';

  @override
  String get reminder4 =>
      'The sky looks different every day. Come see today\'s.';

  @override
  String get reminder5 =>
      'Today\'s light is still waiting to be found. A short walk?';

  @override
  String get reminder6 => 'Rain or sun, a few steps outside will do you good.';

  @override
  String get prayerWidgetOnHome => 'Widget on home screen';

  @override
  String get prayerWidgetAdd => 'Add prayer times widget';

  @override
  String get prayerWidgetAdded => 'The prayer times widget is already added.';

  @override
  String get prayerWidgetAddHint =>
      'One tap puts the prayer times widget on your home screen.';

  @override
  String get prayerWidgetPinManually =>
      'Long-press your home screen, tap Widgets, pick Nūr.';

  @override
  String get prayerFajr => 'Fajr';

  @override
  String get prayerDhuhr => 'Dhuhr';

  @override
  String get prayerJumuah => 'Jumu\'ah';

  @override
  String get prayerAsr => 'Asr';

  @override
  String get prayerMaghrib => 'Maghrib';

  @override
  String get prayerIsha => 'Isha';

  @override
  String get prayerNext => 'NEXT PRAYER';

  @override
  String get prayerNow => 'NOW';

  @override
  String get prayerCountdown => 'in %s';

  @override
  String get prayerWidgetOff =>
      'Turn on prayer times in Nūr\'s settings to see them here.';

  @override
  String get qibla => 'Qibla';

  @override
  String get qiblaTurn => 'Turn until the arrow points straight up.';

  @override
  String get qiblaNoCompass =>
      'This device has no compass sensor, so Nūr can\'t point the way from here.';

  @override
  String get updateLocation => 'Update location';

  @override
  String get locationFailed =>
      'Couldn\'t read your location right now. Please try again.';

  @override
  String get locationTitle => 'Location';

  @override
  String get locationAllowed =>
      'Allowed. You can turn it off any time in your phone\'s settings.';

  @override
  String get locationOff =>
      'Off. Nūr keeps using the place it last read, for the prayer times and the Qibla. Allow location again to update it after you move.';

  @override
  String get locationWhy =>
      'Your approximate location, for the prayer times below, the Qibla and the Dhuhr reminder. When you travel, they follow you using the place your phone already knows, without tracking you. Only the current place is kept, on this phone. \"Only count outdoor walks\" also uses it, to check whether you are at one of your places. Off unless you allow it here.';

  @override
  String get locationWhyQibla =>
      'Your approximate location, for your Qibla direction and the prayer times. When you travel, they follow you using the place your phone already knows, without tracking you. Only the current place is kept, on this phone. Off unless you allow it here.';

  @override
  String get allowLocation => 'Allow location';

  @override
  String get forgetPlace => 'Forget this place';

  @override
  String qiblaInfo(int degrees, String distance) {
    return '$degrees° from true north · $distance to the Kaaba';
  }

  @override
  String get shapeYourNur => 'Shape your Nūr';

  @override
  String get shapeBody =>
      'Nūr walks beside everyone. Turn on what fits your days — all of this is in Settings too, and you can change any of it later.';

  @override
  String get prayerTimes => 'Prayer times';

  @override
  String get prayerTimesNote =>
      'Calculated from where you are, not downloaded: the standard (Shafi\'i) convention for Asr. Not a replacement for a verified local timetable.';

  @override
  String get prayerLocationNote =>
      'Prayer features use your approximate location. Nothing leaves the phone, and it stops being used the moment you turn them off.';

  @override
  String get skip => 'Skip';

  @override
  String get stepsLowTitle => 'Today\'s steps seem low?';

  @override
  String get stepsLowHelp =>
      'If today\'s steps seem low after a walk with Nūr closed: some phones (Oppo, Xiaomi, Huawei, Honor) stop the step sensor as soon as the screen turns off. In your phone\'s Settings → Battery, allow Nūr to run in the background and switch off any \"power save\" or \"sleep standby\" rule for it. Health Connect also helps: it is in your phone\'s Settings on Android 14 and newer, and in the Play Store on older phones.';

  @override
  String get moreGoal => 'More…';

  @override
  String get showPrayerTimes => 'Show today\'s prayer times';

  @override
  String get prayerSunrise => 'Sunrise';

  @override
  String get angelsNote =>
      'Fajr and Asr are also, by the hadith, when the night\'s and day\'s recording angels change over (Sahih Muslim 632).';

  @override
  String ishraqLine(String from, String to) {
    return 'After Fajr until sunrise ($from–$to): stay seated in dhikr, then pray two rak\'ahs — the hadith promises the reward of a full Hajj and ʿUmrah (Jāmiʿ at-Tirmidhī 586, graded ḥasan).';
  }

  @override
  String get showHijriDate => 'Show today\'s Hijri date';

  @override
  String get hijriNote =>
      'The calculated (civil) Islamic calendar. May land a day off your mosque\'s own moon-sighting announcement — that\'s normal, not an error here.';

  @override
  String get showIshraq => 'Show Ishrāq note';

  @override
  String get ishraqNote =>
      'A small line under the prayer times: stay seated in dhikr after Fajr until sunrise, then pray two rak\'ahs.';

  @override
  String get widgetAppearance => 'Widget appearance';

  @override
  String get widgetBackground => 'Background';

  @override
  String get widgetPanel => 'Panel';

  @override
  String get themeNight => 'Night';

  @override
  String get themeAmber => 'Amber';

  @override
  String get themeSage => 'Sage';

  @override
  String get themePlain => 'Plain';

  @override
  String get nextPrayerCaps => 'NEXT PRAYER';

  @override
  String get onlyOutdoor => 'Only count outdoor walks';

  @override
  String get onlyOutdoorNote =>
      'When you are at a place you pinned, Nūr still counts your steps, but not toward today\'s outdoor walk. To tell, it checks your precise location while it is open, and Android\'s walk detection tells it when you walked while it was closed. Your places and walk data stay on this phone and can be deleted anytime.';

  @override
  String get placesNote =>
      'Up to three. Steps at these places still count toward your total, but not toward today\'s light.';

  @override
  String get addThisPlace => 'Add this place';

  @override
  String get saveUsualPlace => 'Save as a usual place?';

  @override
  String get placeName => 'Name';

  @override
  String get placeRadius => 'Radius';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get yourUsualPlaces => 'Your usual places';

  @override
  String get maxPlaces => 'Maximum 3 places. Remove one to add another.';

  @override
  String get placesNeedLocation =>
      'Nūr needs location permission to pin usual places.';

  @override
  String get needPrecise =>
      'This feature needs Precise location — Approximate is too fuzzy to tell your usual places apart. Tap Open settings, then switch Nūr\'s location to Precise.';

  @override
  String get fixedTime => 'Fixed time';

  @override
  String get afterDhuhr => 'After Dhuhr';

  @override
  String get helpAndContact => 'Help and contact';

  @override
  String get helpNote =>
      'A question, an idea, or something not working? Write to us — every message is read.';

  @override
  String get visitWebsite => 'Visit the website';

  @override
  String get contactSupport => 'Contact support';

  @override
  String get aboutNur => 'About Nūr';

  @override
  String get aboutNote =>
      'Nūr is free, with no ads and no account. Nothing to sign up for, nothing to pay.';

  @override
  String get tooltipQibla => 'Qibla direction';

  @override
  String get aSign => 'A sign';

  @override
  String get alongTheHours => 'AT THE HOURS OF THE DAY';

  @override
  String waitingHours(String count) {
    return '$count more waiting for walks at dawn, in the morning, before sunset, at dusk and at night.';
  }

  @override
  String get daysWalkedThisMonth => 'Days you walked this month';

  @override
  String get bestDay => 'Best day';

  @override
  String get bestWeek => 'Best week';

  @override
  String beingCounted(String amount) {
    return '+$amount being counted…';
  }

  @override
  String get countingAnyway => 'Counting anyway';

  @override
  String get placesHint =>
      'At home now? Pin it, so steps around the house don\'t count as walks.';

  @override
  String get placesHintYes => 'Pin this place';

  @override
  String get placesHintNo => 'No thanks';

  @override
  String askOutside(String amount, String from, String to) {
    return '$amount between $from and $to, while Nūr was closed. Were you outside?';
  }

  @override
  String askOutsideYesterday(String amount, String from, String to) {
    return 'Yesterday, $amount between $from and $to, while Nūr was closed. Were you outside?';
  }

  @override
  String askOutsideOn(String amount, String day, String from, String to) {
    return 'On $day, $amount between $from and $to, while Nūr was closed. Were you outside?';
  }

  @override
  String askOutsideSinceYesterday(String amount, String from) {
    return '$amount since yesterday $from, while Nūr was closed. Were you outside?';
  }

  @override
  String get yesOutside => 'Yes, outside';

  @override
  String get noAtHome => 'No, at home';

  @override
  String get countingFromNow =>
      'Counting from now. Connect Health Connect to include the steps you took earlier today.';

  @override
  String readOwnOn(String site) {
    return 'Read in English on $site';
  }

  @override
  String readEnglishOn(String site) {
    return 'Read in English on $site';
  }

  @override
  String get noteQuran => 'Translation of the meaning (Saheeh International).';

  @override
  String get noteSunnah => 'Translation of the meaning (sunnah.com).';

  @override
  String get noteSunnahEnglish => 'Translation of the meaning (sunnah.com).';

  @override
  String get noteRussian =>
      'Note for Russian readers: the Russian translation is provided in the app. Tap to open the original with Arabic and grading on sunnah.com.';

  @override
  String lastThird(String fajr) {
    return 'It\'s the night\'s last third, until $fajr — many take this as the time a prayer is most readily answered (Sahih Muslim 758).';
  }
}
