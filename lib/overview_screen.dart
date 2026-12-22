import 'dart:math';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'bench.dart';
import 'money.dart';
import 'settings_screen.dart';
import 'sheets.dart';
import 'stats.dart';
import 'store.dart';
import 'theme.dart';
import 'trade_screen.dart';
import 'trades_screen.dart';
import 'widgets.dart';

class OverviewScreen extends StatefulWidget {
  const OverviewScreen({super.key, required this.store});
  final TradeStore store;

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  Period _period = Period.all;

  TradeStore get store => widget.store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final now = DateTime.now();
      final trades = store.trades;
      final s = Stats.of(trades, period: _period, now: now);
      final byType = profitByCategory(
        trades.where((t) => t.isSold && _period.contains(t.sale!.soldOn, now)),
      );
      String money(int c) => formatMoney(c, store.currency);
      return Scaffold(
        appBar: AppBar(
          title: const Text('Overview'),
          actions: [
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SettingsScreen(store: store),
                ),
              ),
            ),
          ],
        ),
        body: Mat(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 28),
            children: [
              Wrap(
                spacing: 6,
                children: [
                  for (final p in Period.values)
                    ChoiceChip(
                      label: Text(p.label),
                      selected: p == _period,
                      onSelected: (_) => setState(() => _period = p),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TornPaper(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 26),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${s.profitCents < 0 ? 'Loss' : 'Profit'} on '
                        '${plural(s.soldCount, 'item')} sold',
                        style: const TextStyle(fontSize: 17),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          formatMoney(
                            s.profitCents,
                            store.currency,
                            signed: true,
                          ),
                          style: figureStyle.copyWith(
                            fontSize: 56,
                            color: Tones.of(context).text(
                              s.profitCents,
                              Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _MoneySplit(stats: s, currency: store.currency),
                      const SizedBox(height: 10),
                      const Dashes(),
                      const SizedBox(height: 6),
                      FigureRow(
                        'Average per item',
                        formatMoney(
                          s.averageProfitCents,
                          store.currency,
                          signed: true,
                        ),
                      ),
                      FigureRow(
                        'Return on what you spent',
                        s.returnPercent == null
                            ? '–'
                            : percentText(s.returnPercent!),
                      ),
                      FigureRow(
                        'Average time to sell',
                        s.averageDaysToSell == null
                            ? '–'
                            : plural(s.averageDaysToSell!, 'day'),
                      ),
                    ],
                  ),
                ),
              ),
              if (s.best case final best?) ...[
                const MatHeading('Best sale'),
                Panel(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: ItemRow(
                    store: store,
                    item: best,
                    title: best.name,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TradeScreen(store: store, id: best.id),
                      ),
                    ),
                  ),
                ),
              ],
              const MatHeading('Monthly goal'),
              _GoalPanel(store: store, now: now),
              const MatHeading('Profit by month, last 6 months'),
              GraphPaper(
                child: _MonthChart(
                  months: monthlyProfit(trades, now: now),
                  currency: store.currency,
                ),
              ),
              MatHeading('Profit by type, ${_period.label.toLowerCase()}'),
              if (byType.isEmpty)
                const Panel(child: Text('Sold items will show up here.'))
              else
                Panel(
                  child: _TypeBars(rows: byType, currency: store.currency),
                ),
              if (s.stockCount > 0) ...[
                const MatHeading('In stock now'),
                Panel(
                  child: Column(
                    children: [
                      FigureRow(
                        'Spent on ${plural(s.stockCount, 'item')}',
                        money(s.stockCents),
                      ),
                      FigureRow(
                        s.pricedCount == s.stockCount
                            ? 'Profit at asking prices'
                            : 'Profit at asking prices '
                                  '(${s.pricedCount} of ${s.stockCount} priced)',
                        formatMoney(
                          s.expectedCents,
                          store.currency,
                          signed: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

/// Where the money from sales went. The rows double as the legend.
class _MoneySplit extends StatelessWidget {
  const _MoneySplit({required this.stats, required this.currency});
  final Stats stats;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final tones = Tones.of(context);
    final items = stats.soldCostCents - stats.partsCents;
    final split = [
      ('Paid for the items', items, tones.itemBar),
      ('Parts', stats.partsCents, tones.partBar),
      if (stats.profitCents > 0)
        ('Left as profit', stats.profitCents, tones.gainBar),
    ];
    return Column(
      children: [
        FigureRow(
          'Money from sales',
          formatMoney(stats.revenueCents, currency),
        ),
        const SizedBox(height: 4),
        // With a loss the parts add up to more than the sales, so a bar of
        // the whole would be wrong.
        if (stats.profitCents >= 0 && stats.revenueCents > 0) ...[
          ExcludeSemantics(
            child: Row(
              children: [
                for (final (i, (_, cents, color))
                    in split.where((e) => e.$2 > 0).indexed) ...[
                  if (i > 0) const SizedBox(width: 2),
                  Expanded(
                    flex: cents,
                    child: Container(height: 14, color: color),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 4),
        ],
        for (final (label, cents, color) in split)
          Row(
            children: [
              Container(width: 12, height: 12, color: color),
              const SizedBox(width: 10),
              Expanded(child: FigureRow(label, formatMoney(cents, currency))),
            ],
          ),
      ],
    );
  }
}

class _GoalPanel extends StatelessWidget {
  const _GoalPanel({required this.store, required this.now});
  final TradeStore store;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final goal = store.goalCents;
    final month = Stats.of(
      store.trades,
      period: Period.month,
      now: now,
    ).profitCents;
    String money(int c) => formatMoney(c, store.currency);
    return Panel(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () => showAmountSheet(
          context,
          title: 'Monthly goal',
          label: 'Profit you want each month',
          currency: store.currency,
          current: goal,
          clearLabel: 'Remove goal',
          onSave: store.setGoal,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      goal == null
                          ? 'Set a monthly goal'
                          : '${money(month)} of ${money(goal)} this month',
                      style: const TextStyle(fontSize: 17),
                    ),
                  ),
                  Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
              if (goal != null) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: goal <= 0 ? 0 : (month / goal).clamp(0.0, 1.0),
                  minHeight: 10,
                  color: Tones.of(context).gainBar,
                  backgroundColor: scheme.outlineVariant,
                  semanticsLabel: 'Monthly goal',
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Columns above and below one zero line. Every column that has sales carries
/// its amount, so there is no separate scale to read.
class _MonthChart extends StatelessWidget {
  const _MonthChart({required this.months, required this.currency});
  final List<MonthProfit> months;
  final String currency;

  static const _plot = 140.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tones = Tones.of(context);
    final top = months.fold(0, (m, e) => max(m, e.cents));
    final bottom = months.fold(0, (m, e) => min(m, e.cents));
    final span = top - bottom;
    final labelHeight = MediaQuery.textScalerOf(context).scale(14) * 1.4;
    double height(int cents) =>
        span == 0 || cents == 0 ? 0 : max(3, cents.abs() / span * _plot);
    final above = labelHeight + (span == 0 ? 0 : height(top));
    final below = bottom == 0 ? 0.0 : labelHeight + height(bottom);

    Widget amount(MonthProfit m) => SizedBox(
      height: labelHeight,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          // Cents don't matter at this size, whole amounts read faster.
          formatMoney((m.cents / 100).round() * 100, currency, signed: true),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
    );

    Widget bar(MonthProfit m, {required bool up}) => Container(
      width: 24,
      height: height(m.cents),
      decoration: BoxDecoration(
        color: up ? tones.gainBar : tones.lossBar,
        borderRadius: up
            ? const BorderRadius.vertical(top: Radius.circular(4))
            : const BorderRadius.vertical(bottom: Radius.circular(4)),
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final m in months)
          Expanded(
            child: Semantics(
              label:
                  '${DateFormat('MMMM yyyy').format(m.month)}: '
                  '${formatMoney(m.cents, currency, signed: true)}, '
                  '${plural(m.count, 'trade')} sold',
              excludeSemantics: true,
              child: Column(
                children: [
                  SizedBox(
                    height: above,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (m.cents >= 0 && m.count > 0) amount(m),
                        if (m.cents > 0) bar(m, up: true),
                      ],
                    ),
                  ),
                  Container(height: 1, color: scheme.outline),
                  SizedBox(
                    height: below,
                    child: Column(
                      children: [
                        if (m.cents < 0) ...[bar(m, up: false), amount(m)],
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      DateFormat('MMM').format(m.month),
                      style: TextStyle(
                        fontSize: 14,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _TypeBars extends StatelessWidget {
  const _TypeBars({required this.rows, required this.currency});
  final List<CategoryProfit> rows;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final tones = Tones.of(context);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final biggest = rows.fold(1, (m, r) => max(m, r.cents.abs()));
    return Column(
      children: [
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          text: r.category.label,
                          children: [
                            TextSpan(
                              text: '  ${r.count} sold',
                              style: TextStyle(color: muted, fontSize: 15),
                            ),
                          ],
                        ),
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                    const SizedBox(width: 12),
                    EndFigure(
                      formatMoney(r.cents, currency, signed: true),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        fontFeatures: columnFigures,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                FractionallySizedBox(
                  widthFactor: r.cents.abs() / biggest,
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: r.cents < 0 ? tones.lossBar : tones.gainBar,
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(4),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
