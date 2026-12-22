import 'package:flip_tracker/store.dart';

class MemoryStorage implements Storage {
  final Map<String, String> data = {};
  bool failWrites = false;
  Duration delay = Duration.zero;
  bool failReads = false;
  @override
  Future<String?> read(String key) async {
    if (failReads) throw Exception('cannot read');
    return data[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (failWrites) throw Exception('disk full');
    data[key] = value;
  }
}
