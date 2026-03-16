import 'package:hive_flutter/hive_flutter.dart';
import '../models/appliance.dart';

class StorageService {
  static const String _boxName = 'appliances';
  static const String _searchHistoryBoxName = 'search_history';
  late Box<Appliance> _applianceBox;
  late Box<String> _searchHistoryBox;

  Future<void> init() async {
    await Hive.initFlutter();
    Hive.registerAdapter(ApplianceAdapter());
    _applianceBox = await Hive.openBox<Appliance>(_boxName);
    _searchHistoryBox = await Hive.openBox<String>(_searchHistoryBoxName);
  }

  List<Appliance> getAllAppliances() {
    return _applianceBox.values.toList();
  }

  Appliance? getAppliance(String id) {
    try {
      return _applianceBox.values.firstWhere((appliance) => appliance.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<void> addAppliance(Appliance appliance) async {
    await _applianceBox.put(appliance.id, appliance);
  }

  Future<void> updateAppliance(Appliance appliance) async {
    await _applianceBox.put(appliance.id, appliance);
  }

  Future<void> deleteAppliance(String id) async {
    await _applianceBox.delete(id);
  }

  Future<void> clearAll() async {
    await _applianceBox.clear();
  }

  // Search History Methods
  List<String> getSearchHistory() {
    return _searchHistoryBox.values.toList().reversed.toList();
  }

  Future<void> addSearchQuery(String query) async {
    if (query.trim().isEmpty) return;
    
    // Remove if already exists to avoid duplicates
    final existingKeys = _searchHistoryBox.keys.toList();
    for (var key in existingKeys) {
      if (_searchHistoryBox.get(key) == query.trim()) {
        await _searchHistoryBox.delete(key);
        break;
      }
    }
    
    // Add new query (limit to 10 items)
    final history = getSearchHistory();
    if (history.length >= 10) {
      // Remove oldest
      final oldest = history.last;
      final keys = _searchHistoryBox.keys.toList();
      for (var key in keys) {
        if (_searchHistoryBox.get(key) == oldest) {
          await _searchHistoryBox.delete(key);
          break;
        }
      }
    }
    
    await _searchHistoryBox.add(query.trim());
  }

  Future<void> clearSearchHistory() async {
    await _searchHistoryBox.clear();
  }

  Future<void> removeSearchItem(String query) async {
    final keys = _searchHistoryBox.keys.toList();
    for (var key in keys) {
      if (_searchHistoryBox.get(key) == query) {
        await _searchHistoryBox.delete(key);
        break;
      }
    }
  }
}
