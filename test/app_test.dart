import 'package:flip_tracker/main.dart';
import 'package:flip_tracker/models.dart';
import 'package:flip_tracker/store.dart';
import 'package:flutter/services.dart';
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
    await tap(tester, 'Add 2 items');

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
    expect(find.text('1 in stock'), findsOneWidget);
    expect(find.text(r'$20'), findsWidgets);
  });

  testWidgets('a missing price is pointed out and nothing is saved', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'Add a buy');
    await tap(tester, 'Add item');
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
    await tap(tester, 'Delete item');
    expect(store.trades, isEmpty);
    await tap(tester, 'Undo');
    expect(find.text('Pad'), findsOneWidget);
  });

  testWidgets('something bought long ago goes below newer buys', (
    tester,
  ) async {
    await open(tester);
    Future<void> buy(String name, DateTime on) => store.addBuys(
      name: name,
      category: Category.ps5Controller,
      prices: [1000],
      boughtOn: on,
    );
    await buy('Recent', DateTime.now());
    await buy('Old', DateTime(2020, 5, 3));
    await tester.pumpAndSettle();
    double top(String name) => tester.getTopLeft(find.text(name)).dy;
    expect(top('Recent'), lessThan(top('Old')));

    await tester.tap(find.byTooltip('Sort'));
    await tester.pumpAndSettle();
    await tap(tester, 'Last added');
    expect(top('Old'), lessThan(top('Recent')));

    await tester.tap(find.byTooltip('Bought when'));
    await tester.pumpAndSettle();
    await tap(tester, 'This year');
    expect(find.text('Old'), findsNothing);
    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('All 1'), findsOneWidget);

    await tester.tap(find.byTooltip('Show any date'));
    await tester.pumpAndSettle();
    expect(find.text('Old'), findsOneWidget);
  });

  testWidgets('own dates can be chosen, on a readable calendar', (
    tester,
  ) async {
    // The test font is far wider than the real one and overflows the calendar.
    final font = FontLoader('Barlow')
      ..addFont(rootBundle.load('assets/fonts/Barlow-Bold.ttf'));
    await tester.runAsync(font.load);
    await open(tester, textScale: 1.3);
    final today = dateOnly(DateTime.now());
    Future<void> buy(String name, DateTime on) => store.addBuys(
      name: name,
      category: Category.ps5Controller,
      prices: [1000],
      boughtOn: on,
    );
    await buy('Recent', today);
    await buy('Old', DateTime(2020, 5, 3));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bought when'));
    await tester.pumpAndSettle();
    await tap(tester, 'Choose dates…');
    final calendar = tester.widget<Scaffold>(
      find.ancestor(
        of: find.text('Bought between'),
        matching: find.byType(Scaffold),
      ),
    );
    final theme = Theme.of(tester.element(find.text('Bought between')));
    expect(calendar.backgroundColor, theme.colorScheme.surface);

    await tap(tester, '${today.day}');
    await tap(tester, '${today.day}');
    await tap(tester, 'Show');
    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('Old'), findsNothing);
    expect(find.byTooltip('Show any date'), findsOneWidget);
  });

  testWidgets('the list can show one status at a time', (tester) async {
    await open(tester);
    final a = await stock(name: 'Kept');
    final b = await stock(name: 'Gone');
    await store.sell(b.id, Sale(cents: 3000, soldOn: DateTime.now()));
    await tester.pumpAndSettle();
    await tap(tester, 'To fix 1');
    expect(find.text(a.name), findsOneWidget);
    expect(find.text(b.name), findsNothing);
    await tap(tester, 'Sold 1');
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
    await tap(tester, 'Add item');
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
    await tester.tap(find.text('Add item'));
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle(const Duration(milliseconds: 20));
    expect(find.text('Add a buy'), findsOneWidget);
    expect(find.text('Trades'), findsOneWidget);
    expect(store.trades, hasLength(1));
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

  testWidgets('items bought together are on one tag with one colour', (
    tester,
  ) async {
    await open(tester);
    Future<List<Trade>> buy(String name, int count) => store.addBuys(
      name: name,
      category: Category.ps5Controller,
      prices: List.filled(count, 1000),
      boughtOn: DateTime(2026, 1, 1),
    );
    final first = await buy('Pad', 2);
    final second = await buy('Other', 1);
    await tester.pumpAndSettle();
    Color line(Trade t) {
      final box = tester.widget<DecoratedBox>(
        find.byKey(ValueKey('line-${t.lotId}')),
      );
      return ((box.decoration as BoxDecoration).border! as Border).bottom.color;
    }

    expect(first[0].lotId, first[1].lotId);
    expect(line(first[0]), isNot(line(second[0])));
    expect(find.text('Pad #1'), findsOneWidget);
    expect(find.text('Pad #2'), findsOneWidget);
    await tap(tester, 'Pad');
    expect(find.text('2 items bought 1 Jan 2026, 2 still in stock'), findsOne);
  });

  testWidgets('each tab shows its own items and totals', (tester) async {
    await open(tester);
    Future<void> sold(String name, Category c, int cents) async {
      final t = (await store.addBuys(
        name: name,
        category: c,
        prices: [1000],
        boughtOn: DateTime(2026, 1, 1),
      )).single;
      await store.sell(t.id, Sale(cents: cents, soldOn: DateTime(2026, 1, 2)));
    }

    await sold('My pad', Category.xboxController, 3000);
    await sold('My console', Category.console, 6000);
    await sold('My headset', Category.other, 1500);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(r'+$75'), findsOneWidget);
    await tap(tester, 'Consoles');
    expect(find.text('My console'), findsOneWidget);
    expect(find.text('My pad'), findsNothing);
    expect(find.bySemanticsLabel(r'+$50'), findsWidgets);
    await tap(tester, 'Controllers');
    expect(find.text('My pad'), findsOneWidget);
    expect(find.text('My console'), findsNothing);
    await tap(tester, 'Others');
    expect(find.text('My headset'), findsOneWidget);
  });

  testWidgets('deleting the last item of a trade leads back to the list', (
    tester,
  ) async {
    await open(tester);
    await store.addBuys(
      name: 'Pad',
      category: Category.console,
      prices: [1000, 1000],
      boughtOn: DateTime(2026, 1, 1),
    );
    await tester.pumpAndSettle();
    await tap(tester, 'Pad');
    for (final name in ['Pad #1', 'Pad']) {
      await tap(tester, name == 'Pad' ? 'Pad #2' : name);
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tap(tester, 'Delete item');
    }
    expect(find.text('The bench is empty'), findsOneWidget);
  });

  testWidgets('an item bought separately can join another trade', (
    tester,
  ) async {
    await open(tester);
    await stock(name: 'One');
    await stock(name: 'Two');
    await tester.pumpAndSettle();
    await tap(tester, 'Two');
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tap(tester, 'Move to another trade');
    await tap(tester, 'One');
    expect(store.trades[0].lotId, store.trades[1].lotId);
    expect(find.text('Bought together with 1 other item'), findsOneWidget);
  });

  testWidgets('mark as ready, set a price and see what it would make', (
    tester,
  ) async {
    await open(tester);
    await stock();
    await tester.pumpAndSettle();
    await tap(tester, 'Pad');
    await tap(tester, 'Ready to sell');
    await tap(tester, 'Set an asking price');
    await tester.enterText(field('Want to sell for'), '50');
    await tap(tester, 'Save');
    expect(find.text(r'You would make $30'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(r'Asking $50 (+$30)'), findsOneWidget);
  });

  testWidgets('a part used before can be picked again', (tester) async {
    await open(tester);
    final a = await stock(name: 'First');
    await stock(name: 'Second');
    await store.saveExpense(a.id, name: 'Hall stick', cents: 450);
    await tester.pumpAndSettle();
    await tap(tester, 'Second');
    await tap(tester, 'Add part');
    await tap(tester, r'Hall stick $4.50');
    await tap(tester, 'Save part');
    expect(store.trades.last.expenses.single.cents, 450);
  });

  testWidgets('typing a sale price replaces the asking price', (tester) async {
    await open(tester);
    final t = await stock();
    await store.setAsk(t.id, 5000);
    await tester.pumpAndSettle();
    await tap(tester, 'Pad');
    await tap(tester, 'Mark as sold');
    final price = tester.widget<TextField>(field('Sold for')).controller!;
    expect(price.selection.textInside(price.text), '50');
  });

  testWidgets('a new buy is shown even when a search would hide it', (
    tester,
  ) async {
    await open(tester);
    await stock(name: 'Xbox pad');
    await tester.pumpAndSettle();
    await tap(tester, 'Ready 0');
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'xbox');
    await tester.pumpAndSettle();
    await tap(tester, 'Add a buy');
    await tester.enterText(field('Price'), '40');
    await tap(tester, 'Add item');
    expect(find.text('PS5 controller'), findsWidgets);
    expect(find.text('Xbox pad'), findsOneWidget);
  });

  testWidgets('searching narrows the list', (tester) async {
    await open(tester);
    await stock(name: 'White one');
    await stock(name: 'Black one');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'white');
    await tester.pumpAndSettle();
    expect(find.text('White one'), findsOneWidget);
    expect(find.text('Black one'), findsNothing);
  });

  testWidgets('a monthly goal shows how far there is to go', (tester) async {
    await open(tester);
    final t = await stock();
    await store.sell(t.id, Sale(cents: 5000, soldOn: DateTime.now()));
    await tester.pumpAndSettle();
    await tap(tester, 'Overview');
    await tester.scrollUntilVisible(
      find.text('Set a monthly goal'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tap(tester, 'Set a monthly goal');
    await tester.enterText(field('Profit you want each month'), '100');
    await tap(tester, 'Save');
    expect(find.text(r'$30 of $100 this month'), findsOneWidget);
    await tap(tester, 'Trades');
    expect(find.text(r'$70 to go to your $100 goal'), findsOneWidget);
  });

  testWidgets('screens fit with very large text', (tester) async {
    await open(tester, textScale: 2);
    final t = await stock(cents: 123456, name: 'Limited edition PS5 console');
    await store.saveExpense(t.id, name: 'Replacement disc drive', cents: 9999);
    await store.setGoal(99999999);
    await store.addBuys(
      name: 'Another long controller name',
      category: Category.xboxController,
      prices: [123456],
      askCents: 999999,
      boughtOn: DateTime(2026, 1, 1),
    );
    await store.sell(t.id, Sale(cents: 9999999, soldOn: DateTime.now()));
    await tester.pumpAndSettle();
    await tap(tester, 'Overview');
    await tap(tester, 'Trades');
    await tester.scrollUntilVisible(
      find.text('Limited edition PS5 console'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(tester, 'Limited edition PS5 console');
    expect(tester.takeException(), isNull);
  });
}
