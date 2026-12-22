import 'package:flip_tracker/models.dart';
import 'package:flip_tracker/store.dart';
import 'package:flip_tracker/trade_list.dart';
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

  test('repair status and asking price are kept', () async {
    final id = (await store.addBuys(
      name: 'Pad',
      category: Category.ps5Controller,
      prices: [2000],
      boughtOn: DateTime(2026, 1, 1),
      askCents: 5000,
    )).single.id;
    expect(store.byId(id)!.stage, Stage.toFix);
    await store.setStage(id, Stage.ready);
    final again = await reopen();
    expect(again.byId(id)!.stage, Stage.ready);
    expect(again.byId(id)!.askCents, 5000);
    await store.setAsk(id, null);
    expect(store.byId(id)!.askCents, isNull);
  });

  test('trades saved by version 1.0 still open', () async {
    storage.data[TradeStore.dataKey] =
        '{"app":"flip_tracker","version":1,"currency":"kr","trades":[{"id":"x",'
        '"name":"Pad","category":"console","buyCents":2000,'
        '"boughtOn":"2026-01-01","note":"","expenses":[],"sale":null}]}';
    store = await reopen();
    expect(store.loadFailed, isFalse);
    expect(store.byId('x')!.stage, Stage.toFix);
    expect(store.byId('x')!.askCents, isNull);
  });

  test('the monthly goal is kept, backed up and can be removed', () async {
    await store.setGoal(20000);
    expect((await reopen()).goalCents, 20000);
    final backup = store.exportBackup();
    await store.setGoal(null);
    expect((await reopen()).goalCents, isNull);
    await store.importBackup(backup);
    expect(store.goalCents, 20000);
    await store.setGoal(null);
    final withoutGoal = store.exportBackup();
    await store.setGoal(5000);
    await store.importBackup(withoutGoal);
    expect(store.goalCents, isNull);
  });

  test(
    'a part added last to an older trade gives the suggested price',
    () async {
      final made = await buy(2, [1000, 1000]);
      await store.saveExpense(made[1].id, name: 'Hall stick', cents: 300);
      await Future<void>.delayed(const Duration(milliseconds: 3));
      await store.saveExpense(made[0].id, name: 'Hall stick', cents: 450);
      expect(partSuggestions((await reopen()).trades).single.cents, 450);
    },
  );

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
      askCents: 6000,
    );
    final t = store.byId(id)!;
    expect(
      (t.name, t.category, t.note, t.profitCents),
      ('Xbox pad', Category.xboxController, 'drift', 3700),
    );
  });

  test('a deleted trade can be put back in its old place', () async {
    final made = await buy(3, [1, 2, 3]);
    final gone = await store.delete(made[0].id);
    expect(store.trades, hasLength(2));
    await store.restoreTrade(gone!.trade, index: gone.index);
    expect(store.trades.map((t) => t.id), made.map((t) => t.id));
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

  test('unreadable saved data is copied once before it is replaced', () async {
    storage.data[TradeStore.dataKey] = '{broken';
    await reopen();
    store = await reopen();
    expect(store.loadFailed, isTrue);
    expect(storage.data[TradeStore.dataKey], '{broken');
    await buy(1, [2000]);
    await buy(1, [3000]);
    expect(store.trades, hasLength(2));
    expect(storage.data.values.where((v) => v == '{broken'), hasLength(1));
  });

  test('restoring a backup clears the unreadable data warning', () async {
    final backup = store.exportBackup();
    storage.data[TradeStore.dataKey] = '{broken';
    store = await reopen();
    await store.importBackup(backup);
    expect(store.loadFailed, isFalse);
  });

  test('the app still opens when storage cannot be read', () async {
    await buy(1, [2000]);
    storage.failReads = true;
    store = await reopen();
    expect(store.loadFailed, isTrue);
    storage.failReads = false;
    // The good data must not be replaced by an empty list.
    await expectLater(buy(1, [1]), throwsStateError);
    expect((await reopen()).trades, hasLength(1));
  });

  test('the currency stays when the phone language changes', () async {
    final first = TradeStore(MemoryStorage(), defaultCurrency: 'kr');
    await first.load();
    storage = MemoryStorage();
    await TradeStore(storage, defaultCurrency: 'kr').load();
    final later = TradeStore(storage, defaultCurrency: r'$');
    await later.load();
    expect(later.currency, 'kr');
    final other = await reopen();
    await other.setCurrency(r'$');
    await other.importBackup(first.exportBackup());
    expect(other.currency, 'kr');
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
