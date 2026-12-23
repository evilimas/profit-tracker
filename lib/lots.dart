import 'dart:math';

import 'models.dart';
import 'trade_list.dart';

/// How many tape colours there are.
const tapeCount = 5;

/// The colour for a new trade: the one after the latest trade's, skipping
/// [not] so an item that leaves a trade doesn't keep looking like part of it.
int nextTape(List<Trade> items, {int? not}) {
  if (items.isEmpty) return 0;
  final next = (items.last.tape + 1) % tapeCount;
  return next == not ? (next + 1) % tapeCount : next;
}

final _numbered = RegExp(r'^(.*) #(\d+)$');

String _baseName(String name) => _numbered.firstMatch(name)?[1] ?? name;

/// Gives items from versions 1.0 and 1.1 a trade. Those versions named items
/// bought together "Pad #1", "Pad #2", one after the other, so that is how
/// they are recognised.
List<Trade> assignLots(List<Trade> items) {
  final result = <Trade>[];
  for (final t in items) {
    if (t.lotId.isNotEmpty) {
      result.add(t);
      continue;
    }
    final before = result.lastOrNull;
    final together = before != null && _boughtTogether(before, t);
    result.add(
      t.copyWith(
        lotId: together ? before.lotId : t.id,
        tape: together ? before.tape : nextTape(result),
      ),
    );
  }
  return result;
}

bool _boughtTogether(Trade a, Trade b) {
  final x = _numbered.firstMatch(a.name);
  final y = _numbered.firstMatch(b.name);
  if (x == null || y == null || x[1] != y[1]) return false;
  final (first, second) = (int.tryParse(x[2]!), int.tryParse(y[2]!));
  // Higher rather than next, because one in between may have been deleted.
  // Numbering that starts over is a new trade.
  return first != null &&
      second != null &&
      second > first &&
      a.category == b.category &&
      a.boughtOn == b.boughtOn;
}

/// Names for [count] new items. They carry on from the numbers already used
/// in the trade they join, so no two items get the same name.
List<String> numberedNames(String name, int count, Iterable<Trade> joining) {
  var last = 0;
  var taken = false;
  for (final t in joining) {
    final match = _numbered.firstMatch(t.name);
    if (match?[1] == name) {
      taken = true;
      last = max(last, int.tryParse(match![2]!) ?? 0);
    } else if (t.name == name) {
      taken = true;
      last = max(last, 1);
    }
  }
  if (count == 1 && !taken) return [name];
  return [for (var i = 1; i <= count; i++) '$name #${last + i}'];
}

/// One trade: everything bought together.
class Lot {
  const Lot({required this.items, required this.shown});

  /// Every item in the trade, whatever the list is filtered to.
  final List<Trade> items;

  /// The items that match the list's filter.
  final List<Trade> shown;

  String get id => items.first.lotId;
  int get tape => items.first.tape;
  DateTime get boughtOn => items.first.boughtOn;
  int get soldCount => items.where((t) => t.isSold).length;
  bool get allSold => soldCount == items.length;
  int get costCents => items.fold(0, (sum, t) => sum + t.costCents);

  /// Profit from the items sold so far.
  int get profitCents => items.fold(0, (sum, t) => sum + (t.profitCents ?? 0));

  String get name {
    if (items.length == 1) return items.first.name;
    final names = {for (final t in items) _baseName(t.name)}.toList();
    return switch (names.length) {
      1 => names[0],
      2 => '${names[0]} + ${names[1]}',
      _ => '${names[0]} + ${names.length - 1} more',
    };
  }
}

/// Groups [shown] into trades, in the order each trade first appears. Items
/// inside a trade keep the order they were added.
List<Lot> groupLots(List<Trade> shown, List<Trade> all) {
  final visible = {for (final t in shown) t.id};
  final whole = <String, List<Trade>>{};
  for (final t in all) {
    whole.putIfAbsent(t.lotId, () => []).add(t);
  }
  return [
    for (final id in {for (final t in shown) t.lotId})
      Lot(
        items: whole[id]!,
        shown: whole[id]!.where((t) => visible.contains(t.id)).toList(),
      ),
  ];
}

/// Puts trades in order by what the whole trade made or the date it shows,
/// which its items can differ from. Other sorts already come out right from
/// the order of the items.
List<Lot> sortLots(List<Lot> lots, SortBy sort) {
  int? profit(Lot l) {
    if (l.soldCount > 0) return l.profitCents;
    final expected = [for (final t in l.items) ?t.expectedProfitCents];
    return expected.isEmpty ? null : expected.fold<int>(0, (a, b) => a + b);
  }

  int byProfit(Lot a, Lot b) {
    final (x, y) = (profit(a), profit(b));
    if (x == y) return 0;
    if (x == null) return 1;
    if (y == null) return -1;
    return y.compareTo(x);
  }

  final int Function(Lot, Lot) compare;
  switch (sort) {
    case SortBy.newest:
      compare = (a, b) => b.boughtOn.compareTo(a.boughtOn);
    case SortBy.oldest:
      compare = (a, b) => a.boughtOn.compareTo(b.boughtOn);
    case SortBy.profit:
      compare = byProfit;
    case SortBy.lastAdded || SortBy.longestInStock:
      return lots;
  }
  final order = {for (final (i, l) in lots.indexed) l.id: i};
  return [...lots]..sort((a, b) {
    final c = compare(a, b);
    return c != 0 ? c : order[a.id]!.compareTo(order[b.id]!);
  });
}
