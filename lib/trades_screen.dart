import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'money.dart';
import 'stats.dart';
import 'store.dart';
import 'theme.dart';
import 'trade_form.dart';
import 'trade_list.dart';
import 'trade_screen.dart';
import 'widgets.dart';

class TradesScreen extends StatefulWidget {
  const TradesScreen({super.key, required this.store});
  final TradeStore store;

  @override
  State<TradesScreen> createState() => _TradesScreenState();
}

class _TradesScreenState extends State<TradesScreen> {
  final _search = TextEditingController();
  Show _show = Show.all;
  SortBy _sort = SortBy.newest;

  TradeStore get store => widget.store;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final added = await Navigator.of(
      context,
    ).push(MaterialPageRoute<Object?>(builder: (_) => TradeForm(store: store)));
    if (added != true || !mounted) return;
    // A search or filter could hide what was just added.
    _search.clear();
    setState(() => _show = Show.all);
  }

  String get _nothingText => _search.text.trim().isNotEmpty
      ? 'No trades match "${_search.text.trim()}".'
      : switch (_show) {
          Show.sold => 'Nothing sold yet. Open a trade and mark it as sold.',
          Show.toFix => 'Nothing waiting to be fixed.',
          Show.ready =>
            'Nothing ready to sell. Open a trade and tap Ready to sell when '
                'it is fixed.',
          Show.stock => 'Everything you bought has been sold.',
          Show.all => '',
        };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, _search]),
    builder: (context, _) {
      final list = pickTrades(
        store.trades,
        show: _show,
        sort: _sort,
        query: _search.text,
      );
      return Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _add,
          icon: const Icon(Icons.add),
          label: const Text('Add a buy'),
        ),
        body: _StatusBarStrip(
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(child: _Banner(store: store)),
              if (store.loadFailed)
                const SliverToBoxAdapter(child: _LoadFailedNote()),
              if (store.trades.isEmpty)
                const SliverFillRemaining(hasScrollBody: false, child: _Empty())
              else ...[
                SliverToBoxAdapter(child: _controls(context)),
                if (list.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        _nothingText,
                        style: const TextStyle(fontSize: 17),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, i) => _TradeCard(
                        store: store,
                        trade: list[i],
                        line: Tones.of(context).line(i),
                      ),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 96)),
              ],
            ],
          ),
        ),
      );
    },
  );

  Widget _controls(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search trades and parts',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close),
                          onPressed: _search.clear,
                        ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            PopupMenuButton<SortBy>(
              tooltip: 'Sort',
              icon: const Icon(Icons.swap_vert),
              initialValue: _sort,
              onSelected: (s) => setState(() => _sort = s),
              itemBuilder: (_) => [
                for (final s in SortBy.values)
                  PopupMenuItem(value: s, child: Text(s.label)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final s in Show.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      '${s.label} ${store.trades.where(s.includes).length}',
                    ),
                    selected: _show == s,
                    onSelected: (_) => setState(() => _show = s),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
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
    final month = Stats.of(store.trades, period: Period.month).profitCents;
    final goal = store.goalCents;
    final soft = TextStyle(color: tones.onBannerSoft, fontSize: 16);
    String money(int c, {bool signed = false}) =>
        formatMoney(c, store.currency, signed: signed);
    return Container(
      decoration: BoxDecoration(
        color: tones.banner,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.profitCents < 0 ? 'Total loss so far' : 'Total profit',
            style: soft,
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              money(s.profitCents, signed: true),
              style: figureStyle.copyWith(fontSize: 60, color: tones.onBanner),
            ),
          ),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _BannerFigure(
                    label: 'This month',
                    value: money(month, signed: true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _BannerFigure(
                    label: '${s.stockCount} in stock',
                    value: money(s.stockCents),
                  ),
                ),
              ],
            ),
          ),
          if (goal != null) ...[
            const SizedBox(height: 16),
            GoalBar(
              profitCents: month,
              goalCents: goal,
              fill: tones.onBanner,
              track: tones.bannerInset,
            ),
            const SizedBox(height: 6),
            Text(
              month >= goal
                  ? 'You reached your ${money(goal)} goal this month'
                  : '${money(goal - month)} to go to your ${money(goal)} goal',
              style: soft,
            ),
          ],
        ],
      ),
    );
  }
}

class _BannerFigure extends StatelessWidget {
  const _BannerFigure({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final tones = Tones.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: tones.bannerInset,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: tones.onBannerSoft, fontSize: 15),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: figureStyle.copyWith(fontSize: 24, color: tones.onBanner),
            ),
          ),
        ],
      ),
    );
  }
}

/// One trade as its own card. The thick coloured [line] underneath changes
/// from one card to the next, so neighbours are easy to tell apart.
class _TradeCard extends StatelessWidget {
  const _TradeCard({
    required this.store,
    required this.trade,
    required this.line,
  });
  final TradeStore store;
  final Trade trade;
  final Color line;

  String get _detail {
    if (trade.isSold) return 'Sold ${shortDate(trade.sale!.soldOn)}';
    final days = trade.daysInStock(DateTime.now());
    return days <= 0 ? 'Bought today' : 'In stock ${plural(days, 'day')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = scheme.onSurfaceVariant;
    final profit = trade.profitCents;
    final expected = trade.expectedProfitCents;
    String money(int c, {bool signed = false}) =>
        formatMoney(c, store.currency, signed: signed);
    return Material(
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TradeScreen(store: store, id: trade.id),
          ),
        ),
        child: DecoratedBox(
          key: ValueKey('line-${trade.id}'),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: line, width: 5)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 16, 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: line.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        trade.category.icon,
                        color: scheme.onSurface,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(trade.name, style: theme.textTheme.titleMedium),
                          const SizedBox(height: 2),
                          Text(
                            _detail,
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
                              ? money(trade.costCents)
                              : money(profit, signed: true),
                          style: figureStyle.copyWith(
                            fontSize: 22,
                            fontFeatures: columnFigures,
                            color: Tones.of(context)
                                .text(profit ?? 0, scheme.onSurface),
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
                if (!trade.isSold) ...[
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(trade.stage.icon, size: 18, color: muted),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          expected == null
                              ? trade.stage.label
                              : '${trade.stage.label}, asking '
                                    '${money(trade.askCents!)} '
                                    '(${money(expected, signed: true)})',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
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
