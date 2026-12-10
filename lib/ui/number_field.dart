// A small box to type a number in, next to a slider (your height, a place's radius).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

class NumberField extends StatefulWidget {
  const NumberField({
    super.key,
    required this.value,
    required this.unit,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.ink,
    required this.muted,
  });

  final int value;
  final String unit;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final Color ink;
  final Color muted;

  @override
  State<NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<NumberField> {
  late final _ctrl = TextEditingController(text: '${widget.value}');
  final _focus = FocusNode();

  @override
  void didUpdateWidget(NumberField old) {
    super.didUpdateWidget(old);
    // The slider moved: show its value, unless you're typing.
    if (!_focus.hasFocus && _ctrl.text != '${widget.value}') _ctrl.text = '${widget.value}';
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _commit(String text) {
    final n = int.tryParse(text);
    if (n != null) widget.onChanged(n.clamp(widget.min, widget.max));
  }

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(BorderSide side) => OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: side);
    return TextField(
      controller: _ctrl,
      focusNode: _focus,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.end,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
      style: TextStyle(color: widget.ink, fontWeight: FontWeight.w600),
      cursorColor: gold,
      decoration: InputDecoration(
        isDense: true,
        suffixText: widget.unit,
        suffixStyle: TextStyle(color: widget.muted, fontWeight: FontWeight.w600),
        contentPadding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
        enabledBorder: border(BorderSide(color: widget.ink.withValues(alpha: 0.5))),
        focusedBorder: border(const BorderSide(color: gold, width: 1.4)),
      ),
      onChanged: _commit,
      onSubmitted: (text) {
        _commit(text);
        // Out of range or rounded: show what was kept.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _ctrl.text = '${widget.value}';
        });
      },
      onTapOutside: (_) => _focus.unfocus(),
    );
  }
}
