import 'dart:convert';

import 'package:flip_tracker/lots.dart';
import 'package:flip_tracker/models.dart';
import 'package:flip_tracker/store.dart';
import 'package:flip_tracker/trade_list.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_storage.dart';

void main() {
  late MemoryStorage storage;
  late TradeStore store;

  setUp(() async {
    storage = MemoryStorage();
    store = TradeStore(storage);
    await store.load();
  });

  Future<List<Trade>> buy(
    List<int> prices, {
    String? lotId,
    String name = 'Pad',
  }) => store.addBuys(
    name: name,
    category: Category.ps5Controller,
    prices: prices,
    boughtOn: DateTime(2026, 1, 1),
    lotId: lotId,
  );

  test('items bought together share a trade and a tape colour', () async {
    final a = await buy([1000, 1000]);
    final b = await buy([500]);
    expect(a[0].lotId, a[1].lotId);
    expect(a[0].tape, a[1].tape);
    expect(b[0].lotId, isNot(a[0].lotId));
    expect(b[0].tape, isNot(a[0].tape));
  });

  test('an item can be added to a trade later', () async {
    final a = await buy([1000]);
    await buy([500]);
    final more = await buy([300], lotId: a[0].lotId, name: 'Console');
    expect((more[0].lotId, more[0].tape), (a[0].lotId, a[0].tape));
  });

  test('the colour stays when other trades are deleted', () async {
    final a = await buy([1]);
    final b = await buy([2]);
    await store.delete(a[0].id);
    final again = TradeStore(storage);
    await again.load();
    expect(again.trades.single.tape, b[0].tape);
  });

  test('an item can move to another trade and back out on its own', () async {
    final a = await buy([1]);
    final b = await buy([2]);
    await store.moveToLot(b[0].id, a[0].lotId);
    expect(store.trades.map((t) => t.lotId).toSet(), hasLength(1));
    expect(store.byId(b[0].id)!.tape, a[0].tape);
    await store.moveToLot(b[0].id, null);
    expect(store.trades.map((t) => t.lotId).toSet(), hasLength(2));
    expect(store.byId(b[0].id)!.tape, isNot(a[0].tape));
  });

  test(
    'trades from older versions are grouped by how they were added',
    () async {
      Map<String, Object?> old(String id, String name, String day) => {
        'id': id,
        'name': name,
        'category': 'ps5Controller',
        'buyCents': 100,
        'boughtOn': day,
        'expenses': <Object>[],
        'sale': null,
      };
      storage.data[TradeStore.dataKey] = jsonEncode({
        'app': 'flip_tracker',
        'trades': [
          old('a', 'Pad #1', '2026-01-01'),
          old('b', 'Pad #2', '2026-01-01'),
          old('c', 'Pad #1', '2026-01-01'),
          old('d', 'Pad #2', '2026-01-01'),
          old('e', 'Solo', '2026-01-01'),
          old('f', 'Pad #2', '2026-01-02'),
        ],
      });
      final s = TradeStore(storage);
      await s.load();
      final lots = groupLots(s.trades, s.trades);
      expect(
        [for (final l in lots) l.items.map((t) => t.id).join()],
        ['ab', 'cd', 'e', 'f'],
      );
      for (var i = 1; i < lots.length; i++) {
        expect(lots[i].tape, isNot(lots[i - 1].tape));
      }
    },
  );

  test('a trade adds up its items and says how far it is', () async {
    final a = await buy([1000, 2000]);
    await store.saveExpense(a[0].id, name: 'Stick', cents: 500);
    Lot lot() => groupLots(store.trades, store.trades).single;
    expect((lot().costCents, lot().soldCount, lot().profitCents), (3500, 0, 0));
    await store.sell(a[0].id, Sale(cents: 4000, soldOn: DateTime(2026, 2)));
    expect((lot().soldCount, lot().profitCents), (1, 2500));
    expect(lot().allSold, isFalse);
    await store.sell(a[1].id, Sale(cents: 1500, soldOn: DateTime(2026, 2)));
    expect((lot().allSold, lot().profitCents), (true, 2000));
  });

  test('a filtered list keeps totals for the whole trade', () async {
    final a = await buy([1000, 2000]);
    final lot = groupLots([a[0]], store.trades).single;
    expect(lot.shown.length, 1);
    expect(lot.items.length, 2);
    expect(lot.costCents, 3000);
  });

  test('a trade is named after what its items have in common', () async {
    final a = await buy([1, 2], name: 'White DualSense');
    expect(
      groupLots(store.trades, store.trades).single.name,
      'White DualSense',
    );
    await buy([3], lotId: a[0].lotId, name: 'PS5 Slim');
    expect(
      groupLots(store.trades, store.trades).single.name,
      'White DualSense + PS5 Slim',
    );
  });

  test('old items stay together when one between them was deleted', () {
    Trade old(String id, String name) => Trade(
      id: id,
      name: name,
      category: Category.console,
      buyCents: 1,
      boughtOn: DateTime(2026),
    );
    final kept = assignLots([old('a', 'Pad #1'), old('c', 'Pad #3')]);
    expect(kept[0].lotId, kept[1].lotId);
    // Serial numbers can be longer than a number the phone can hold.
    final serials = assignLots([
      old('a', 'Pad #12345678901234567890'),
      old('b', 'Pad #12345678901234567891'),
    ]);
    expect(serials[0].lotId, isNot(serials[1].lotId));
  });

  test('a split off item never keeps the colour of its old trade', () async {
    final first = await buy([1, 1]);
    for (var i = 0; i < 4; i++) {
      await buy([1]);
    }
    await store.moveToLot(first[1].id, null);
    expect(store.byId(first[1].id)!.tape, isNot(first[0].tape));
  });

  test('items added to a trade continue its numbering', () async {
    final a = await buy([1, 1]);
    final more = await buy([1, 1], lotId: a[0].lotId);
    expect(more.map((t) => t.name), ['Pad #3', 'Pad #4']);
    final one = await buy([1], lotId: a[0].lotId);
    expect(one.single.name, 'Pad #5');
  });

  test('sorting by profit uses what the whole trade made', () async {
    final a = await buy([1000, 11000]);
    final b = await buy([1000]);
    Sale sale(int cents) => Sale(cents: cents, soldOn: DateTime(2026, 2));
    await store.sell(a[0].id, sale(6000));
    await store.sell(a[1].id, sale(1000));
    await store.sell(b[0].id, sale(5000));
    final lots = sortLots(groupLots(store.trades, store.trades), SortBy.profit);
    expect(lots.map((l) => l.id), [b[0].lotId, a[0].lotId]);
  });

  test('trades sort by the date the trade shows', () {
    Trade item(String id, String lot, int day) => Trade(
      id: id,
      name: id,
      category: Category.other,
      buyCents: 100,
      boughtOn: DateTime(2026, 1, day),
      lotId: lot,
    );
    // The second item of x has a later date than the trade itself.
    final all = [item('a', 'x', 2), item('b', 'x', 9), item('c', 'y', 5)];
    List<String> order(SortBy sort) => [
      for (final l in sortLots(
        groupLots(pickTrades(all, sort: sort), all),
        sort,
      ))
        l.id,
    ];
    expect(order(SortBy.newest), ['y', 'x']);
    expect(order(SortBy.oldest), ['x', 'y']);
  });
}
