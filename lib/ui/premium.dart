// Nūr Premium (developer builds only for now, see premium.dart): the page that sells it, over a live
// night sky with the moon as it is now; the moment after buying; the supporter mark beside Nūr's
// name; and the way in from Settings. Plain English: not translated yet.

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../premium.dart';
import '../store.dart';
import 'night_skies.dart';
import 'share_view.dart';
import 'sky.dart';
import 'theme.dart';

/// The premium page, fading in. With [preview]: that sky behind it, full size (tapped in Settings).
Future<void> openPremium(BuildContext context, {NightSky? preview}) => Navigator.of(context).push(
  PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 500),
    reverseTransitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (_, _, _) => PremiumPage(preview: preview),
    transitionsBuilder: (_, a, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
      child: child,
    ),
  ),
);

/// What each one is: its mark, and what it gives, in a line.
(IconData, String) _about(Product p) => switch (p) {
  Product.all => (
    Icons.nightlight_round,
    'Every night sky and widget colour, your own colours, all that comes later, and a supporter mark beside Nūr\'s name.',
  ),
  Product.skies => (
    Icons.nights_stay_outlined,
    '${nightSkies.length} living night skies to set as your wallpaper or share with a light you found, each with the moon as it really is.',
  ),
  Product.custom => (Icons.palette_outlined, 'Any colour you like for the widget\'s background, panel and text.'),
  Product.colours => (Icons.color_lens_outlined, '${premiumThemeNames.length} more widget themes: ${_list(premiumThemeNames.values)}.'),
};

String _list(Iterable<String> names) {
  final l = names.toList();
  return l.length < 2 ? l.join() : '${l.sublist(0, l.length - 1).join(', ')} and ${l.last}';
}

class PremiumPage extends StatelessWidget {
  const PremiumPage({super.key, this.preview});

  final NightSky? preview;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final sky = preview ?? nightSkies.first;
    return Scaffold(
      backgroundColor: night,
      // Tonight's moon (its phase and tilt) high in the clear sky above the words, wherever it stands now.
      body: Sky(
        progress: 0,
        lat: store.lat,
        lng: store.lng,
        night: sky,
        child: DecoratedBox(
          // The sky clear at the top, darker under the words.
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, night.withValues(alpha: 0.5), night.withValues(alpha: 0.9)],
              stops: const [0.12, 0.42, 0.78],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: IconButton(
                        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded, color: cream),
                      ),
                    ),
                    SizedBox(height: MediaQuery.sizeOf(context).height * 0.17),
                    const Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: 'Nūr '),
                          TextSpan(
                            text: 'Premium',
                            style: TextStyle(color: gold),
                          ),
                        ],
                      ),
                      style: TextStyle(color: cream, fontSize: 34, fontWeight: FontWeight.w200, letterSpacing: 2),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Make Nūr yours. Prayer times, the Qibla, your walks and the verses stay free, always.',
                      style: TextStyle(color: creamMuted, fontSize: 15, height: 1.45),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Behind this page: ${sky.name}, with tonight\'s moon.',
                      style: TextStyle(color: gold.withValues(alpha: 0.85), fontSize: 12.5, height: 1.4),
                    ),
                    const SizedBox(height: 24),
                    for (final p in Product.values) ...[_ProductCard(p, preview: preview), const SizedBox(height: 12)],
                    const SizedBox(height: 8),
                    const Text(
                      'One-time purchases, no subscription. Developer build: a test purchase, nothing is charged.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: creamMuted, fontSize: 12, height: 1.4),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard(this.product, {this.preview});

  final Product product;
  final NightSky? preview;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final featured = product == Product.all;
    final (icon, what) = _about(product);
    final radius = BorderRadius.circular(20);
    // Tinted, not blurred: no live blur over the moving sky (the phone would redo it 30 times a second).
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(
        borderRadius: radius,
        // Everything: warm, with a gold edge.
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: featured
              ? [const Color(0xFF5A4418).withValues(alpha: 0.82), const Color(0xFF0B1028).withValues(alpha: 0.88)]
              : [const Color(0xFF0B1028).withValues(alpha: 0.78), const Color(0xFF0B1028).withValues(alpha: 0.78)],
        ),
        border: Border.all(
          color: featured ? gold.withValues(alpha: 0.75) : Colors.white.withValues(alpha: 0.12),
          width: featured ? 1.2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (featured) ...[
            const Text(
              'BEST VALUE · SUPPORTER',
              style: TextStyle(color: gold, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1.6),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              _Medal(icon, size: 44, gilded: featured),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(color: cream, fontSize: 17, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 3),
                    Text(what, style: const TextStyle(color: creamMuted, fontSize: 13, height: 1.35)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (store.owns(product))
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_rounded, color: gold, size: 18),
                    SizedBox(width: 4),
                    Text(
                      'Yours',
                      style: TextStyle(color: gold, fontWeight: FontWeight.w700),
                    ),
                  ],
                )
              else
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: night,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    textStyle: const TextStyle(fontFamily: 'Roboto', fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: 0.2),
                  ),
                  onPressed: () => _buy(context, store, product, preview),
                  child: Text(product.priceLabel),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A test purchase (developer builds; Google Play comes later), then its moment. The last of the
/// three bought one by one makes you a supporter: that is the moment then.
Future<void> _buy(BuildContext context, Store store, Product p, NightSky? preview) {
  HapticFeedback.mediumImpact();
  final wasSupporter = store.supporter;
  store.setOwned(p, true);
  return _reveal(context, !wasSupporter && store.supporter ? Product.all : p, preview: preview);
}

/// The moment something becomes yours: its mark rising in a slow gold light, a line on what it gives
/// you. [line] in place of the usual one (the supporter mark tapped on Today).
Future<void> _reveal(BuildContext context, Product p, {NightSky? preview, String? title, String? line}) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: MaterialLocalizations.of(context).closeButtonTooltip,
  barrierColor: Colors.transparent, // the reveal blurs and darkens what is behind it itself
  transitionDuration: const Duration(milliseconds: 600),
  pageBuilder: (context, _, _) => _Reveal(p, preview: preview, title: title, line: line),
  transitionBuilder: (_, a, _, child) => FadeTransition(
    opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
    child: child,
  ),
);

class _Reveal extends StatelessWidget {
  const _Reveal(this.product, {this.preview, this.title, this.line});

  final Product product;
  final NightSky? preview;
  final String? title;
  final String? line;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final (icon, _) = _about(product);
    final (heading, words) = switch (product) {
      Product.all => (
        'Thank you for supporting Nūr',
        'Everything is yours, and all that comes later. Your supporter mark now shines beside Nūr\'s name.',
      ),
      Product.skies => ('The night skies are yours', 'Set one as your wallpaper, or share it with a light you found.'),
      Product.custom => (
        'Your own colours',
        'Choose "Your own" under the widget\'s look, then any colour for its background, panel and text.',
      ),
      Product.colours => (
        '${premiumThemeNames.length} new widget themes',
        '${_list(premiumThemeNames.values)} are yours, under the widget\'s look in Settings.',
      ),
    };
    final wear = product == Product.skies ? preview : null;
    // All behind it blurred and dark: the mark and its words alone.
    return BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
      child: ColoredBox(
        color: night.withValues(alpha: 0.78),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: still ? 1 : 0, end: 1),
                      duration: const Duration(milliseconds: 1600),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, _) => SizedBox.square(
                        dimension: 220,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // The light, and a ring of it going out once.
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    gold.withValues(alpha: 0.42 * v),
                                    gold.withValues(alpha: 0),
                                  ],
                                ),
                              ),
                            ),
                            Container(
                              width: 84 + 130 * v,
                              height: 84 + 130 * v,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: gold.withValues(alpha: 0.6 * (1 - v)), width: 1.5),
                              ),
                            ),
                            Transform.scale(
                              scale: 0.55 + 0.45 * Curves.easeOutBack.transform(v),
                              child: _Medal(icon, size: 84, gilded: true),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      title ?? heading,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: cream, fontSize: 26, fontWeight: FontWeight.w300, height: 1.25),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      line ?? words,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: creamMuted, fontSize: 15, height: 1.45),
                    ),
                    const SizedBox(height: 28),
                    if (wear != null) ...[
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: night),
                        onPressed: () {
                          final nav = Navigator.of(context)
                            ..pop()
                            ..pop(); // and the premium page: from Settings, the sky full size
                          nav.push(lightViewRoute(sky: wear, wallpaper: true));
                        },
                        child: Text('Open ${wear.name}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(height: 4),
                    ],
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: gold),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Done'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A round mark: gold (Everything, the moment of buying) or quiet glass.
class _Medal extends StatelessWidget {
  const _Medal(this.icon, {required this.size, this.gilded = false});

  final IconData icon;
  final double size;
  final bool gilded;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: gilded ? null : Colors.white.withValues(alpha: 0.08),
      gradient: gilded
          ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFE3A3), gold, Color(0xFFB07A1E)])
          : null,
      boxShadow: gilded ? [BoxShadow(color: gold.withValues(alpha: 0.45), blurRadius: size * 0.3)] : null,
    ),
    child: Icon(icon, size: size * 0.48, color: gilded ? night : gold),
  );
}

/// Beside Nūr's name on Today, for a supporter: a small gold crescent. Tapped: thank you, and since when.
class SupporterMark extends StatelessWidget {
  const SupporterMark({super.key});

  @override
  Widget build(BuildContext context) {
    final since = StoreScope.of(context).supporterSince;
    return Semantics(
      button: true,
      label: 'Supporter',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _reveal(
          context,
          Product.all,
          title: 'Thank you',
          line: [
            if (since != null) 'Supporter since ${MaterialLocalizations.of(context).formatMonthYear(since)}.',
            'Everything in Nūr Premium is yours, and all that comes later.',
          ].join(' '),
        ),
        child: const Padding(
          padding: EdgeInsetsDirectional.fromSTEB(10, 8, 8, 8),
          child: _Medal(Icons.nightlight_round, size: 22, gilded: true),
        ),
      ),
    );
  }
}

/// Settings: the way to the premium page.
class PremiumEntry extends StatelessWidget {
  const PremiumEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final supporter = StoreScope.of(context).supporter;
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
      leading: _Medal(supporter ? Icons.nightlight_round : Icons.auto_awesome_rounded, size: 36, gilded: supporter),
      title: const Text.rich(
        TextSpan(
          children: [
            TextSpan(text: 'Nūr '),
            TextSpan(
              text: 'Premium',
              style: TextStyle(color: gold),
            ),
          ],
        ),
        style: TextStyle(color: cream, fontSize: 16, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        supporter
            ? 'Everything is yours. Thank you for supporting Nūr.'
            : 'Night skies, widget colours, your own colours. One-time purchases.',
        style: const TextStyle(color: creamMuted, fontSize: 12.5, height: 1.35),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: creamMuted),
      onTap: () => openPremium(context),
    );
  }
}
