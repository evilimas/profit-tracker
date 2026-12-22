import 'package:material_ui/material_ui.dart';

import 'bench.dart';
import 'lots.dart';
import 'money.dart';
import 'store.dart';
import 'theme.dart';
import 'trade_form.dart';
import 'trade_screen.dart';
import 'trades_screen.dart';
import 'widgets.dart';

/// Everything that was bought together, with what the whole trade made.
class LotScreen extends StatelessWidget {
  const LotScreen({super.key, required this.store, required this.id});
  final TradeStore store;
  final String id;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final items = store.trades.where((t) => t.lotId == id).toList();
      if (items.isEmpty) return const Gone();
      final lot = Lot(items: items, shown: items);
      final left = items.length - lot.soldCount;
      final revenue = items.fold(0, (sum, t) => sum + (t.sale?.cents ?? 0));
      final parts = items.fold(0, (sum, t) => sum + t.partsCents);
      String money(int c) => formatMoney(c, store.currency);
      return Scaffold(
        appBar: AppBar(title: const Text('Trade')),
        bottomNavigationBar: BottomActions(
          children: [
            OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TradeForm(store: store, lot: lot),
                ),
              ),
              child: const Text('Add an item to this trade'),
            ),
          ],
        ),
        body: Mat(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Tape(lot.name, tape: lot.tape, size: 26),
              ),
              const SizedBox(height: 12),
              Text(
                '${plural(items.length, 'item')} bought '
                '${shortDate(lot.boughtOn)}, '
                '${lot.allSold ? 'all sold' : '$left still in stock'}',
                style: TextStyle(fontSize: 17, color: Tones.of(context).onMat),
              ),
              const SizedBox(height: 14),
              Panel(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    for (final (i, t) in items.indexed) ...[
                      if (i > 0)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14),
                          child: Dashes(),
                        ),
                      ItemRow(
                        store: store,
                        item: t,
                        title: t.name,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => TradeScreen(store: store, id: t.id),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TornPaper(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
                  child: Column(
                    children: [
                      if (lot.soldCount > 0)
                        FigureRow('Sold for so far', money(revenue)),
                      FigureRow(
                        'Paid for the items',
                        money(lot.costCents - parts),
                      ),
                      FigureRow('Parts', money(parts)),
                      const SizedBox(height: 10),
                      const Dashes(),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              lot.soldCount == 0
                                  ? 'Spent so far'
                                  : lot.allSold
                                  ? (lot.profitCents < 0 ? 'Loss' : 'Profit')
                                  : '${lot.profitCents < 0 ? 'Loss' : 'Profit'} '
                                        'on the ${lot.soldCount} sold',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(width: 12),
                          LotFigure(store: store, lot: lot, size: 38),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
