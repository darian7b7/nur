// The first time: four calm pages, and the sky goes from night to dawn as you read them.
import 'package:flutter/material.dart';

import '../core/light.dart';
import '../store.dart';
import 'pin_widget_row.dart';
import 'settings.dart' show HeightPicker, goals;
import 'sky.dart';
import 'light_card.dart';
import 'step_access.dart';
import 'words.dart';
import 'theme.dart';

/// The space between a page and its button, where the dots are.
const _dotsRoom = 56.0;

class Welcome extends StatefulWidget {
  const Welcome({super.key});

  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  final _pages = PageController();
  var _page = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) StoreScope.of(context).checkAccess();
    });
  }

  void _next() => _pages.nextPage(duration: const Duration(milliseconds: 700), curve: Curves.easeInOutCubic);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final p = const [0.0, 0.3, 0.55, 0.78][_page];
    final ink = inkOn(p);
    final muted = mutedOn(p);
    final buttonStyle = skyButtonStyle(p);

    // Only the words scroll. The button is always at the bottom, with room for the dots above it (they
    // stay where they are while the pages move), however long the page is on this phone.
    Widget page({required List<Widget> children, required Widget button}) => Padding(
      padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 24, bottom: 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
            ),
          ),
          const SizedBox(height: _dotsRoom),
          button,
        ],
      ),
    );

    return Scaffold(
      body: Sky(
        progress: p,
        lat: store.lat,
        lng: store.lng,
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: PageView(
                    controller: _pages,
                    onPageChanged: (i) => setState(() => _page = i),
                    children: [
                      page(
                        children: [
                          const SizedBox(height: 20),
                          Text(
                            context.l.appTitle,
                            style: TextStyle(color: ink, fontSize: 56, fontWeight: FontWeight.w200, letterSpacing: 3),
                          ),
                          const SizedBox(height: 4),
                          Text(context.l.tagline, style: TextStyle(color: muted, fontSize: 20)),
                          const SizedBox(height: 36),
                          LightWords(
                            light: welcomeLight,
                            language: context.lang,
                            style: TextStyle(color: ink, fontSize: 21, height: 1.5),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            welcomeLight.sourceIn(context.lang),
                            style: TextStyle(color: muted, fontWeight: FontWeight.w600),
                          ),
                        ],
                        button: FilledButton(onPressed: _next, style: buttonStyle, child: Text(context.l.begin)),
                      ),
                      page(
                        children: [
                          const SizedBox(height: 20),
                          Text(
                            context.l.everyStepBringsLight,
                            style: TextStyle(color: ink, fontSize: 40, fontWeight: FontWeight.w300, height: 1.15),
                          ),
                          const SizedBox(height: 22),
                          Text(context.l.welcomeBody, style: TextStyle(color: ink, fontSize: 17, height: 1.5)),
                          const SizedBox(height: 16),
                          Text(context.l.welcomeHarder, style: TextStyle(color: muted, fontSize: 16, height: 1.5)),
                          const SizedBox(height: 26),
                          LightWords(
                            light: why.first,
                            language: context.lang,
                            style: TextStyle(color: ink, fontSize: 16, height: 1.5, fontStyle: FontStyle.italic),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            why.first.sourceIn(context.lang),
                            style: TextStyle(color: muted, fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ],
                        button: FilledButton(onPressed: _next, style: buttonStyle, child: Text(context.l.next)),
                      ),
                      page(
                        children: [
                          const SizedBox(height: 20),
                          Text(
                            context.l.yourDailyLight,
                            style: TextStyle(color: ink, fontSize: 36, fontWeight: FontWeight.w300),
                          ),
                          const SizedBox(height: 14),
                          Text(context.l.dailyLightQuestion, style: TextStyle(color: ink, fontSize: 16, height: 1.45)),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final g in goals)
                                ChoiceChip(
                                  label: Text(context.dist(g)),
                                  selected: store.goal == g,
                                  onSelected: (_) => store.setGoal(g),
                                  selectedColor: night,
                                  labelStyle: TextStyle(color: store.goal == g ? sand : ink, fontWeight: FontWeight.w600),
                                  backgroundColor: Colors.white.withValues(alpha: 0.25),
                                  side: BorderSide(color: Colors.white.withValues(alpha: 0.4)),
                                  showCheckmark: false,
                                ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          Text(
                            context.l.yourHeight,
                            style: TextStyle(color: ink, fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          HeightPicker(ink: ink, muted: muted),
                          const SizedBox(height: 10),
                          Glass(
                            progress: p,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.l.yourStepsFromPhone,
                                  style: TextStyle(color: ink, fontWeight: FontWeight.w700, fontSize: 16),
                                ),
                                const SizedBox(height: 4),
                                Text(context.l.onlyStepCount, style: TextStyle(color: ink, height: 1.4)),
                                const SizedBox(height: 6),
                                StepAccess(ink: ink, muted: ink.withValues(alpha: 0.75), accent: night, lowStepsHelp: false),
                              ],
                            ),
                          ),
                        ],
                        button: FilledButton(
                          // Nūr can't work without the step counter: it's asked for before going on.
                          onPressed: () async {
                            if (await store.counterReady()) _next();
                          },
                          style: buttonStyle,
                          child: Text(store.counterOk == true ? context.l.next : context.l.allowStepCounting),
                        ),
                      ),
                      page(
                        children: [
                          const SizedBox(height: 20),
                          Text(
                            context.l.shapeYourNur,
                            style: TextStyle(color: ink, fontSize: 32, fontWeight: FontWeight.w300, height: 1.15),
                          ),
                          const SizedBox(height: 14),
                          Text(context.l.shapeBody, style: TextStyle(color: ink, fontSize: 15, height: 1.45)),
                          const SizedBox(height: 18),
                          Glass(
                            progress: p,
                            padding: EdgeInsets.zero,
                            child: Column(
                              children: [
                                _OnboardingToggle(
                                  title: context.l.prayerTimes,
                                  subtitle: context.l.prayerTimesNote,
                                  value: store.showPrayerTimes,
                                  onChanged: store.setShowPrayerTimes,
                                  ink: ink,
                                  muted: muted,
                                  divider: true,
                                ),
                                if (store.showPrayerTimes) PinPrayerWidgetRow(ink: ink, muted: muted),
                                _OnboardingToggle(
                                  title: context.l.remindMe,
                                  subtitle: context.l.remindNote,
                                  value: store.remind,
                                  onChanged: (on) => store.setReminder(on: on),
                                  ink: ink,
                                  muted: muted,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(context.l.prayerLocationNote, style: TextStyle(color: muted, fontSize: 13, height: 1.4)),
                          const SizedBox(height: 10),
                        ],
                        button: FilledButton(
                          onPressed: () async {
                            if (await store.counterReady()) store.welcome();
                          },
                          style: buttonStyle,
                          child: Text(context.l.start),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_page >= 1)
                PositionedDirectional(
                  top: 4,
                  end: 8,
                  child: TextButton(
                    onPressed: store.welcome,
                    style: TextButton.styleFrom(foregroundColor: muted, minimumSize: const Size(0, 36)),
                    child: Text(context.l.skip, style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              PositionedDirectional(
                start: 0,
                end: 0,
                // In the middle of [_dotsRoom]: above the button (58 high) and the page's padding (24).
                bottom: 24 + 58 + (_dotsRoom - 6) / 2,
                child: _Dots(count: 4, index: _page, color: ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Which page: a dot each, the current one long.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index, required this.color});

  final int count;
  final int index;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < count; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: i == index ? 20 : 6,
          height: 6,
          decoration: BoxDecoration(color: i == index ? color : color.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(3)),
        ),
    ],
  );
}

/// One choice on the last page: a switch with a line on what it does.
class _OnboardingToggle extends StatelessWidget {
  const _OnboardingToggle({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    required this.ink,
    required this.muted,
    this.divider = false,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color ink;
  final Color muted;
  final bool divider;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SwitchListTile(
        value: value,
        onChanged: onChanged,
        activeThumbColor: gold,
        contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 2, 8, 2),
        title: Text(
          title,
          style: TextStyle(color: ink, fontSize: 15, fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(subtitle, style: TextStyle(color: muted, fontSize: 12.5, height: 1.35)),
        ),
      ),
      if (divider)
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
          child: Divider(height: 1, color: ink.withValues(alpha: 0.12)),
        ),
    ],
  );
}
