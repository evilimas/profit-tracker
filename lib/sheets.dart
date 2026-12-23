import 'package:material_ui/material_ui.dart';

import 'bench.dart';
import 'lots.dart';
import 'models.dart';
import 'money.dart';
import 'store.dart';
import 'theme.dart';
import 'trade_list.dart';
import 'widgets.dart';

Future<void> showPartSheet(
  BuildContext context,
  TradeStore store,
  Trade trade, {
  Expense? part,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _PartSheet(store: store, trade: trade, part: part),
);

Future<void> showSaleSheet(
  BuildContext context,
  TradeStore store,
  Trade trade,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _SaleSheet(store: store, trade: trade),
);

/// Lets an item that was entered on its own join the trade it belongs to.
Future<void> showMoveSheet(
  BuildContext context,
  TradeStore store,
  Trade item,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _MoveSheet(store: store, item: item),
);

class _MoveSheet extends StatefulWidget {
  const _MoveSheet({required this.store, required this.item});
  final TradeStore store;
  final Trade item;

  @override
  State<_MoveSheet> createState() => _MoveSheetState();
}

class _MoveSheetState extends State<_MoveSheet> {
  bool _saving = false;
  bool _failed = false;

  Future<void> _move(String? lotId) async {
    if (_saving) return;
    _saving = true;
    final ok = await _saved(
      () => widget.store.moveToLot(widget.item.id, lotId),
    );
    _saving = false;
    if (!mounted) return;
    setState(() => _failed = !ok);
    if (ok) popIfCurrent(context);
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.store.trades;
    final lots = sortLots(groupLots(pickTrades(all), all), SortBy.newest);
    final alone = lots.any(
      (l) => l.id == widget.item.lotId && l.items.length == 1,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: SheetBody(
        title: 'Move ${widget.item.name}',
        children: [
          if (_failed) const _FailedNote(),
          if (!alone)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.add),
              title: const Text('A new trade of its own'),
              onTap: () => _move(null),
            ),
          for (final l in lots)
            if (l.id != widget.item.lotId)
              InkWell(
                onTap: () => _move(l.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Tape(l.name, tape: l.tape, size: 17),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        shortDate(l.boughtOn),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// Asks for one amount that can also be cleared, like a goal.
Future<void> showAmountSheet(
  BuildContext context, {
  required String title,
  required String label,
  required String currency,
  required int? current,
  required String clearLabel,
  required Future<void> Function(int? cents) onSave,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _AmountSheet(
    title: title,
    label: label,
    currency: currency,
    current: current,
    clearLabel: clearLabel,
    onSave: onSave,
  ),
);

class _AmountSheet extends StatefulWidget {
  const _AmountSheet({
    required this.title,
    required this.label,
    required this.currency,
    required this.current,
    required this.clearLabel,
    required this.onSave,
  });
  final String title, label, currency, clearLabel;
  final int? current;
  final Future<void> Function(int? cents) onSave;

  @override
  State<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<_AmountSheet> {
  final _form = GlobalKey<FormState>();
  late final _amount = TextEditingController(
    text: widget.current == null ? '' : centsToInput(widget.current!),
  );
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _run(int? cents) async {
    if (_saving) return;
    _saving = true;
    final ok = await _saved(() => widget.onSave(cents));
    _saving = false;
    if (!mounted) return;
    setState(() => _failed = !ok);
    if (ok) popIfCurrent(context);
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: SheetBody(
      title: widget.title,
      children: [
        AmountField(
          controller: _amount,
          label: widget.label,
          currency: widget.currency,
          autofocus: true,
        ),
        const SizedBox(height: 20),
        if (_failed) const _FailedNote(),
        FilledButton(
          onPressed: () {
            if (_form.currentState!.validate()) _run(parseCents(_amount.text));
          },
          child: const Text('Save'),
        ),
        if (widget.current != null) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _run(null),
            child: Text(widget.clearLabel),
          ),
        ],
      ],
    ),
  );
}

Future<bool> _saved(Future<void> Function() change) async {
  try {
    await change();
    return true;
  } catch (_) {
    return false;
  }
}

/// Shown inside the sheet, because a snackbar would be hidden behind it.
class _FailedNote extends StatelessWidget {
  const _FailedNote();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      saveFailedText,
      style: TextStyle(
        fontSize: 16,
        color: Theme.of(context).colorScheme.error,
      ),
    ),
  );
}

class _PartSheet extends StatefulWidget {
  const _PartSheet({required this.store, required this.trade, this.part});
  final TradeStore store;
  final Trade trade;
  final Expense? part;

  @override
  State<_PartSheet> createState() => _PartSheetState();
}

class _PartSheetState extends State<_PartSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.part?.name);
  late final _suggestions = partSuggestions(widget.store.trades);
  late final _cost = TextEditingController(
    text: widget.part == null ? '' : centsToInput(widget.part!.cents),
  );
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _name.dispose();
    _cost.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() change) async {
    if (_saving) return;
    _saving = true;
    final ok = await _saved(change);
    _saving = false;
    if (!mounted) return;
    setState(() => _failed = !ok);
    if (ok) popIfCurrent(context);
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final name = _name.text.trim();
    _run(
      () => widget.store.saveExpense(
        widget.trade.id,
        expenseId: widget.part?.id,
        name: name.isEmpty ? 'Part' : name,
        cents: parseCents(_cost.text)!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: SheetBody(
      title: widget.part == null ? 'Add a part or cost' : 'Edit part',
      children: [
        if (widget.part == null && _suggestions.isNotEmpty) ...[
          Text(
            'Used before',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            children: [
              for (final s in _suggestions)
                ActionChip(
                  label: Text(
                    '${s.name} ${formatMoney(s.cents, widget.store.currency)}',
                  ),
                  onPressed: () {
                    _name.text = s.name;
                    _cost.text = centsToInput(s.cents);
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        TextFormField(
          controller: _name,
          autofocus: true,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'What was it?',
            hintText: 'Stick module',
          ),
        ),
        const SizedBox(height: 16),
        AmountField(
          controller: _cost,
          label: 'Cost',
          currency: widget.store.currency,
        ),
        const SizedBox(height: 20),
        if (_failed) const _FailedNote(),
        FilledButton(onPressed: _save, child: const Text('Save part')),
        if (widget.part != null) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _run(
              () =>
                  widget.store.removeExpense(widget.trade.id, widget.part!.id),
            ),
            child: const Text('Remove part'),
          ),
        ],
      ],
    ),
  );
}

class _SaleSheet extends StatefulWidget {
  const _SaleSheet({required this.store, required this.trade});
  final TradeStore store;
  final Trade trade;

  @override
  State<_SaleSheet> createState() => _SaleSheetState();
}

class _SaleSheetState extends State<_SaleSheet> {
  final _form = GlobalKey<FormState>();
  late final _price = TextEditingController(
    // The asking price is the likeliest answer, so start from it.
    text: switch (widget.trade.sale?.cents ?? widget.trade.askCents) {
      null => '',
      final cents => centsToInput(cents),
    },
  );
  @override
  void initState() {
    super.initState();
    // Selected, so typing the real price replaces the suggested one.
    _price.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _price.text.length,
    );
  }

  late DateTime _soldOn = widget.trade.sale?.soldOn ?? dateOnly(DateTime.now());
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    _saving = true;
    final ok = await _saved(
      () => widget.store.sell(
        widget.trade.id,
        Sale(cents: parseCents(_price.text)!, soldOn: _soldOn),
      ),
    );
    _saving = false;
    if (!mounted) return;
    setState(() => _failed = !ok);
    if (ok) popIfCurrent(context);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final price = parseCents(_price.text);
    final currency = widget.store.currency;
    final cost = formatMoney(widget.trade.costCents, currency);
    final profit = price == null ? null : price - widget.trade.costCents;
    return Form(
      key: _form,
      child: SheetBody(
        title: widget.trade.isSold ? 'Edit sale' : 'Mark as sold',
        children: [
          AmountField(
            controller: _price,
            label: 'Sold for',
            currency: currency,
            autofocus: true,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Text(
            switch (profit) {
              null => 'You have spent $cost on this one',
              0 => 'You break even on this one',
              < 0 => 'You lose ${formatMoney(-profit, currency)} on this one',
              _ => 'You make ${formatMoney(profit, currency)} on this one',
            },
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w500,
              color: Tones.of(context).text(profit ?? 0, scheme.onSurface),
            ),
          ),
          const SizedBox(height: 16),
          DateField(
            label: 'Sold on',
            value: _soldOn,
            first: widget.trade.boughtOn,
            onChanged: (d) => setState(() => _soldOn = d),
          ),
          const SizedBox(height: 20),
          if (_failed) const _FailedNote(),
          FilledButton(onPressed: _save, child: const Text('Save sale')),
        ],
      ),
    );
  }
}
