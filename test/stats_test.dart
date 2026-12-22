import 'package:flip_tracker/models.dart';
import 'package:flip_tracker/stats.dart';
import 'package:flutter_test/flutter_test.dart';

Trade trade(
  String id, {
  int buy = 2000,
  List<int> parts = const [],
  int? sold,
  int? ask,
  DateTime? soldOn,
  Category category = Category.ps5Controller,
}) => Trade(
  id: id,
  name: id,
  category: category,
  buyCents: buy,
  askCents: ask,
  boughtOn: DateTime(2026, 1, 5),
  expenses: [
    for (final (i, p) in parts.indexed)
      Expense(id: '$id-$i', name: 'part', cents: p),
  ],
  sale: sold == null
      ? null
      : Sale(cents: sold, soldOn: soldOn ?? DateTime(2026, 2, 10)),
);

void main() {
  test('profit is the sale minus what was paid, and parts', () {
    final t = trade('a', buy: 2000, parts: [350, 150], sold: 5000);
    expect(t.costCents, 2500);
    expect(t.profitCents, 2500);
  });

  test('an unsold trade has a cost but no profit yet', () {
    final t = trade('a', parts: [500]);
    expect(t.costCents, 2500);
    expect(t.profitCents, isNull);
  });

  test('a sale below cost is a loss', () {
    expect(trade('a', buy: 2000, sold: 0).profitCents, -2000);
  });

  test('days to sell counts calendar days', () {
    final t = trade('a', sold: 1, soldOn: DateTime(2026, 1, 8, 1));
    expect(t.daysToSell, 3);
  });

  test('expected profit needs an asking price and an unsold trade', () {
    expect(trade('a', parts: [500]).expectedProfitCents, isNull);
    expect(trade('a', parts: [500], ask: 6000).expectedProfitCents, 3500);
    expect(trade('a', ask: 6000, sold: 100).expectedProfitCents, isNull);
  });

  test('days in stock count from buying until today', () {
    expect(trade('a').daysInStock(DateTime(2026, 2, 5, 23)), 31);
  });

  test('return is profit compared with what the trade cost', () {
    expect(trade('a', buy: 2000, parts: [500], sold: 5000).returnPercent, 100);
    expect(trade('a', buy: 2000, sold: 1000).returnPercent, -50);
    expect(trade('a', buy: 0, sold: 1000).returnPercent, isNull);
    expect(trade('a').returnPercent, isNull);
  });

  test('stats include return, days to sell, best trade and stock value', () {
    final s = Stats.of([
      trade('a', buy: 2000, sold: 3000, soldOn: DateTime(2026, 1, 7)),
      trade('b', buy: 2000, sold: 6000, soldOn: DateTime(2026, 1, 10)),
      trade('c', buy: 1000, ask: 4000),
      trade('d', buy: 1000),
    ]);
    expect(s.returnPercent, 125);
    expect(s.averageDaysToSell, 4);
    expect(s.best!.id, 'b');
    expect(s.expectedCents, 3000);
    expect(s.pricedCount, 1);
    final none = Stats.of([]);
    expect(
      (none.returnPercent, none.averageDaysToSell, none.best),
      (null, null, null),
    );
  });

  final trades = [
    trade('a', buy: 2000, parts: [500], sold: 5000), // +2500 Feb
    trade('b', buy: 1000, sold: 500, soldOn: DateTime(2026, 3, 1)), // -500 Mar
    trade('c', buy: 9000, parts: [1000]), // in stock
    trade(
      'd',
      buy: 10000,
      sold: 16000,
      soldOn: DateTime(2025, 12, 31),
      category: Category.console,
    ), // +6000 Dec 2025
  ];

  test('overall totals count sold trades and keep stock separate', () {
    final s = Stats.of(trades);
    expect(s.profitCents, 8000);
    expect(s.soldCount, 3);
    expect(s.revenueCents, 21500);
    expect(s.soldCostCents, 13500);
    expect(s.partsCents, 500);
    expect(s.averageProfitCents, 2667);
    expect(s.stockCount, 1);
    expect(s.stockCents, 10000);
  });

  test('a period only counts trades sold inside it', () {
    final now = DateTime(2026, 3, 15);
    expect(Stats.of(trades, period: Period.month, now: now).profitCents, -500);
    expect(Stats.of(trades, period: Period.year, now: now).profitCents, 2000);
    expect(Stats.of(trades, period: Period.all, now: now).profitCents, 8000);
    expect(Stats.of(trades, period: Period.month, now: now).stockCents, 10000);
  });

  test('averages are zero when nothing is sold', () {
    expect(Stats.of([]).averageProfitCents, 0);
  });

  test('monthly profit lists every month up to now, across a year change', () {
    final m = monthlyProfit(trades, now: DateTime(2026, 3, 15), months: 6);
    expect(m.map((e) => (e.month.year, e.month.month, e.cents, e.count)), [
      (2025, 10, 0, 0),
      (2025, 11, 0, 0),
      (2025, 12, 6000, 1),
      (2026, 1, 0, 0),
      (2026, 2, 2500, 1),
      (2026, 3, -500, 1),
    ]);
  });

  test('profit by type is sorted best first and skips types never sold', () {
    final c = profitByCategory(trades);
    expect(c.map((e) => (e.category, e.cents, e.count)), [
      (Category.console, 6000, 1),
      (Category.ps5Controller, 2000, 2),
    ]);
  });
}
