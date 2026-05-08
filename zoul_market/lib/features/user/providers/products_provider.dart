import 'package:flutter/material.dart';
import '../../../core/services/api_service.dart';
import '../../../shared/models/models.dart';

/// مزود المنتجات
class ProductsProvider extends ChangeNotifier {
  List<ProductModel> _products = [];
  List<ProductModel> _searchResults = [];
  List<CategoryModel> _categories = [];
  bool _isLoading = false;
  String? _error;
  String? _selectedCategory;
  String? _searchQuery;

  List<ProductModel> get products => _products;
  List<ProductModel> get searchResults => _searchResults;
  List<CategoryModel> get categories => _categories;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get selectedCategory => _selectedCategory;

  /// تحميل المنتجات
  Future<void> loadProducts({String? city}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final queryParams = <String, String>{};
      if (city != null && city.isNotEmpty) {
        queryParams['city'] = city;
      }

      final result = await ApiService.get('/products', queryParams: queryParams);

      if (result['success'] == true) {
        _products = (result['products'] as List<dynamic>)
            .map((json) => ProductModel.fromJson(json))
            .where((p) => p.isActive)
            .toList();
        debugPrint('Loaded ${_products.length} products from API');
      } else {
        _error = result['error'] ?? 'فشل جلب المنتجات';
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading products: $e');
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  /// تحميل التصنيفات
  Future<void> loadCategories() async {
    try {
      final result = await ApiService.get('/categories');

      if (result['success'] == true) {
        _categories = (result['categories'] as List<dynamic>)
            .map((json) => CategoryModel.fromJson(json))
            .toList();
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  /// البحث
  Future<void> search(String query) async {
    if (query.isEmpty) {
      _searchResults.clear();
      _searchQuery = null;
      notifyListeners();
      return;
    }

    _searchQuery = query;
    _isLoading = true;
    notifyListeners();

    try {
      final result = await ApiService.get('/products', queryParams: {'search': query});

      if (result['success'] == true) {
        _searchResults = (result['products'] as List<dynamic>)
            .map((json) => ProductModel.fromJson(json))
            .toList();
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  /// فلترة حسب التصنيف
  void filterByCategory(String? categoryId) {
    _selectedCategory = categoryId;
    notifyListeners();
  }

  /// المنتجات المفلترة
  List<ProductModel> get filteredProducts {
    if (_selectedCategory == null) return _products;
    return _products.where((p) => p.categoryId == _selectedCategory).toList();
  }

  /// جلب منتج واحد
  Future<ProductModel?> getProduct(String id) async {
    try {
      final result = await ApiService.get('/products/$id');
      if (result['success'] == true && result['product'] != null) {
        return ProductModel.fromJson(result['product']);
      }
      return null;
    } catch (e) {
      _error = e.toString();
      return null;
    }
  }

  /// جلب منتجات التاجر
  Future<List<ProductModel>> getMerchantProducts(String merchantId) async {
    try {
      final result = await ApiService.get('/products/merchant/$merchantId');
      if (result['success'] == true) {
        return (result['products'] as List<dynamic>)
            .map((json) => ProductModel.fromJson(json))
            .toList();
      }
      return [];
    } catch (e) {
      _error = e.toString();
      return [];
    }
  }

  /// تحميل منتجات التاجر للعرض
  Future<void> loadMerchantProducts(String merchantId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await ApiService.get('/products/merchant/$merchantId');
      if (result['success'] == true) {
        _products = (result['products'] as List<dynamic>)
            .map((json) => ProductModel.fromJson(json))
            .toList();
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  /// حذف منتج
  Future<bool> deleteProduct(String productId) async {
    try {
      final result = await ApiService.delete('/products/$productId');
      if (result['success'] == true) {
        _products.removeWhere((p) => p.id == productId);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
