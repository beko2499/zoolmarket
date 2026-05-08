import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/services/api_service.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../shared/models/models.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../../core/utils/top_snackbar.dart';

/// شاشة إضافة منتج - التصميم الجديد
class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  
  String? _selectedCategory;
  List<String> _imagePaths = [];
  bool _negotiable = true;
  bool _isLoading = false;



  final List<Map<String, String>> _categories = [
    {'id': 'electronics', 'name': 'إلكترونيات'},
    {'id': 'clothing', 'name': 'ملابس'},
    {'id': 'food', 'name': 'أغذية'},
    {'id': 'home', 'name': 'منزل ومطبخ'},
    {'id': 'beauty', 'name': 'تجميل وعناية'},
    {'id': 'sports', 'name': 'رياضة'},
    {'id': 'other', 'name': 'أخرى'},
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final images = await picker.pickMultiImage();
    
    if (images.isNotEmpty) {
      setState(() {
        _imagePaths = [..._imagePaths, ...images.map((e) => e.path)];
        if (_imagePaths.length > 5) {
          _imagePaths = _imagePaths.take(5).toList();
        }
      });
    }
  }

  void _removeImage(int index) {
    setState(() {
      _imagePaths.removeAt(index);
    });
  }

  void _showPreview() {
    final user = context.read<AuthProvider>().user;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ProductPreviewSheet(
        name: _nameController.text.isEmpty ? 'اسم المنتج' : _nameController.text,
        description: _descController.text.isEmpty ? 'وصف المنتج...' : _descController.text,
        price: double.tryParse(_priceController.text) ?? 0,
        stock: int.tryParse(_stockController.text) ?? 0,
        categoryId: _selectedCategory ?? 'other',
        isNegotiable: _negotiable,
        imagePaths: _imagePaths,
        merchantName: user?.merchantInfo?.storeName ?? 'متجري',
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_imagePaths.isEmpty) {
      TopSnackBar.show(context, 'الرجاء إضافة صورة واحدة على الأقل');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = context.read<AuthProvider>().user;
      if (user == null) throw Exception('المستخدم غير مسجل');

      final productId = const Uuid().v4();

      TopSnackBar.show(context, 'جاري رفع الصور...');
      
      final uploadedImages = await CloudinaryService.uploadImages(_imagePaths);
      
      if (uploadedImages.isEmpty) {
        throw Exception('فشل رفع الصور');
      }

      final product = ProductModel(
        id: productId,
        name: _nameController.text.trim(),
        description: _descController.text.trim(),
        price: double.parse(_priceController.text),
        stock: int.parse(_stockController.text),
        images: uploadedImages,
        categoryId: _selectedCategory ?? 'other',
        merchantId: user.uid,
        merchantName: user.merchantInfo?.storeName ?? user.name ?? 'تاجر',
        city: user.city,
        isNegotiable: _negotiable,
        isActive: true,
        createdAt: DateTime.now(),
      );

      final result = await ApiService.post('/products', body: product.toJson());

      if (result['success'] != true) {
        throw Exception(result['error'] ?? 'فشل إضافة المنتج');
      }

      if (mounted) {
        TopSnackBar.show(context, 'تم إضافة المنتج بنجاح');
        context.pop();
      }
    } catch (e) {
      if (mounted) {
                TopSnackBar.error(context, 'خطأ: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF1A1A2E) : const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          AppStrings.addProduct,
          style: TextStyle(
            color: isDark ? Colors.white : AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_forward_ios,
            color: isDark ? Colors.white : AppColors.textPrimary,
          ),
          onPressed: () => context.pop(),
        ),
        actions: [
          // زر المعاينة
          IconButton(
            onPressed: _showPreview,
            icon: Icon(
              Icons.visibility_outlined,
              color: isDark ? Colors.white : AppColors.textPrimary,
            ),
            tooltip: 'معاينة كما يراها المستخدم',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Hero Clipboard Image
              Center(
                child: Image.asset(
                  'assets/images/add_product_clipboard.png',
                  height: 140,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.assignment_outlined,
                    size: 80,
                    color: AppColors.primary,
                  ),
                ),
              ).animate().fadeIn().scale(
                begin: const Offset(0.8, 0.8),
                end: const Offset(1, 1),
                curve: Curves.easeOut,
              ),
              
              const SizedBox(height: 16),
              
              // Content Container
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // صور المنتج Section
                    _buildSectionLabel('صور المنتج', isDark),
                    const SizedBox(height: 12),
                    _buildModernImagePicker(isDark),
                    
                    const SizedBox(height: 28),
                    
                    // اسم المنتج
                    _buildSectionLabel(AppStrings.productName, isDark),
                    const SizedBox(height: 10),
                    _buildModernTextField(
                      controller: _nameController,
                      hint: 'مثال: هاتف سامسونج',
                      isDark: isDark,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'الرجاء إدخال اسم المنتج';
                        }
                        return null;
                      },
                    ).animate().fadeIn(delay: 100.ms),
                    
                    const SizedBox(height: 24),
                    
                    // الوصف
                    _buildSectionLabel('الوصف', isDark),
                    const SizedBox(height: 10),
                    _buildModernTextField(
                      controller: _descController,
                      hint: 'وصف تفصيلي للمنتج...',
                      isDark: isDark,
                      maxLines: 4,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'الرجاء إدخال وصف المنتج';
                        }
                        return null;
                      },
                    ).animate().fadeIn(delay: 200.ms),
                    
                    const SizedBox(height: 24),
                    
                    // التصنيف
                    _buildSectionLabel(AppStrings.category, isDark),
                    const SizedBox(height: 10),
                    _buildModernDropdown(isDark).animate().fadeIn(delay: 300.ms),
                    
                    const SizedBox(height: 24),
                    
                    // السعر والمخزون
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionLabel(AppStrings.price, isDark),
                              const SizedBox(height: 10),
                              _buildModernTextField(
                                controller: _priceController,
                                hint: '0',
                                isDark: isDark,
                                keyboardType: TextInputType.number,
                                suffixText: 'ج.س',
                                validator: (value) {
                                  if (value == null || value.isEmpty) return 'مطلوب';
                                  if (double.tryParse(value) == null) return 'رقم غير صحيح';
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionLabel(AppStrings.stock, isDark),
                              const SizedBox(height: 10),
                              _buildModernTextField(
                                controller: _stockController,
                                hint: '0',
                                isDark: isDark,
                                keyboardType: TextInputType.number,
                                suffixText: 'قطعة',
                                validator: (value) {
                                  if (value == null || value.isEmpty) return 'مطلوب';
                                  if (int.tryParse(value) == null) return 'رقم غير صحيح';
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ).animate().fadeIn(delay: 400.ms),
                    
                    const SizedBox(height: 24),
                    
                    // قابل للتفاوض - Modern Toggle
                    _buildModernToggle(isDark).animate().fadeIn(delay: 500.ms),
                    
                    const SizedBox(height: 32),
                    
                    // Save Button - Gradient Style
                    _buildGradientSaveButton().animate().fadeIn(delay: 600.ms),
                    
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildSectionLabel(String text, bool isDark) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: isDark ? Colors.white70 : const Color(0xFF636E72),
      ),
    );
  }
  
  Widget _buildModernTextField({
    required TextEditingController controller,
    required String hint,
    required bool isDark,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? suffixText,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: isDark 
                ? Colors.black.withOpacity(0.2)
                : Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        style: TextStyle(
          color: isDark ? Colors.white : AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: isDark ? Colors.grey[600] : Colors.grey[400],
          ),
          suffixText: suffixText,
          suffixStyle: TextStyle(
            color: isDark ? Colors.grey[400] : Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: isDark ? AppColors.surfaceDark : Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        ),
        validator: validator,
      ),
    );
  }
  
  Widget _buildModernDropdown(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: isDark 
                ? Colors.black.withOpacity(0.2)
                : Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: DropdownButtonFormField<String>(
        value: _selectedCategory,
        decoration: InputDecoration(
          prefixIcon: Icon(
            Icons.category_outlined,
            color: isDark ? Colors.grey[400] : Colors.grey[600],
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: isDark ? AppColors.surfaceDark : Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        ),
        dropdownColor: isDark ? AppColors.surfaceDark : Colors.white,
        style: TextStyle(
          color: isDark ? Colors.white : AppColors.textPrimary,
        ),
        items: _categories.map((cat) {
          return DropdownMenuItem(
            value: cat['id'],
            child: Text(cat['name']!),
          );
        }).toList(),
        onChanged: (value) => setState(() => _selectedCategory = value),
        validator: (value) {
          if (value == null) return 'الرجاء اختيار التصنيف';
          return null;
        },
      ),
    );
  }
  
  Widget _buildModernToggle(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: isDark 
                ? Colors.black.withOpacity(0.2)
                : Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'قابل للتفاوض',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'السماح للمشترين بالتفاوض على السعر',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.grey[500] : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: 1.1,
            child: Switch(
              value: _negotiable,
              onChanged: (value) => setState(() => _negotiable = value),
              activeColor: Colors.white,
              activeTrackColor: AppColors.primary,
              inactiveThumbColor: Colors.grey[300],
              inactiveTrackColor: isDark ? Colors.grey[700] : Colors.grey[300],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildGradientSaveButton() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFF9A3C), Color(0xFFFF7A00)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.4),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isLoading ? null : _submit,
          borderRadius: BorderRadius.circular(16),
          child: Center(
            child: _isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_circle_outline, color: Colors.white, size: 22),
                      SizedBox(width: 10),
                      Text(
                        'حفظ المنتج',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
  
  Widget _buildModernImagePicker(bool isDark) {
    return Column(
      children: [
        // Main Upload Area with Dashed Border
        GestureDetector(
          onTap: _pickImages,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28),
            decoration: BoxDecoration(
              color: isDark 
                  ? AppColors.surfaceDark.withOpacity(0.5)
                  : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primary.withOpacity(0.4),
                width: 2,
              ),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 32,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'أضف صور المنتج (${_imagePaths.length}/5)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white70 : const Color(0xFF636E72),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF9A3C), Color(0xFFFF7A00)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.cloud_upload_outlined, color: Colors.white, size: 18),
                      SizedBox(width: 6),
                      Text(
                        'أضف',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ).animate().fadeIn(),
        
        // Selected Images Preview
        if (_imagePaths.isNotEmpty) ...[
          const SizedBox(height: 16),
          SizedBox(
            height: 80,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _imagePaths.length,
              itemBuilder: (context, index) {
                return Container(
                  width: 80,
                  height: 80,
                  margin: const EdgeInsets.only(left: 10),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primary.withOpacity(0.3),
                      width: 2,
                    ),
                  ),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          File(_imagePaths[index]),
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () => _removeImage(index),
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: AppColors.error,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.close,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ).animate(delay: (index * 50).ms).fadeIn().scale();
              },
            ),
          ),
        ],
      ],
    );
  }
}

/// ويدجت معاينة المنتج كما يراها المستخدم
class _ProductPreviewSheet extends StatefulWidget {
  final String name;
  final String description;
  final double price;
  final int stock;
  final String categoryId;
  final bool isNegotiable;
  final List<String> imagePaths;
  final String merchantName;

  const _ProductPreviewSheet({
    required this.name,
    required this.description,
    required this.price,
    required this.stock,
    required this.categoryId,
    required this.isNegotiable,
    required this.imagePaths,
    required this.merchantName,
  });

  @override
  State<_ProductPreviewSheet> createState() => _ProductPreviewSheetState();
}

class _ProductPreviewSheetState extends State<_ProductPreviewSheet> {
  int _selectedImageIndex = 0;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String _getCategoryName(String categoryId) {
    final categories = {
      'electronics': 'إلكترونيات',
      'clothing': 'ملابس',
      'food': 'أغذية',
      'home': 'منزل ومطبخ',
      'beauty': 'تجميل وعناية',
      'sports': 'رياضة',
      'other': 'أخرى',
    };
    return categories[categoryId] ?? categoryId;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[400],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.visibility, size: 16, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Text(
                        'معاينة المنتج',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          
          // Product Preview Content
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // الصورة الرئيسية
                  _buildMainImage(isDark),
                  
                  // الصور المصغرة
                  if (widget.imagePaths.length > 1)
                    _buildThumbnails(isDark),
                  
                  // فراغ بسيط إذا كانت هناك صور مصغرة
                  SizedBox(height: widget.imagePaths.length > 1 ? 0 : 20),
                  
                  // المعلومات
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // اسم المتجر بلون برتقالي
                        Text(
                          widget.merchantName,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.primary,
                          ),
                        ),
                        
                        const SizedBox(height: 8),
                        
                        Text(
                          widget.name,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                        
                        const SizedBox(height: 12),
                        
                        // المخزون
                        Row(
                          children: [
                            Text(
                              '${widget.stock} قطعة متوفرة',
                              style: TextStyle(
                                color: isDark ? Colors.grey[400] : Colors.grey[600],
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: 24),
                        
                        // معلومات المنتج
                        Text(
                          'معلومات المنتج',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                        
                        const SizedBox(height: 8),
                        
                        Text(
                          widget.description,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                            height: 1.6,
                          ),
                        ),
                        
                        const SizedBox(height: 24),
                        
                        // معلومات إضافية
                        _buildInfoRow('التصنيف', _getCategoryName(widget.categoryId), isDark),
                        if (widget.isNegotiable)
                          _buildInfoRow('السعر', 'قابل للتفاوض', isDark),
                        
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // شريط السعر والشراء (للعرض فقط - عائم)
          SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  // السعر
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'السعر الإجمالي',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              widget.price.toStringAsFixed(0),
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'ج.س',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: isDark ? Colors.grey[400] : Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  // زر الشراء (للعرض فقط)
                  Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF4A236), Color(0xFFE8912D)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Text(
                            'أضف للسلة',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(Icons.shopping_bag, size: 20, color: Colors.white),
                        ],
                      ),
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

  Widget _buildMainImage(bool isDark) {
    final screenWidth = MediaQuery.of(context).size.width;
    
    if (widget.imagePaths.isEmpty) {
      return ClipRRect(
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
        child: Container(
          width: screenWidth,
          height: 320,
          color: isDark ? AppColors.surfaceDark : Colors.grey[100],
          child: Center(
            child: Icon(
              Icons.image_not_supported,
              size: 80,
              color: isDark ? Colors.grey[600] : Colors.grey[400],
            ),
          ),
        ),
      );
    }
    
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(40),
        bottomRight: Radius.circular(40),
      ),
      child: SizedBox(
        width: screenWidth,
        height: 320,
        child: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: widget.imagePaths.length,
              onPageChanged: (index) => setState(() => _selectedImageIndex = index),
              itemBuilder: (context, index) {
                return Image.file(
                  File(widget.imagePaths[index]),
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.cover,
                );
              },
            ),
            if (widget.imagePaths.length > 1)
              Positioned(
                bottom: 20,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    widget.imagePaths.length,
                    (index) => Container(
                      width: _selectedImageIndex == index ? 24 : 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: _selectedImageIndex == index
                            ? Colors.white
                            : Colors.white.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(3),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnails(bool isDark) {
    return Transform.translate(
      offset: const Offset(0, -32), // تداخل مع الصورة الرئيسية
      child: SizedBox(
        height: 72,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: widget.imagePaths.length,
          itemBuilder: (context, index) {
            final isSelected = index == _selectedImageIndex;
            return GestureDetector(
              onTap: () {
                setState(() => _selectedImageIndex = index);
                _pageController.animateToPage(
                  index,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
              child: Container(
                width: 64,
                height: 64,
                margin: const EdgeInsets.only(left: 12),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: isSelected
                      ? Border.all(color: AppColors.primary, width: 2)
                      : Border.all(color: Colors.transparent, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Opacity(
                    opacity: isSelected ? 1.0 : 0.7,
                    child: Image.file(
                      File(widget.imagePaths[index]),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.white : AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '$label:',
            style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.grey[500] : Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}
