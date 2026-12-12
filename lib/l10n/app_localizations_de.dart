// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class LDe extends L {
  LDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Nūr';

  @override
  String get unitM => 'm';

  @override
  String get unitKm => 'km';

  @override
  String get todaysLight => 'HEUTIGES LICHT';

  @override
  String get fullLightToday => 'VOLLES LICHT HEUTE';

  @override
  String get hardDayHeading => 'EIN SCHWERER TAG · GEH NUR VOR DIE TÜR';

  @override
  String ofGoal(String goal) {
    return 'von $goal';
  }

  @override
  String get cardHardDay => 'Für einen schweren Tag';

  @override
  String cardFoundAt(String distance) {
    return 'Heute bei $distance gefunden';
  }

  @override
  String get cardBeforeFirstStep => 'Vor dem ersten Schritt';

  @override
  String get everyLightFound => 'Jedes Licht des heutigen Tages gefunden.';

  @override
  String nextLightIn(String distance) {
    return 'Nächstes Licht in $distance';
  }

  @override
  String get tooltipCollection => 'Das Licht, das du gefunden hast';

  @override
  String get tooltipSettings => 'Einstellungen';

  @override
  String get tooltipAnotherWay => 'Ein anderer Weg';

  @override
  String get goOut => 'Geh hinaus';

  @override
  String get walkMore => 'Geh noch ein Stück';

  @override
  String get hardDay => 'Schwerer Tag';

  @override
  String get newWay => 'Neuer Weg';

  @override
  String get weather => 'Wetter';

  @override
  String get stepsOff => 'Schritte sind aus';

  @override
  String get stepsOffBody =>
      'Nūr kann deinen Weg nicht sehen, solange das Zählen der Schritte nicht erlaubt ist.';

  @override
  String get turnOn => 'Einschalten';

  @override
  String get lightFound => 'Licht gefunden';

  @override
  String get lightFoundMore => 'Licht gefunden · mehr in deiner Sammlung';

  @override
  String get weatherQuestion => 'Wie ist es draußen?';

  @override
  String get weatherRain => 'Regen';

  @override
  String get weatherCold => 'Kalt';

  @override
  String get weatherHeat => 'Hitze';

  @override
  String get weatherDark => 'Dunkel';

  @override
  String get weatherGrey => 'Grau';

  @override
  String get weatherRainTip =>
      'Eine Regenjacke oder ein Schirm, und Schuhe, die nass werden dürfen. Regen klärt die Luft und den Sinn.';

  @override
  String get weatherColdTip =>
      'Schichten, Mütze und Handschuhe. Geh die ersten fünf Minuten zügig, dann wird dir warm.';

  @override
  String get weatherHeatTip =>
      'Geh früh oder spät, im Schatten. Wasser mit dir, eine Kappe, leichte Kleidung.';

  @override
  String get weatherDarkTip =>
      'Beleuchtete Straßen, die du kennst, etwas Helles zum Anziehen, bei Bedarf das Licht deines Handys.';

  @override
  String get weatherGreyTip =>
      'Graue Tage brauchen das Licht am meisten. Schon zehn Minuten draußen heben den Tag.';

  @override
  String get rainIsMercy => 'Der Regen ist eine Barmherzigkeit';

  @override
  String get goOutInRain => 'Geh im Regen hinaus';

  @override
  String get goOutAnyway => 'Geh trotzdem hinaus';

  @override
  String get newWay0 => 'Nimm eine Straße, die du noch nie gegangen bist.';

  @override
  String get newWay1 =>
      'An der ersten Ecke biege in die andere Richtung ab als sonst.';

  @override
  String get newWay2 =>
      'Geh, bis du drei Bäume gesehen hast, und wähle dann eine neue Richtung.';

  @override
  String get newWay3 => 'Geh zur hellsten Stelle des Himmels.';

  @override
  String get newWay4 =>
      'Finde einen Ort, an dem du noch nie gestanden hast, und steh dort einen Moment.';

  @override
  String get newWay5 =>
      'Geh zur nächsten Moschee und auf einem anderen Weg zurück.';

  @override
  String get newWay6 =>
      'Folge dem ersten Vogel, den du siehst, so weit er geht.';

  @override
  String get newWay7 =>
      'Geh mit dem Wind im Rücken und wende dich ihm auf dem Heimweg entgegen.';

  @override
  String get newWay8 =>
      'Schau an jeder Ecke nach oben: ein Fenster, ein Dach, der Himmel.';

  @override
  String get newWay9 => 'Biege bei jeder zweiten Abzweigung nach rechts ab.';

  @override
  String get newWay10 =>
      'Geh an den Rand deines Viertels und schau darüber hinaus.';

  @override
  String get newWay11 => 'Wähle die ruhigste Straße, die du finden kannst.';

  @override
  String get walkingIntoLight => 'DEM LICHT ENTGEGEN';

  @override
  String get walkingInRain => 'IM REGEN UNTERWEGS';

  @override
  String walkSteps(String steps, String time) {
    return '$steps Schritte · $time';
  }

  @override
  String walkNoSensor(String time) {
    return '$time · Schritte zählt dein Handy';
  }

  @override
  String get pocket => 'Das Handy darf in die Tasche.';

  @override
  String get finishWalk => 'Weg beenden';

  @override
  String get wentOut => 'Du bist hinausgegangen.';

  @override
  String get steppedOut => 'Du hast einen Schritt nach draußen getan.';

  @override
  String get underMinute => 'unter einer Minute';

  @override
  String minutes(String n) {
    return '$n Min.';
  }

  @override
  String get inTheRain => 'im Regen';

  @override
  String get lightsFound => 'Gefundene Lichter';

  @override
  String get everyStepCounts => 'Jeder Schritt zählt, auch die kleinen.';

  @override
  String get done => 'Fertig';

  @override
  String get tagline => 'Geh dem Licht entgegen.';

  @override
  String get begin => 'Beginnen';

  @override
  String get everyStepBringsLight => 'Jeder Schritt\nbringt Licht';

  @override
  String get welcomeBody =>
      'Dein Tag beginnt in der Nacht. Während du gehst, geht die Sonne über deinem Weg auf. Unterwegs findest du Verse und Hadithe über das Gehen, die Hoffnung und das Licht.';

  @override
  String get welcomeHarder =>
      'Regen, Kälte, ein schwerer Tag, ein Ort mit alten Erinnerungen: Nūr hat für jedes einen kleinen Ausweg.';

  @override
  String get next => 'Weiter';

  @override
  String get yourDailyLight => 'Dein tägliches Licht';

  @override
  String get dailyLightQuestion =>
      'Wie weit bis zum vollen Licht jeden Tag? Du kannst es jederzeit ändern.';

  @override
  String get yourStepsFromPhone => 'Deine Schritte, von deinem Handy';

  @override
  String get onlyStepCount =>
      'Deine Schritte bleiben auf diesem Handy – nichts verlässt es. Der Standort ist freiwillig.';

  @override
  String get start => 'Starten';

  @override
  String get allowStepCounting => 'Schritte zählen erlauben';

  @override
  String get oneMoment => 'Einen Moment…';

  @override
  String get counterTitle => 'Schrittzähler · nötig';

  @override
  String get counterOn =>
      'Erlaubt. Deine Schritte zählen, auch die, während Nūr geschlossen ist.';

  @override
  String get counterOff =>
      'Nūr braucht Androids Berechtigung „Körperliche Aktivität“, um deine Schritte zu zählen. Ohne sie bewegt sich nichts.';

  @override
  String get healthConnectTitle => 'Health Connect · empfohlen';

  @override
  String get healthConnectOn =>
      'Verbunden. Wenn dein Handy oder eine Fitness-App dort Schritte speichert, sieht Nūr auch, wann du gegangen bist.';

  @override
  String get healthConnectOff =>
      'Lässt Nūr sehen, wann du gegangen bist, während es geschlossen war, und die Schritte, die der Zähler deines Handys verpasst hat, etwa vor einem Neustart.';

  @override
  String get connectHealthConnect => 'Mit Health Connect verbinden';

  @override
  String get settings => 'Einstellungen';

  @override
  String get language => 'Sprache';

  @override
  String get languagePhone => 'Sprache des Handys';

  @override
  String get dailyLightNote =>
      'Volles Licht, wenn du es erreichst. Jeder Schritt bringt dich näher.';

  @override
  String get yourHeight => 'Deine Körpergröße';

  @override
  String cm(String n) {
    return '$n cm';
  }

  @override
  String strideNote(String cm) {
    return 'Für deinen Schritt: $cm cm pro Schritt.';
  }

  @override
  String get yourSteps => 'Deine Schritte';

  @override
  String get dailyReminder => 'Tägliche Gehen-Erinnerung';

  @override
  String get remindMe => 'An den Spaziergang erinnern';

  @override
  String get remindNote =>
      'Eine stille Benachrichtigung am Tag (kein Ton), nur an Tagen, an denen du dein Licht noch nicht erreicht hast.';

  @override
  String get notificationsOff =>
      'Benachrichtigungen für Nūr sind in den Einstellungen deines Handys aus.';

  @override
  String get openSettings => 'Einstellungen öffnen';

  @override
  String get time => 'Zeit';

  @override
  String reminderToday(String time) {
    return 'Nächstes Mal: heute gegen $time.';
  }

  @override
  String reminderPassed(String time) {
    return 'Nächstes Mal: morgen gegen $time.';
  }

  @override
  String reminderFull(String time) {
    return 'Nächstes Mal: morgen gegen $time. Das heutige Licht ist bereits voll, darum heute keine Erinnerung.';
  }

  @override
  String get yourData => 'Deine Daten';

  @override
  String get dataNote =>
      'Alles bleibt auf diesem Handy. Nūr liest nur, was du erlaubst; unter Datenschutz steht, was und warum. Kein Konto, nie.';

  @override
  String get privacyPolicy => 'Datenschutz';

  @override
  String get forgetTitle => 'Alle Wege vergessen?';

  @override
  String get forgetBody =>
      'Deine Strecken, das Licht, das du gefunden hast, und was Nūr über deine Spaziergänge gespeichert hat. Deine Einstellungen und Orte bleiben.';

  @override
  String get keep => 'Behalten';

  @override
  String get forget => 'Vergessen';

  @override
  String get forgetAllWalks => 'Alle Wege vergessen';

  @override
  String get yourLight => 'Dein Licht';

  @override
  String foundOf(String count, String total) {
    return '$count von $total gefunden';
  }

  @override
  String totals(String all, String week) {
    return '$all insgesamt · $week diese Woche';
  }

  @override
  String get alongEachDay => 'AN JEDEM TAG';

  @override
  String get alongLongPath => 'AUF DEM LANGEN WEG';

  @override
  String get harderDays => 'AN DEN SCHWEREREN TAGEN';

  @override
  String get whyWeWalk => 'WARUM WIR GEHEN';

  @override
  String waitingWalks(String count) {
    return '$count weitere warten auf deine Spaziergänge. Jeder Tag hat einen neuen Weg.';
  }

  @override
  String waitingHarder(String count) {
    return '$count weitere warten auf schwere Tage und auf Spaziergänge im Regen.';
  }

  @override
  String walkKmInAll(String km) {
    return 'Geh insgesamt $km km';
  }

  @override
  String get fromQuran => 'Aus dem Quran';

  @override
  String get fromSunnah => 'Aus der Sunna';

  @override
  String couldNotOpen(String site) {
    return '$site konnte nicht geöffnet werden.';
  }

  @override
  String get reminder0 =>
      'Lust auf einen kleinen Spaziergang? Schon 5 Minuten zählen.';

  @override
  String get reminder1 => 'Frische Luft wartet auf dich. Wollen wir los?';

  @override
  String get reminder2 =>
      'Dein Spaziergang für heute wartet, wann immer du bereit bist.';

  @override
  String get reminder3 =>
      'Ein kurzer Spaziergang jetzt, und der Tag fühlt sich leichter an.';

  @override
  String get reminder4 =>
      'Der Himmel sieht jeden Tag anders aus. Komm, sieh dir den heutigen an.';

  @override
  String get reminder5 =>
      'Das Licht von heute wartet noch darauf, gefunden zu werden. Eine kleine Runde?';

  @override
  String get reminder6 =>
      'Ob Regen oder Sonne: Ein paar Schritte draußen tun dir gut.';

  @override
  String get prayerWidgetOnHome => 'Widget auf dem Startbildschirm';

  @override
  String get prayerWidgetAdd => 'Gebetszeiten-Widget hinzufügen';

  @override
  String get prayerWidgetAdded =>
      'Das Gebetszeiten-Widget ist schon hinzugefügt.';

  @override
  String get prayerWidgetAddHint =>
      'Mit einem Tipp erscheint das Gebetszeiten-Widget auf deinem Startbildschirm.';

  @override
  String get prayerWidgetPinManually =>
      'Halte den Startbildschirm gedrückt, tippe auf „Widgets“ und wähle Nūr.';

  @override
  String get prayerFajr => 'Fadschr';

  @override
  String get prayerDhuhr => 'Dhuhr';

  @override
  String get prayerJumuah => 'Dschumuʿa';

  @override
  String get prayerAsr => 'Asr';

  @override
  String get prayerMaghrib => 'Maghrib';

  @override
  String get prayerIsha => 'Ischā\'';

  @override
  String get prayerNext => 'NÄCHSTES GEBET';

  @override
  String get prayerNow => 'JETZT';

  @override
  String get prayerCountdown => 'in %s';

  @override
  String get prayerWidgetOff =>
      'Schalte die Gebetszeiten in Nūrs Einstellungen ein, um sie hier zu sehen.';

  @override
  String get qibla => 'Qibla';

  @override
  String get qiblaTurn => 'Dreh dich, bis der Pfeil gerade nach oben zeigt.';

  @override
  String get qiblaNoCompass =>
      'Dieses Gerät hat keinen Kompass-Sensor, deshalb kann Nūr die Richtung hier nicht weisen.';

  @override
  String get updateLocation => 'Standort aktualisieren';

  @override
  String get locationFailed =>
      'Dein Standort konnte gerade nicht ermittelt werden. Bitte versuche es noch einmal.';

  @override
  String get locationTitle => 'Standort';

  @override
  String get locationAllowed =>
      'Erlaubt. Du kannst es jederzeit in den Einstellungen deines Handys ausschalten.';

  @override
  String get locationOff =>
      'Aus. Nūr nutzt weiter den zuletzt ermittelten Ort für die Gebetszeiten und die Qibla. Erlaube den Standort wieder, um ihn nach einem Umzug zu aktualisieren.';

  @override
  String get locationWhy =>
      'Dein ungefährer Standort, für die Gebetszeiten unten, die Qibla und die Dhuhr-Erinnerung. Auf Reisen folgen sie dir über den Ort, den dein Handy schon kennt, ohne dich zu verfolgen. Gespeichert wird nur der aktuelle Ort, auf diesem Handy. „Nur Spaziergänge im Freien zählen“ nutzt ihn auch, um zu prüfen, ob du an einem deiner Orte bist. Aus, solange du es hier nicht erlaubst.';

  @override
  String get locationWhyQibla =>
      'Dein ungefährer Standort, für deine Qibla-Richtung und die Gebetszeiten. Auf Reisen folgen sie dir über den Ort, den dein Handy schon kennt, ohne dich zu verfolgen. Gespeichert wird nur der aktuelle Ort, auf diesem Handy. Aus, solange du es hier nicht erlaubst.';

  @override
  String get allowLocation => 'Standort erlauben';

  @override
  String get forgetPlace => 'Diesen Ort vergessen';

  @override
  String qiblaInfo(int degrees, String distance) {
    return '$degrees° von geografisch Nord · $distance zur Kaaba';
  }

  @override
  String get shapeYourNur => 'Gestalte dein Nūr';

  @override
  String get shapeBody =>
      'Nūr geht mit jedem seinen Weg. Schalte ein, was zu deinem Tag passt — alles davon findest du auch in den Einstellungen und kannst es jederzeit ändern.';

  @override
  String get prayerTimes => 'Gebetszeiten';

  @override
  String get prayerTimesNote =>
      'Von deinem Standort aus berechnet, nicht heruntergeladen: die Standard-Konvention (schāfiʿī) für Asr. Kein Ersatz für einen geprüften örtlichen Gebetszeitenplan.';

  @override
  String get prayerLocationNote =>
      'Die Gebetsfunktionen nutzen deinen ungefähren Standort. Nichts verlässt das Telefon, und sobald du sie ausschaltest, wird er nicht mehr verwendet.';

  @override
  String get skip => 'Überspringen';

  @override
  String get stepsLowTitle => 'Heutige Schritte scheinen zu niedrig?';

  @override
  String get stepsLowHelp =>
      'Wenn die heutigen Schritte nach einem Spaziergang mit geschlossenem Nūr niedrig scheinen: Manche Handys (Oppo, Xiaomi, Huawei, Honor) stoppen den Schrittsensor, sobald der Bildschirm ausgeht. Erlaube Nūr in den Handy-Einstellungen → Akku, im Hintergrund zu laufen, und schalte alle „Energiesparen“- oder „Standby“-Regeln dafür aus. Auch Health Connect hilft: Ab Android 14 steckt es in den Einstellungen deines Handys, auf älteren Handys im Play Store.';

  @override
  String get moreGoal => 'Mehr…';

  @override
  String get showPrayerTimes => 'Heutige Gebetszeiten anzeigen';

  @override
  String get prayerSunrise => 'Sonnenaufgang';

  @override
  String get angelsNote =>
      'Fadschr und Asr sind laut Hadith auch die Zeit, zu der die Engel der Nacht und des Tages einander ablösen (Sahīh Muslim 632).';

  @override
  String ishraqLine(String from, String to) {
    return 'Nach Fadschr bis zum Sonnenaufgang ($from–$to): sitz im Dhikr, bete anschließend zwei Rakʿāt — nach dem Hadith die Belohnung einer vollen Hadsch und ʿUmra (Dschāmiʿ at-Tirmidhī 586, hasan).';
  }

  @override
  String get showHijriDate => 'Heutiges Hidschra-Datum anzeigen';

  @override
  String get hijriNote =>
      'Der berechnete (zivile) islamische Kalender. Kann einen Tag von der Mondsichtungs-Ansage deiner Moschee abweichen — das ist normal, kein Fehler hier.';

  @override
  String get showIshraq => 'Ischrāq-Hinweis anzeigen';

  @override
  String get ishraqNote =>
      'Eine kleine Zeile unter den Gebetszeiten: nach Fadschr sitzend im Dhikr bleiben bis zum Sonnenaufgang, dann zwei Rakʿāt beten.';

  @override
  String get widgetAppearance => 'Aussehen des Widgets';

  @override
  String get widgetBackground => 'Hintergrund';

  @override
  String get widgetPanel => 'Panel';

  @override
  String get themeNight => 'Nacht';

  @override
  String get themeAmber => 'Bernstein';

  @override
  String get themeSage => 'Salbei';

  @override
  String get themePlain => 'Schlicht';

  @override
  String get nextPrayerCaps => 'NÄCHSTES GEBET';

  @override
  String get onlyOutdoor => 'Nur Spaziergänge im Freien zählen';

  @override
  String get onlyOutdoorNote =>
      'An einem Ort, den du markiert hast, erfasst Nūr deine Schritte weiterhin, zählt sie aber nicht zum heutigen Spaziergang. Dazu prüft Nūr deinen genauen Standort, solange es geöffnet ist, und Android sagt ihm, wann du gegangen bist, während es geschlossen war. Deine Orte und Gehdaten bleiben auf diesem Handy und können jederzeit gelöscht werden.';

  @override
  String get placesNote =>
      'Bis zu drei Orte. Schritte an diesen Orten zählen zu deinem Gesamtwert, aber nicht zum heutigen Licht.';

  @override
  String get addThisPlace => 'Diesen Ort hinzufügen';

  @override
  String get saveUsualPlace => 'Als gewohnten Ort speichern?';

  @override
  String get placeName => 'Name';

  @override
  String get placeRadius => 'Radius';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get save => 'Speichern';

  @override
  String get delete => 'Löschen';

  @override
  String get yourUsualPlaces => 'Deine gewohnten Orte';

  @override
  String get maxPlaces =>
      'Maximal 3 Orte. Entferne einen, um einen neuen hinzuzufügen.';

  @override
  String get placesNeedLocation =>
      'Nūr benötigt die Standortberechtigung, um gewohnte Orte zu markieren.';

  @override
  String get needPrecise =>
      'Diese Funktion braucht den genauen Standort — der ungefähre reicht nicht, um deine gewohnten Orte zu unterscheiden. Tippe auf Einstellungen öffnen und stelle Nūrs Standort auf „Genau“.';

  @override
  String get fixedTime => 'Feste Zeit';

  @override
  String get afterDhuhr => 'Nach Dhuhr';

  @override
  String get helpAndContact => 'Hilfe und Kontakt';

  @override
  String get helpNote =>
      'Eine Frage, eine Idee oder funktioniert etwas nicht? Schreib uns – jede Nachricht wird gelesen.';

  @override
  String get visitWebsite => 'Website besuchen';

  @override
  String get contactSupport => 'Support kontaktieren';

  @override
  String get aboutNur => 'Über Nūr';

  @override
  String get aboutNote =>
      'Nūr ist kostenlos, ohne Werbung und ohne Konto. Nichts zum Anmelden, nichts zu bezahlen.';

  @override
  String get tooltipQibla => 'Qibla-Richtung';

  @override
  String get aSign => 'Ein Zeichen';

  @override
  String get alongTheHours => 'ZU DEN STUNDEN DES TAGES';

  @override
  String waitingHours(String count) {
    return '$count weitere warten auf Spaziergänge in der Morgendämmerung, am Vormittag, vor Sonnenuntergang, in der Abenddämmerung und bei Nacht.';
  }

  @override
  String get daysWalkedThisMonth => 'Tage mit Spaziergang diesen Monat';

  @override
  String get bestDay => 'Bester Tag';

  @override
  String get bestWeek => 'Beste Woche';

  @override
  String beingCounted(String amount) {
    return '+$amount werden gezählt …';
  }

  @override
  String get countingAnyway => 'Zähle trotzdem';

  @override
  String get placesHint =>
      'Gerade zu Hause? Markiere den Ort, damit Schritte im Haus nicht als Spaziergang zählen.';

  @override
  String get placesHintYes => 'Ort markieren';

  @override
  String get placesHintNo => 'Nein, danke';

  @override
  String askOutside(String amount, String from, String to) {
    return '$amount zwischen $from und $to, während Nūr geschlossen war. Warst du draußen?';
  }

  @override
  String askOutsideYesterday(String amount, String from, String to) {
    return 'Gestern $amount zwischen $from und $to, während Nūr geschlossen war. Warst du draußen?';
  }

  @override
  String askOutsideOn(String amount, String day, String from, String to) {
    return 'Am $day $amount zwischen $from und $to, während Nūr geschlossen war. Warst du draußen?';
  }

  @override
  String askOutsideSinceYesterday(String amount, String from) {
    return '$amount seit gestern $from, während Nūr geschlossen war. Warst du draußen?';
  }

  @override
  String get yesOutside => 'Ja, draußen';

  @override
  String get noAtHome => 'Nein, zu Hause';

  @override
  String get countingFromNow =>
      'Ab jetzt wird gezählt. Verbinde Health Connect, damit auch deine früheren Schritte von heute zählen.';

  @override
  String readOwnOn(String site) {
    return 'Auf Deutsch lesen auf $site';
  }

  @override
  String readEnglishOn(String site) {
    return 'Auf Englisch lesen auf $site';
  }

  @override
  String get noteQuran => 'Übersetzung der Bedeutung (Bubenheim & Elyas).';

  @override
  String get noteSunnah => 'Übersetzung der Bedeutung (hadeethenc.com).';

  @override
  String get noteSunnahEnglish =>
      'Englische Übersetzung der Bedeutung (sunnah.com).';

  @override
  String get noteRussian =>
      'Hinweis für Lesende auf Russisch: Die russische Übersetzung ist in der App enthalten. Tippe hier, um das Original mit Arabisch und Bewertung auf sunnah.com zu öffnen.';

  @override
  String lastThird(String fajr) {
    return 'Es ist das letzte Drittel der Nacht, bis $fajr — viele sehen es als die Zeit, in der ein Bittgebet am ehesten erhört wird (Sahīh Muslim 758).';
  }
}
