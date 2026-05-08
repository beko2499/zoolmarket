import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../shared/models/models.dart';

/// مزود المفضلة - مع حفظ محلي
class FavoritesProvider extends ChangeNotifier {
  static const String _key = 'favorites_list';
  final List<ProductModel> _favorites = [];
  bool _isLoading = false;

  List<ProductModel> get favorites => List.unmodifiable(_favorites);
  bool get isLoading => _isLoading;

  FavoritesProvider() {
    _loadFromStorage();
  }

  /// تحميل المفضلة من التخزين المحلي
  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_key);
      if (jsonStr != null) {
        final List<dynamic> jsonList = json.decode(jsonStr);
        _favorites.clear();
        for (var item in jsonList) {
          _favorites.add(ProductModel.fromJson(item));
        }
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading favorites: $e');
    }
  }

  /// حفظ المفضلة في التخزين المحلي
  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = _favorites.map((p) => p.toJson()).toList();
      await prefs.setString(_key, json.encode(jsonList));
    } catch (e) {
      debugPrint('Error saving favorites: $e');
    }
  }

  /// التحقق إذا كان المنتج في المفضلة
  bool isFavorite(String productId) {
    return _favorites.any((p) => p.id == productId);
  }

  /// إضافة/إزالة من المفضلة
  void toggleFavorite(ProductModel product) {
    final index = _favorites.indexWhere((p) => p.id == product.id);
    if (index != -1) {
      _favorites.removeAt(index);
    } else {
      _favorites.add(product);
    }
    notifyListeners();
    _saveToStorage();
  }

  /// إضافة للمفضلة
  void addToFavorites(ProductModel product) {
    if (!isFavorite(product.id)) {
      _favorites.add(product);
      notifyListeners();
      _saveToStorage();
    }
  }

  /// إزالة من المفضلة
  void removeFromFavorites(String productId) {
    _favorites.removeWhere((p) => p.id == productId);
    notifyListeners();
    _saveToStorage();
  }

  /// مسح كل المفضلة
  void clearFavorites() {
    _favorites.clear();
    notifyListeners();
    _saveToStorage();
  }
}
