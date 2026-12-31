import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/scan_history_record.dart';

class ScanHistoryService extends ChangeNotifier {
  static const String _storageKey = 'cybershield_scan_history_v1';

  final List<ScanHistoryRecord> _records = [];
  bool _isLoaded = false;
  bool _isLoading = false;
  int _idCounter = 0;

  List<ScanHistoryRecord> get records => List.unmodifiable(_records);
  bool get isLoaded => _isLoaded;
  bool get isLoading => _isLoading;

  String generateId() {
    _idCounter += 1;
    return '${DateTime.now().microsecondsSinceEpoch}_$_idCounter';
  }

  Future<List<ScanHistoryRecord>> loadHistory() async {
    if (_isLoading) {
      return records;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final rawJson = prefs.getString(_storageKey);

      _records.clear();

      if (rawJson != null && rawJson.isNotEmpty) {
        try {
          final loaded = ScanHistoryRecord.decodeList(rawJson);
          _records
            ..addAll(loaded)
            ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
        } catch (_) {
          // Handle corrupted stored JSON gracefully by resetting the entry.
          await prefs.remove(_storageKey);
        }
      }

      _isLoaded = true;
      return records;
    } catch (_) {
      _isLoaded = true;
      return records;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addRecord(ScanHistoryRecord record) async {
    if (!_isLoaded) {
      await loadHistory();
    }

    // Prevent accidental duplicate saves with the same unique ID.
    if (_records.any((existing) => existing.id == record.id)) {
      return;
    }

    _records
      ..add(record)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    await _persist();
    notifyListeners();
  }

  Future<void> deleteRecord(String id) async {
    if (!_isLoaded) {
      await loadHistory();
    }

    final initialLength = _records.length;
    _records.removeWhere((record) => record.id == id);

    if (_records.length != initialLength) {
      await _persist();
      notifyListeners();
    }
  }

  Future<void> clearHistory() async {
    if (!_isLoaded) {
      await loadHistory();
    }

    _records.clear();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_storageKey);
    } catch (_) {
      // In-memory state is still cleared cleanly.
    }

    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        ScanHistoryRecord.encodeList(_records),
      );
    } catch (_) {
      // Keep the UI responsive even if persistence fails.
    }
  }
}
