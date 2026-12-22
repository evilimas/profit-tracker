import 'package:flip_tracker/main.dart';
import 'package:flip_tracker/models.dart';
import 'package:flip_tracker/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/memory_storage.dart';

void main() {
  late MemoryStorage storage;
  late TradeStore store;

  Future<void> open(WidgetTester tester, {double textScale = 1}) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await store.load();
    await tester.pumpWidget(FlipTrackerApp(store: store));
    await tester.pumpAndSettle();
  }

  setUp(() {
    storage = MemoryStorage();
    store = TradeStore(storage);
  });

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextField, label);

  Future<Trade> stock({int cents = 2000, String name = 'Pad'}) async =>
      (await store.addBuys(
        name: name,
        category: Category.ps5Controller,
        prices: [cents],
        boughtOn: DateTime(2026, 1, 1),
      )).single;

  testWidgets('buy two for one price, fix one, sell it, see the profit', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'Add a buy');
    await tester.tap(find.byTooltip('One more'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Price'), '40');
    await tap(tester, 'For all 2');
    await tap(tester, 'Add 2 trades');

    expect(store.trades.map((t) => t.buyCents), [2000, 2000]);
    expect(find.text('PS5 controller #2'), findsOneWidget);

    await tap(tester, 'PS5 controller #1');
    await tap(tester, 'Add part');
    await tester.enterText(field('What was it?'), 'Stick module');
    await tester.enterText(field('Cost'), '5');
    await tap(tester, 'Save part');
    expect(find.text('Stick module'), findsOneWidget);

    await tap(tester, 'Mark as sold');
    await tester.enterText(field('Sold for'), '45');
    await tester.pumpAndSettle();
    expect(find.text(r'You make $20 on this one'), findsOneWidget);
    await tap(tester, 'Save sale');
    expect(find.text(r'+$20'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(r'+$20'), findsWidgets);
    expect(find.text(r'1 in stock, $20 spent on it'), findsOneWidget);
  });

  testWidgets('a missing price is pointed out and nothing is saved', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'Add a buy');
    await tap(tester, 'Add trade');
    expect(find.text('Enter an amount, like 25 or 25.50'), findsOneWidget);
    expect(store.trades, isEmpty);
  });

  testWidgets('a deleted trade can be undone', (tester) async {
    await open(tester);
    await stock();
    await tester.pumpAndSettle();
    await tap(tester, 'Pad');
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tap(tester, 'Delete trade');
    expect(store.trades, isEmpty);
    await tap(tester, 'Undo');
    expect(find.text('Pad'), findsOneWidget);
  });

  testWidgets('the list can show only stock or only sold', (tester) async {
    await open(tester);
    final a = await stock(name: 'Kept');
    final b = await stock(name: 'Gone');
    await store.sell(b.id, Sale(cents: 3000, soldOn: DateTime.now()));
    await tester.pumpAndSettle();
    await tap(tester, 'In stock');
    expect(find.text(a.name), findsOneWidget);
    expect(find.text(b.name), findsNothing);
    await tap(tester, 'Sold');
    expect(find.text(a.name), findsNothing);
    expect(find.text(b.name), findsOneWidget);
  });

  testWidgets('overview follows the chosen period', (tester) async {
    await open(tester);
    final now = DateTime.now();
    final a = await stock(name: 'Old');
    final b = await stock(name: 'New');
    await store.sell(a.id, Sale(cents: 9000, soldOn: DateTime(now.year - 2)));
    await store.sell(b.id, Sale(cents: 3000, soldOn: now));
    await tap(tester, 'Overview');
    expect(find.text(r'+$80'), findsWidgets);
    await tap(tester, 'This month');
    expect(find.text(r'+$80'), findsNothing);
    expect(find.text(r'+$10'), findsWidgets);
  });

  testWidgets('a failed save tells the user', (tester) async {
    await open(tester);
    storage.failWrites = true;
    await tap(tester, 'Add a buy');
    await tester.enterText(field('Price'), '40');
    await tap(tester, 'Add trade');
    expect(find.textContaining('could not be saved'), findsOneWidget);
    expect(field('Price'), findsOneWidget);
  });

  testWidgets('a sale that fails to save keeps the sheet and what was typed', (
    tester,
  ) async {
    await open(tester);
    await stock();
    await tester.pumpAndSettle();
    await tap(tester, 'Pad');
    await tap(tester, 'Mark as sold');
    await tester.enterText(field('Sold for'), '45');
    storage.failWrites = true;
    await tap(tester, 'Save sale');
    expect(find.textContaining('could not be saved'), findsOneWidget);
    expect(find.text('45'), findsOneWidget);
    storage.failWrites = false;
    await tap(tester, 'Save sale');
    expect(store.trades.single.isSold, isTrue);
  });

  testWidgets('going back during a slow save keeps the home screen', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'Add a buy');
    await tester.enterText(field('Price'), '40');
    storage.delay = const Duration(milliseconds: 100);
    await tester.tap(find.text('Add trade'));
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle(const Duration(milliseconds: 20));
    expect(find.text('Add a buy'), findsOneWidget);
    expect(find.text('PS5 controller'), findsOneWidget);
  });

  testWidgets('a sold trade cannot be bought after its sale date', (
    tester,
  ) async {
    await open(tester);
    final t = await stock();
    await store.sell(t.id, Sale(cents: 1, soldOn: DateTime(2026, 1, 9)));
    await tester.pumpAndSettle();
    await tap(tester, 'Pad');
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tap(tester, '1 Jan 2026');
    final picker = tester.widget<CalendarDatePicker>(
      find.byType(CalendarDatePicker),
    );
    expect(picker.lastDate, DateTime(2026, 1, 9));
  });

  testWidgets('screens fit with very large text', (tester) async {
    await open(tester, textScale: 2);
    final t = await stock(cents: 123456, name: 'Limited edition PS5 console');
    await store.saveExpense(t.id, name: 'Replacement disc drive', cents: 9999);
    await store.sell(t.id, Sale(cents: 9999999, soldOn: DateTime.now()));
    await tester.pumpAndSettle();
    await tap(tester, 'Overview');
    await tap(tester, 'Trades');
    await tap(tester, 'Limited edition PS5 console');
    expect(tester.takeException(), isNull);
  });
}
