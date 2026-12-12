// What Nūr may use to count steps, in plain words, with a button for what is still off.
import 'package:flutter/material.dart';

import '../store.dart';
import 'theme.dart';
import 'words.dart';

class StepAccess extends StatefulWidget {
  const StepAccess({super.key, required this.ink, required this.muted, this.accent = gold, this.lowStepsHelp = true});

  final Color ink;
  final Color muted;
  final Color accent;

  /// "Today's steps seem low?": not before there are any steps (the first time, in Welcome).
  final bool lowStepsHelp;

  @override
  State<StepAccess> createState() => _StepAccessState();
}

class _StepAccessState extends State<StepAccess> {
  var _busy = false;
  var _helpOpen = false;

  Future<void> _run(Future<void> Function() f) async {
    setState(() => _busy = true);
    await f();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    Widget row({
      required bool on,
      required String title,
      required String onText,
      required String offText,
      required String button,
      required VoidCallback onTap,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              on ? Icons.check_circle_rounded : Icons.radio_button_off_rounded,
              size: 22,
              color: on ? widget.accent : widget.muted,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: widget.ink, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(on ? onText : offText, style: TextStyle(color: widget.muted, height: 1.35)),
                if (!on) ...[
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _busy ? null : onTap,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      foregroundColor: widget.ink,
                      side: BorderSide(color: widget.ink.withValues(alpha: 0.5)),
                    ),
                    child: Text(_busy ? context.l.oneMoment : button),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row(
          on: store.counterOk == true,
          title: context.l.counterTitle,
          onText: context.l.counterOn,
          offText: context.l.counterOff,
          button: context.l.allowStepCounting,
          onTap: () => _run(store.allowCounter),
        ),
        row(
          on: store.connected,
          title: context.l.healthConnectTitle,
          onText: context.l.healthConnectOn,
          offText: context.l.healthConnectOff,
          button: context.l.connectHealthConnect,
          onTap: () => _run(store.connectSteps),
        ),
        // Phones that stop the step sensor with the screen off: what to change.
        if (widget.lowStepsHelp)
          Padding(
            padding: const EdgeInsets.fromLTRB(34, 6, 2, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () => setState(() => _helpOpen = !_helpOpen),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Icon(Icons.help_outline_rounded, size: 16, color: widget.muted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.l.stepsLowTitle,
                            style: TextStyle(color: widget.muted, fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                        AnimatedRotation(
                          turns: _helpOpen ? 0.5 : 0,
                          duration: const Duration(milliseconds: 180),
                          child: Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: widget.muted),
                        ),
                      ],
                    ),
                  ),
                ),
                AnimatedCrossFade(
                  // Full width while closed: only the height changes, so it opens downwards (no strip
                  // widening from the middle).
                  firstChild: const SizedBox(width: double.infinity),
                  secondChild: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 0, 8),
                    child: Text(context.l.stepsLowHelp, style: TextStyle(color: widget.muted, fontSize: 13, height: 1.4)),
                  ),
                  crossFadeState: _helpOpen ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 180),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
