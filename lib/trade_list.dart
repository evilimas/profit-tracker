import 'models.dart';

/// The tabs above the list.
enum Kind {
  all('All'),
  controllers('Controllers'),
  consoles('Consoles'),
  others('Others');

  const Kind(this.label);
  final String label;

  bool includes(Trade t) => switch (this) {
    Kind.all => true,
    Kind.consoles => t.category == Category.console,
    Kind.others => t.category == Category.other,
    Kind.controllers =>
      t.category != Category.console && t.category != Category.other,
  };
}

/// Which trades the list shows.
enum Show {
  all('All'),
  stock('In stock'),
  toFix('To fix'),
  ready('Ready'),
  sold('Sold');

  const Show(this.label);
  final String label;

  bool includes(Trade t) => switch (this) {
    Show.all => true,
    Show.stock => !t.isSold,
    Show.toFix => !t.isSold && t.stage == Stage.toFix,
    Show.ready => !t.isSold && t.stage == Stage.ready,
    Show.sold => t.isSold,
  };
}

enum SortBy {
  newest('Newest first'),
  profit('Highest profit'),
  longestInStock('Longest in stock');

  const SortBy(this.label);
  final String label;
}

/// Filters, searches and sorts. [trades] is in the order they were added.
List<Trade> pickTrades(
  List<Trade> trades, {
  Kind kind = Kind.all,
  Show show = Show.all,
  SortBy sort = SortBy.newest,
  String query = '',
}) {
  final wanted = query.trim().toLowerCase();
  final list = [
    for (final t in trades.reversed)
      if (kind.includes(t) && show.includes(t) && _matches(t, wanted)) t,
  ];
  // Positions break ties, because Dart's sort may reorder equal items.
  final position = {for (final (i, t) in list.indexed) t.id: i};
  int byPosition(Trade a, Trade b) =>
      position[a.id]!.compareTo(position[b.id]!);
  switch (sort) {
    case SortBy.newest:
      break;
    case SortBy.profit:
      int? value(Trade t) => t.profitCents ?? t.expectedProfitCents;
      list.sort((a, b) {
        final (x, y) = (value(a), value(b));
        if (x == y) return byPosition(a, b);
        if (x == null) return 1;
        if (y == null) return -1;
        return y.compareTo(x);
      });
    case SortBy.longestInStock:
      list.sort((a, b) {
        if (a.isSold != b.isSold) return a.isSold ? 1 : -1;
        final byDate = a.isSold ? 0 : a.boughtOn.compareTo(b.boughtOn);
        return byDate != 0 ? byDate : byPosition(a, b);
      });
  }
  return list;
}

bool _matches(Trade t, String wanted) =>
    wanted.isEmpty ||
    [
      t.name,
      t.category.label,
      t.note,
      for (final e in t.expenses) e.name,
    ].any((text) => text.toLowerCase().contains(wanted));

/// Parts used before, most used first, with the price paid last time.
List<({String name, int cents})> partSuggestions(
  Iterable<Trade> trades, {
  int limit = 6,
}) {
  final latest = <String, ({String name, int cents})>{};
  final savedAt = <String, int>{};
  final uses = <String, int>{};
  for (final e in trades.expand((t) => t.expenses)) {
    final name = e.name.trim();
    final key = name.toLowerCase();
    if (e.savedAt >= (savedAt[key] ?? 0)) {
      latest[key] = (name: name, cents: e.cents);
      savedAt[key] = e.savedAt;
    }
    uses[key] = (uses[key] ?? 0) + 1;
  }
  final keys = latest.keys.toList();
  final order = {for (final (i, k) in keys.indexed) k: i};
  keys.sort((a, b) {
    final byUse = uses[b]!.compareTo(uses[a]!);
    return byUse != 0 ? byUse : order[a]!.compareTo(order[b]!);
  });
  return [for (final k in keys.take(limit)) latest[k]!];
}
