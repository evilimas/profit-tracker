import 'package:flip_tracker/store.dart';

class MemoryStorage implements Storage {
  final Map<String, String> data = {};
  bool failWrites = false;
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> write(String key, String value) async {
    if (failWrites) throw Exception('disk full');
    data[key] = value;
  }
}
