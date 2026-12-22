import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'bench.dart';
import 'lot_screen.dart';
import 'lots.dart';
import 'models.dart';
import 'money.dart';
import 'sheets.dart';
import 'store.dart';
import 'theme.dart';
import 'trade_form.dart';
import 'widgets.dart';

/// One item, laid out as a receipt.
class TradeScreen extends StatelessWidget {
  const TradeScreen({super.key, required this.store, required this.id});
  final TradeStore store;
  final String id;

  Future<void> _delete(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    ({Trade trade, int index})? gone;
    final ok = await trySave(
      context,
      () async => gone = await store.delete(id),
    );
    final deleted = gone;
    if (!ok || deleted == null) return;
    if (context.mounted) popIfCurrent(context);
    messenger.showSnackBar(
      SnackBar(
        persist: false,
        content: Text('Deleted ${deleted.trade.name}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => trySaveWith(
            messenger,
            () => store.restoreTrade(deleted.trade, index: deleted.index),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final trade = store.byId(id);
      if (trade == null) return const Gone();
      final mates = store.trades
          .where((t) => t.lotId == trade.lotId && t.id != id)
          .toList();
      return Scaffold(
        appBar: AppBar(
          actions: [
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TradeForm(store: store, trade: trade),
                ),
              ),
            ),
            PopupMenuButton<VoidCallback>(
              tooltip: 'More',
              onSelected: (run) => run(),
              itemBuilder: (_) => [
                if (trade.isSold)
                  PopupMenuItem(
                    value: () => trySave(context, () => store.undoSale(id)),
                    child: const Text('Put back in stock'),
                  ),
                PopupMenuItem(
                  value: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => TradeForm(
                        store: store,
                        lot: Lot(items: [trade, ...mates], shown: const []),
                      ),
                    ),
                  ),
                  child: const Text('Add an item to this trade'),
                ),
                if (mates.isNotEmpty || store.trades.length > 1)
                  PopupMenuItem(
                    value: () => showMoveSheet(context, store, trade),
                    child: const Text('Move to another trade'),
                  ),
                PopupMenuItem(
                  value: () => _delete(context),
                  child: const Text('Delete item'),
                ),
              ],
            ),
          ],
        ),
        bottomNavigationBar: BottomActions(
          children: [
            OutlinedButton(
              onPressed: () => showPartSheet(context, store, trade),
              child: const Text('Add part'),
            ),
            trade.isSold
                ? OutlinedButton(
                    onPressed: () => showSaleSheet(context, store, trade),
                    child: const Text('Edit sale'),
                  )
                : FilledButton(
                    onPressed: () => showSaleSheet(context, store, trade),
                    child: const Text('Mark as sold'),
                  ),
          ],
        ),
        body: Mat(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: ItemArt(trade.category, width: 190)),
                const SizedBox(height: 6),
                Center(child: Tape(trade.name, tape: trade.tape, size: 24)),
                const SizedBox(height: 12),
                Text(
                  trade.isSold
                      ? '${trade.category.label}, sold '
                            '${_soldAfter(trade.daysToSell!)}'
                      : '${trade.category.label}, in stock '
                            '${_heldFor(trade.daysInStock(DateTime.now()))}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    color: Tones.of(context).onMat,
                  ),
                ),
                if (!trade.isSold) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: _StagePicker(store: store, trade: trade),
                  ),
                ],
                const SizedBox(height: 16),
                _Receipt(store: store, trade: trade),
                if (!trade.isSold) ...[
                  const SizedBox(height: 12),
                  _AskPanel(store: store, trade: trade),
                ],
                if (mates.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Panel(
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
                      title: Text(
                        'Bought together with ${plural(mates.length, 'other item')}',
                      ),
                      subtitle: const Text('See the whole trade'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              LotScreen(store: store, id: trade.lotId),
                        ),
                      ),
                    ),
                  ),
                ],
                if (trade.note.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Note',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          trade.note,
                          style: const TextStyle(fontSize: 17, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );

  static String _heldFor(int days) =>
      days <= 0 ? 'since today' : 'for ${plural(days, 'day')}';

  static String _soldAfter(int days) =>
      days <= 0 ? 'the same day' : 'after ${plural(days, 'day')}';
}

class _StagePicker extends StatelessWidget {
  const _StagePicker({required this.store, required this.trade});
  final TradeStore store;
  final Trade trade;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [
      for (final s in Stage.values)
        ChoiceChip(
          avatar: Icon(
            s.icon,
            size: 18,
            color: s == trade.stage
                ? tapeInk
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          label: Text(s.label),
          selected: s == trade.stage,
          onSelected: (_) =>
              trySave(context, () => store.setStage(trade.id, s)),
        ),
    ],
  );
}

class _AskPanel extends StatelessWidget {
  const _AskPanel({required this.store, required this.trade});
  final TradeStore store;
  final Trade trade;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final ask = trade.askCents;
    String money(int c) => formatMoney(c, store.currency);
    return Panel(
      padding: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        title: Text(
          ask == null ? 'Set an asking price' : 'Asking ${money(ask)}',
        ),
        subtitle: Text(
          ask == null
              ? 'See what you would make before you sell'
              : outcomeText(trade.expectedProfitCents!, store.currency),
          style: TextStyle(color: muted, fontSize: 15),
        ),
        trailing: Icon(Icons.edit_outlined, size: 20, color: muted),
        onTap: () => showAmountSheet(
          context,
          title: 'Asking price',
          label: 'Want to sell for',
          currency: store.currency,
          current: ask,
          clearLabel: 'Remove asking price',
          onSave: (cents) => store.setAsk(trade.id, cents),
        ),
      ),
    );
  }
}

class _Receipt extends StatelessWidget {
  const _Receipt({required this.store, required this.trade});
  final TradeStore store;
  final Trade trade;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tones = Tones.of(context);
    final currency = store.currency;
    final profit = trade.profitCents;
    return TornPaper(
      child: Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (trade.isSold)
              _Line(
                name: 'Sold for',
                detail: shortDate(trade.sale!.soldOn),
                amount: formatMoney(trade.sale!.cents, currency),
              ),
            _Line(
              name: 'Bought for',
              detail: shortDate(trade.boughtOn),
              amount: formatMoney(
                trade.isSold ? -trade.buyCents : trade.buyCents,
                currency,
              ),
            ),
            for (final e in trade.expenses)
              _Line(
                name: e.name,
                detail: 'Part, tap to edit',
                amount: formatMoney(
                  trade.isSold ? -e.cents : e.cents,
                  currency,
                ),
                onTap: () => showPartSheet(context, store, trade, part: e),
              ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Dashes(),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text(
                    profit == null
                        ? 'Spent so far'
                        : profit < 0
                        ? 'Loss'
                        : 'Profit',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        profit == null
                            ? formatMoney(trade.costCents, currency)
                            : formatMoney(profit, currency, signed: true),
                        style: figureStyle.copyWith(
                          fontSize: 40,
                          color: tones.text(profit ?? 0, scheme.onSurface),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (trade.returnPercent case final percent?)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: Text(
                  '${percentText(percent)} on what you spent',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 15,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.name,
    required this.detail,
    required this.amount,
    this.onTap,
  });
  final String name, detail, amount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontSize: 17)),
                Text(
                  detail,
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          EndFigure(
            amount,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w500,
              fontFeatures: columnFigures,
            ),
          ),
        ],
      ),
    ),
  );
}
