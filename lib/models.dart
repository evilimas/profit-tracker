enum Category {
  ps5Controller('PS5 controller'),
  ps4Controller('PS4 controller'),
  xboxController('Xbox controller'),
  otherController('Other controller'),
  console('Console'),
  other('Something else');

  const Category(this.label);
  final String label;
}

/// Where an unsold item is in the repair.
enum Stage {
  toFix('To fix'),
  ready('Ready to sell');

  const Stage(this.label);
  final String label;
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

String _encodeDate(DateTime d) =>
    dateOnly(d).toIso8601String().substring(0, 10);

/// A part or other cost that belongs to one trade.
class Expense {
  const Expense({
    required this.id,
    required this.name,
    required this.cents,
    this.savedAt = 0,
  });

  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
    id: j['id'] as String,
    name: j['name'] as String,
    cents: j['cents'] as int,
    savedAt: j['savedAt'] as int? ?? 0,
  );

  final String id;
  final String name;
  final int cents;

  /// When it was last saved, in milliseconds. Zero for parts from version 1.0.
  final int savedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'cents': cents,
    'savedAt': savedAt,
  };
}

class Sale {
  Sale({required this.cents, required DateTime soldOn})
    : soldOn = dateOnly(soldOn);

  factory Sale.fromJson(Map<String, dynamic> j) => Sale(
    cents: j['cents'] as int,
    soldOn: DateTime.parse(j['soldOn'] as String),
  );

  final int cents;

  final DateTime soldOn;

  Map<String, dynamic> toJson() => {
    'cents': cents,
    'soldOn': _encodeDate(soldOn),
  };
}

/// One item from buying it to selling it. Items bought together share a
/// [lotId], which is what the app shows as one trade.
class Trade {
  Trade({
    required this.id,
    required this.name,
    required this.category,
    required this.buyCents,
    required DateTime boughtOn,
    this.lotId = '',
    this.tape = 0,
    this.stage = Stage.toFix,
    this.askCents,
    this.note = '',
    this.expenses = const [],
    this.sale,
  }) : boughtOn = dateOnly(boughtOn);

  factory Trade.fromJson(Map<String, dynamic> j) => Trade(
    id: j['id'] as String,
    name: j['name'] as String,
    category: Category.values.asNameMap()[j['category']] ?? Category.other,
    buyCents: j['buyCents'] as int,
    boughtOn: DateTime.parse(j['boughtOn'] as String),
    lotId: j['lotId'] as String? ?? '',
    tape: j['tape'] as int? ?? 0,
    stage: Stage.values.asNameMap()[j['stage']] ?? Stage.toFix,
    askCents: j['askCents'] as int?,
    note: j['note'] as String? ?? '',
    expenses: [
      for (final e in j['expenses'] as List)
        Expense.fromJson(e as Map<String, dynamic>),
    ],
    sale: j['sale'] == null
        ? null
        : Sale.fromJson(j['sale'] as Map<String, dynamic>),
  );

  final String id;
  final String name;
  final Category category;
  final int buyCents;
  final DateTime boughtOn;
  final String lotId;

  /// Which tape colour the trade has. It never changes on its own.
  final int tape;
  final Stage stage;

  /// What the person hopes to sell it for.
  final int? askCents;
  final String note;
  final List<Expense> expenses;
  final Sale? sale;

  bool get isSold => sale != null;
  int get partsCents => expenses.fold(0, (sum, e) => sum + e.cents);

  /// What was paid for the item plus its parts.
  int get costCents => buyCents + partsCents;

  int? get profitCents => sale == null ? null : sale!.cents - costCents;

  /// Profit as a percentage of what the trade cost.
  int? get returnPercent => sale == null || costCents == 0
      ? null
      : (profitCents! * 100 / costCents).round();

  /// Profit if an unsold item goes for its asking price.
  int? get expectedProfitCents =>
      isSold || askCents == null ? null : askCents! - costCents;

  int? get daysToSell =>
      sale == null ? null : _daysBetween(boughtOn, sale!.soldOn);

  int daysInStock(DateTime now) => _daysBetween(boughtOn, now);

  Trade copyWith({
    String? name,
    Category? category,
    int? buyCents,
    DateTime? boughtOn,
    String? lotId,
    int? tape,
    Stage? stage,
    int? Function()? askCents,
    String? note,
    List<Expense>? expenses,
    Sale? Function()? sale,
  }) => Trade(
    id: id,
    name: name ?? this.name,
    category: category ?? this.category,
    buyCents: buyCents ?? this.buyCents,
    boughtOn: boughtOn ?? this.boughtOn,
    lotId: lotId ?? this.lotId,
    tape: tape ?? this.tape,
    stage: stage ?? this.stage,
    askCents: askCents == null ? this.askCents : askCents(),
    note: note ?? this.note,
    expenses: expenses ?? this.expenses,
    sale: sale == null ? this.sale : sale(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category.name,
    'buyCents': buyCents,
    'boughtOn': _encodeDate(boughtOn),
    'lotId': lotId,
    'tape': tape,
    'stage': stage.name,
    'askCents': askCents,
    'note': note,
    'expenses': [for (final e in expenses) e.toJson()],
    'sale': sale?.toJson(),
  };
}
