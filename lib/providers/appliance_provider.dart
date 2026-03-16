import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/appliance.dart';
import '../services/storage_service.dart';

class ApplianceProvider extends ChangeNotifier {
  final StorageService _storageService;
  List<Appliance> _appliances = [];
  List<Appliance> _searchResults = [];
  List<String> _searchHistory = [];
  bool _isLoading = false;
  String _currentQuery = '';

  ApplianceProvider(this._storageService);

  List<Appliance> get appliances => _appliances;
  List<Appliance> get searchResults => _searchResults;
  List<String> get searchHistory => _searchHistory;
  bool get isLoading => _isLoading;
  String get currentQuery => _currentQuery;

  Future<void> loadAppliances() async {
    _isLoading = true;
    notifyListeners();

    _appliances = _storageService.getAllAppliances();
    _appliances.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    _isLoading = false;
    notifyListeners();
  }

  Future<void> addAppliance({
    required String name,
    required String type,
    String brand = '',
    String model = '',
    DateTime? purchaseDate,
    DateTime? warrantyEndDate,
    String? warrantyCardImagePath,
  }) async {
    final now = DateTime.now();
    final appliance = Appliance(
      id: const Uuid().v4(),
      name: name,
      type: type,
      brand: brand,
      model: model,
      purchaseDate: purchaseDate,
      warrantyEndDate: warrantyEndDate,
      warrantyCardImagePath: warrantyCardImagePath,
      createdAt: now,
      updatedAt: now,
    );

    await _storageService.addAppliance(appliance);
    await loadAppliances();
  }

  Future<void> updateAppliance(Appliance appliance) async {
    final updated = appliance.copyWith(updatedAt: DateTime.now());
    await _storageService.updateAppliance(updated);
    await loadAppliances();
  }

  Future<void> deleteAppliance(String id) async {
    await _storageService.deleteAppliance(id);
    await loadAppliances();
  }

  Appliance? getApplianceById(String id) {
    try {
      return _appliances.firstWhere((a) => a.id == id);
    } catch (e) {
      return null;
    }
  }

  // Search functionality
  Future<void> search(String query) async {
    _currentQuery = query;
    
    if (query.isEmpty) {
      _searchResults = [];
      notifyListeners();
      return;
    }

    final lowerQuery = query.toLowerCase();
    _searchResults = _appliances.where((appliance) {
      return appliance.name.toLowerCase().contains(lowerQuery) ||
          appliance.type.toLowerCase().contains(lowerQuery) ||
          appliance.brand.toLowerCase().contains(lowerQuery) ||
          appliance.model.toLowerCase().contains(lowerQuery);
    }).toList();
    
    notifyListeners();
  }

  // Search history
  Future<void> loadSearchHistory() async {
    _searchHistory = _storageService.getSearchHistory();
    notifyListeners();
  }

  Future<void> addToSearchHistory(String query) async {
    if (query.trim().isEmpty) return;
    await _storageService.addSearchQuery(query);
    await loadSearchHistory();
  }

  Future<void> clearSearchHistory() async {
    await _storageService.clearSearchHistory();
    await loadSearchHistory();
  }

  Future<void> removeFromSearchHistory(String query) async {
    await _storageService.removeSearchItem(query);
    await loadSearchHistory();
  }

  void clearSearch() {
    _currentQuery = '';
    _searchResults = [];
    notifyListeners();
  }
}
