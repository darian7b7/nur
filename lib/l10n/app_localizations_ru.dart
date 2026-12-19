// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class LRu extends L {
  LRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Нур';

  @override
  String get unitM => 'м';

  @override
  String get unitKm => 'км';

  @override
  String get todaysLight => 'СЕГОДНЯШНИЙ СВЕТ';

  @override
  String get fullLightToday => 'ПОЛНЫЙ СВЕТ СЕГОДНЯ';

  @override
  String get hardDayHeading => 'ТЯЖЁЛЫЙ ДЕНЬ · ПРОСТО ВЫЙДИ ЗА ПОРОГ';

  @override
  String ofGoal(String goal) {
    return 'из $goal';
  }

  @override
  String get cardHardDay => 'Для тяжёлого дня';

  @override
  String cardFoundAt(String distance) {
    return 'Найден сегодня на $distance';
  }

  @override
  String get cardBeforeFirstStep => 'Перед первым шагом';

  @override
  String get everyLightFound => 'Весь сегодняшний свет найден.';

  @override
  String nextLightIn(String distance) {
    return 'Следующий свет через $distance';
  }

  @override
  String get tooltipCollection => 'Свет, что ты нашёл';

  @override
  String get tooltipSettings => 'Настройки';

  @override
  String get tooltipAnotherWay => 'Другой путь';

  @override
  String get goOut => 'Выйди';

  @override
  String get walkMore => 'Пройди ещё немного';

  @override
  String get hardDay => 'Тяжёлый день';

  @override
  String get newWay => 'Новый путь';

  @override
  String get weather => 'Погода';

  @override
  String get stepsOff => 'Шаги выключены';

  @override
  String get stepsOffBody =>
      'Нур не увидит твой путь, пока не разрешён подсчёт шагов.';

  @override
  String get turnOn => 'Включить';

  @override
  String get lightFound => 'Свет найден';

  @override
  String get weatherQuestion => 'Как снаружи?';

  @override
  String get weatherRain => 'Дождь';

  @override
  String get weatherCold => 'Холод';

  @override
  String get weatherHeat => 'Жара';

  @override
  String get weatherDark => 'Темно';

  @override
  String get weatherGrey => 'Серо';

  @override
  String get weatherRainTip =>
      'Дождевик или зонт и обувь, которая может промокнуть. Дождь очищает воздух и мысли.';

  @override
  String get weatherColdTip =>
      'Слои, шапка и перчатки. Первые пять минут иди бодро — и станет тепло.';

  @override
  String get weatherHeatTip =>
      'Иди рано или поздно, в тени. Возьми воду, кепку, лёгкую одежду.';

  @override
  String get weatherDarkTip =>
      'Освещённые улицы, которые ты знаешь, что-нибудь яркое из одежды, при нужде — фонарик телефона.';

  @override
  String get weatherGreyTip =>
      'Серым дням свет нужнее всего. Даже десять минут снаружи поднимают день.';

  @override
  String get rainIsMercy => 'Дождь — это милость';

  @override
  String get goOutInRain => 'Выйди под дождь';

  @override
  String get goOutAnyway => 'Всё равно выйди';

  @override
  String get newWay0 => 'Выбери улицу, по которой ты никогда не ходил.';

  @override
  String get newWay1 => 'На первом углу сверни не туда, куда обычно.';

  @override
  String get newWay2 =>
      'Иди, пока не увидишь три дерева, и затем выбери новое направление.';

  @override
  String get newWay3 => 'Иди к самой светлой стороне неба.';

  @override
  String get newWay4 =>
      'Найди место, где ты никогда не стоял, и постой там мгновение.';

  @override
  String get newWay5 => 'Иди до ближайшей мечети и вернись другой дорогой.';

  @override
  String get newWay6 =>
      'Следуй за первой птицей, которую увидишь, пока она летит.';

  @override
  String get newWay7 => 'Иди с ветром в спину и обратно — лицом к нему.';

  @override
  String get newWay8 => 'На каждом углу смотри вверх: окно, крыша, небо.';

  @override
  String get newWay9 => 'На каждом втором повороте сворачивай направо.';

  @override
  String get newWay10 => 'Дойди до края своего района и загляни за него.';

  @override
  String get newWay11 => 'Выбери самую тихую улицу, какую найдёшь.';

  @override
  String get walkingIntoLight => 'НАВСТРЕЧУ СВЕТУ';

  @override
  String get walkingInRain => 'ПОД ДОЖДЁМ';

  @override
  String walkSteps(String steps, String time) {
    return 'Шагов: $steps · $time';
  }

  @override
  String walkNoSensor(String time) {
    return '$time · шаги считает твой телефон';
  }

  @override
  String get pocket => 'Телефон можно убрать в карман.';

  @override
  String get finishWalk => 'Завершить путь';

  @override
  String get wentOut => 'Ты вышел.';

  @override
  String get steppedOut => 'Ты сделал шаг наружу.';

  @override
  String get underMinute => 'меньше минуты';

  @override
  String minutes(String n) {
    return '$n мин';
  }

  @override
  String get inTheRain => 'под дождём';

  @override
  String get lightsFound => 'Найдено света';

  @override
  String get everyStepCounts => 'Каждый шаг важен, и малые тоже.';

  @override
  String get done => 'Готово';

  @override
  String get tagline => 'Иди навстречу свету.';

  @override
  String get begin => 'Начать';

  @override
  String get everyStepBringsLight => 'Каждый шаг\nприносит свет';

  @override
  String get welcomeBody =>
      'Твой день начинается ночью. Пока ты идёшь, над твоим путём встаёт солнце. По дороге ты находишь аяты и хадисы — о ходьбе, надежде и свете.';

  @override
  String get welcomeHarder =>
      'Дождь, холод, тяжёлый день, место со старыми воспоминаниями: у Нура для каждого есть небольшой выход.';

  @override
  String get next => 'Далее';

  @override
  String get yourDailyLight => 'Твой ежедневный свет';

  @override
  String get dailyLightQuestion =>
      'Как далеко до полного света каждый день? Это можно изменить в любое время.';

  @override
  String get yourStepsFromPhone => 'Твои шаги — с твоего телефона';

  @override
  String get onlyStepCount =>
      'Твои шаги остаются на этом телефоне — ничего его не покидает. Местоположение — по желанию.';

  @override
  String get start => 'Запустить';

  @override
  String get allowStepCounting => 'Разрешить подсчёт шагов';

  @override
  String get oneMoment => 'Минуту…';

  @override
  String get counterTitle => 'Шагомер · нужен';

  @override
  String get counterOn =>
      'Разрешено. Шаги считаются, и те, что сделаны, пока Нур закрыт.';

  @override
  String get counterOff =>
      'Нуру нужно разрешение Android «Физическая активность», чтобы считать шаги. Без него ничего не движется.';

  @override
  String get healthConnectTitle => 'Health Connect · рекомендуется';

  @override
  String get healthConnectOn =>
      'Подключено. Если телефон или фитнес-приложение сохраняет туда шаги, Нур видит и время твоих шагов.';

  @override
  String get healthConnectOff =>
      'Даёт Нуру видеть время шагов, пока он был закрыт, и шаги, которые пропустил счётчик телефона, например до перезагрузки.';

  @override
  String get connectHealthConnect => 'Подключить Health Connect';

  @override
  String get settings => 'Настройки';

  @override
  String get language => 'Язык';

  @override
  String get languagePhone => 'Язык телефона';

  @override
  String get dailyLightNote =>
      'Полный свет, когда дойдёшь. Каждый шаг приближает к цели.';

  @override
  String get yourHeight => 'Твой рост';

  @override
  String cm(String n) {
    return '$n см';
  }

  @override
  String strideNote(String cm) {
    return 'Для твоего шага: $cm см за шаг.';
  }

  @override
  String get dailyReminder => 'Ежедневное напоминание о прогулке';

  @override
  String get remindMe => 'Напоминать о прогулке';

  @override
  String get remindNote =>
      'Одно тихое уведомление в день (без звука), только в те дни, когда ты ещё не дошёл до своего света.';

  @override
  String get notificationsOff =>
      'Уведомления для Нура выключены в настройках твоего телефона.';

  @override
  String get openSettings => 'Открыть настройки';

  @override
  String get time => 'Время';

  @override
  String reminderToday(String time) {
    return 'В следующий раз: сегодня около $time.';
  }

  @override
  String reminderPassed(String time) {
    return 'В следующий раз: завтра около $time.';
  }

  @override
  String reminderFull(String time) {
    return 'В следующий раз: завтра около $time. Сегодняшний свет уже полон, поэтому сегодня напоминания не будет.';
  }

  @override
  String get yourData => 'Твои данные';

  @override
  String get dataNote =>
      'Всё остаётся на этом телефоне. Нур читает только то, что ты разрешишь, а политика конфиденциальности объясняет, что и зачем. Учётной записи — никогда.';

  @override
  String get privacyPolicy => 'Политика конфиденциальности';

  @override
  String get forgetTitle => 'Забыть все прогулки?';

  @override
  String get forgetBody =>
      'Пройденные расстояния, найденный свет и то, что Нур сохранил о твоих прогулках. Настройки и места сохранятся.';

  @override
  String get keep => 'Оставить';

  @override
  String get forget => 'Забыть';

  @override
  String get forgetAllWalks => 'Забыть все прогулки';

  @override
  String get yourLight => 'Твой свет';

  @override
  String get namesOfAllah => 'Имена Аллаха';

  @override
  String get namesOrder => 'В порядке хадиса из «Джами‘ ат-Тирмизи», 3507';

  @override
  String get namesAbout => 'О 99 именах';

  @override
  String get namesAboutHadith =>
      'Хадис о том, что у Аллаха девяносто девять имён и что тот, кто знает их, войдёт в Рай, достоверен: он приводится в «Сахихе» аль-Бухари (2736) и «Сахихе» Муслима (2677).';

  @override
  String get namesAboutList =>
      'Сам же перечень имён — не слова Пророка ﷺ. Он приводится только в «Джами‘» ат-Тирмизи (3507), и многие знатоки хадисов, среди них Ибн Хаджар, считали, что его добавил один из передатчиков. Учёные собирали имена из Корана и Сунны, и их перечни немного различаются. Нур следует перечню ат-Тирмизи, которому следует большинство книг.';

  @override
  String get namesAboutMore =>
      'Имена Аллаха не ограничиваются этими девяноста девятью. Ан-Навави писал, что учёные единодушны: этот хадис не ограничивает Его имена, а сообщает о награде за эти. И ничто в этом мире не подобно Ему: «Нет ничего подобного Ему» (сура «аш-Шура», 42:11).';

  @override
  String get namesReferences => 'Источники';

  @override
  String get namesRefIbnHajar => 'Ибн Хаджар, «Фатх аль-Бари»';

  @override
  String get namesRefNawawi => 'Ан-Навави, «Шарх Сахих Муслим»';

  @override
  String get namesToday => 'Имя дня';

  @override
  String namesProgress(int count) {
    return '$count из 99 · новое имя каждый день';
  }

  @override
  String namesShowVerses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Показать $count аятов',
      few: 'Показать $count аята',
      one: 'Показать $count аят',
    );
    return '$_temp0';
  }

  @override
  String get namesShowHadith => 'Показать хадис';

  @override
  String get namesNotInQuran =>
      'Этого имени нет в Коране в такой форме. Оно приводится в списке имён у ат-Тирмизи.';

  @override
  String get namesByMeaning =>
      'Этого имени нет в Коране в такой форме. В этих аятах Коран говорит это об Аллахе словом того же корня.';

  @override
  String get namesAllahVerses =>
      'Имя Аллаха звучит во всём Коране. Здесь — аяты, где сказано: «Я — Аллах» и «Он — Аллах».';

  @override
  String get namesHadithByMeaning =>
      'Хадис говорит это об Аллахе словом того же корня.';

  @override
  String foundOf(String count, String total) {
    return 'Найдено $count из $total';
  }

  @override
  String totals(String all, String week) {
    return '$all всего · $week за эту неделю';
  }

  @override
  String get alongEachDay => 'В КАЖДОМ ДНЕ';

  @override
  String get alongLongPath => 'НА ДОЛГОМ ПУТИ';

  @override
  String get harderDays => 'В БОЛЕЕ ТЯЖЁЛЫЕ ДНИ';

  @override
  String get whyWeWalk => 'ПОЧЕМУ МЫ ИДЁМ';

  @override
  String waitingWalks(String count) {
    return 'Ещё $count ждут твоих прогулок. У каждого дня — новый путь.';
  }

  @override
  String waitingHarder(String count) {
    return 'Ещё $count ждут тяжёлых дней и прогулок под дождём.';
  }

  @override
  String walkKmInAll(String km) {
    return 'Пройди всего $km км';
  }

  @override
  String get fromQuran => 'Из Корана';

  @override
  String get fromSunnah => 'Из Сунны';

  @override
  String couldNotOpen(String site) {
    return 'Не удалось открыть $site.';
  }

  @override
  String get reminder0 =>
      'Как насчёт небольшой прогулки? Даже 5 минут засчитываются.';

  @override
  String get reminder1 => 'Свежий воздух ждёт тебя. Пойдём?';

  @override
  String get reminder2 => 'Твоя прогулка на сегодня ждёт — когда тебе удобно.';

  @override
  String get reminder3 =>
      'Короткая прогулка сейчас — и остаток дня станет легче.';

  @override
  String get reminder4 =>
      'Небо каждый день разное. Выйди посмотреть на сегодняшнее.';

  @override
  String get reminder5 =>
      'Сегодняшний свет ещё ждёт, чтобы его нашли. Немного пройдёмся?';

  @override
  String get reminder6 =>
      'Дождь или солнце — несколько шагов на улице пойдут тебе на пользу.';

  @override
  String get prayerWidgetOnHome => 'Виджет на главном экране';

  @override
  String get prayerWidgetAdd => 'Добавить виджет времени молитв';

  @override
  String get prayerWidgetAdded => 'Виджет времени молитв уже добавлен.';

  @override
  String get prayerWidgetAddHint =>
      'Одно касание — и виджет времени молитв появится на главном экране.';

  @override
  String get prayerWidgetPinManually =>
      'Нажми и удерживай главный экран, выбери «Виджеты», затем Nūr.';

  @override
  String get prayerMethod => 'Метод расчёта';

  @override
  String get prayerForArea => 'Выбран для твоего региона';

  @override
  String get prayerOtherMethods => 'Другие методы';

  @override
  String get prayerMethodMwl => 'Всемирная исламская лига';

  @override
  String get prayerMethodIsna => 'Исламское общество Северной Америки';

  @override
  String get prayerMethodEgypt => 'Египетское управление геодезии';

  @override
  String get prayerMethodMakkah => 'Умм аль-Кура, Мекка';

  @override
  String get prayerMethodKarachi => 'Университет исламских наук, Карачи';

  @override
  String get prayerMethodTurkey => 'Диянет, Турция';

  @override
  String get prayerMethodDubai => 'Дубай';

  @override
  String get prayerMethodQatar => 'Катар';

  @override
  String get prayerMethodKuwait => 'Кувейт';

  @override
  String get prayerMethodSeasia => 'Индонезия, Малайзия, Сингапур';

  @override
  String get asrMajority => 'Шафиитский, маликитский, ханбалитский';

  @override
  String get asrMajorityNote => 'Когда тень равна длине предмета';

  @override
  String get asrHanafi => 'Ханафитский';

  @override
  String get asrHanafiNote => 'Когда тень вдвое длиннее';

  @override
  String get prayerTapToMove =>
      'Нажми на время, чтобы сдвинуть его по расписанию своей мечети.';

  @override
  String get prayerFromSunnah => 'Из Сунны';

  @override
  String prayerMinutes(String minutes) {
    return '$minutes мин';
  }

  @override
  String get prayerReset => 'Вернуть рассчитанное время';

  @override
  String get prayerCalculated =>
      'Рассчитано на твоём телефоне для твоего места. Расписание твоей мечети важнее.';

  @override
  String prayerSettingsSummary(String method, String asr) {
    return '$method · аср: $asr';
  }

  @override
  String get prayerMoved => 'Время сдвинуто по мечети';

  @override
  String get prayerFajr => 'Фаджр';

  @override
  String get prayerDhuhr => 'Зухр';

  @override
  String get prayerJumuah => 'Джумуа';

  @override
  String get prayerAsr => 'Аср';

  @override
  String get prayerMaghrib => 'Магриб';

  @override
  String get prayerIsha => 'Иша';

  @override
  String get prayerNext => 'СЛЕДУЮЩАЯ МОЛИТВА';

  @override
  String get prayerNow => 'СЕЙЧАС';

  @override
  String get prayerCountdown => 'через %s';

  @override
  String get prayerWidgetOff =>
      'Включи времена молитв в настройках Нура, чтобы увидеть их здесь.';

  @override
  String get qibla => 'Кибла';

  @override
  String get qiblaTurn => 'Поворачивайся, пока стрелка не укажет прямо вверх.';

  @override
  String get qiblaCalibrate => 'Откалибруй компас';

  @override
  String get qiblaCalibrateHow =>
      'Держи телефон перед собой. Наклони его вперёд и назад, потом влево и вправо, затем держи его горизонтально и поверни на полный круг. Медленно, два раза.';

  @override
  String get qiblaCalibrateAway =>
      'Делай это подальше от металла и электроники, сняв магнитный чехол или держатель.';

  @override
  String get qiblaMagnetTitle => 'Здесь компас сбивается';

  @override
  String get qiblaMagnet =>
      'Сталь в стенах и полу, машина, металлическая мебель, магнитный чехол или держатель, электроника рядом сбивают компас. Попробуй другое место — у окна или на улице — и сними магнитный чехол.';

  @override
  String get qiblaAccuracyLow => 'Точность компаса: низкая';

  @override
  String get qiblaAccuracyMedium => 'Точность компаса: средняя';

  @override
  String get qiblaAccuracyHigh => 'Точность компаса: высокая';

  @override
  String get qiblaReady => 'Компас готов.';

  @override
  String get qiblaCheck => 'Стрелка показывает неверно? Откалибруй компас';

  @override
  String get qiblaNoCompass =>
      'У этого устройства нет компасного датчика, поэтому Нур не может указать направление отсюда.';

  @override
  String get updateLocation => 'Обновить местоположение';

  @override
  String get locationFailed =>
      'Не удалось определить твоё местоположение. Попробуй ещё раз.';

  @override
  String get locationTitle => 'Местоположение';

  @override
  String get permissions => 'Разрешения';

  @override
  String get locationAllowed =>
      'Разрешено. Ты можешь выключить это в любое время в настройках телефона.';

  @override
  String get locationOff =>
      'Выключено. Нур по-прежнему использует последнее определённое место для времён молитв и киблы. Разреши доступ снова, чтобы обновить его после переезда.';

  @override
  String get locationWhy =>
      'Твоё примерное местоположение — для времён молитв ниже, Киблы, напоминания о Зухре и чтобы солнце и луна на небе стояли там, где они на самом деле. В поездках они следуют за тобой по месту, которое телефон уже знает, без отслеживания. Хранится только текущее место, на этом телефоне. «Считать только прогулки на улице» тоже использует его — чтобы проверить, находишься ли ты в одном из своих мест. Выключено, пока ты не разрешишь здесь.';

  @override
  String get locationWhyQibla =>
      'Твоё примерное местоположение — для направления Киблы и времён молитв. В поездках они следуют за тобой по месту, которое телефон уже знает, без отслеживания. Хранится только текущее место, на этом телефоне. Выключено, пока ты не разрешишь здесь.';

  @override
  String get allowLocation => 'Разрешить местоположение';

  @override
  String get forgetPlace => 'Забыть это место';

  @override
  String qiblaInfo(int degrees, String distance) {
    return '$degrees° от истинного севера · $distance до Каабы';
  }

  @override
  String get shapeYourNur => 'Настрой свой Нур';

  @override
  String get shapeBody =>
      'Нур идёт рядом с каждым. Включи то, что подходит твоему дню — всё это есть и в настройках, и ты сможешь изменить это в любой момент.';

  @override
  String get prayerTimes => 'Времена молитв';

  @override
  String get prayerTimesNote =>
      'Рассчитывается на твоём телефоне для твоего места, ничего не загружается. Выбери метод и аср или подстрой время под свою мечеть.';

  @override
  String get prayerLocationNote =>
      'Молитвенные функции используют твоё примерное местоположение. Ничего не покидает телефон, и использование прекращается, как только ты их выключишь.';

  @override
  String get skip => 'Пропустить';

  @override
  String get stepsLowTitle => 'Сегодняшних шагов мало?';

  @override
  String get stepsLowHelp =>
      'Если сегодняшних шагов кажется мало после прогулки с закрытым Нуром: некоторые телефоны (Oppo, Xiaomi, Huawei, Honor) отключают датчик шагов, как только гаснет экран. В Настройках телефона → Батарея разреши Нуру работать в фоне и выключи для него любые режимы «энергосбережения» или «спящего режима». Health Connect тоже помогает: с Android 14 он в настройках телефона, на более старых телефонах — в Play Store.';

  @override
  String get moreGoal => 'Больше…';

  @override
  String get showPrayerTimes => 'Показывать сегодняшние времена молитв';

  @override
  String get prayerSunrise => 'Восход';

  @override
  String get angelsNote =>
      'Фаджр и Аср — согласно хадису — также время, когда ночные и дневные записывающие ангелы сменяют друг друга (Сахих Муслим 632).';

  @override
  String sunnahAfterFajr(String times) {
    return 'После Фаджра · $times';
  }

  @override
  String get sunnahAfterFajrHadith =>
      'От Джабира ибн Самуры, да будет доволен им Аллах, передаётся, что: «Когда пророк, да благословит его Аллах и приветствует, совершал молитву фаджр, он оставался сидеть на том месте, где её совершил, до тех пор, пока солнце не поднималось и не становилось ярким. …»';

  @override
  String get sunnahAfterFajrSource => 'Сахих Муслим 670';

  @override
  String sunnahDuha(String from) {
    return 'Молитва духа · с $from';
  }

  @override
  String get sunnahDuhaHadith =>
      'От Абу Хурайры, да будет доволен им Аллах, передается, что он сказал: «Мой любимый друг, да благословит его Аллах и приветствует, завещал мне три вещи: поститься три дня каждого месяца, совершать два ракаата молитвы духа и совершать витр перед тем, как лечь спать».';

  @override
  String get sunnahDuhaSource => 'Сахих аль-Бухари 1981 · Сахих Муслим 721';

  @override
  String get hijriNote =>
      'Рассчитанный (гражданский) исламский календарь. Может отличаться на день от объявления твоей мечети по наблюдению луны — это нормально, не ошибка здесь.';

  @override
  String get widgetAppearance => 'Внешний вид виджета';

  @override
  String get widgetBackground => 'Фон';

  @override
  String get widgetPanel => 'Панель';

  @override
  String get themeNight => 'Ночь';

  @override
  String get themeAmber => 'Янтарь';

  @override
  String get themeSage => 'Шалфей';

  @override
  String get themePlain => 'Простой';

  @override
  String get themeDawn => 'Рассвет';

  @override
  String get themeOasis => 'Оазис';

  @override
  String get themeLantern => 'Фонарь';

  @override
  String get themeDune => 'Дюна';

  @override
  String get themeBosphorus => 'Босфор';

  @override
  String get themeRose => 'Роза';

  @override
  String get themeOwn => 'Свои';

  @override
  String get nextPrayerCaps => 'СЛЕДУЮЩАЯ МОЛИТВА';

  @override
  String get onlyOutdoor => 'Считать только прогулки на улице';

  @override
  String get onlyOutdoorNote =>
      'Шаги в закреплённых местах не засчитываются в сегодняшнюю прогулку.';

  @override
  String get onlyOutdoorHow =>
      'Нур по-прежнему их считает, просто не для прогулки. Для этого он проверяет твоё точное местоположение, пока открыт, а Android сообщает ему, когда ты ходил(а), пока он был закрыт. Отмеченные места и данные о прогулках остаются на этом телефоне, и их можно удалить в любой момент.';

  @override
  String get placesNote =>
      'До трёх мест. Шаги в этих местах считаются в общий счёт, но не в сегодняшний свет.';

  @override
  String get addThisPlace => 'Добавить это место';

  @override
  String get saveUsualPlace => 'Сохранить как обычное место?';

  @override
  String get placeName => 'Название';

  @override
  String get placeRadius => 'Радиус';

  @override
  String get cancel => 'Отмена';

  @override
  String get save => 'Сохранить';

  @override
  String get delete => 'Удалить';

  @override
  String get yourUsualPlaces => 'Твои обычные места';

  @override
  String get maxPlaces => 'Максимум 3 места. Удали одно, чтобы добавить новое.';

  @override
  String get placesNeedLocation =>
      'Нуру нужен доступ к местоположению, чтобы закреплять обычные места.';

  @override
  String get needPrecise =>
      'Этой функции нужно точное местоположение — приблизительного недостаточно, чтобы различать обычные места. Нажми «Открыть настройки» и выбери для Nūr «Точное».';

  @override
  String get fixedTime => 'Фиксированное время';

  @override
  String get afterDhuhr => 'После Зухра';

  @override
  String get helpAndContact => 'Помощь и связь';

  @override
  String get helpNote =>
      'Вопрос, идея или что-то не работает? Напиши нам — мы читаем каждое сообщение.';

  @override
  String get visitWebsite => 'Открыть сайт';

  @override
  String get contactSupport => 'Написать в поддержку';

  @override
  String get aboutNur => 'О приложении Нур';

  @override
  String get aboutNote =>
      'Нур бесплатен, без рекламы и без учётной записи. Ничего не нужно подписывать, ничего не нужно платить.';

  @override
  String get tooltipQibla => 'Направление Киблы';

  @override
  String get aSign => 'Знамение';

  @override
  String get alongTheHours => 'В ЧАСЫ ДНЯ';

  @override
  String waitingHours(String count) {
    return 'Ещё $count ждут прогулок на рассвете, утром, перед закатом, в сумерках и ночью.';
  }

  @override
  String get daysWalkedThisMonth => 'Дней с прогулкой в этом месяце';

  @override
  String get bestDay => 'Лучший день';

  @override
  String get bestWeek => 'Лучшая неделя';

  @override
  String beingCounted(String amount) {
    return '+$amount подсчитывается…';
  }

  @override
  String get countingAnyway => 'Считаем в любом случае';

  @override
  String get placesHint =>
      'Ты сейчас дома? Закрепи это место, чтобы шаги по дому не считались прогулкой.';

  @override
  String get placesHintYes => 'Закрепить место';

  @override
  String get placesHintNo => 'Нет, спасибо';

  @override
  String askOutside(String amount, String from, String to) {
    return '$amount с $from до $to, пока Нур был закрыт. Это было на улице?';
  }

  @override
  String askOutsideYesterday(String amount, String from, String to) {
    return 'Вчера $amount с $from до $to, пока Нур был закрыт. Это было на улице?';
  }

  @override
  String askOutsideOn(String amount, String day, String from, String to) {
    return '$day: $amount с $from до $to, пока Нур был закрыт. Это было на улице?';
  }

  @override
  String askOutsideSinceYesterday(String amount, String from) {
    return '$amount с $from вчерашнего дня, пока Нур был закрыт. Это было на улице?';
  }

  @override
  String get yesOutside => 'Да, на улице';

  @override
  String get noAtHome => 'Нет, дома';

  @override
  String get countingFromNow =>
      'Подсчёт идёт с этого момента. Подключи Health Connect, чтобы учесть и шаги, сделанные сегодня раньше.';

  @override
  String readOwnOn(String site) {
    return 'Читать по-русски на $site';
  }

  @override
  String readEnglishOn(String site) {
    return 'Читать на английском на $site';
  }

  @override
  String get noteQuran => 'Перевод смыслов (Марказ Руввад ат-Тарджама).';

  @override
  String get noteQuranEnglish =>
      'Английский перевод смыслов (Saheeh International).';

  @override
  String get noteSunnah => 'Перевод смыслов (Абдулла Нирша, daura.com).';

  @override
  String get noteSunnahEnglish => 'Английский перевод смыслов (sunnah.com).';

  @override
  String get noteHadeethEnc => 'Перевод смыслов (hadeethenc.com).';

  @override
  String get noteRussian =>
      'Русский перевод предоставлен в приложении.\nНажми, чтобы открыть оригинал с арабским текстом и оценкой на sunnah.com.';

  @override
  String lastThird(String fajr) {
    return 'Сейчас последняя треть ночи, до $fajr — многие видят в этом время, когда ду‘а принимается скорее всего (Сахих Муслим 758).';
  }

  @override
  String get share => 'Поделиться';

  @override
  String get setAsWallpaper => 'Сделать обоями';

  @override
  String get wallpaperWhere => 'Установить обои на';

  @override
  String get wallpaperHome => 'Главный экран';

  @override
  String get wallpaperLock => 'Экран блокировки';

  @override
  String get wallpaperBoth => 'Главный экран и экран блокировки';

  @override
  String get wallpaperSet => 'Обои установлены';

  @override
  String get wallpaperFailed => 'Не удалось установить обои.';

  @override
  String get shareFailed => 'Не удалось открыть «Поделиться».';

  @override
  String get swipeForLights => 'Листайте, чтобы увидеть найденный свет';

  @override
  String cardFoundAgainAt(String distance) {
    return 'Снова найден сегодня на $distance';
  }

  @override
  String get lightFoundAgain => 'Свет найден снова';
}
