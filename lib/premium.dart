// What Nūr Premium will sell: one-time purchases, no subscription. Prayer times, the Qibla, the walks
// and the verses stay free, always. For now developer builds only (dev_tools.dart): bought for free on
// the premium page (ui/premium.dart), or switched in Diagnostics; Google Play comes later. Prices in US
// dollars (Play shows each country's own). Names in plain English: not translated yet.

enum Product {
  /// Everything below, all that comes later, and the supporter mark beside Nūr's name.
  all('all', 'Everything', 6.99),
  skies('skies', 'Night skies', 3.99),
  custom('custom', 'Your own colours', 2.99),
  colours('colours', 'Widget colours', 1.99);

  const Product(this.id, this.name, this.price);

  final String id;
  final String name;
  final double price;

  String get priceLabel => '\$${price.toStringAsFixed(2)}';
}

/// The three sold one by one; all three together count as Everything.
const singleProducts = [Product.skies, Product.custom, Product.colours];

/// The widget themes that come with Widget colours (widget_theme.dart: premium), by id.
const premiumThemeNames = {
  'dawn': 'Dawn',
  'oasis': 'Oasis',
  'lantern': 'Lantern',
  'dune': 'Dune',
  'bosphorus': 'Bosphorus',
  'rose': 'Rose',
};
