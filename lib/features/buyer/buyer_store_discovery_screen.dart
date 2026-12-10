import 'dart:ui';

import 'package:flutter/material.dart';

import '../../data/models/shop_product.dart';
import '../../data/services/product_service.dart';
import '../../data/services/cart_service.dart';
import 'buyer_home_screen.dart';
import 'buyer_product_view_screen.dart';

class BuyerStoreDiscoveryScreen extends StatefulWidget {
  const BuyerStoreDiscoveryScreen({super.key});

  @override
  State<BuyerStoreDiscoveryScreen> createState() =>
      _BuyerStoreDiscoveryScreenState();
}

class _BuyerStoreDiscoveryScreenState extends State<BuyerStoreDiscoveryScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  String? _selectedSellerId;

  final TextEditingController _searchController = TextEditingController();

  final Map<String, Store> _stores = {};
  final Map<String, List<ShopProduct>> _storeProducts = {};

  final Set<String> _favouriteIds = {};

  @override
  void initState() {
    super.initState();
    _loadStores();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // =======================================================
  // LOAD SELLERS AND THEIR PRODUCTS
  // =======================================================

  Future<void> _loadStores() async {
    try {
      final products = await ProductService.getAllProducts();

      final Map<String, Store> stores = {};
      final Map<String, List<ShopProduct>> storeProducts = {};

      for (final product in products) {
        final sellerId = product.sellerUid;

        if (sellerId.isEmpty) continue;

        final storeName = product.storeName.isNotEmpty
            ? product.storeName
            : product.sellerName.isNotEmpty
                ? product.sellerName
                : 'Fashion Store';

        stores.putIfAbsent(
          sellerId,
          () => Store(
            name: storeName,
            image: product.sellerImage.isNotEmpty
                ? ProductService.getImageUrl(product.sellerImage)
                : '',
          ),
        );

        storeProducts.putIfAbsent(sellerId, () => []);
        storeProducts[sellerId]!.add(product);
      }

      if (!mounted) return;

      setState(() {
        _stores
          ..clear()
          ..addAll(stores);

        _storeProducts
          ..clear()
          ..addAll(storeProducts);

        _selectedSellerId = null;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Unable to load stores. Please try again.';
        _isLoading = false;
      });
    }
  }

  // =======================================================
  // SEARCH SELLERS
  // =======================================================

  List<MapEntry<String, Store>> get _filteredStores {
    final query = _searchController.text.trim().toLowerCase();

    return _stores.entries.where((entry) {
      return entry.value.name.toLowerCase().contains(query);
    }).toList();
  }

  // =======================================================
  // SEARCH PRODUCTS INSIDE SELECTED STORE
  // =======================================================

  List<ShopProduct> get _filteredSelectedProducts {
    if (_selectedSellerId == null) return [];

    final products = _storeProducts[_selectedSellerId] ?? [];

    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) return products;

    return products.where((product) {
      final searchableText = [
        product.name,
        product.category,
        product.brand,
        product.description,
        product.size,
      ].join(' ').toLowerCase();

      return searchableText.contains(query);
    }).toList();
  }

  // =======================================================
  // OPEN PRODUCT
  // =======================================================

  void _openProduct(ShopProduct product) {
    final relatedProducts = _storeProducts[_selectedSellerId] ?? [];

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BuyerProductViewScreen(
          product: product,
          relatedProducts:
              relatedProducts.where((item) => item.id != product.id).toList(),
        ),
      ),
    );
  }

  // =======================================================
  // FAVOURITES
  // =======================================================

  void _toggleFavourite(ShopProduct product) {
    setState(() {
      if (_favouriteIds.contains(product.id)) {
        _favouriteIds.remove(product.id);
      } else {
        _favouriteIds.add(product.id);
      }
    });
  }

  // =======================================================
  // ADD TO CART
  // =======================================================

  Future<void> _addToCart(ShopProduct product) async {
    try {
      await CartService.addToCart(
        productId: product.id,
        quantity: 1,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Product successfully added to your cart!',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst(
                  'Exception: ',
                  '',
                ),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // =======================================================
  // RETURN TO ALL STORES
  // =======================================================

  void _showAllStores() {
    setState(() {
      _selectedSellerId = null;
      _searchController.clear();
    });
  }

  // =======================================================
  // MAIN STORE PAGE
  // =======================================================

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bg = isDark ? const Color(0xFF121212) : const Color(0xFFF4F4F6);

    final cardBg =
        isDark ? const Color(0xFF1E1E1E) : Colors.white.withValues(alpha: 0.78);

    final textColor = isDark ? Colors.white : const Color(0xFF171717);

    final subtitleColor = isDark ? Colors.white60 : Colors.black54;

    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.20)
        : Colors.black.withValues(alpha: 0.10);

    final selectedStore =
        _selectedSellerId == null ? null : _stores[_selectedSellerId];

    final stores = _filteredStores;

    final selectedProducts = _filteredSelectedProducts;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            // =================================================
            // STORE HEADING
            // =================================================

            SizedBox(
              height: 65,
              child: Center(
                child: Text(
                  'Store',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 25,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'serif',
                  ),
                ),
              ),
            ),

            // =================================================
            // SEARCH BAR
            // =================================================

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 5, 20, 18),
              child: Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: borderColor,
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
                    const SizedBox(width: 11),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) {
                          setState(() {});
                        },
                        style: TextStyle(
                          color: textColor,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: _selectedSellerId == null
                              ? 'Search stores...'
                              : 'Search products in this store...',
                          hintStyle: TextStyle(
                            color: subtitleColor,
                            fontSize: 13,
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
                          size: 20,
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // =================================================
            // STORE CONTENT
            // =================================================

            Expanded(
              child: _isLoading
                  ? Center(
                      child: CircularProgressIndicator(
                        color: textColor,
                      ),
                    )
                  : _errorMessage != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _errorMessage!,
                                style: TextStyle(
                                  color: textColor,
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    _isLoading = true;
                                    _errorMessage = null;
                                  });

                                  _loadStores();
                                },
                                child: Text(
                                  'Try again',
                                  style: TextStyle(
                                    color: textColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : _stores.isEmpty
                          ? Center(
                              child: Text(
                                'No stores available yet.',
                                style: TextStyle(
                                  color: subtitleColor,
                                ),
                              ),
                            )
                          : SingleChildScrollView(
                              physics: const ClampingScrollPhysics(),
                              padding: const EdgeInsets.only(
                                bottom: 30,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // =================================
                                  // SELLER PROFILES
                                  // =================================

                                  if (_selectedSellerId == null) ...[
                                    if (stores.isEmpty)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 55,
                                        ),
                                        child: Center(
                                          child: Column(
                                            children: [
                                              Icon(
                                                Icons.storefront_outlined,
                                                size: 45,
                                                color: subtitleColor,
                                              ),
                                              const SizedBox(height: 12),
                                              Text(
                                                'No stores found.',
                                                style: TextStyle(
                                                  color: textColor,
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              const SizedBox(height: 5),
                                              Text(
                                                'Try another store name.',
                                                style: TextStyle(
                                                  color: subtitleColor,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                    else
                                      SizedBox(
                                        height: 115,
                                        child: ListView(
                                          scrollDirection: Axis.horizontal,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 20,
                                          ),
                                          children: stores.map((entry) {
                                            final sellerId = entry.key;
                                            final store = entry.value;

                                            return GestureDetector(
                                              onTap: () {
                                                setState(() {
                                                  _selectedSellerId = sellerId;

                                                  _searchController.clear();
                                                });
                                              },
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                  right: 22,
                                                ),
                                                child: Column(
                                                  children: [
                                                    Container(
                                                      width: 76,
                                                      height: 76,
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        color: cardBg,
                                                        border: Border.all(
                                                          color: borderColor,
                                                          width: 1.5,
                                                        ),
                                                      ),
                                                      child: ClipOval(
                                                        child: store.image
                                                                .isNotEmpty
                                                            ? Image.network(
                                                                store.image,
                                                                fit: BoxFit
                                                                    .cover,
                                                                errorBuilder: (
                                                                  context,
                                                                  error,
                                                                  stackTrace,
                                                                ) {
                                                                  return Icon(
                                                                    Icons
                                                                        .storefront,
                                                                    color:
                                                                        subtitleColor,
                                                                    size: 30,
                                                                  );
                                                                },
                                                              )
                                                            : Icon(
                                                                Icons
                                                                    .storefront,
                                                                color:
                                                                    subtitleColor,
                                                                size: 30,
                                                              ),
                                                      ),
                                                    ),
                                                    const SizedBox(height: 9),
                                                    SizedBox(
                                                      width: 85,
                                                      child: Text(
                                                        store.name,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        textAlign:
                                                            TextAlign.center,
                                                        style: TextStyle(
                                                          color: textColor,
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ),
                                  ],

                                  // =================================
                                  // SELECTED SELLER AND PRODUCTS
                                  // =================================

                                  if (selectedStore != null) ...[
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                      ),
                                      child: Row(
                                        children: [
                                          GestureDetector(
                                            onTap: _showAllStores,
                                            child: Icon(
                                              Icons.arrow_back_ios_new_rounded,
                                              color: textColor,
                                              size: 18,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              selectedStore.name,
                                              style: TextStyle(
                                                color: textColor,
                                                fontSize: 20,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    if (selectedProducts.isEmpty)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 55,
                                          horizontal: 25,
                                        ),
                                        child: Center(
                                          child: Column(
                                            children: [
                                              Icon(
                                                Icons.search_off_rounded,
                                                color: subtitleColor,
                                                size: 45,
                                              ),
                                              const SizedBox(height: 12),
                                              Text(
                                                'No products found.',
                                                style: TextStyle(
                                                  color: textColor,
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                'Try searching for another product.',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  color: subtitleColor,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                    else
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                        ),
                                        child: GridView.builder(
                                          shrinkWrap: true,
                                          physics:
                                              const NeverScrollableScrollPhysics(),
                                          itemCount: selectedProducts.length,
                                          gridDelegate:
                                              const SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: 2,
                                            crossAxisSpacing: 14,
                                            mainAxisSpacing: 16,
                                            childAspectRatio: 0.72,
                                          ),
                                          itemBuilder: (context, index) {
                                            final product =
                                                selectedProducts[index];

                                            return _StoreProductGridCard(
                                              product: product,
                                              isDark: isDark,
                                              isFavourite: _favouriteIds
                                                  .contains(product.id),
                                              onTap: () =>
                                                  _openProduct(product),
                                              onFavourite: () =>
                                                  _toggleFavourite(product),
                                              onAddToCart: () =>
                                                  _addToCart(product),
                                            );
                                          },
                                        ),
                                      ),
                                  ],
                                ],
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

// =======================================================
// STORE PRODUCT GRID CARD
// =======================================================

class _StoreProductGridCard extends StatelessWidget {
  final ShopProduct product;
  final bool isDark;
  final bool isFavourite;
  final VoidCallback onTap;
  final VoidCallback onFavourite;
  final VoidCallback onAddToCart;

  const _StoreProductGridCard({
    required this.product,
    required this.isDark,
    required this.isFavourite,
    required this.onTap,
    required this.onFavourite,
    required this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : const Color(0xFF111111);

    final iconColor = isDark ? Colors.white : Colors.black;

    final glassBorder = isDark
        ? Colors.white.withValues(alpha: 0.25)
        : Colors.black.withValues(alpha: 0.12);

    final frameBg =
        isDark ? const Color(0xFF1E1E1E) : Colors.white.withValues(alpha: 0.80);

    // ================================================
    // FAVOURITE BUTTON
    // ================================================

    Widget favouriteGlass() {
      return ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 12,
            sigmaY: 12,
          ),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: frameBg.withValues(alpha: 0.35),
              shape: BoxShape.circle,
              border: Border.all(
                color: glassBorder,
                width: 1,
              ),
            ),
            child: Center(
              child: Icon(
                isFavourite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                size: 20,
                color: isFavourite ? Colors.red : iconColor,
              ),
            ),
          ),
        ),
      );
    }

    // ================================================
    // SHOPPING BAG BUTTON
    // ================================================

    Widget shoppingBagGlass() {
      return Container(
        width: 68,
        height: 68,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: frameBg,
          shape: BoxShape.circle,
          border: Border.all(
            color: glassBorder,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: isDark ? 0.30 : 0.12,
              ),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: 12,
              sigmaY: 12,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: frameBg.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  Icons.shopping_bag_rounded,
                  size: 25,
                  color: iconColor,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // =====================================
                // PRODUCT IMAGE FRAME
                // =====================================

                Positioned.fill(
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: frameBg,
                      borderRadius: BorderRadius.circular(23),
                      border: Border.all(
                        color: glassBorder,
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.30 : 0.10,
                          ),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(19),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(
                          sigmaX: 12,
                          sigmaY: 12,
                        ),
                        child: Container(
                          color: frameBg,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Image.network(
                                ProductService.getImageUrl(
                                  product.image,
                                ),
                                fit: BoxFit.contain,
                                width: double.infinity,
                                height: double.infinity,
                                errorBuilder: (_, __, ___) {
                                  return Center(
                                    child: Icon(
                                      Icons.image_not_supported_outlined,
                                      color: Colors.grey.shade500,
                                      size: 30,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // =====================================
                // FAVOURITE BUTTON
                // =====================================

                Positioned(
                  top: 9,
                  right: 9,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onFavourite,
                    child: favouriteGlass(),
                  ),
                ),

                // =====================================
                // SHOPPING BAG BUTTON
                // =====================================

                Positioned(
                  bottom: -34,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onAddToCart,
                    child: shoppingBagGlass(),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 33),

          // ==========================================
          // PRODUCT NAME
          // ==========================================

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Text(
              product.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: textColor,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          const SizedBox(height: 5),

          // ==========================================
          // PRODUCT PRICE
          // ==========================================

          Text(
            '₦${product.price.toStringAsFixed(0)}',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: textColor,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
