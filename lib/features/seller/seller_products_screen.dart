import 'dart:io';
import 'dart:ui';
import 'dart:async';
import 'package:image_background_remover/image_background_remover.dart';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/services/product_service.dart';

class SellerProduct {
  final String id;
  String name;
  double price;
  String category;
  String audience;
  String size;
  String condition;
  String brand;
  String description;
  int stock;

  List<XFile> images;
  List<String> imageUrls;

  bool isDraft;

  SellerProduct({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    this.audience = 'Both',
    required this.size,
    required this.condition,
    required this.brand,
    required this.description,
    required this.stock,
    required this.images,
    this.imageUrls = const [],
    this.isDraft = false,
  });

  bool get isOutOfStock => stock <= 0;

  bool get isActive => !isDraft && !isOutOfStock;

  factory SellerProduct.fromJson(Map<String, dynamic> json) {
    final urls = json['image_urls'];

    List<String> savedImages = [];

    if (urls is List) {
      savedImages = urls.map((url) => url.toString()).toList();
    }

    if (savedImages.isEmpty &&
        json['image_url'] != null &&
        json['image_url'].toString().isNotEmpty) {
      savedImages.add(json['image_url'].toString());
    }

    return SellerProduct(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? '',
      price: double.tryParse(json['price'].toString()) ?? 0,
      category: json['category']?.toString() ?? 'Other',
      audience: json['audience']?.toString() ?? 'Both',
      size: json['size']?.toString() ?? 'One size',
      condition: json['item_condition']?.toString() ??
          json['condition']?.toString() ??
          'Good',
      brand: json['brand']?.toString() ?? 'Unbranded',
      description: json['description']?.toString() ?? '',
      stock: int.tryParse(json['stock'].toString()) ?? 0,
      images: [],
      imageUrls: savedImages,
      isDraft: json['is_draft'] == true,
    );
  }
}

class SellerProductsScreen extends StatefulWidget {
  const SellerProductsScreen({super.key});

  @override
  State<SellerProductsScreen> createState() => _SellerProductsScreenState();
}

class _SellerProductsScreenState extends State<SellerProductsScreen> {
  static const Color deepGreen = Color(0xFFF5F5F5);
  static const Color cardGreen = Color(0xFFFFFFFF);
  static const Color accentGreen = Color(0xFF171717);
  static const Color softGreen = Color(0xFFF3F3F3);

  static const Color addProductGreen = Color(0xFFA8D98B);

  final List<SellerProduct> _products = [];

  String _selectedFilter = 'All';
  String _searchQuery = '';

  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  List<SellerProduct> get _filteredProducts {
    final query = _searchQuery.trim().toLowerCase();

    return _products.where((product) {
      final matchesSearch = product.name.toLowerCase().contains(query) ||
          product.brand.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query);

      final matchesFilter = switch (_selectedFilter) {
        'Active' => product.isActive,
        'Out of stock' => product.isOutOfStock && !product.isDraft,
        'Sold out' => product.isOutOfStock && !product.isDraft,
        'Drafts' => product.isDraft,
        _ => true,
      };

      return matchesSearch && matchesFilter;
    }).toList();
  }

  Future<void> _loadProducts() async {
    try {
      final result = await ProductService.getMyProducts();

      if (!mounted) return;

      setState(() {
        _products
          ..clear()
          ..addAll(
            result.map(
              (item) => SellerProduct.fromJson(
                Map<String, dynamic>.from(item),
              ),
            ),
          );

        _isLoading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _loadError = error.toString();
      });
    }
  }

  Future<void> _openAddProduct() async {
    final result = await Navigator.of(context).push<SellerProduct>(
      MaterialPageRoute(
        builder: (_) => const AddSellerProductScreen(),
      ),
    );

    if (!mounted || result == null) return;

    setState(() {
      _products.insert(0, result);
      _selectedFilter = 'All';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.isDraft
              ? 'Product saved as a draft.'
              : 'Product added successfully!',
        ),
        backgroundColor: Colors.black87,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _editProduct(SellerProduct product) async {
    final result = await Navigator.of(context).push<SellerProduct>(
      MaterialPageRoute(
        builder: (_) => AddSellerProductScreen(product: product),
      ),
    );

    if (!mounted || result == null) return;

    setState(() {
      final index = _products.indexWhere((p) => p.id == result.id);

      if (index != -1) {
        _products[index] = result;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Product updated successfully.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _updateProductStock(SellerProduct product) async {
    final newStock = product.isOutOfStock ? 1 : 0;

    try {
      final updated = await ProductService.updateProduct(
        product.id,
        {
          'name': product.name,
          'description': product.description,
          'price': product.price,
          'category': product.category,
          'brand': product.brand,
          'size': product.size,
          'condition': product.condition,
          'stock': newStock,
          'image_urls': product.imageUrls,
          'is_draft': false,
        },
      );

      if (!mounted) return;

      setState(() {
        final index = _products.indexWhere((p) => p.id == product.id);

        if (index != -1) {
          _products[index] = SellerProduct.fromJson(updated);
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStock == 0
                ? 'Product marked as out of stock.'
                : 'Product restocked.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update stock: $error'),
        ),
      );
    }
  }

  void _showProductActions(SellerProduct product) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(26),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  product.name,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 18),
                ListTile(
                  leading: const Icon(
                    Icons.edit_outlined,
                    color: Colors.black,
                  ),
                  title: const Text(
                    'Edit product',
                    style: TextStyle(color: Colors.black),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _editProduct(product);
                  },
                ),
                ListTile(
                  leading: Icon(
                    product.isOutOfStock
                        ? Icons.inventory_2_outlined
                        : Icons.remove_shopping_cart_outlined,
                    color: Colors.black,
                  ),
                  title: Text(
                    product.isOutOfStock
                        ? 'Restock product'
                        : 'Mark as out of stock',
                    style: const TextStyle(color: Colors.black),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _updateProductStock(product);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.redAccent,
                  ),
                  title: const Text(
                    'Delete product',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _confirmDelete(product);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(SellerProduct product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFFF5F5F5),
          title: const Text(
            'Delete product?',
            style: TextStyle(color: Colors.black),
          ),
          content: Text(
            'Are you sure you want to delete "${product.name}"?',
            style: const TextStyle(color: Colors.black87),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.black),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await ProductService.deleteProduct(product.id);

      if (!mounted) return;

      setState(() {
        _products.removeWhere((p) => p.id == product.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product deleted successfully.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not delete product: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isLoading ? null : _openAddProduct,
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add product',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            overscroll: false,
          ),
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // SEARCH
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: const Color(0xFFDADADA),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.035),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: TextField(
                    onChanged: (value) {
                      setState(() => _searchQuery = value);
                    },
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 14,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search your products...',
                      hintStyle: TextStyle(
                        color: Colors.black.withValues(alpha: 0.4),
                        fontSize: 13,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Colors.black,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 17,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(
                          color: Colors.black,
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // FILTERS
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const ClampingScrollPhysics(),
                  child: Row(
                    children: [
                      'All',
                      'Active',
                      'Out of stock',
                      'Drafts',
                      'Sold out',
                    ].map((filter) {
                      final selected = _selectedFilter == filter;

                      return Padding(
                        padding: const EdgeInsets.only(right: 9),
                        child: ChoiceChip(
                          label: Text(filter),
                          selected: selected,
                          onSelected: (_) {
                            setState(() => _selectedFilter = filter);
                          },
                          backgroundColor: Colors.white,
                          selectedColor: Colors.black,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          labelPadding: const EdgeInsets.symmetric(
                            horizontal: 5,
                          ),
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.black,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                          side: BorderSide(
                            color: selected
                                ? Colors.black
                                : const Color(0xFFE2E2E2),
                          ),
                          showCheckmark: false,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 22),

                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Your listings',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${_filteredProducts.length} items',
                      style: TextStyle(
                        color: Colors.black.withValues(alpha: 0.55),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 15),

                if (_isLoading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(35),
                      child: CircularProgressIndicator(
                        color: Colors.black,
                      ),
                    ),
                  )
                else if (_loadError != null)
                  Center(
                    child: Column(
                      children: [
                        const Icon(
                          Icons.cloud_off_outlined,
                          color: Colors.black54,
                          size: 38,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Could not load your products.',
                          style: TextStyle(color: Colors.black),
                        ),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _isLoading = true;
                              _loadError = null;
                            });
                            _loadProducts();
                          },
                          child: const Text(
                            'Try again',
                            style: TextStyle(color: Colors.black),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (_filteredProducts.isEmpty)
                  _buildEmptyState()
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _filteredProducts.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 15),
                    itemBuilder: (context, index) {
                      final product = _filteredProducts[index];
                      return _productCard(product);
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _productCard(SellerProduct product) {
    final status = product.isDraft
        ? 'Draft'
        : product.isOutOfStock
            ? 'Out of stock'
            : 'Active';

    final statusColor = product.isDraft
        ? Colors.orange
        : product.isOutOfStock
            ? Colors.red
            : Colors.green;

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: 145,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 18,
              spreadRadius: 1,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            // PRODUCT IMAGE
            Padding(
              padding: const EdgeInsets.all(9),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: SizedBox(
                  width: 119,
                  height: double.infinity,
                  child: _productImage(product),
                ),
              ),
            ),

            // PRODUCT DETAILS
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(3, 12, 10, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            product.category.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.black.withValues(alpha: 0.55),
                              fontSize: 9,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _showProductActions(product),
                          child: const Icon(
                            Icons.more_horiz_rounded,
                            color: Colors.black,
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '₦${product.price.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Size: ${product.size}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.black.withValues(alpha: 0.6),
                              fontSize: 10,
                            ),
                          ),
                        ),
                        Text(
                          'Qty: ${product.stock}',
                          style: TextStyle(
                            color: Colors.black.withValues(alpha: 0.6),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          status,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _productImage(SellerProduct product) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 8,
          sigmaY: 8,
        ),
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.01),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.15),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 25,
                spreadRadius: 1,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.04),
                blurRadius: 10,
                spreadRadius: -2,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: product.images.isNotEmpty
              ? Image.file(
                  File(product.images.first.path),
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => _productImagePlaceholder(),
                )
              : product.imageUrls.isNotEmpty
                  ? Image.network(
                      ProductService.getImageUrl(
                        product.imageUrls.first,
                      ),
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => _productImagePlaceholder(),
                    )
                  : _productImagePlaceholder(),
        ),
      ),
    );
  }

  Widget _productImagePlaceholder() {
    return Container(
      color: Colors.white.withValues(alpha: 0.01),
      child: const Center(
        child: Icon(
          Icons.checkroom_rounded,
          color: Colors.black38,
          size: 45,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 34, 24, 34),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              color: Color(0xFFF3F3F3),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.checkroom_outlined,
              color: Colors.black54,
              size: 38,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            _searchQuery.isNotEmpty || _selectedFilter != 'All'
                ? 'No matching products'
                : 'Your collection starts here',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.black,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty || _selectedFilter != 'All'
                ? 'Try another search or choose a different filter.'
                : 'Give your pieces a new home. Add your first product to get started.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.black.withValues(alpha: 0.6),
              fontSize: 12,
              height: 1.5,
            ),
          ),
          if (_searchQuery.isEmpty && _selectedFilter == 'All') ...[
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _openAddProduct,
              style: FilledButton.styleFrom(
                backgroundColor: addProductGreen,
                foregroundColor: Colors.black,
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add your first product'),
            ),
          ],
        ],
      ),
    );
  }
}

class AddSellerProductScreen extends StatefulWidget {
  final SellerProduct? product;

  const AddSellerProductScreen({
    super.key,
    this.product,
  });

  @override
  State<AddSellerProductScreen> createState() => _AddSellerProductScreenState();
}

class _AddSellerProductScreenState extends State<AddSellerProductScreen> {
  static const Color deepGreen = Color(0xFFF5F5F5);
  static const Color cardGreen = Color(0xFFFFFFFF);
  static const Color accentGreen = Color(0xFF171717);
  static const Color softGreen = Color(0xFFF3F3F3);

  static const Color addProductGreen = Color(0xFFA8D98B);

  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _brandController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _stockController = TextEditingController(text: '1');

  final ImagePicker _imagePicker = ImagePicker();

  final List<XFile> _images = [];

  bool _isProcessingImages = false;
  bool _isBackgroundRemoverInitialized = false;
  Directory? _processedImagesDirectory;

  final List<String> _existingImageUrls = [];

  String? _category;
  String? _audience = 'Both';
  String? _size;
  String? _condition;

  bool _isSaving = false;

  bool get _isEditing => widget.product != null;

  static const List<String> _categories = [
    'Tops',
    'Trousers',
    'Dresses',
    'Skirts',
    'Jackets',
    'Shoes',
    'Bags',
    'Accessories',
    'Other',
  ];

  static const List<String> _audiences = [
    'Men',
    'Women',
    'Both',
  ];

  static const List<String> _sizes = [
    'XS',
    'S',
    'M',
    'L',
    'XL',
    'XXL',
    'UK 4',
    'UK 5',
    'UK 6',
    'UK 7',
    'UK 8',
    'UK 9',
    'UK 10',
    'One size',
  ];

  static const List<String> _conditions = [
    'Brand new',
    'Like new',
    'Good',
    'Fair',
  ];

  @override
  void initState() {
    super.initState();

    final product = widget.product;

    if (product != null) {
      _nameController.text = product.name;
      _priceController.text = product.price.toString();
      _brandController.text = product.brand;
      _descriptionController.text = product.description;
      _stockController.text = product.stock.toString();

      _category = product.category;
      _audience = product.audience;
      _size = product.size;
      _condition = product.condition;

      _existingImageUrls.addAll(product.imageUrls);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _brandController.dispose();
    _descriptionController.dispose();
    _stockController.dispose();
    if (_processedImagesDirectory != null) {
      unawaited(
        _processedImagesDirectory!.delete(recursive: true).catchError((_) {}),
      );
    }
    super.dispose();
  }

  Future<XFile> _processImage(XFile image) async {
    // Initialise the background-removal model once.
    if (!_isBackgroundRemoverInitialized) {
      await BackgroundRemover.instance.initializeOrt();
      _isBackgroundRemoverInitialized = true;
    }

    // Read the original image.
    final imageBytes = await image.readAsBytes();

    // Remove the background.
    final processedBytes =
        await BackgroundRemover.instance.removeBgBytes(imageBytes);

    // Create a temporary directory.
    _processedImagesDirectory ??=
        await Directory.systemTemp.createTemp('veloria_processed_');

    // Save the transparent PNG.
    final outputFile = File(
      '${_processedImagesDirectory!.path}/'
      '${DateTime.now().microsecondsSinceEpoch}.png',
    );

    await outputFile.writeAsBytes(processedBytes, flush: true);

    return XFile(outputFile.path);
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isProcessingImages) return;

    if (_images.length + _existingImageUrls.length >= 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You can upload a maximum of 10 images.'),
        ),
      );
      return;
    }

    setState(() => _isProcessingImages = true);

    try {
      List<XFile> selectedImages = [];

      if (source == ImageSource.gallery) {
        selectedImages = await _imagePicker.pickMultiImage();
      } else {
        final selectedImage = await _imagePicker.pickImage(
          source: source,
          imageQuality: 85,
        );

        if (selectedImage != null) {
          selectedImages = [selectedImage];
        }
      }

      if (!mounted || selectedImages.isEmpty) return;

      final remainingSlots = 10 - _images.length - _existingImageUrls.length;

      final imagesToAdd = selectedImages.take(remainingSlots).toList();

      setState(() {
        _images.addAll(imagesToAdd);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${imagesToAdd.length} image(s) selected successfully.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not select images: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessingImages = false);
      }
    }
  }

  void _showImageSourceOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 25),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Add product photos',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 18),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: Colors.black,
                  ),
                  title: const Text(
                    'Choose from gallery',
                    style: TextStyle(color: Colors.black),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt_outlined,
                    color: Colors.black,
                  ),
                  title: const Text(
                    'Take a photo',
                    style: TextStyle(color: Colors.black),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.camera);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _saveProduct({required bool isDraft}) async {
    if (_isSaving) return;

    if (_isProcessingImages) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please wait for image processing to finish.'),
        ),
      );
      return;
    }

    if (!isDraft && !_formKey.currentState!.validate()) {
      return;
    }

    if (!isDraft && _existingImageUrls.isEmpty && _images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one product photo.'),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _isProcessingImages = true;
    });

    try {
      // Remove backgrounds only when saving or publishing.
      final processedImages = <XFile>[];

      for (final image in _images) {
        final processedImage = await _processImage(image);
        processedImages.add(processedImage);
      }

      // Upload the processed images to Render.
      final uploadedImages =
          await ProductService.uploadProductImages(processedImages);

      final productData = <String, dynamic>{
        'name': _nameController.text.trim(),
        'price': double.tryParse(_priceController.text.trim()) ?? 0,
        'brand': _brandController.text.trim(),
        'description': _descriptionController.text.trim(),
        'stock': int.tryParse(_stockController.text.trim()) ?? 0,
        'category': _category ?? '',
        'audience': _audience ?? 'Both',
        'size': _size ?? '',
        'condition': _condition ?? '',
        'image_urls': [
          ..._existingImageUrls,
          ...uploadedImages,
        ],
        'is_draft': isDraft,
      };

      debugPrint('PRODUCT DATA: $productData');
      debugPrint('UPLOADED IMAGES: $uploadedImages');
      debugPrint('EXISTING IMAGES: $_existingImageUrls');

      final savedProduct = _isEditing
          ? await ProductService.updateProduct(
              widget.product!.id,
              productData,
            )
          : await ProductService.addProduct(productData);

      if (!mounted) return;

      final product = SellerProduct.fromJson(savedProduct);

      Navigator.pop(context, product);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isDraft
                ? 'Product saved as draft.'
                : _isEditing
                    ? 'Product updated successfully.'
                    : 'Product published successfully.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save product: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _isProcessingImages = false;
        });
      }
    }
  }

  String? _requiredText(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }
    return null;
  }

  InputDecoration _inputDecoration({
    required String hint,
    String? label,
    Widget? prefixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: const TextStyle(
        color: Colors.black38,
        fontSize: 13,
      ),
      labelStyle: const TextStyle(
        color: Colors.black54,
        fontSize: 13,
      ),
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: const Color(0xFFF8F8F8),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 16,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFFE5E5E5),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Colors.black,
          width: 1.2,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Colors.redAccent,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Colors.redAccent,
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.black,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildImagePreview() {
    final totalImages = _existingImageUrls.length + _images.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Product photos',
          subtitle: 'Add up to 10 clear photos of your item.',
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: totalImages < 10 ? totalImages + 1 : totalImages,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.85,
          ),
          itemBuilder: (context, index) {
            if (index == totalImages && totalImages < 10) {
              return InkWell(
                onTap: _showImageSourceOptions,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F8F8),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFDCDCDC),
                    ),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_photo_alternate_outlined,
                        color: Colors.black54,
                        size: 27,
                      ),
                      SizedBox(height: 7),
                      Text(
                        'Add photo',
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            final isExisting = index < _existingImageUrls.length;

            return Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFE5E5E5),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: isExisting
                          ? Image.network(
                              ProductService.getImageUrl(
                                _existingImageUrls[index],
                              ),
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.broken_image_outlined,
                                color: Colors.black38,
                              ),
                            )
                          : Image.file(
                              File(
                                _images[index - _existingImageUrls.length].path,
                              ),
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.broken_image_outlined,
                                color: Colors.black38,
                              ),
                            ),
                    ),
                  ),
                ),
                Positioned(
                  top: 5,
                  right: 5,
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        if (isExisting) {
                          _existingImageUrls.removeAt(index);
                        } else {
                          _images.removeAt(
                            index - _existingImageUrls.length,
                          );
                        }
                      });
                    },
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: Colors.black,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 15,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.black,
            size: 19,
          ),
        ),
        title: Text(
          _isEditing ? 'Edit product' : 'Add product',
          style: const TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: false,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 35),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildImagePreview(),
              const SizedBox(height: 28),
              _sectionTitle('Product information'),
              TextFormField(
                controller: _nameController,
                style: const TextStyle(color: Colors.black),
                validator: _requiredText,
                decoration: _inputDecoration(
                  label: 'Product name',
                  hint: 'e.g. Classic white shirt',
                ),
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _brandController,
                style: const TextStyle(color: Colors.black),
                decoration: _inputDecoration(
                  label: 'Brand',
                  hint: 'Enter brand name (optional)',
                ),
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _descriptionController,
                style: const TextStyle(color: Colors.black),
                maxLines: 4,
                validator: _requiredText,
                decoration: _inputDecoration(
                  label: 'Description',
                  hint: 'Describe your product...',
                ),
              ),
              const SizedBox(height: 26),
              _sectionTitle('Category and sizing'),
              DropdownButtonFormField<String>(
                value: _category,
                dropdownColor: Colors.white,
                style: const TextStyle(color: Colors.black),
                decoration: _inputDecoration(
                  label: 'Category',
                  hint: 'Select a category',
                ),
                items: _categories.map((category) {
                  return DropdownMenuItem(
                    value: category,
                    child: Text(
                      category,
                      style: const TextStyle(color: Colors.black),
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() => _category = value);
                },
                validator: (value) =>
                    value == null ? 'Please select a category' : null,
              ),
              const SizedBox(height: 15),
              DropdownButtonFormField<String>(
                value: _audience,
                dropdownColor: Colors.white,
                style: const TextStyle(color: Colors.black),
                decoration: _inputDecoration(
                  label: 'Audience',
                  hint: 'Select audience',
                ),
                items: _audiences.map((audience) {
                  return DropdownMenuItem(
                    value: audience,
                    child: Text(
                      audience,
                      style: const TextStyle(color: Colors.black),
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() => _audience = value);
                },
              ),
              const SizedBox(height: 15),
              DropdownButtonFormField<String>(
                value: _size,
                dropdownColor: Colors.white,
                style: const TextStyle(color: Colors.black),
                decoration: _inputDecoration(
                  label: 'Size',
                  hint: 'Select size',
                ),
                items: _sizes.map((size) {
                  return DropdownMenuItem(
                    value: size,
                    child: Text(
                      size,
                      style: const TextStyle(color: Colors.black),
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() => _size = value);
                },
                validator: (value) =>
                    value == null ? 'Please select a size' : null,
              ),
              const SizedBox(height: 15),
              DropdownButtonFormField<String>(
                value: _condition,
                dropdownColor: Colors.white,
                style: const TextStyle(color: Colors.black),
                decoration: _inputDecoration(
                  label: 'Condition',
                  hint: 'Select condition',
                ),
                items: _conditions.map((condition) {
                  return DropdownMenuItem(
                    value: condition,
                    child: Text(
                      condition,
                      style: const TextStyle(color: Colors.black),
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() => _condition = value);
                },
                validator: (value) =>
                    value == null ? 'Please select the condition' : null,
              ),
              const SizedBox(height: 26),
              _sectionTitle('Pricing and inventory'),
              TextFormField(
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(color: Colors.black),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a price';
                  }
                  final price = double.tryParse(value.trim());
                  if (price == null || price <= 0) {
                    return 'Enter a valid price';
                  }
                  return null;
                },
                decoration: _inputDecoration(
                  label: 'Price (₦)',
                  hint: 'Enter product price',
                  prefixIcon: const Icon(
                    Icons.payments_outlined,
                    color: Colors.black54,
                  ),
                ),
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _stockController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.black),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter available stock';
                  }
                  final stock = int.tryParse(value.trim());
                  if (stock == null || stock < 0) {
                    return 'Enter a valid stock quantity';
                  }
                  return null;
                },
                decoration: _inputDecoration(
                  label: 'Available quantity',
                  hint: 'Enter quantity',
                  prefixIcon: const Icon(
                    Icons.inventory_2_outlined,
                    color: Colors.black54,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed:
                      _isSaving ? null : () => _saveProduct(isDraft: false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.black38,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 21,
                          height: 21,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _isEditing ? 'Update product' : 'Publish product',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed:
                      _isSaving ? null : () => _saveProduct(isDraft: true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.black,
                    side: const BorderSide(
                      color: Colors.black,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text(
                    'Save as draft',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
