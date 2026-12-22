import 'dart:ui';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'overview_screen.dart';
import 'store.dart';
import 'theme.dart';
import 'trades_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final locale = PlatformDispatcher.instance.locale.toString();
  final store = TradeStore(
    PhoneStorage(),
    defaultCurrency: NumberFormat.simpleCurrency(
      locale: Intl.verifiedLocale(
        locale,
        NumberFormat.localeExists,
        onFailure: (_) => 'en_US',
      ),
    ).currencySymbol,
  );
  await store.load();
  runApp(FlipTrackerApp(store: store));
}

class FlipTrackerApp extends StatelessWidget {
  const FlipTrackerApp({super.key, required this.store});
  final TradeStore store;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Flip Tracker',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    home: HomeScreen(store: store),
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store});
  final TradeStore store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: _tab,
      children: [
        TradesScreen(store: widget.store),
        OverviewScreen(store: widget.store),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (i) => setState(() => _tab = i),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.sell_outlined),
          selectedIcon: Icon(Icons.sell),
          label: 'Trades',
        ),
        NavigationDestination(
          icon: Icon(Icons.bar_chart_outlined),
          selectedIcon: Icon(Icons.bar_chart),
          label: 'Overview',
        ),
      ],
    ),
  );
}
