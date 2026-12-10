// "Add prayer times widget": one tap asks the launcher to put it on the home screen; once it's there,
// the row says so. Checks again whenever Nūr comes back to the front.

import 'package:flutter/material.dart';

import '../store.dart';
import 'theme.dart';
import 'words.dart';

class PinPrayerWidgetRow extends StatefulWidget {
  const PinPrayerWidgetRow({super.key, required this.ink, required this.muted});

  final Color ink;
  final Color muted;

  @override
  State<PinPrayerWidgetRow> createState() => _PinPrayerWidgetRowState();
}

class _PinPrayerWidgetRowState extends State<PinPrayerWidgetRow> with WidgetsBindingObserver {
  bool? _added;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final added = await StoreScope.of(context).homeWidget.prayerWidgetOnHome();
    if (mounted) setState(() => _added = added);
  }

  Future<void> _tap() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final pinned = await StoreScope.of(context).homeWidget.pinPrayerWidget();
      await _refresh();
      // No pinning on this launcher: say how to add it by hand.
      if (!pinned && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l.prayerWidgetPinManually)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final added = _added == true;
    return ListTile(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(18))),
      onTap: added ? null : _tap,
      leading: Icon(added ? Icons.check_circle : Icons.add_to_home_screen, color: added ? gold : widget.ink),
      title: Text(added ? l.prayerWidgetOnHome : l.prayerWidgetAdd, style: TextStyle(color: widget.ink, fontWeight: FontWeight.w600)),
      subtitle: Text(added ? l.prayerWidgetAdded : l.prayerWidgetAddHint, style: TextStyle(color: widget.muted, height: 1.35)),
      trailing: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: gold)) : null,
    );
  }
}
