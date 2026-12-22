import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart' hide Category;
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

abstract interface class Storage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class PhoneStorage implements Storage {
  final _prefs = SharedPreferencesAsync();
  @override
  Future<String?> read(String key) => _prefs.getString(key);
  @override
  Future<void> write(String key, String value) => _prefs.setString(key, value);
}

/// Holds every trade and saves after each change. If saving fails the change
/// is undone and the error is passed on, so the screen never shows something
/// that isn't stored.
class TradeStore extends ChangeNotifier {
  TradeStore(this._storage, {this.defaultCurrency = r'$'})
    : _currency = defaultCurrency;

  static const dataKey = 'trades';
  static const _currencyKey = 'currency';
  static const _appTag = 'flip_tracker';

  final Storage _storage;
  final String defaultCurrency;
  final _random = Random();

  List<Trade> _trades = [];
  String _currency;

  /// True when saved data existed but could not be read.
  bool loadFailed = false;

  List<Trade> get trades => List.unmodifiable(_trades);
  String get currency => _currency;
  Trade? byId(String id) => _trades.where((t) => t.id == id).firstOrNull;

  Future<void> load() async {
    _currency = await _storage.read(_currencyKey) ?? defaultCurrency;
    final raw = await _storage.read(dataKey);
    if (raw != null) {
      try {
        _trades = _decode(raw);
      } on FormatException {
        loadFailed = true;
        await _storage.write(
          'unreadable-${DateTime.now().millisecondsSinceEpoch}',
          raw,
        );
      }
    }
    notifyListeners();
  }

  /// Adds one separate trade for each price.
  Future<List<Trade>> addBuys({
    required String name,
    required Category category,
    required List<int> prices,
    required DateTime boughtOn,
    String note = '',
  }) async {
    final made = [
      for (final (i, price) in prices.indexed)
        Trade(
          id: _newId(),
          name: prices.length == 1 ? name : '$name #${i + 1}',
          category: category,
          buyCents: price,
          boughtOn: boughtOn,
          note: note,
        ),
    ];
    await _commit([..._trades, ...made]);
    return made;
  }

  Future<void> editTrade(
    String id, {
    required String name,
    required Category category,
    required int buyCents,
    required DateTime boughtOn,
    required String note,
  }) => _change(
    id,
    (t) => t.copyWith(
      name: name,
      category: category,
      buyCents: buyCents,
      boughtOn: boughtOn,
      note: note,
    ),
  );

  Future<void> sell(String id, Sale sale) =>
      _change(id, (t) => t.copyWith(sale: () => sale));

  Future<void> undoSale(String id) =>
      _change(id, (t) => t.copyWith(sale: () => null));

  /// Adds a part, or changes the one with [expenseId].
  Future<void> saveExpense(
    String id, {
    String? expenseId,
    required String name,
    required int cents,
  }) => _change(id, (t) {
    final saved = Expense(id: expenseId ?? _newId(), name: name, cents: cents);
    return t.copyWith(
      expenses: expenseId == null
          ? [...t.expenses, saved]
          : [for (final e in t.expenses) e.id == expenseId ? saved : e],
    );
  });

  Future<void> removeExpense(String id, String expenseId) => _change(
    id,
    (t) => t.copyWith(
      expenses: t.expenses.where((e) => e.id != expenseId).toList(),
    ),
  );

  Future<Trade?> delete(String id) async {
    final gone = byId(id);
    if (gone != null) {
      await _commit(_trades.where((t) => t.id != id).toList());
    }
    return gone;
  }

  Future<void> restoreTrade(Trade trade) => _commit([..._trades, trade]);

  Future<void> setCurrency(String symbol) async {
    await _storage.write(_currencyKey, symbol);
    _currency = symbol;
    notifyListeners();
  }

  String exportBackup() => jsonEncode({
    'app': _appTag,
    'version': 1,
    'trades': [for (final t in _trades) t.toJson()],
  });

  /// Replaces everything with the backup's trades and returns how many there
  /// are. Throws [FormatException] when the text is not one of our backups.
  Future<int> importBackup(String text) async {
    final restored = _decode(text);
    await _commit(restored);
    return restored.length;
  }

  static List<Trade> _decode(String text) {
    try {
      final json = jsonDecode(text) as Map<String, dynamic>;
      if (json['app'] != _appTag) throw const FormatException('Not a backup');
      return [
        for (final t in json['trades'] as List)
          Trade.fromJson(t as Map<String, dynamic>),
      ];
    } on TypeError {
      throw const FormatException('Not a backup');
    }
  }

  Future<void> _change(String id, Trade Function(Trade) change) =>
      _commit([for (final t in _trades) t.id == id ? change(t) : t]);

  Future<void> _commit(List<Trade> next) async {
    final before = _trades;
    _trades = next;
    try {
      await _storage.write(dataKey, exportBackup());
    } catch (_) {
      _trades = before;
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${_random.nextInt(1 << 32).toRadixString(36)}';
}
