import 'dart:math';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'money.dart';
import 'settings_screen.dart';
import 'sheets.dart';
import 'stats.dart';
import 'store.dart';
import 'theme.dart';
import 'trade_screen.dart';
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
      final heading = Theme.of(context).textTheme.titleMedium;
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
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final p in Period.values)
                  ChoiceChip(
                    label: Text(p.label),
                    selected: p == _period,
                    onSelected: (_) => setState(() => _period = p),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatMoney(s.profitCents, store.currency, signed: true),
                style: figureStyle.copyWith(
                  fontSize: 56,
                  color: Tones.of(context).text(
                    s.profitCents,
                    Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ),
            Text(
              '${s.profitCents < 0 ? 'loss' : 'profit'} from '
              '${plural(s.soldCount, 'trade')} sold',
              style: const TextStyle(fontSize: 17),
            ),
            const SizedBox(height: 16),
            _GoalPanel(store: store, now: now),
            const SizedBox(height: 12),
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  _Row('Money from sales', money(s.revenueCents)),
                  _Row(
                    'Paid for those items',
                    money(s.soldCostCents - s.partsCents),
                  ),
                  _Row('Parts for those items', money(s.partsCents)),
                  _Row(
                    'Average per trade',
                    formatMoney(
                      s.averageProfitCents,
                      store.currency,
                      signed: true,
                    ),
                  ),
                  _Row(
                    'Return on what you spent',
                    s.returnPercent == null
                        ? '–'
                        : percentText(s.returnPercent!),
                  ),
                  _Row(
                    'Average time to sell',
                    s.averageDaysToSell == null
                        ? '–'
                        : plural(s.averageDaysToSell!, 'day'),
                    last: true,
                  ),
                ],
              ),
            ),
            if (s.best case final best?) ...[
              const SizedBox(height: 12),
              Panel(
                padding: EdgeInsets.zero,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  title: const Text('Best trade'),
                  subtitle: Text(best.name),
                  trailing: EndFigure(
                    formatMoney(
                      best.profitCents!,
                      store.currency,
                      signed: true,
                    ),
                    style: figureStyle.copyWith(
                      fontSize: 22,
                      color: Tones.of(context).text(
                        best.profitCents!,
                        Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => TradeScreen(store: store, id: best.id),
                    ),
                  ),
                ),
              ),
            ],
            if (s.stockCount > 0) ...[
              const SizedBox(height: 28),
              Text('In stock now', style: heading),
              const SizedBox(height: 12),
              Panel(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Column(
                  children: [
                    _Row(
                      'Spent on ${plural(s.stockCount, 'item')}',
                      money(s.stockCents),
                    ),
                    _Row(
                      s.pricedCount == s.stockCount
                          ? 'Profit at asking prices'
                          : 'Profit at asking prices '
                                '(${s.pricedCount} of ${s.stockCount} priced)',
                      formatMoney(
                        s.expectedCents,
                        store.currency,
                        signed: true,
                      ),
                      last: true,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 28),
            Text('Profit by month, last 6 months', style: heading),
            const SizedBox(height: 12),
            Panel(
              child: _MonthChart(
                months: monthlyProfit(trades, now: now),
                currency: store.currency,
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Profit by type, ${_period.label.toLowerCase()}',
              style: heading,
            ),
            const SizedBox(height: 12),
            if (byType.isEmpty)
              const Panel(child: Text('Sold trades will show up here.'))
            else
              Panel(
                child: _TypeBars(rows: byType, currency: store.currency),
              ),
          ],
        ),
      );
    },
  );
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
                GoalBar(
                  profitCents: month,
                  goalCents: goal,
                  fill: scheme.primary,
                  track: scheme.outlineVariant,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.last = false});
  final String label, value;
  final bool last;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 16))),
            const SizedBox(width: 12),
            EndFigure(
              value,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                fontFeatures: columnFigures,
              ),
            ),
          ],
        ),
      ),
      if (!last) const Divider(),
    ],
  );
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
