import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart' hide Category;
import 'package:shared_preferences/shared_preferences.dart';

import 'lots.dart';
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
  static const _goalKey = 'goal';
  static const _appTag = 'flip_tracker';

  final Storage _storage;
  final String defaultCurrency;
  final _random = Random();

  List<Trade> _trades = [];
  String _currency;
  int? _goalCents;

  /// True when saved data existed but could not be read.
  bool loadFailed = false;

  /// Stored data we never managed to read, so it must not be overwritten
  /// without keeping a copy.
  bool _oldDataUnread = false;

  List<Trade> get trades => List.unmodifiable(_trades);
  String get currency => _currency;

  /// Profit the person wants to make each month.
  int? get goalCents => _goalCents;
  Trade? byId(String id) => _trades.where((t) => t.id == id).firstOrNull;

  /// Never throws: the app has to open even when storage is broken.
  Future<void> load() async {
    try {
      final saved = await _storage.read(_currencyKey);
      _currency = saved ?? defaultCurrency;
      // Kept from the first run on, so changing the phone's language later
      // can't relabel every amount.
      if (saved == null) await _storage.write(_currencyKey, _currency);
      _goalCents = int.tryParse(await _storage.read(_goalKey) ?? '');
    } catch (_) {
      // The default symbol is good enough until the next launch.
    }
    try {
      final raw = await _storage.read(dataKey);
      if (raw != null) _trades = _decode(raw).trades;
    } catch (_) {
      loadFailed = _oldDataUnread = true;
    }
    notifyListeners();
  }

  /// Adds one item for each price. They form a new trade together, or join
  /// the one with [lotId].
  Future<List<Trade>> addBuys({
    required String name,
    required Category category,
    required List<int> prices,
    required DateTime boughtOn,
    String? lotId,
    int? askCents,
    String note = '',
  }) async {
    final joined = _trades.where((t) => t.lotId == lotId).firstOrNull;
    final lot = joined?.lotId ?? _newId();
    final tape = joined?.tape ?? nextTape(_trades);
    final names = numberedNames(
      name,
      prices.length,
      _trades.where((t) => t.lotId == lot),
    );
    final made = [
      for (final (i, price) in prices.indexed)
        Trade(
          id: _newId(),
          name: names[i],
          category: category,
          buyCents: price,
          boughtOn: boughtOn,
          lotId: lot,
          tape: tape,
          askCents: askCents,
          note: note,
        ),
    ];
    await _commit([..._trades, ...made]);
    return made;
  }

  /// Moves an item into another trade, or into a new one of its own.
  Future<void> moveToLot(String id, String? lotId) {
    final target = _trades.where((t) => t.lotId == lotId).firstOrNull;
    return _change(
      id,
      (t) => t.copyWith(
        lotId: target?.lotId ?? _newId(),
        tape: target?.tape ?? nextTape(_trades, not: t.tape),
      ),
    );
  }

  Future<void> editTrade(
    String id, {
    required String name,
    required Category category,
    required int buyCents,
    required DateTime boughtOn,
    required int? askCents,
    required String note,
  }) => _change(
    id,
    (t) => t.copyWith(
      name: name,
      category: category,
      buyCents: buyCents,
      boughtOn: boughtOn,
      askCents: () => askCents,
      note: note,
    ),
  );

  Future<void> setStage(String id, Stage stage) =>
      _change(id, (t) => t.copyWith(stage: stage));

  Future<void> setAsk(String id, int? cents) =>
      _change(id, (t) => t.copyWith(askCents: () => cents));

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
    final saved = Expense(
      id: expenseId ?? _newId(),
      name: name,
      cents: cents,
      savedAt: DateTime.now().millisecondsSinceEpoch,
    );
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

  /// Returns the deleted trade and where it was, so it can be put back.
  Future<({Trade trade, int index})?> delete(String id) async {
    final index = _trades.indexWhere((t) => t.id == id);
    if (index < 0) return null;
    final trade = _trades[index];
    await _commit([..._trades]..removeAt(index));
    return (trade: trade, index: index);
  }

  Future<void> restoreTrade(Trade trade, {required int index}) =>
      _commit([..._trades]..insert(min(index, _trades.length), trade));

  Future<void> setCurrency(String symbol) async {
    await _storage.write(_currencyKey, symbol);
    _currency = symbol;
    notifyListeners();
  }

  Future<void> setGoal(int? cents) async {
    await _storage.write(_goalKey, cents == null ? '' : '$cents');
    _goalCents = cents;
    notifyListeners();
  }

  String exportBackup() => jsonEncode({
    'app': _appTag,
    'version': 1,
    'currency': _currency,
    'goalCents': _goalCents,
    'trades': [for (final t in _trades) t.toJson()],
  });

  /// Replaces everything with the backup's trades and returns how many there
  /// are. Throws [FormatException] when the text is not one of our backups.
  Future<int> importBackup(String text) async {
    final backup = _decode(text);
    await _commit(backup.trades);
    loadFailed = false;
    notifyListeners();
    if (backup.currency case final currency?) await setCurrency(currency);
    // Version 1.0 backups say nothing about a goal, so keep the current one.
    if (backup.hasGoal) await setGoal(backup.goalCents);
    return backup.trades.length;
  }

  static ({List<Trade> trades, String? currency, bool hasGoal, int? goalCents})
  _decode(String text) {
    try {
      final json = jsonDecode(text) as Map<String, dynamic>;
      if (json['app'] != _appTag) throw const FormatException('Not a backup');
      return (
        trades: assignLots([
          for (final t in json['trades'] as List)
            Trade.fromJson(t as Map<String, dynamic>),
        ]),
        currency: json['currency'] as String?,
        hasGoal: json.containsKey('goalCents'),
        goalCents: json['goalCents'] as int?,
      );
    } on TypeError {
      throw const FormatException('Not a backup');
    }
  }

  /// Copies data we could not read to its own key before it is replaced.
  Future<void> _keepUnreadData() async {
    final raw = await _storage.read(dataKey);
    if (raw == null) return;
    try {
      _decode(raw);
    } on FormatException {
      final now = DateTime.now().millisecondsSinceEpoch;
      return _storage.write('unreadable-$now', raw);
    }
    // It reads fine now, so only the first attempt failed. Saving would wipe
    // good trades that aren't on screen.
    throw StateError('Saved trades were not loaded. Restart the app.');
  }

  Future<void> _change(String id, Trade Function(Trade) change) =>
      _commit([for (final t in _trades) t.id == id ? change(t) : t]);

  Future<void> _commit(List<Trade> next) async {
    final before = _trades;
    _trades = next;
    try {
      if (_oldDataUnread) await _keepUnreadData();
      await _storage.write(dataKey, exportBackup());
      _oldDataUnread = false;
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
