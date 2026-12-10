import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'buyer_product_screen.dart';
import '../../data/models/shop_product.dart';
import '../../data/services/product_service.dart';

class BuyerSearchScreen extends StatefulWidget {
  final ValueChanged<String>? onOpenCategory;

  const BuyerSearchScreen({
    super.key,
    this.onOpenCategory,
  });

  @override
  State<BuyerSearchScreen> createState() => _BuyerSearchScreenState();
}

class _BuyerSearchScreenState extends State<BuyerSearchScreen> {
  int _selectedFilterIndex = 0;

  final TextEditingController _searchController = TextEditingController();

  final List<String> _filters = ['Men', 'Both', 'Women'];

  final List<String> _categories = [
    'Tops',
    'Trousers',
    'Dress',
    'Skirts',
    'Jackets',
    'Shoes',
    'Bag',
    'Accessories',
    'Others',
  ];

  List<ShopProduct> _products = [];

  bool _isLoadingProducts = true;
  String? _productError;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    try {
      final products = await ProductService.getAllProducts();

      if (!mounted) return;

      setState(() {
        _products = products;
        _isLoadingProducts = false;
        _productError = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingProducts = false;
        _productError = e.toString();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ShopProduct> get _filteredProducts {
    final query = _searchController.text.trim().toLowerCase();
    final selectedGender = _filters[_selectedFilterIndex];

    return _products.where((product) {
      final audience = product.audience.toLowerCase();

      final matchesGender = selectedGender == 'Both' ||
          audience == selectedGender.toLowerCase() ||
          audience == 'both';

      final searchableText = [
        product.name,
        product.category,
        product.brand,
        product.description,
        product.size,
      ].join(' ').toLowerCase();

      final matchesSearch = query.isEmpty || searchableText.contains(query);

      return matchesGender && matchesSearch && product.stock > 0;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bg = isDark ? const Color(0xFF121212) : const Color(0xFFF4F4F6);

    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;

    final textColor = isDark ? Colors.white : const Color(0xFF111111);

    final subtitleColor = isDark ? Colors.white60 : Colors.black54;

    final searchBg = isDark ? const Color(0xFF2A2A2A) : Colors.transparent;

    final products = _filteredProducts;

    final Map<String, List<ShopProduct>> categoryProducts = {};

    for (final category in _categories) {
      final matchingProducts = products
          .where((product) =>
              product.category.toLowerCase() == category.toLowerCase())
          .toList();

      if (matchingProducts.isNotEmpty) {
        categoryProducts[category] = matchingProducts;
      }
    }

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // SEARCH HEADING
              Center(
                child: Text(
                  'Search',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'serif',
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // SEARCH INPUT
              Container(
                height: 58,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: searchBg,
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
                        onChanged: (_) => setState(() {}),
                        style: TextStyle(
                          color: textColor,
                          fontSize: 15,
                        ),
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
                          setState(() {});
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

              const SizedBox(height: 20),

              // GENDER FILTERS
              SizedBox(
                height: 48,
                child: Row(
                  children: List.generate(_filters.length, (index) {
                    final isSelected = _selectedFilterIndex == index;

                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: index == 2 ? 0 : 12,
                        ),
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedFilterIndex = index;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              color: isSelected ? textColor : cardBg,
                              borderRadius: BorderRadius.circular(28),
                            ),
                            child: Center(
                              child: Text(
                                _filters[index],
                                style: TextStyle(
                                  color: isSelected ? bg : textColor,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),

              const SizedBox(height: 22),

              // PRODUCT CATEGORIES
              if (_isLoadingProducts)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(35),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_productError != null)
                Center(
                  child: Column(
                    children: [
                      Text(
                        'Could not load products.',
                        style: TextStyle(color: textColor),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: _loadProducts,
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                )
              else if (categoryProducts.isEmpty)
                _buildEmptyState(
                  textColor: textColor,
                  subtitleColor: subtitleColor,
                  selectedGender: _filters[_selectedFilterIndex],
                )
              else
                ...categoryProducts.entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _AnimatedProductCard(
                      key: ValueKey(entry.key),
                      category: entry.key,
                      products: entry.value,
                      cardBg: cardBg,
                      textColor: textColor,
                      subtitleColor: subtitleColor,
                      isDark: isDark,
                      onOpenCategory: widget.onOpenCategory,
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required Color textColor,
    required Color subtitleColor,
    required String selectedGender,
  }) {
    final message = _searchController.text.trim().isEmpty
        ? 'No products available here yet.'
        : 'No $selectedGender products found matching your search.';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 70),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 55,
              color: subtitleColor,
            ),
            const SizedBox(height: 16),
            Text(
              'No Results Found',
              style: TextStyle(
                color: textColor,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: subtitleColor,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ANIMATED PRODUCT CARD

class _AnimatedProductCard extends StatefulWidget {
  final ValueChanged<String>? onOpenCategory;
  const _AnimatedProductCard({
    super.key,
    required this.category,
    required this.products,
    required this.cardBg,
    required this.textColor,
    required this.subtitleColor,
    required this.isDark,
    this.onOpenCategory,
  });

  final String category;
  final List<ShopProduct> products;
  final Color cardBg;
  final Color textColor;
  final Color subtitleColor;
  final bool isDark;

  @override
  State<_AnimatedProductCard> createState() => _AnimatedProductCardState();
}

class _AnimatedProductCardState extends State<_AnimatedProductCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  int _currentProductIndex = 0;
  bool _isFavourite = false;

  ShopProduct get _currentProduct => widget.products[_currentProductIndex];

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    if (widget.products.length > 1) {
      _controller.addStatusListener(_handleAnimationStatus);
      _controller.forward();
    }
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      if (!mounted || widget.products.length <= 1) return;

      setState(() {
        _currentProductIndex =
            (_currentProductIndex + 1) % widget.products.length;
      });

      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleAnimationStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final product = _currentProduct;
    final image = product.image;

    final glassBorder = widget.isDark
        ? Colors.white.withValues(alpha: 0.25)
        : Colors.black.withValues(alpha: 0.16);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: glassBorder,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: widget.isDark ? 0.18 : 0.06,
            ),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // IMAGE SECTION
          SizedBox(
            width: 120,
            height: 120,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: widget.cardBg,
                borderRadius: BorderRadius.circular(23),
                border: Border.all(
                  color: glassBorder,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: widget.isDark ? 0.25 : 0.10,
                    ),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(19),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Container(
                        color: widget.cardBg,
                      ),
                    ),
                    Positioned.fill(
                      child: image.isEmpty
                          ? Container(
                              color: widget.cardBg,
                              child: const Icon(
                                Icons.image_not_supported_outlined,
                                size: 35,
                                color: Colors.grey,
                              ),
                            )
                          : AnimatedSwitcher(
                              duration: const Duration(milliseconds: 400),
                              child: Image.network(
                                ProductService.getImageUrl(image),
                                key: ValueKey(product.id),
                                fit: BoxFit.contain,
                                width: 120,
                                height: 120,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    color: widget.cardBg,
                                    child: const Icon(
                                      Icons.image_not_supported_outlined,
                                      size: 35,
                                      color: Colors.grey,
                                    ),
                                  );
                                },
                              ),
                            ),
                    ),

                    // TRANSPARENT FAVOURITE BUTTON
                    Positioned(
                      top: 7,
                      right: 7,
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _isFavourite = !_isFavourite;
                          });
                        },
                        child: ClipOval(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(
                              sigmaX: 12,
                              sigmaY: 12,
                            ),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.transparent,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(
                                    alpha: 0.35,
                                  ),
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                _isFavourite
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: 19,
                                color: _isFavourite ? Colors.red : Colors.white,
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
          ),

          const SizedBox(width: 16),

          // CATEGORY AND PRODUCT DETAILS
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: widget.textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: widget.subtitleColor,
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  'Size: ${product.size}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: widget.subtitleColor,
                    fontSize: 11,
                  ),
                ),

                const SizedBox(height: 12),

                // EXACTLY THREE ANIMATED PROGRESS LINES
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final totalProgress = widget.products.length > 1
                        ? (_currentProductIndex + _controller.value) /
                            widget.products.length
                        : 0.0;

                    return Row(
                      children: List.generate(3, (index) {
                        final progress = (totalProgress * 3 - index)
                            .clamp(0.0, 1.0)
                            .toDouble();

                        return Expanded(
                          child: Container(
                            height: 4,
                            margin: EdgeInsets.only(
                              right: index == 2 ? 0 : 6,
                            ),
                            decoration: BoxDecoration(
                              color: widget.textColor.withValues(
                                alpha: 0.15,
                              ),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: progress,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: widget.textColor,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    );
                  },
                ),

                const SizedBox(height: 14),

                // SHOP NOW BUTTON
                GestureDetector(
                  onTap: () {
                    if (widget.onOpenCategory != null) {
                      widget.onOpenCategory!(widget.category);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => BuyerProductScreen(
                            category: widget.category,
                          ),
                        ),
                      );
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: const Color(0xFFBDB9B9),
                        width: 1,
                      ),
                    ),
                    child: const Center(
                      child: Text(
                        'Shop Now',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
