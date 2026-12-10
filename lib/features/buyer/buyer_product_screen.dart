import 'dart:ui';

import 'package:flutter/material.dart';
import 'buyer_product_view_screen.dart';
import '../../data/models/shop_product.dart';
import '../../data/services/product_service.dart';

class BuyerProductScreen extends StatefulWidget {
  final String? category;

  const BuyerProductScreen({
    super.key,
    this.category,
  });

  @override
  State<BuyerProductScreen> createState() => _BuyerProductScreenState();
}

class _BuyerProductScreenState extends State<BuyerProductScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _thumbnailScrollController = ScrollController();

  List<ShopProduct> _products = [];
  ShopProduct? _selectedProduct;

  bool _isLoading = true;
  String? _errorMessage;

  final Set<String> _favorites = {};

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _thumbnailScrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant BuyerProductScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.category != widget.category) {
      _searchController.clear();
      _updateSelectedProduct();
    }
  }

  // LOAD PRODUCTS

  Future<void> _loadProducts() async {
    try {
      final products = await ProductService.getAllProducts();

      if (!mounted) return;

      setState(() {
        _products = products.where((product) => product.stock > 0).toList();
        _isLoading = false;
        _errorMessage = null;
        _updateSelectedProduct();
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Could not load products. Please try again.';
      });
    }
  }

  // CATEGORY FILTER

  List<ShopProduct> get _categoryProducts {
    if (widget.category == null || widget.category!.trim().isEmpty) {
      return _products;
    }

    final selectedCategory = widget.category!.trim().toLowerCase();

    return _products.where((product) {
      return product.category.trim().toLowerCase() == selectedCategory;
    }).toList();
  }

  // SEARCH FILTER

  List<ShopProduct> get _visibleProducts {
    final categoryProducts = _categoryProducts;
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) return categoryProducts;

    return categoryProducts.where((product) {
      return product.name.toLowerCase().contains(query) ||
          product.brand.toLowerCase().contains(query) ||
          product.description.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query) ||
          product.size.toLowerCase().contains(query);
    }).toList();
  }

  // UPDATE SELECTED PRODUCT

  void _updateSelectedProduct() {
    final visibleProducts = _visibleProducts;

    if (visibleProducts.isEmpty) {
      _selectedProduct = null;
      return;
    }

    if (_selectedProduct == null ||
        !visibleProducts.any(
          (product) => product.id == _selectedProduct!.id,
        )) {
      _selectedProduct = visibleProducts.first;
    }
  }

  void _searchProducts(String value) {
    setState(() {
      _updateSelectedProduct();
    });
  }

  // SELECT PRODUCT

  void _selectProduct(ShopProduct product, int index) {
    setState(() {
      _selectedProduct = product;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_thumbnailScrollController.hasClients) return;

      const double itemWidth = 90;

      final double targetOffset = index * itemWidth;
      final double maxScroll =
          _thumbnailScrollController.position.maxScrollExtent;

      final double finalOffset = targetOffset.clamp(0.0, maxScroll).toDouble();

      _thumbnailScrollController.animateTo(
        finalOffset,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  // FAVOURITES

  void _toggleFavorite(ShopProduct product) {
    setState(() {
      if (_favorites.contains(product.id)) {
        _favorites.remove(product.id);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Removed from favorites'),
            duration: Duration(seconds: 1),
          ),
        );
      } else {
        _favorites.add(product.id);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Added to favorites'),
            duration: Duration(seconds: 1),
          ),
        );
      }
    });
  }

  // PRICE FORMAT

  String _formatPrice(double price) {
    return '₦${price.toStringAsFixed(2).replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+\.)'),
          (match) => '${match[1]},',
        )}';
  }

  // FROSTED GLASS

  Widget _frostedGlass({
    required Widget child,
    required bool isDark,
    required double radius,
    EdgeInsetsGeometry padding = EdgeInsets.zero,
    bool strong = false,
  }) {
    if (isDark) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 15,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: 12,
              sigmaY: 12,
            ),
            child: Container(
              padding: padding,
              color: Colors.transparent,
              child: child,
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.95),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.65),
            blurRadius: 10,
            offset: const Offset(-2, -2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 28,
            sigmaY: 28,
          ),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: strong ? 0.78 : 0.68),
                  const Color(0xFFE1E3E8)
                      .withValues(alpha: strong ? 0.58 : 0.48),
                  Colors.white.withValues(alpha: 0.38),
                ],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  // MAIN BUILD

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bg = isDark ? const Color(0xFF121212) : const Color(0xFFF4F4F6);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: _isLoading
            ? Center(
                child: CircularProgressIndicator(
                  color: isDark ? Colors.white : Colors.black,
                ),
              )
            : _errorMessage != null
                ? _buildErrorState()
                : _buildProductContent(),
      ),
    );
  }

  // PRODUCT CONTENT

  Widget _buildProductContent() {
    final visibleProducts = _visibleProducts;

    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: visibleProducts.isEmpty
              ? _buildEmptyState()
              : _buildSelectedProduct(visibleProducts),
        ),
      ],
    );
  }

  // HEADER

  Widget _buildHeader() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final textColor = isDark ? Colors.white : const Color(0xFF111111);
    final subtitleColor = isDark ? Colors.white60 : Colors.black54;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 15, 20, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              'Products',
              style: TextStyle(
                color: textColor,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          const SizedBox(height: 24),

          // SEARCH INPUT

          Container(
            height: 58,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: textColor.withValues(alpha: 0.15),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.search_rounded,
                  color: subtitleColor,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: _searchProducts,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 15,
                    ),
                    cursorColor: textColor,
                    decoration: InputDecoration(
                      hintText: 'Your Best Clothes',
                      hintStyle: TextStyle(
                        color: subtitleColor,
                        fontSize: 15,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
                if (_searchController.text.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _searchController.clear();
                      _searchProducts('');
                    },
                    child: Icon(
                      Icons.close_rounded,
                      color: subtitleColor,
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white12 : Colors.grey.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.mic_none_rounded,
                      color: textColor,
                      size: 18,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // SELECTED PRODUCT

  Widget _buildSelectedProduct(List<ShopProduct> visibleProducts) {
    final product = _selectedProduct!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final productTextColor = isDark ? Colors.white : Colors.black;
    final priceTextColor = isDark ? Colors.white70 : Colors.black54;

    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;

    final glassBorder = isDark
        ? Colors.white.withValues(alpha: 0.25)
        : Colors.black.withValues(alpha: 0.16);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 5, 20, 30),
      child: Column(
        children: [
          // PRODUCT TAG

          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: isDark ? Colors.transparent : Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: glassBorder,
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: isDark ? 0.12 : 0.06,
                    ),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: isDark ? Colors.white60 : Colors.black54,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '${product.name} by ${product.brand}',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: productTextColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: isDark ? Colors.white60 : Colors.black54,
                    size: 17,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // MAIN PRODUCT IMAGE CONTAINER

          Container(
            width: double.infinity,
            height: 310,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: glassBorder,
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: isDark ? 0.25 : 0.10,
                  ),
                  blurRadius: 20,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: Container(color: cardBg),
                  ),

                  if (product.image.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Image.network(
                        ProductService.getImageUrl(product.image),
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Icon(
                            Icons.image_not_supported_outlined,
                            color: isDark ? Colors.white54 : Colors.black38,
                            size: 45,
                          );
                        },
                      ),
                    )
                  else
                    Icon(
                      Icons.image_outlined,
                      color: isDark ? Colors.white54 : Colors.black38,
                      size: 45,
                    ),

                  // FAVOURITE BUTTON

                  Positioned(
                    top: 10,
                    right: 10,
                    child: GestureDetector(
                      onTap: () => _toggleFavorite(product),
                      child: ClipOval(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(
                            sigmaX: 12,
                            sigmaY: 12,
                          ),
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                                width: 1,
                              ),
                            ),
                            child: Icon(
                              _favorites.contains(product.id)
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: _favorites.contains(product.id)
                                  ? Colors.red
                                  : (isDark ? Colors.white : Colors.black),
                              size: 21,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 17),

          // PRODUCT NAME

          Text(
            product.name,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: productTextColor,
              fontSize: 19,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 6),

          // PRODUCT PRICE

          Text(
            _formatPrice(product.price),
            style: TextStyle(
              color: priceTextColor,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 19),

          // ACTION BUTTONS

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _glassActionButton(
                label: 'Try On',
                icon: Icons.auto_awesome_rounded,
                isDark: isDark,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Virtual try-on is coming soon!'),
                    ),
                  );
                },
              ),
              const SizedBox(width: 12),
              _glassActionButton(
                label: 'Shop Now',
                icon: Icons.shopping_bag_outlined,
                isDark: isDark,
                isPrimary: true,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => BuyerProductViewScreen(
                        product: product,
                        relatedProducts: visibleProducts,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),

          const SizedBox(height: 25),

          // PRODUCT THUMBNAILS

          LayoutBuilder(
            builder: (context, constraints) {
              const double itemWidth = 90;

              final double sidePadding =
                  ((constraints.maxWidth - itemWidth) / 2)
                      .clamp(0.0, double.infinity)
                      .toDouble();

              return SizedBox(
                height: 112,
                child: ListView.builder(
                  controller: _thumbnailScrollController,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                    horizontal: sidePadding,
                  ),
                  itemCount: visibleProducts.length,
                  itemBuilder: (context, index) {
                    final item = visibleProducts[index];
                    final isSelected = item.id == product.id;
                    final double circleSize = isSelected ? 92 : 65;

                    return GestureDetector(
                      onTap: () => _selectProduct(item, index),
                      child: SizedBox(
                        width: itemWidth,
                        child: Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeInOutCubic,
                            width: circleSize,
                            height: circleSize,
                            decoration: BoxDecoration(
                              color: cardBg,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? (isDark
                                        ? Colors.white.withValues(alpha: 0.75)
                                        : Colors.black.withValues(alpha: 0.65))
                                    : glassBorder,
                                width: isSelected ? 2 : 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: isDark ? 0.25 : 0.10,
                                  ),
                                  blurRadius: isSelected ? 17 : 12,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Container(
                                color: cardBg,
                                padding: const EdgeInsets.all(8),
                                child: item.image.isNotEmpty
                                    ? Image.network(
                                        ProductService.getImageUrl(
                                          item.image,
                                        ),
                                        width: double.infinity,
                                        height: double.infinity,
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) {
                                          return Icon(
                                            Icons.image_outlined,
                                            color: isDark
                                                ? Colors.white54
                                                : Colors.black38,
                                          );
                                        },
                                      )
                                    : Icon(
                                        Icons.image_outlined,
                                        color: isDark
                                            ? Colors.white54
                                            : Colors.black38,
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ACTION BUTTONS

  Widget _glassActionButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    required bool isDark,
    bool isPrimary = false,
  }) {
    final buttonContent = SizedBox(
      width: 125,
      height: 43,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: isDark
                ? Colors.white
                : (isPrimary ? Colors.white : Colors.black),
            size: 16,
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              color: isDark
                  ? Colors.white
                  : (isPrimary ? Colors.white : Colors.black),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );

    return GestureDetector(
      onTap: onTap,
      child: isDark
          ? Container(
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 12,
                    sigmaY: 12,
                  ),
                  child: buttonContent,
                ),
              ),
            )
          : Container(
              width: 125,
              height: 43,
              decoration: BoxDecoration(
                color: isPrimary ? Colors.black : Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: isPrimary ? Colors.black : Colors.grey.shade500,
                  width: 1.1,
                ),
              ),
              child: buttonContent,
            ),
    );
  }

  // EMPTY STATE

  Widget _buildEmptyState() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.shopping_bag_outlined,
              size: 55,
              color: isDark ? Colors.white54 : Colors.black38,
            ),
            const SizedBox(height: 15),
            Text(
              _searchController.text.isNotEmpty
                  ? 'No matching products found'
                  : 'No products available in this category yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ERROR STATE

  Widget _buildErrorState() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 45,
            color: Colors.red,
          ),
          const SizedBox(height: 12),
          Text(
            _errorMessage ?? 'Something went wrong.',
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 15),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _isLoading = true;
                _errorMessage = null;
              });

              _loadProducts();
            },
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
}
