import 'package:flip_tracker/models.dart';
import 'package:flip_tracker/store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_storage.dart';

void main() {
  late MemoryStorage storage;
  late TradeStore store;

  Future<TradeStore> reopen() async {
    final s = TradeStore(storage);
    await s.load();
    return s;
  }

  setUp(() async {
    storage = MemoryStorage();
    store = await reopen();
  });

  Future<List<Trade>> buy(
    int count,
    List<int> prices, {
    String name = 'DualSense',
  }) => store.addBuys(
    name: name,
    category: Category.ps5Controller,
    prices: prices,
    boughtOn: DateTime(2026, 1, 1),
  );

  test('buying one item makes one trade with the plain name', () async {
    await buy(1, [2000]);
    expect(store.trades.single.name, 'DualSense');
  });

  test('buying two items makes two separate numbered trades', () async {
    final made = await buy(2, [1500, 1500]);
    expect(made.map((t) => t.name), ['DualSense #1', 'DualSense #2']);
    expect(made[0].id, isNot(made[1].id));
    await store.sell(
      made[0].id,
      Sale(cents: 4000, soldOn: DateTime(2026, 1, 9)),
    );
    expect(store.byId(made[0].id)!.profitCents, 2500);
    expect(store.byId(made[1].id)!.isSold, isFalse);
  });

  test('parts can be added, changed and removed', () async {
    final id = (await buy(1, [2000])).single.id;
    await store.saveExpense(id, name: 'Stick', cents: 300);
    final part = store.byId(id)!.expenses.single;
    await store.saveExpense(
      id,
      expenseId: part.id,
      name: 'Hall stick',
      cents: 450,
    );
    expect(store.byId(id)!.expenses.single.name, 'Hall stick');
    expect(store.byId(id)!.costCents, 2450);
    await store.removeExpense(id, part.id);
    expect(store.byId(id)!.costCents, 2000);
  });

  test('a sale can be undone', () async {
    final id = (await buy(1, [2000])).single.id;
    await store.sell(id, Sale(cents: 1, soldOn: DateTime(2026)));
    await store.undoSale(id);
    expect(store.byId(id)!.isSold, isFalse);
  });

  test('editing keeps parts and sale', () async {
    final id = (await buy(1, [2000])).single.id;
    await store.saveExpense(id, name: 'Stick', cents: 300);
    await store.sell(id, Sale(cents: 5000, soldOn: DateTime(2026)));
    await store.editTrade(
      id,
      name: 'Xbox pad',
      category: Category.xboxController,
      buyCents: 1000,
      boughtOn: DateTime(2025, 5, 5),
      note: 'drift',
    );
    final t = store.byId(id)!;
    expect(
      (t.name, t.category, t.note, t.profitCents),
      ('Xbox pad', Category.xboxController, 'drift', 3700),
    );
  });

  test('a deleted trade can be put back', () async {
    final id = (await buy(1, [2000])).single.id;
    final gone = await store.delete(id);
    expect(store.trades, isEmpty);
    await store.restoreTrade(gone!);
    expect(store.byId(id), isNotNull);
  });

  test('everything is still there after closing and reopening', () async {
    final id = (await buy(1, [2000])).single.id;
    await store.saveExpense(id, name: 'Stick', cents: 300);
    await store.sell(id, Sale(cents: 4800, soldOn: DateTime(2026, 2, 3)));
    await store.setCurrency('£');
    final again = await reopen();
    final t = again.byId(id)!;
    expect(t.profitCents, 2500);
    expect(t.sale!.soldOn, DateTime(2026, 2, 3));
    expect(t.boughtOn, DateTime(2026, 1, 1));
    expect(again.currency, '£');
  });

  test('a failed save is reported and the change is rolled back', () async {
    storage.failWrites = true;
    await expectLater(buy(1, [2000]), throwsException);
    expect(store.trades, isEmpty);
  });

  test('unreadable saved data is kept aside, not overwritten', () async {
    storage.data[TradeStore.dataKey] = '{broken';
    final s = await reopen();
    expect(s.trades, isEmpty);
    expect(s.loadFailed, isTrue);
    expect(
      storage.data.entries.where(
        (e) => e.key != TradeStore.dataKey && e.value == '{broken',
      ),
      hasLength(1),
    );
  });

  test('a backup restores all trades on a fresh phone', () async {
    final id = (await buy(1, [2000])).single.id;
    final backup = store.exportBackup();
    storage = MemoryStorage();
    final fresh = await reopen();
    expect(await fresh.importBackup(backup), 1);
    expect(fresh.byId(id)!.buyCents, 2000);
  });

  test('a file that is not a backup is refused and changes nothing', () async {
    await buy(1, [2000]);
    for (final bad in [
      'hello',
      '[]',
      '{}',
      '{"app":"flip_tracker","trades":[{}]}',
    ]) {
      await expectLater(
        store.importBackup(bad),
        throwsFormatException,
        reason: bad,
      );
    }
    expect(store.trades, hasLength(1));
  });
}
