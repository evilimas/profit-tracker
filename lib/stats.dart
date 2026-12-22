import 'models.dart';

enum Period {
  month('This month'),
  year('This year'),
  all('All time');

  const Period(this.label);
  final String label;

  bool contains(DateTime d, DateTime now) => switch (this) {
    Period.month => d.year == now.year && d.month == now.month,
    Period.year => d.year == now.year,
    Period.all => true,
  };
}

/// Totals over many trades. Profit only counts trades that have sold;
/// stock is always what is unsold right now, whatever the period.
class Stats {
  const Stats._({
    required this.profitCents,
    required this.revenueCents,
    required this.soldCostCents,
    required this.partsCents,
    required this.soldCount,
    required this.stockCents,
    required this.stockCount,
    required this.expectedCents,
    required this.pricedCount,
    required this.averageDaysToSell,
    required this.best,
  });

  factory Stats.of(
    Iterable<Trade> trades, {
    Period period = Period.all,
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final sold = trades.where(
      (t) => t.isSold && period.contains(t.sale!.soldOn, today),
    );
    final stock = trades.where((t) => !t.isSold);
    final priced = stock.where((t) => t.askCents != null);
    int sum(Iterable<Trade> of, int Function(Trade) value) =>
        of.fold(0, (total, t) => total + value(t));
    return Stats._(
      profitCents: sum(sold, (t) => t.profitCents!),
      revenueCents: sum(sold, (t) => t.sale!.cents),
      soldCostCents: sum(sold, (t) => t.costCents),
      partsCents: sum(sold, (t) => t.partsCents),
      soldCount: sold.length,
      stockCents: sum(stock, (t) => t.costCents),
      stockCount: stock.length,
      expectedCents: sum(priced, (t) => t.expectedProfitCents!),
      pricedCount: priced.length,
      averageDaysToSell: sold.isEmpty
          ? null
          : (sum(sold, (t) => t.daysToSell!) / sold.length).round(),
      best: sold.isEmpty
          ? null
          : sold.reduce((a, b) => b.profitCents! > a.profitCents! ? b : a),
    );
  }

  final int profitCents;
  final int revenueCents;
  final int soldCostCents;
  final int partsCents;
  final int soldCount;
  final int stockCents;
  final int stockCount;

  /// Profit if everything with an asking price sells for it.
  final int expectedCents;
  final int pricedCount;
  final int? averageDaysToSell;
  final Trade? best;

  int? get returnPercent =>
      soldCostCents == 0 ? null : (profitCents * 100 / soldCostCents).round();

  int get averageProfitCents =>
      soldCount == 0 ? 0 : (profitCents / soldCount).round();
}

class MonthProfit {
  const MonthProfit(this.month, this.cents, this.count);
  final DateTime month;
  final int cents;
  final int count;
}

List<MonthProfit> monthlyProfit(
  Iterable<Trade> trades, {
  required DateTime now,
  int months = 6,
}) {
  return [
    for (var back = months - 1; back >= 0; back--)
      () {
        final month = DateTime(now.year, now.month - back);
        final s = Stats.of(trades, period: Period.month, now: month);
        return MonthProfit(month, s.profitCents, s.soldCount);
      }(),
  ];
}

class CategoryProfit {
  const CategoryProfit(this.category, this.cents, this.count);
  final Category category;
  final int cents;
  final int count;
}

List<CategoryProfit> profitByCategory(Iterable<Trade> trades) {
  final result = <CategoryProfit>[];
  for (final c in Category.values) {
    final sold = trades.where((t) => t.isSold && t.category == c);
    if (sold.isEmpty) continue;
    result.add(
      CategoryProfit(
        c,
        sold.fold(0, (sum, t) => sum + t.profitCents!),
        sold.length,
      ),
    );
  }
  return result..sort((a, b) => b.cents.compareTo(a.cents));
}
