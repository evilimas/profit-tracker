import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'bench.dart';
import 'lot_screen.dart';
import 'lots.dart';
import 'models.dart';
import 'money.dart';
import 'stats.dart';
import 'store.dart';
import 'theme.dart';
import 'trade_list.dart';
import 'trade_screen.dart';
import 'widgets.dart';

/// The choices in the date menu.
enum _When {
  any('Any date'),
  thisMonth('This month'),
  lastMonth('Last month'),
  thisYear('This year'),
  pick('Choose dates…');

  const _When(this.label);
  final String label;
}

class TradesScreen extends StatefulWidget {
  const TradesScreen({super.key, required this.store});
  final TradeStore store;

  @override
  State<TradesScreen> createState() => TradesScreenState();
}

class TradesScreenState extends State<TradesScreen> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  bool _searching = false;
  Kind _kind = Kind.all;
  Show _show = Show.all;
  SortBy _sort = SortBy.newest;
  _When _when = _When.any;
  DateSpan? _bought;

  TradeStore get store => widget.store;

  /// Drops every filter, so something just added can't be hidden.
  void showEverything() {
    _search.clear();
    setState(() {
      _searching = false;
      _kind = Kind.all;
      _show = Show.all;
      _when = _When.any;
      _bought = null;
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() => _searching = !_searching);
    if (_searching) {
      _searchFocus.requestFocus();
    } else {
      _search.clear();
    }
  }

  Future<void> _chooseWhen(_When when) async {
    final now = DateTime.now();
    final DateSpan? span;
    switch (when) {
      case _When.any:
        span = null;
      case _When.thisMonth:
        span = DateSpan.thisMonth(now);
      case _When.lastMonth:
        span = DateSpan.lastMonth(now);
      case _When.thisYear:
        span = DateSpan.thisYear(now);
      case _When.pick:
        final today = dateOnly(now);
        final picked = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2000),
          lastDate: today,
          currentDate: today,
          helpText: 'Bought between',
          saveText: 'Show',
        );
        if (picked == null || !mounted) return;
        span = DateSpan(picked.start, picked.end);
    }
    setState(() {
      _when = when;
      _bought = span;
    });
  }

  String get _boughtText {
    final span = _bought!;
    if (_when != _When.pick) return 'Bought ${_when.label.toLowerCase()}';
    if (span.from == span.to) return 'Bought ${shortDate(span.from)}';
    return 'Bought ${shortDate(span.from)} to ${shortDate(span.to)}';
  }

  String get _nothingText {
    final query = _search.text.trim();
    if (query.isNotEmpty) return 'Nothing matches "$query".';
    if (_bought != null) return 'Nothing here was bought in that time.';
    final what = switch (_kind) {
      Kind.all => 'Nothing',
      Kind.controllers => 'No controllers',
      Kind.consoles => 'No consoles',
      Kind.others => 'Nothing else',
    };
    return switch (_show) {
      Show.all => '$what here yet.',
      Show.stock => '$what in stock.',
      Show.toFix => '$what waiting to be fixed.',
      Show.ready => '$what ready to sell yet.',
      Show.sold => '$what sold yet.',
    };
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, _search]),
    builder: (context, _) {
      final lots = sortLots(
        groupLots(
          pickTrades(
            store.trades,
            kind: _kind,
            show: _show,
            bought: _bought,
            sort: _sort,
            query: _search.text,
          ),
          store.trades,
        ),
        _sort,
      );
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Mat(
          child: SafeArea(
            bottom: false,
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                  sliver: SliverToBoxAdapter(
                    child: _Readout(store: store, kind: _kind),
                  ),
                ),
                if (store.loadFailed)
                  const SliverToBoxAdapter(child: _LoadFailedNote()),
                if (store.trades.isEmpty)
                  const SliverToBoxAdapter(child: _Empty())
                else ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                    sliver: SliverToBoxAdapter(
                      child: _KindTabs(
                        value: _kind,
                        onChanged: (k) => setState(() => _kind = k),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(child: _filters(context)),
                  if (lots.isEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.all(20),
                      sliver: SliverToBoxAdapter(
                        child: Text(
                          _nothingText,
                          style: TextStyle(
                            fontSize: 17,
                            color: Tones.of(context).onMat,
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                      sliver: SliverList.separated(
                        itemCount: lots.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (_, i) => _LotTag(
                          key: ValueKey(lots[i].id),
                          store: store,
                          lot: lots[i],
                        ),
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

  Widget _filters(BuildContext context) {
    final onMat = Tones.of(context).onMat;
    final inKind = pickTrades(store.trades, kind: _kind, bought: _bought);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final s in Show.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(
                              '${s.label} ${inKind.where(s.includes).length}',
                            ),
                            selected: _show == s,
                            onSelected: (_) => setState(() => _show = s),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: _searching ? 'Close search' : 'Search',
                color: onMat,
                icon: Icon(_searching ? Icons.close : Icons.search),
                onPressed: _toggleSearch,
              ),
              PopupMenuButton<_When>(
                tooltip: 'Bought when',
                iconColor: onMat,
                icon: const Icon(Icons.calendar_month_outlined),
                initialValue: _when,
                onSelected: _chooseWhen,
                itemBuilder: (_) => [
                  for (final w in _When.values)
                    PopupMenuItem(value: w, child: Text(w.label)),
                ],
              ),
              PopupMenuButton<SortBy>(
                tooltip: 'Sort',
                iconColor: onMat,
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
          if (_bought != null)
            Align(
              alignment: Alignment.centerLeft,
              child: InputChip(
                label: Text(_boughtText),
                deleteButtonTooltipMessage: 'Show any date',
                onDeleted: () => _chooseWhen(_When.any),
              ),
            ),
          if (_searching)
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 4, 10, 4),
              child: TextField(
                controller: _search,
                focusNode: _searchFocus,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Name, note or part',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The multimeter at the top, showing totals for the chosen tab.
class _Readout extends StatelessWidget {
  const _Readout({required this.store, required this.kind});
  final TradeStore store;
  final Kind kind;

  @override
  Widget build(BuildContext context) {
    final items = store.trades.where(kind.includes);
    final s = Stats.of(items);
    final month = Stats.of(items, period: Period.month).profitCents;
    final goal = kind == Kind.all ? store.goalCents : null;
    final word = s.profitCents < 0 ? 'loss' : 'profit';
    const print = TextStyle(
      fontSize: 15,
      height: 1.25,
      fontWeight: FontWeight.w600,
      color: lcdInk,
    );
    Widget small(String label, int cents, {required bool signed}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: print),
        const SizedBox(height: 4),
        LcdAmount(
          cents: cents,
          currency: store.currency,
          height: 22,
          signed: signed,
        ),
      ],
    );
    return Multimeter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            kind == Kind.all
                ? 'Total $word'
                : '${word[0].toUpperCase()}${word.substring(1)} on '
                      '${kind.label.toLowerCase()}',
            style: print,
          ),
          const SizedBox(height: 8),
          LcdAmount(cents: s.profitCents, currency: store.currency, height: 62),
          if (goal != null) ...[
            const SizedBox(height: 12),
            LcdBar(value: goal <= 0 ? 0 : month / goal),
            const SizedBox(height: 4),
            Text(
              month >= goal
                  ? 'Goal reached this month'
                  : '${formatMoney(goal - month, store.currency)} to go to '
                        'your ${formatMoney(goal, store.currency)} goal',
              style: print,
            ),
          ],
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: small('This month', month, signed: true)),
              const SizedBox(width: 12),
              Expanded(
                child: small(
                  '${s.stockCount} in stock',
                  s.stockCents,
                  signed: false,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Four trays moulded into the mat.
class _KindTabs extends StatelessWidget {
  const _KindTabs({required this.value, required this.onChanged});
  final Kind value;
  final ValueChanged<Kind> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final k in Kind.values)
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(left: k.index == 0 ? 0 : 8),
            child: _tray(context, k),
          ),
        ),
    ],
  );

  Widget _tray(BuildContext context, Kind k) {
    final tones = Tones.of(context);
    final selected = k == value;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? tones.paper : tones.matInset,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: selected
                ? tones.holster
                : tones.onMat.withValues(alpha: 0.22),
            width: selected ? 3 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onChanged(k),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(5, 9, 5, 7),
            child: Column(
              children: [
                SizedBox(height: 32, child: FittedBox(child: _picture(k))),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    k.label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? Theme.of(context).colorScheme.onSurface
                          : tones.onMat,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _picture(Kind k) => switch (k) {
    Kind.all => const SizedBox(
      width: 70,
      height: 42,
      child: Stack(
        children: [
          Positioned(
            right: 0,
            top: 0,
            child: ItemArt(Category.console, width: 56),
          ),
          Positioned(
            left: 0,
            bottom: 0,
            child: ItemArt(Category.ps4Controller, width: 42),
          ),
        ],
      ),
    ),
    Kind.controllers => const ItemArt(Category.ps5Controller),
    Kind.consoles => const ItemArt(Category.console),
    Kind.others => const ItemArt(Category.other),
  };
}

/// One trade: a paper tag held on by its tape, with every item bought
/// together on it. The tape colour belongs to the trade.
class _LotTag extends StatelessWidget {
  const _LotTag({super.key, required this.store, required this.lot});
  final TradeStore store;
  final Lot lot;

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final single = lot.items.length == 1;
    final colour = Tones.of(context).tape(lot.tape);
    void openLot() => _open(
      context,
      single
          ? TradeScreen(store: store, id: lot.items.first.id)
          : LotScreen(store: store, id: lot.id),
    );
    return Stack(
      children: [
        Positioned.fill(
          top: 12,
          child: DecoratedBox(
            key: ValueKey('line-${lot.id}'),
            decoration: BoxDecoration(
              color: Tones.of(context).paper,
              border: Border(bottom: BorderSide(color: colour, width: 6)),
            ),
          ),
        ),
        Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  button: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: openLot,
                    child: _LotHeader(store: store, lot: lot),
                  ),
                ),
                for (final (i, t) in lot.shown.indexed) ...[
                  if (i > 0)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: Dashes(),
                    ),
                  ItemRow(
                    store: store,
                    item: t,
                    title: single ? t.category.label : t.name,
                    onTap: () =>
                        _open(context, TradeScreen(store: store, id: t.id)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LotHeader extends StatelessWidget {
  const _LotHeader({required this.store, required this.lot});
  final TradeStore store;
  final Lot lot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 15, color: scheme.onSurfaceVariant);
    final many = lot.items.length > 1;
    final hidden = lot.items.length - lot.shown.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Tape(lot.name, tape: lot.tape),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${many ? '${lot.items.length} items, bought' : 'Bought'} '
                  '${shortDate(lot.boughtOn)}'
                  '${hidden > 0 ? ' ($hidden not shown)' : ''}',
                  style: muted,
                ),
              ),
              if (many) ...[
                const SizedBox(width: 8),
                LotFigure(store: store, lot: lot, size: 20),
                Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// What a whole trade has made so far, or cost while nothing is sold.
class LotFigure extends StatelessWidget {
  const LotFigure({
    super.key,
    required this.store,
    required this.lot,
    required this.size,
  });
  final TradeStore store;
  final Lot lot;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final started = lot.soldCount > 0;
    return EndFigure(
      started
          ? formatMoney(lot.profitCents, store.currency, signed: true)
          : formatMoney(lot.costCents, store.currency),
      style: figureStyle.copyWith(
        fontSize: size,
        color: Tones.of(context)
            .text(started ? lot.profitCents : 0, scheme.onSurface),
      ),
    );
  }
}

/// One item inside a trade.
class ItemRow extends StatelessWidget {
  const ItemRow({
    super.key,
    required this.store,
    required this.item,
    required this.title,
    required this.onTap,
  });
  final TradeStore store;
  final Trade item;
  final String title;
  final VoidCallback onTap;

  String get _status {
    if (item.isSold) return 'Sold ${shortDate(item.sale!.soldOn)}';
    final days = item.daysInStock(DateTime.now());
    final age = days <= 0 ? '' : ', ${plural(days, 'day')}';
    return '${item.stage.label}$age';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = TextStyle(fontSize: 15, color: scheme.onSurfaceVariant);
    final profit = item.profitCents;
    final expected = item.expectedProfitCents;
    String money(int c, {bool signed = false}) =>
        formatMoney(c, store.currency, signed: signed);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            ItemArt(item.category, width: 58),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  Text(_status, style: muted),
                  if (expected != null)
                    Text(
                      'Asking ${money(item.askCents!)} '
                      '(${money(expected, signed: true)})',
                      style: muted,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                EndFigure(
                  profit == null
                      ? money(item.costCents)
                      : money(profit, signed: true),
                  style: figureStyle.copyWith(
                    fontSize: 22,
                    fontFeatures: columnFigures,
                    color: Tones.of(context)
                        .text(profit ?? 0, scheme.onSurface),
                  ),
                ),
                Text(
                  profit == null
                      ? 'spent'
                      : profit < 0
                      ? 'loss'
                      : 'profit',
                  style: muted,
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
    padding: const EdgeInsets.fromLTRB(14, 28, 14, 24),
    child: Stack(
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 14),
          child: Panel(
            padding: EdgeInsets.fromLTRB(18, 40, 18, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tap Add a buy and put in what you paid. Add parts while you '
                  'fix it, then mark it as sold to see what you made.',
                  style: TextStyle(fontSize: 17, height: 1.4),
                ),
                SizedBox(height: 18),
                Row(
                  children: [
                    ItemArt(Category.ps5Controller, width: 84),
                    SizedBox(width: 14),
                    ItemArt(Category.console, width: 84),
                    SizedBox(width: 14),
                    ItemArt(Category.other, width: 74),
                  ],
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 12,
          right: 12,
          child: Align(
            alignment: Alignment.topLeft,
            child: const Tape('The bench is empty', tape: 3),
          ),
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
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      child: Text(
        'Your saved trades could not be read. The old data is still kept on '
        'this phone. If you have a backup, restore it from Settings.',
        style: TextStyle(color: scheme.onErrorContainer, fontSize: 16),
      ),
    );
  }
}
