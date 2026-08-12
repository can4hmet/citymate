/// The two subscription terms CityMate sells, per §8.
///
/// **These figures are the product's declared prices, not the store's.**
/// Real charges are made by App Store / Google Play against products that
/// are not configured yet (Sürüm 2), and once they are, the price shown to
/// a person must come from the store — it is localised, tax-inclusive per
/// territory, and can be changed there without an app release. This file
/// is the single place a price string exists in the app, so swapping it
/// for the store's own value is one edit and no screen invents its own
/// number in the meantime.
///
/// Confirm these against the store products before the first real
/// release: a paywall that quotes a price the checkout does not charge is
/// a consumer-law problem (§12, mesafeli satış sözleşmesi), not a design
/// detail.
enum PremiumPlan {
  monthly(
    label: 'Aylık',
    price: '₺79,99',
    period: 'ay',
    // No badge — the monthly term is the baseline the yearly one is
    // measured against, so a label here would be filler.
    badge: null,
    caption: 'Her ay yenilenir',
  ),
  yearly(
    label: 'Yıllık',
    price: '₺799,99',
    period: 'yıl',
    // §8: "yıllıkta yaklaşık iki ay bedava mantığı" — ten months' price
    // for twelve months, so the claim is arithmetic, not marketing.
    badge: '2 ay bedava',
    caption: '₺66,67 / ay',
  )
  ;

  const PremiumPlan({
    required this.label,
    required this.price,
    required this.period,
    required this.badge,
    required this.caption,
  });

  /// What the term is called, in the person's words.
  final String label;

  /// The amount charged per [period], formatted for Turkish.
  final String price;

  final String period;

  /// The one advantage of this term over the other, or null when there is
  /// none to state honestly.
  final String? badge;

  /// The second line: what the price works out to, or when it recurs.
  final String caption;

  /// Preselected. The yearly term costs less per month and is the one
  /// most people pick once the saving is stated plainly; defaulting to
  /// the pricier-per-month option would be choosing against them.
  static const PremiumPlan initial = PremiumPlan.yearly;
}
