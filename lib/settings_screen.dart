import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'bench.dart';
import 'store.dart';
import 'widgets.dart';

const _currencies = [r'$', '€', '£', 'zł', 'kr', 'CHF', 'Kč', 'lei', '₴', '₹'];

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.store});
  final TradeStore store;

  void _say(BuildContext context, String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _backUp(BuildContext context) async {
    final day = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final name = 'flip-tracker-$day.json';
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              utf8.encode(store.exportBackup()),
              mimeType: 'application/json',
              name: name,
            ),
          ],
          fileNameOverrides: [name],
        ),
      );
    } catch (_) {
      if (context.mounted) _say(context, 'The backup could not be shared.');
    }
  }

  Future<void> _restore(BuildContext context) async {
    try {
      final file = await openFile();
      if (file == null) return;
      final text = await file.readAsString();
      if (!context.mounted) return;
      if (store.trades.isNotEmpty) {
        final go = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Replace what is in the app?'),
            content: Text(
              'The ${plural(store.trades.length, 'item')} in the app now will '
              'be replaced by the ones in the backup.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Replace'),
              ),
            ],
          ),
        );
        if (go != true) return;
      }
      final count = await store.importBackup(text);
      if (context.mounted) _say(context, 'Restored ${plural(count, 'item')}');
    } on FormatException {
      if (context.mounted) {
        _say(context, 'That file is not a Flip Tracker backup.');
      }
    } catch (_) {
      if (context.mounted) _say(context, 'That file could not be restored.');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Mat(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 28),
          children: [
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Currency',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final c in {..._currencies, store.currency})
                        ChoiceChip(
                          label: Text(c),
                          selected: c == store.currency,
                          onSelected: (_) =>
                              trySave(context, () => store.setCurrency(c)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Panel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    title: const Text('Save a backup'),
                    subtitle: const Text(
                      'Your trades are stored only on this phone. Send a copy '
                      'to Drive or email to keep them safe.',
                    ),
                    onTap: () => _backUp(context),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    title: const Text('Restore a backup'),
                    subtitle: const Text(
                      'Pick a backup file you saved before.',
                    ),
                    onTap: () => _restore(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
