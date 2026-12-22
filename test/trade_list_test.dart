import 'package:flip_tracker/models.dart';
import 'package:flip_tracker/trade_list.dart';
import 'package:flutter_test/flutter_test.dart';

Trade t(
  String id, {
  int day = 1,
  Stage stage = Stage.toFix,
  int? sold,
  int? ask,
  String note = '',
  List<(String, int)> parts = const [],
  Category category = Category.ps5Controller,
}) => Trade(
  id: id,
  name: 'Pad $id',
  category: category,
  buyCents: 1000,
  boughtOn: DateTime(2026, 1, day),
  stage: stage,
  askCents: ask,
  note: note,
  expenses: [
    for (final (i, p) in parts.indexed)
      Expense(id: '$id$i', name: p.$1, cents: p.$2),
  ],
  sale: sold == null ? null : Sale(cents: sold, soldOn: DateTime(2026, 2)),
);

void main() {
  final trades = [
    t('a', day: 9, note: 'left drift'),
    t('b', day: 3, stage: Stage.ready, ask: 9000),
    t('c', day: 1, sold: 3000, category: Category.console),
    t('d', day: 5, sold: 500, parts: [('Hall stick', 300)]),
  ];
  String ids(List<Trade> l) => l.map((e) => e.id).join();

  test('newest added comes first', () {
    expect(ids(pickTrades(trades)), 'dcba');
  });

  test('can show one status at a time', () {
    expect(ids(pickTrades(trades, show: Show.stock)), 'ba');
    expect(ids(pickTrades(trades, show: Show.toFix)), 'a');
    expect(ids(pickTrades(trades, show: Show.ready)), 'b');
    expect(ids(pickTrades(trades, show: Show.sold)), 'dc');
  });

  test('tabs split controllers, consoles and everything else', () {
    final mixed = [
      t('p', category: Category.ps5Controller),
      t('x', category: Category.otherController),
      t('c', category: Category.console),
      t('o', category: Category.other),
    ];
    expect(ids(pickTrades(mixed, kind: Kind.all)), 'ocxp');
    expect(ids(pickTrades(mixed, kind: Kind.controllers)), 'xp');
    expect(ids(pickTrades(mixed, kind: Kind.consoles)), 'c');
    expect(ids(pickTrades(mixed, kind: Kind.others)), 'o');
  });

  test('search looks at name, type, note and parts, ignoring case', () {
    expect(ids(pickTrades(trades, query: 'pad B')), 'b');
    expect(ids(pickTrades(trades, query: 'CONSOLE')), 'c');
    expect(ids(pickTrades(trades, query: ' drift ')), 'a');
    expect(ids(pickTrades(trades, query: 'hall')), 'd');
    expect(ids(pickTrades(trades, query: 'nothing')), '');
  });

  test('sort by profit uses expected profit and puts unknown last', () {
    expect(ids(pickTrades(trades, sort: SortBy.profit)), 'bcda');
  });

  test('sort by longest in stock puts sold trades last', () {
    expect(ids(pickTrades(trades, sort: SortBy.longestInStock)), 'badc');
  });

  test('part suggestions put the most used first with the latest price', () {
    final s = partSuggestions([
      t('a', parts: [('Battery', 900), ('Stick', 300)]),
      t('b', parts: [('stick ', 450)]),
    ]);
    expect(s.map((e) => (e.name, e.cents)), [('stick', 450), ('Battery', 900)]);
  });
}
