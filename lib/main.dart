import 'dart:ui';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'overview_screen.dart';
import 'store.dart';
import 'theme.dart';
import 'trade_form.dart';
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
  final _trades = GlobalKey<TradesScreenState>();
  int _tab = 0;

  Future<void> _add() async {
    final added = await Navigator.of(context).push(
      MaterialPageRoute<Object?>(
        builder: (_) => TradeForm(store: widget.store),
      ),
    );
    if (added != true || !mounted) return;
    setState(() => _tab = 0);
    _trades.currentState?.showEverything();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: _tab,
      children: [
        TradesScreen(key: _trades, store: widget.store),
        OverviewScreen(store: widget.store),
      ],
    ),
    bottomNavigationBar: _BenchEdge(
      tab: _tab,
      onTab: (i) => setState(() => _tab = i),
      onAdd: _add,
    ),
  );
}

/// The bar along the bottom, with adding a buy in the middle.
class _BenchEdge extends StatelessWidget {
  const _BenchEdge({
    required this.tab,
    required this.onTab,
    required this.onAdd,
  });
  final int tab;
  final ValueChanged<int> onTab;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Material(
    color: meterBody,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          children: [
            _link('Trades', 0),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: onAdd,
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    children: [
                      Icon(Icons.add),
                      SizedBox(width: 6),
                      Text('Add a buy'),
                    ],
                  ),
                ),
              ),
            ),
            _link('Overview', 1),
          ],
        ),
      ),
    ),
  );

  Widget _link(String label, int index) {
    final selected = tab == index;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: () => onTab(index),
          child: SizedBox(
            height: 52,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Container(
                  padding: const EdgeInsets.only(bottom: 3),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        width: 3,
                        color: selected
                            ? const Color(0xFFF4B81C)
                            : Colors.transparent,
                      ),
                    ),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : const Color(0xFFB9C0C4),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
