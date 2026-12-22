import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'money.dart';
import 'stats.dart';
import 'store.dart';
import 'theme.dart';
import 'trade_form.dart';
import 'trade_screen.dart';
import 'widgets.dart';

enum _Show {
  all('All'),
  stock('In stock'),
  sold('Sold');

  const _Show(this.label);
  final String label;
}

class TradesScreen extends StatefulWidget {
  const TradesScreen({super.key, required this.store});
  final TradeStore store;

  @override
  State<TradesScreen> createState() => _TradesScreenState();
}

class _TradesScreenState extends State<TradesScreen> {
  _Show _show = _Show.all;

  TradeStore get store => widget.store;

  void _add() => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => TradeForm(store: store)));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final shown = store.trades.where(
        (t) => switch (_show) {
          _Show.all => true,
          _Show.stock => !t.isSold,
          _Show.sold => t.isSold,
        },
      );
      final list = shown.toList().reversed.toList();
      return Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _add,
          icon: const Icon(Icons.add),
          label: const Text('Add a buy'),
        ),
        body: _StatusBarStrip(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _Banner(store: store)),
              if (store.loadFailed)
                const SliverToBoxAdapter(child: _LoadFailedNote()),
              if (store.trades.isEmpty)
                const SliverFillRemaining(hasScrollBody: false, child: _Empty())
              else ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final s in _Show.values)
                          ChoiceChip(
                            label: Text(s.label),
                            selected: _show == s,
                            onSelected: (_) => setState(() => _show = s),
                          ),
                      ],
                    ),
                  ),
                ),
                if (list.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _show == _Show.sold
                            ? 'Nothing sold yet. Open a trade and mark it as '
                                  'sold.'
                            : 'Everything you bought has been sold.',
                      ),
                    ),
                  )
                else
                  SliverList.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const Divider(indent: 68),
                    itemBuilder: (_, i) =>
                        _TradeRow(store: store, trade: list[i]),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 96)),
              ],
            ],
          ),
        ),
      );
    },
  );
}

/// Keeps the banner colour behind the clock, so the light status icons stay
/// readable when the list scrolls.
class _StatusBarStrip extends StatelessWidget {
  const _StatusBarStrip({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Container(
          height: MediaQuery.paddingOf(context).top,
          color: Tones.of(context).banner,
        ),
      ),
      Expanded(
        child: MediaQuery.removePadding(
          context: context,
          removeTop: true,
          child: child,
        ),
      ),
    ],
  );
}

class _Banner extends StatelessWidget {
  const _Banner({required this.store});
  final TradeStore store;

  @override
  Widget build(BuildContext context) {
    final tones = Tones.of(context);
    final s = Stats.of(store.trades);
    final soft = TextStyle(color: tones.onBannerSoft, fontSize: 16);
    return ColoredBox(
      color: tones.banner,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.profitCents < 0 ? 'Total loss so far' : 'Total profit',
              style: soft,
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatMoney(s.profitCents, store.currency, signed: true),
                style: figureStyle.copyWith(
                  fontSize: 60,
                  color: tones.onBanner,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text('${plural(s.soldCount, 'trade')} sold', style: soft),
            if (s.stockCount > 0)
              Text(
                '${s.stockCount} in stock, '
                '${formatMoney(s.stockCents, store.currency)} spent on '
                '${s.stockCount == 1 ? 'it' : 'them'}',
                style: soft,
              ),
          ],
        ),
      ),
    );
  }
}

class _TradeRow extends StatelessWidget {
  const _TradeRow({required this.store, required this.trade});
  final TradeStore store;
  final Trade trade;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final profit = trade.profitCents;
    final parts = trade.expenses.length;
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TradeScreen(store: store, id: trade.id),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Icon(trade.category.icon, color: muted, size: 28),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(trade.name, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    trade.isSold
                        ? 'Sold ${shortDate(trade.sale!.soldOn)}'
                        : parts == 0
                        ? 'Bought ${shortDate(trade.boughtOn)}'
                        : 'Bought ${shortDate(trade.boughtOn)}, '
                              '${plural(parts, 'part')} added',
                    style: TextStyle(color: muted, fontSize: 15),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                EndFigure(
                  profit == null
                      ? formatMoney(trade.costCents, store.currency)
                      : formatMoney(profit, store.currency, signed: true),
                  style: figureStyle.copyWith(
                    fontSize: 20,
                    fontFeatures: columnFigures,
                    color: profit == null
                        ? theme.colorScheme.onSurface
                        : Tones.of(context)
                              .text(profit, theme.colorScheme.onSurface),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  profit == null
                      ? 'spent'
                      : profit < 0
                      ? 'loss'
                      : 'profit',
                  style: TextStyle(color: muted, fontSize: 15),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(32, 40, 32, 100),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Add the first thing you bought',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const Text(
          'Put in what you paid. Add parts as you fix it, then mark it as '
          'sold to see what you made.',
          style: TextStyle(fontSize: 17, height: 1.4),
        ),
      ],
    ),
  );
}

class _LoadFailedNote extends StatelessWidget {
  const _LoadFailedNote();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.errorContainer,
      padding: const EdgeInsets.all(16),
      child: Text(
        'Your saved trades could not be read. The old data is still kept on '
        'this phone. If you have a backup, restore it from Settings.',
        style: TextStyle(color: scheme.onErrorContainer, fontSize: 16),
      ),
    );
  }
}
