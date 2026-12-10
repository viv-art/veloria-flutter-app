import 'dart:math';
import 'package:flutter/material.dart';
import '../../data/services/cart_service.dart';
import '../../data/models/shop_product.dart';
import '../../data/services/product_service.dart';
import 'buyer_cart_screen.dart';
import 'buyer_product_view_screen.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'package:hugeicons/hugeicons.dart';
import 'buyer_main_screen.dart';
import 'buyer_profile_screen.dart';
import '../../data/services/buyer_profile_service.dart';
import '../../data/services/favorite_service.dart';
import '../buyer/buyer_cart_screen.dart';
import '../../data/services/cart_service.dart';

class BuyerHomeScreen extends StatefulWidget {
  final VoidCallback onOpenProfile;

  const BuyerHomeScreen({
    super.key,
    required this.onOpenProfile,
  });

  @override
  State<BuyerHomeScreen> createState() => _BuyerHomeScreenState();
}

class _BuyerHomeScreenState extends State<BuyerHomeScreen> {
  bool _isHeaderMenuOpen = false;
  int _selectedCategoryIndex = 0;
  String? _buyerProfileImageUrl;
  final ScrollController _homeScrollController = ScrollController();
  final ScrollController _storeScrollController = ScrollController();
  final ScrollController _categoryScrollController = ScrollController();

  final GlobalKey _newInProductsKey = GlobalKey();

  final TextEditingController _searchController = TextEditingController();
  final LayerLink _searchLayerLink = LayerLink();
  final GlobalKey _searchBarKey = GlobalKey();

  final Object _searchTapRegionGroup = Object();

  OverlayEntry? _searchOverlayEntry;

  double _searchBarWidth = 0;
  double _searchBarHeight = 0;
  final FocusNode _searchFocusNode = FocusNode();

  final List<String> _categories = [
    'New In',
    'T-Shirts',
    'Pants',
    'Outfits',
    'Dresses',
    'Outerwear',
    'Accessories',
  ];

  List<Store> _stores = [];
  List<ShopProduct> _products = [];

  bool _isLoadingProducts = true;
  String? _productError;

  final Set<String> _favouriteIds = {};

  bool get _showSearchResults =>
      _searchFocusNode.hasFocus && _searchController.text.trim().isNotEmpty;

  List<ShopProduct> get _searchResults {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) return [];

    return _products.where((product) {
      return product.name.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query);
    }).toList();
  }

  List<ShopProduct> get _visibleProducts {
    String selectedCategory = _categories[_selectedCategoryIndex];

    // If New In has no recent products, show T-Shirts instead.
    if (selectedCategory.toLowerCase() == 'new in') {
      final newInProducts = _products.where((product) {
        return DateTime.now().difference(product.createdAt).inDays < 7;
      }).toList();

      if (newInProducts.isNotEmpty) {
        return newInProducts;
      }

      selectedCategory = 'T-Shirts';
    }

    final Map<String, List<String>> categoryAliases = {
      'T-Shirts': ['Tops'],
      'Pants': ['Trousers'],
      'Outfits': ['Dresses', 'Skirts'],
      'Outerwear': ['Jackets'],
    };

    final matchingCategories =
        categoryAliases[selectedCategory] ?? [selectedCategory];

    return _products.where((product) {
      return matchingCategories.any(
        (category) => product.category.toLowerCase() == category.toLowerCase(),
      );
    }).toList();
  }

  Future<void> _loadProducts() async {
    try {
      final products = await ProductService.getAllProducts();

      if (!mounted) return;

      // Build store profiles from the sellers who have published products.
      final Map<String, Store> storeMap = {};

      for (final product in products) {
        if (product.sellerUid.isEmpty) continue;

        if (!storeMap.containsKey(product.sellerUid)) {
          storeMap[product.sellerUid] = Store(
            name: product.storeName.isNotEmpty
                ? product.storeName
                : product.sellerName.isNotEmpty
                    ? product.sellerName
                    : 'Fashion Store',
            image: product.sellerImage.isNotEmpty
                ? ProductService.getImageUrl(product.sellerImage)
                : '',
          );
        }
      }

      setState(() {
        _products = products;
        _stores = storeMap.values.toList();
        _isLoadingProducts = false;
        _productError = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoadingProducts = false;
        _productError = error.toString();
      });
    }
  }

  Future<void> _loadBuyerProfile() async {
    try {
      final profile = await BuyerProfileService.getBuyerProfile();

      if (!mounted) return;

      final imageUrl = profile?['profile_image_url']?.toString();

      setState(() {
        _buyerProfileImageUrl =
            imageUrl != null && imageUrl.trim().isNotEmpty ? imageUrl : null;
      });
    } catch (error) {
      debugPrint('Could not load buyer profile picture: $error');
    }
  }

  void _scrollToNewInProducts() {
    _searchFocusNode.unfocus();

    final targetContext = _newInProductsKey.currentContext;

    if (targetContext == null) return;

    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeInOutCubic,
      alignment: 0.05,
    );
  }

  void _syncSearchOverlay() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (!_showSearchResults) {
        _removeSearchOverlay();
        return;
      }

      final renderObject = _searchBarKey.currentContext?.findRenderObject();

      if (renderObject is! RenderBox || !renderObject.hasSize) {
        return;
      }

      _searchBarWidth = renderObject.size.width;
      _searchBarHeight = renderObject.size.height;

      if (_searchOverlayEntry == null) {
        _searchOverlayEntry = OverlayEntry(
          builder: _buildSearchOverlay,
        );

        Overlay.of(context, rootOverlay: true).insert(_searchOverlayEntry!);
      } else {
        _searchOverlayEntry!.markNeedsBuild();
      }
    });
  }

  void _removeSearchOverlay() {
    _searchOverlayEntry?.remove();
    _searchOverlayEntry = null;
  }

  void _dismissSearchDropdown() {
    _searchFocusNode.unfocus();
    _removeSearchOverlay();

    if (mounted) {
      setState(() {});
    }
  }

  String _formatSearchPrice(dynamic amount) {
    final price = double.tryParse(amount.toString()) ?? 0;

    final formatted = price.toStringAsFixed(0);

    return '₦${formatted.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    )}';
  }

  Widget _buildSearchOverlay(BuildContext overlayContext) {
    final isDark = Theme.of(overlayContext).brightness == Brightness.dark;

    final textColor = isDark ? Colors.white : const Color(0xFF171717);

    final subtitleColor = isDark ? Colors.white60 : Colors.black54;

    final borderColor = isDark
        ? Colors.white.withOpacity(0.14)
        : Colors.black.withOpacity(0.07);

    return Positioned.fill(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CompositedTransformFollower(
            link: _searchLayerLink,
            showWhenUnlinked: false,
            targetAnchor: Alignment.topLeft,
            followerAnchor: Alignment.topLeft,
            offset: Offset(0, _searchBarHeight + 10),
            child: TapRegion(
              groupId: _searchTapRegionGroup,
              onTapOutside: (_) {
                _dismissSearchDropdown();
              },
              child: Material(
                color: Colors.transparent,
                child: SizedBox(
                  width: _searchBarWidth,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(23),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(
                        sigmaX: 22,
                        sigmaY: 22,
                      ),
                      child: Container(
                        constraints: const BoxConstraints(
                          maxHeight: 340,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: isDark
                                ? [
                                    const Color(0xE62B2B2B),
                                    const Color(0xE6191919),
                                  ]
                                : [
                                    const Color(0xF2FFFFFF),
                                    const Color(0xEAF4F4F4),
                                  ],
                          ),
                          borderRadius: BorderRadius.circular(23),
                          border: Border.all(
                            color: borderColor,
                            width: 1.1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(
                                isDark ? 0.30 : 0.12,
                              ),
                              blurRadius: 25,
                              spreadRadius: 1,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: _searchResults.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 25,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.search_off_rounded,
                                      color: subtitleColor,
                                      size: 23,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'No matching clothes found.',
                                        style: TextStyle(
                                          color: subtitleColor,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ScrollConfiguration(
                                behavior: const ScrollBehavior().copyWith(
                                  overscroll: false,
                                ),
                                child: ListView.separated(
                                  shrinkWrap: true,
                                  primary: false,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 10,
                                  ),
                                  physics: const ClampingScrollPhysics(),
                                  itemCount: _searchResults.length,
                                  separatorBuilder: (_, __) => Divider(
                                    height: 1,
                                    indent: 83,
                                    color: borderColor,
                                  ),
                                  itemBuilder: (context, index) {
                                    final product = _searchResults[index];

                                    final rawImage = product.image.trim();

                                    final imageUrl = rawImage.isNotEmpty
                                        ? ProductService.getImageUrl(rawImage)
                                        : null;

                                    return Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(16),
                                        onTap: () {
                                          _removeSearchOverlay();
                                          _openProduct(product);
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 9,
                                          ),
                                          child: Row(
                                            children: [
                                              // PRODUCT IMAGE
                                              Container(
                                                width: 66,
                                                height: 70,
                                                padding:
                                                    const EdgeInsets.all(3),
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    colors: isDark
                                                        ? [
                                                            Colors.white
                                                                .withOpacity(
                                                                    0.15),
                                                            Colors.white
                                                                .withOpacity(
                                                                    0.04),
                                                          ]
                                                        : [
                                                            Colors.white,
                                                            const Color(
                                                                0xFFECECEC),
                                                          ],
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(15),
                                                  border: Border.all(
                                                    color: borderColor,
                                                  ),
                                                ),
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  child: imageUrl != null
                                                      ? Image.network(
                                                          imageUrl,
                                                          width: 60,
                                                          height: 64,
                                                          fit: BoxFit.cover,
                                                          errorBuilder: (
                                                            context,
                                                            error,
                                                            stackTrace,
                                                          ) {
                                                            return Icon(
                                                              Icons
                                                                  .image_not_supported_outlined,
                                                              color:
                                                                  subtitleColor,
                                                              size: 25,
                                                            );
                                                          },
                                                        )
                                                      : Icon(
                                                          Icons
                                                              .shopping_bag_outlined,
                                                          color: subtitleColor,
                                                          size: 25,
                                                        ),
                                                ),
                                              ),

                                              const SizedBox(width: 13),

                                              // PRODUCT INFORMATION
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Text(
                                                      product.name,
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: textColor,
                                                        fontSize: 13,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        height: 1.25,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 7),
                                                    Text(
                                                      _formatSearchPrice(
                                                        product.price,
                                                      ),
                                                      style: TextStyle(
                                                        color: textColor,
                                                        fontSize: 15,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                        letterSpacing: 0.2,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),

                                              const SizedBox(width: 8),

                                              // OPEN PRODUCT INDICATOR
                                              Container(
                                                width: 30,
                                                height: 30,
                                                decoration: BoxDecoration(
                                                  color: isDark
                                                      ? Colors.white
                                                          .withOpacity(0.09)
                                                      : Colors.black
                                                          .withOpacity(0.045),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(
                                                  Icons
                                                      .arrow_forward_ios_rounded,
                                                  size: 12,
                                                  color: subtitleColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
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
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();

    _searchFocusNode.addListener(() {
      if (!mounted) return;

      setState(() {});
      _syncSearchOverlay();
    });

    _loadProducts();
    _loadFavorites();
    _loadBuyerProfile();
  }

  @override
  void dispose() {
    _removeSearchOverlay();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _homeScrollController.dispose();
    _storeScrollController.dispose();
    _categoryScrollController.dispose();
    super.dispose();
  }

  void _openProduct(ShopProduct product) {
    _searchFocusNode.unfocus();

    final relatedProducts =
        _products.where((item) => item.id != product.id).toList();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BuyerProductViewScreen(
          product: product,
          relatedProducts: relatedProducts,
        ),
      ),
    );
  }

  void _openCategory(String category) {
    final Map<String, List<String>> categoryAliases = {
      'T-Shirts': ['Tops', 'T-Shirts'],
      'Pants': ['Trousers', 'Pants'],
      'Outfits': ['Dresses', 'Skirts', 'Outfits'],
      'Outerwear': ['Jackets', 'Outerwear'],
    };

    final matchingCategories = categoryAliases[category] ?? [category];

    final categoryProducts = _products.where((product) {
      return matchingCategories.any(
        (item) => product.category.trim().toLowerCase() == item.toLowerCase(),
      );
    }).toList();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BuyerCategoryScreen(
          title: category == 'T-Shirts' ? 'Tops' : category,
          products: categoryProducts,
        ),
      ),
    );
  }

// LOAD SAVED FAVOURITES FROM BACKEND
  Future<void> _loadFavorites() async {
    try {
      final favorites = await FavoriteService.getFavorites();

      if (!mounted) return;

      setState(() {
        _favouriteIds
          ..clear()
          ..addAll(
            favorites.map(
              (item) => (item['product_id'] ?? item['id']).toString(),
            ),
          );
      });
    } catch (error) {
      debugPrint('Could not load favourites: $error');
    }
  }

  // ADD OR REMOVE FAVOURITE
  Future<void> _toggleFavourite(ShopProduct product) async {
    final isFavourite = _favouriteIds.contains(product.id);

    try {
      if (isFavourite) {
        await FavoriteService.removeFavorite(
          productId: product.id,
        );
      } else {
        await FavoriteService.addFavorite(
          productId: product.id,
        );
      }

      if (!mounted) return;

      setState(() {
        if (isFavourite) {
          _favouriteIds.remove(product.id);
        } else {
          _favouriteIds.add(product.id);
        }
      });
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openStore(Store store) {
    final storeProducts =
        _products.where((product) => product.storeName == store.name).toList();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BuyerStoreScreen(
          store: store,
          products: storeProducts,
        ),
      ),
    );
  }

  void _showFavourites() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final favouriteProducts = _products
        .where((product) => _favouriteIds.contains(product.id))
        .toList();

    String formatPrice(double amount) {
      final formatted = amount.toStringAsFixed(0);

      return '₦${formatted.replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (match) => ',',
      )}';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.55,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 25),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              child: Column(
                children: [
                  // BOTTOM SHEET HANDLE
                  Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // HEADER
                  Row(
                    children: [
                      const SizedBox(width: 12),
                      Text(
                        'My Favourites',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${favouriteProducts.length} items',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white54 : Colors.black54,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // FAVOURITES LIST
                  Expanded(
                    child: favouriteProducts.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.favorite_border_rounded,
                                  size: 55,
                                  color: Colors.grey.shade500,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'No favourites yet',
                                  style: TextStyle(
                                    color:
                                        isDark ? Colors.white : Colors.black87,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Your favourite clothes will appear here.',
                                  style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: favouriteProducts.length,
                            itemBuilder: (context, index) {
                              final product = favouriteProducts[index];

                              // CONVERT IMAGE PATH INTO IMAGE URL
                              final rawImageUrl = product.image.trim();

                              final imageUrl = rawImageUrl.isNotEmpty
                                  ? ProductService.getImageUrl(rawImageUrl)
                                  : null;

                              // FORMAT PRODUCT PRICE
                              final price = double.tryParse(
                                    product.price.toString(),
                                  ) ??
                                  0;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: isDark
                                        ? [
                                            const Color(0xFF292929),
                                            const Color(0xFF1C1C1C),
                                          ]
                                        : [
                                            Colors.white,
                                            const Color(0xFFF8F8F8),
                                          ],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isDark
                                        ? Colors.white.withOpacity(0.13)
                                        : Colors.black.withOpacity(0.055),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(
                                        isDark ? 0.18 : 0.055,
                                      ),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    // PRODUCT IMAGE CONTAINER
                                    Container(
                                      width: 82,
                                      height: 82,
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: isDark
                                              ? [
                                                  Colors.white
                                                      .withOpacity(0.12),
                                                  Colors.white
                                                      .withOpacity(0.035),
                                                ]
                                              : [
                                                  Colors.white,
                                                  const Color(0xFFF0F0F0),
                                                ],
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: isDark
                                              ? Colors.white.withOpacity(0.12)
                                              : Colors.black.withOpacity(0.06),
                                        ),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: imageUrl != null
                                            ? Image.network(
                                                imageUrl,
                                                width: 74,
                                                height: 74,
                                                fit: BoxFit.cover,
                                                errorBuilder: (
                                                  context,
                                                  error,
                                                  stackTrace,
                                                ) {
                                                  debugPrint(
                                                    'FAVOURITE IMAGE ERROR: $error',
                                                  );

                                                  debugPrint(
                                                    'FAVOURITE IMAGE URL: $imageUrl',
                                                  );

                                                  return Icon(
                                                    Icons
                                                        .image_not_supported_outlined,
                                                    size: 28,
                                                    color: isDark
                                                        ? Colors.white54
                                                        : Colors.black38,
                                                  );
                                                },
                                              )
                                            : Icon(
                                                Icons.shopping_bag_outlined,
                                                size: 28,
                                                color: isDark
                                                    ? Colors.white54
                                                    : Colors.black38,
                                              ),
                                      ),
                                    ),

                                    const SizedBox(width: 13),

                                    // PRODUCT DETAILS
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            product.name,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: isDark
                                                  ? Colors.white
                                                  : const Color(0xFF171717),
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              height: 1.25,
                                            ),
                                          ),
                                          const SizedBox(height: 7),
                                          Text(
                                            formatPrice(price),
                                            style: TextStyle(
                                              color: isDark
                                                  ? Colors.white
                                                  : const Color(0xFF171717),
                                              fontSize: 16,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            'Saved to favourites',
                                            style: TextStyle(
                                              color: isDark
                                                  ? Colors.white54
                                                  : Colors.black45,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(width: 5),

                                    // REMOVE FROM FAVOURITES
                                    IconButton(
                                      onPressed: () async {
                                        try {
                                          await FavoriteService.removeFavorite(
                                            productId: product.id,
                                          );

                                          if (!mounted) return;

                                          setState(() {
                                            _favouriteIds.remove(product.id);
                                          });

                                          setSheetState(() {
                                            favouriteProducts.removeWhere(
                                              (item) => item.id == product.id,
                                            );
                                          });
                                        } catch (error) {
                                          if (!sheetContext.mounted) return;

                                          ScaffoldMessenger.of(sheetContext)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                error.toString().replaceFirst(
                                                      'Exception: ',
                                                      '',
                                                    ),
                                              ),
                                              behavior:
                                                  SnackBarBehavior.floating,
                                            ),
                                          );
                                        }
                                      },
                                      icon: const Icon(
                                        Icons.favorite_rounded,
                                        color: Colors.redAccent,
                                        size: 23,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showCart() {
    final pageContext = context;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Future<Map<String, dynamic>> cartFuture = CartService.getCart();

    String formatPrice(double amount) {
      final formatted = amount.toStringAsFixed(0);

      return '₦${formatted.replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (match) => ',',
      )}';
    }

    final Map<String, double> swipeOffsets = {};

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.70,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 25),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      // Icon(
                      //   Icons.shopping_cart_outlined,
                      //   color: isDark ? Colors.white : Colors.black,
                      // ),
                      const SizedBox(width: 10),
                      Text(
                        'My Cart',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                      const Spacer(),
                      // IconButton(
                      //   onPressed: () {
                      //     setSheetState(() {
                      //       cartFuture = CartService.getCart();
                      //     });
                      //   },
                      //   icon: Icon(
                      //     Icons.refresh_rounded,
                      //     color: isDark ? Colors.white : Colors.black,
                      //   ),
                      // ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: FutureBuilder<Map<String, dynamic>>(
                      future: cartFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        if (snapshot.hasError) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  size: 40,
                                  color: Colors.red,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Could not load your cart.',
                                  style: TextStyle(
                                    color: isDark ? Colors.white : Colors.black,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    setSheetState(() {
                                      cartFuture = CartService.getCart();
                                    });
                                  },
                                  child: const Text('Try Again'),
                                ),
                              ],
                            ),
                          );
                        }

                        final result = snapshot.data!;
                        final items = List<Map<String, dynamic>>.from(
                          result['items'] ?? [],
                        );

                        final subtotal = double.tryParse(
                              result['subtotal'].toString(),
                            ) ??
                            0;

                        if (items.isEmpty) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.shopping_cart_outlined,
                                  size: 55,
                                  color: Colors.grey.shade500,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Your cart is empty',
                                  style: TextStyle(
                                    color:
                                        isDark ? Colors.white : Colors.black87,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Products you add will appear here.',
                                  style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        return ListView.builder(
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];

                            final itemId = item['cart_item_id'].toString();
                            final name = item['name']?.toString() ?? 'Product';

                            final storeName = item['store_name']?.toString() ??
                                'Veloria Store';

                            final price =
                                double.tryParse(item['price'].toString()) ?? 0;

                            final quantity =
                                int.tryParse(item['quantity'].toString()) ?? 1;

                            final stock =
                                int.tryParse(item['stock'].toString()) ?? 1;

                            final imageUrl = item['image_url']?.toString();

                            final image =
                                imageUrl != null && imageUrl.isNotEmpty
                                    ? ProductService.getImageUrl(imageUrl)
                                    : null;

                            final offset = swipeOffsets[itemId] ?? 0.0;

                            const double revealWidth = 76;
                            const double cardHeight = 136;

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 15),
                              child: SizedBox(
                                width: double.infinity,
                                height: cardHeight,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(23),
                                  child: Stack(
                                    clipBehavior: Clip.hardEdge,
                                    children: [
                                      // DELETE ACTION — UNDERNEATH THE PRODUCT CARD
                                      Positioned.fill(
                                        child: Align(
                                          alignment: Alignment.centerRight,
                                          child: SizedBox(
                                            width: revealWidth,
                                            height: cardHeight,
                                            child: GestureDetector(
                                              onTap: () async {
                                                try {
                                                  await CartService
                                                      .removeFromCart(
                                                    cartItemId: itemId,
                                                  );

                                                  if (!sheetContext.mounted)
                                                    return;

                                                  setSheetState(() {
                                                    swipeOffsets.remove(itemId);
                                                    cartFuture =
                                                        CartService.getCart();
                                                  });
                                                } catch (error) {
                                                  if (!sheetContext.mounted)
                                                    return;

                                                  ScaffoldMessenger.of(
                                                          sheetContext)
                                                      .showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        error
                                                            .toString()
                                                            .replaceFirst(
                                                              'Exception: ',
                                                              '',
                                                            ),
                                                      ),
                                                    ),
                                                  );
                                                }
                                              },
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    begin: Alignment.topLeft,
                                                    end: Alignment.bottomRight,
                                                    colors: [
                                                      Colors.red
                                                          .withOpacity(0.18),
                                                      Colors.red
                                                          .withOpacity(0.10),
                                                    ],
                                                  ),
                                                  border: Border.all(
                                                    color: Colors.red
                                                        .withOpacity(0.25),
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(21),
                                                ),
                                                child: const Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Icon(
                                                      Icons
                                                          .delete_outline_rounded,
                                                      color: Colors.red,
                                                      size: 25,
                                                    ),
                                                    SizedBox(height: 5),
                                                    Text(
                                                      'Delete',
                                                      style: TextStyle(
                                                        color: Colors.red,
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        letterSpacing: 0.3,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),

                                      // MOVING PRODUCT CARD
                                      AnimatedPositioned(
                                        duration:
                                            const Duration(milliseconds: 180),
                                        curve: Curves.easeOutCubic,
                                        top: 0,
                                        bottom: 0,
                                        left: offset,
                                        right: -offset,
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onHorizontalDragUpdate: (details) {
                                            setSheetState(() {
                                              final current =
                                                  swipeOffsets[itemId] ?? 0.0;

                                              swipeOffsets[itemId] =
                                                  (current + details.delta.dx)
                                                      .clamp(-revealWidth, 0.0);
                                            });
                                          },
                                          onHorizontalDragEnd: (_) {
                                            setSheetState(() {
                                              final current =
                                                  swipeOffsets[itemId] ?? 0.0;

                                              swipeOffsets[itemId] =
                                                  current < -35
                                                      ? -revealWidth
                                                      : 0.0;
                                            });
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.all(11),
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                                colors: isDark
                                                    ? [
                                                        const Color(0xFF292929),
                                                        const Color(0xFF1C1C1C),
                                                      ]
                                                    : [
                                                        Colors.white,
                                                        const Color(0xFFF8F8F8),
                                                      ],
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(22),
                                              border: Border.all(
                                                color: isDark
                                                    ? Colors.white
                                                        .withOpacity(0.13)
                                                    : Colors.black
                                                        .withOpacity(0.055),
                                                width: 1,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color:
                                                      Colors.black.withOpacity(
                                                    isDark ? 0.18 : 0.055,
                                                  ),
                                                  blurRadius: 16,
                                                  offset: const Offset(0, 5),
                                                ),
                                              ],
                                            ),
                                            child: Row(
                                              children: [
                                                // INNER IMAGE CONTAINER
                                                Container(
                                                  width: 88,
                                                  height: 112,
                                                  padding:
                                                      const EdgeInsets.all(4),
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(
                                                      begin: Alignment.topLeft,
                                                      end:
                                                          Alignment.bottomRight,
                                                      colors: isDark
                                                          ? [
                                                              Colors.white
                                                                  .withOpacity(
                                                                      0.12),
                                                              Colors.white
                                                                  .withOpacity(
                                                                      0.035),
                                                            ]
                                                          : [
                                                              Colors.white,
                                                              const Color(
                                                                  0xFFF0F0F0),
                                                            ],
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            17),
                                                    border: Border.all(
                                                      color: isDark
                                                          ? Colors.white
                                                              .withOpacity(0.12)
                                                          : Colors.black
                                                              .withOpacity(
                                                                  0.06),
                                                    ),
                                                  ),
                                                  child: ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            13),
                                                    child: image != null
                                                        ? Image.network(
                                                            image,
                                                            width: 80,
                                                            height: 104,
                                                            fit: BoxFit.cover,
                                                            errorBuilder:
                                                                (_, __, ___) {
                                                              return Icon(
                                                                Icons
                                                                    .image_not_supported_outlined,
                                                                size: 30,
                                                                color: isDark
                                                                    ? Colors
                                                                        .white54
                                                                    : Colors
                                                                        .black38,
                                                              );
                                                            },
                                                          )
                                                        : Icon(
                                                            Icons
                                                                .shopping_bag_outlined,
                                                            size: 30,
                                                            color: isDark
                                                                ? Colors.white54
                                                                : Colors
                                                                    .black38,
                                                          ),
                                                  ),
                                                ),

                                                const SizedBox(width: 13),

                                                // PRODUCT DETAILS
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      Text(
                                                        name,
                                                        maxLines: 2,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          color: isDark
                                                              ? Colors.white
                                                              : const Color(
                                                                  0xFF171717),
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          height: 1.25,
                                                          letterSpacing: 0.1,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        storeName,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          color: isDark
                                                              ? Colors.white54
                                                              : Colors.black45,
                                                          fontSize: 10,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 7),
                                                      Text(
                                                        formatPrice(price),
                                                        style: TextStyle(
                                                          color: isDark
                                                              ? Colors.white
                                                              : const Color(
                                                                  0xFF171717),
                                                          fontSize: 16,
                                                          fontWeight:
                                                              FontWeight.w900,
                                                          letterSpacing: 0.2,
                                                        ),
                                                      ),
                                                      if (stock > 1) ...[
                                                        const SizedBox(
                                                            height: 6),
                                                        Row(
                                                          children: [
                                                            GestureDetector(
                                                              onTap: quantity >
                                                                      1
                                                                  ? () async {
                                                                      await CartService
                                                                          .updateQuantity(
                                                                        cartItemId:
                                                                            itemId,
                                                                        quantity:
                                                                            quantity -
                                                                                1,
                                                                      );

                                                                      if (!sheetContext
                                                                          .mounted)
                                                                        return;

                                                                      setSheetState(
                                                                          () {
                                                                        cartFuture =
                                                                            CartService.getCart();
                                                                      });
                                                                    }
                                                                  : null,
                                                              child: Icon(
                                                                Icons
                                                                    .remove_circle_outline_rounded,
                                                                size: 19,
                                                                color: quantity >
                                                                        1
                                                                    ? (isDark
                                                                        ? Colors
                                                                            .white
                                                                        : Colors
                                                                            .black87)
                                                                    : Colors
                                                                        .grey,
                                                              ),
                                                            ),
                                                            Padding(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                horizontal: 10,
                                                              ),
                                                              child: Text(
                                                                '$quantity',
                                                                style:
                                                                    TextStyle(
                                                                  color: isDark
                                                                      ? Colors
                                                                          .white
                                                                      : Colors
                                                                          .black,
                                                                  fontSize: 12,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w800,
                                                                ),
                                                              ),
                                                            ),
                                                            GestureDetector(
                                                              onTap: quantity <
                                                                      stock
                                                                  ? () async {
                                                                      await CartService
                                                                          .updateQuantity(
                                                                        cartItemId:
                                                                            itemId,
                                                                        quantity:
                                                                            quantity +
                                                                                1,
                                                                      );

                                                                      if (!sheetContext
                                                                          .mounted)
                                                                        return;

                                                                      setSheetState(
                                                                          () {
                                                                        cartFuture =
                                                                            CartService.getCart();
                                                                      });
                                                                    }
                                                                  : null,
                                                              child: Icon(
                                                                Icons
                                                                    .add_circle_outline_rounded,
                                                                size: 19,
                                                                color: quantity <
                                                                        stock
                                                                    ? (isDark
                                                                        ? Colors
                                                                            .white
                                                                        : Colors
                                                                            .black87)
                                                                    : Colors
                                                                        .grey,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  FutureBuilder<Map<String, dynamic>>(
                    future: cartFuture,
                    builder: (context, snapshot) {
                      if (!snapshot.hasData ||
                          (snapshot.data!['items'] as List).isEmpty) {
                        return const SizedBox.shrink();
                      }

                      final subtotal = double.tryParse(
                            snapshot.data!['subtotal'].toString(),
                          ) ??
                          0;

                      return Column(
                        children: [
                          // SUBTOTAL GLASS CONTAINER
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 15,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: isDark
                                    ? [
                                        Colors.white.withOpacity(0.09),
                                        Colors.white.withOpacity(0.035),
                                      ]
                                    : [
                                        Colors.white,
                                        const Color(0xFFF7F7F7),
                                      ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withOpacity(0.14)
                                    : Colors.black.withOpacity(0.07),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(
                                    isDark ? 0.12 : 0.035,
                                  ),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'SUBTOTAL',
                                      style: TextStyle(
                                        color: isDark
                                            ? Colors.white54
                                            : Colors.black45,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      'Your cart total before delivery',
                                      style: TextStyle(
                                        color: isDark
                                            ? Colors.white60
                                            : Colors.black54,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  formatPrice(subtotal),
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF171717),
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 13),

                          // PROCEED TO CHECKOUT BUTTON
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton(
                              onPressed: () async {
                                Navigator.of(sheetContext).pop();

                                await Future.delayed(
                                  const Duration(milliseconds: 300),
                                );

                                if (!mounted) return;

                                Navigator.of(pageContext).push(
                                  MaterialPageRoute(
                                    builder: (_) => const BuyerCartScreen(
                                      openCheckoutOnLoad: true,
                                    ),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.black,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 15),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  side: BorderSide(
                                    color: Colors.grey.withOpacity(0.55),
                                    width: 1,
                                  ),
                                ),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Proceed to Checkout',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  SizedBox(width: 10),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 18,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category.trim().toLowerCase()) {
      case 'new in':
        return PhosphorIconsRegular.sparkle;

      case 't-shirts':
      case 'tops':
        return PhosphorIconsRegular.tShirt;

      case 'pants':
      case 'trousers':
        return PhosphorIconsRegular.pants;

      case 'dresses':
      case 'gowns':
        return PhosphorIconsRegular.dress;

      case 'accessories':
        return PhosphorIconsRegular.handbag;

      case 'outfits':
        return PhosphorIconsRegular.coatHanger;

      case 'outerwear':
      case 'jackets':
        return PhosphorIconsRegular.hoodie;

      default:
        return PhosphorIconsRegular.squaresFour;
    }
  }
  // IconData _getCategoryIcon(String category) {
  //   switch (category.toLowerCase()) {
  //     case 'new in':
  //       return Icons.auto_awesome_rounded;

  //     case 't-shirts':
  //     case 'tops':
  //       return Icons.checkroom_rounded;

  //     case 'pants':
  //     case 'trousers':
  //       return Icons.straighten_rounded;

  //     case 'dresses':
  //     case 'gowns':
  //       return Icons.dry_cleaning_rounded;

  //     case 'accessories':
  //       return Icons.diamond_outlined;

  //     case 'outfits':
  //       return Icons.style_rounded;

  //     case 'outerwear':
  //     case 'jackets':
  //       return Icons.layers_rounded;

  //     default:
  //       return Icons.category_rounded;
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bg = isDark ? const Color(0xFF121212) : const Color(0xFFF4F4F6);

    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;

    final textColor = isDark ? Colors.white : const Color(0xFF111111);

    final subtitleColor = isDark ? Colors.white60 : Colors.black54;

    final searchBg = isDark ? const Color(0xFF2A2A2A) : Colors.white;

    final hasNewInProducts = _products.any((product) {
      return DateTime.now().difference(product.createdAt).inDays < 7;
    });

    final tShirtsIndex = _categories.indexOf('T-Shirts');

    final effectiveSelectedCategoryIndex =
        _selectedCategoryIndex == 0 && !hasNewInProducts && tShirtsIndex != -1
            ? tShirtsIndex
            : _selectedCategoryIndex;

    final products = _visibleProducts;

    final visibleCategories = _categories.asMap().entries.where((entry) {
      final isNewIn = entry.value.trim().toLowerCase() == 'new in';
      return !isNewIn || hasNewInProducts;
    }).toList();

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        bottom: false,
        child: GestureDetector(
          onTap: () => _searchFocusNode.unfocus(),
          child: SingleChildScrollView(
            controller: _homeScrollController,
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 35),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER
                // HEADER
                TapRegion(
                  onTapOutside: (_) {
                    if (_isHeaderMenuOpen) {
                      setState(() {
                        _isHeaderMenuOpen = false;
                      });
                    }
                  },
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // VELORIA BRANDING — ORIGINAL POSITION
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 20),
                          child: Row(
                            children: [
                              // Veloria logo
                              Container(
                                width: 43,
                                height: 43,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE6EDDF),
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(
                                    color: const Color(0xFF668B4E)
                                        .withValues(alpha: 0.18),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.eco_rounded,
                                  color: Color(0xFF668B4E),
                                  size: 29,
                                ),
                              ),

                              const SizedBox(width: 9),

                              // Veloria name
                              Flexible(
                                child: Text(
                                  'VELORIA',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.8,
                                    fontFamily: 'serif',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // FIXED MENU AREA — DOES NOT CHANGE HEIGHT
                      SizedBox(
                        width: 98,
                        height: 97,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // HAMBURGER — CLOSED STATE
                            Positioned(
                              right: 0,
                              top: 20,
                              child: IgnorePointer(
                                ignoring: _isHeaderMenuOpen,
                                child: AnimatedOpacity(
                                  duration: const Duration(milliseconds: 200),
                                  opacity: _isHeaderMenuOpen ? 0 : 1,
                                  child: _HeaderButton(
                                    icon: Icons.menu_rounded,
                                    color: textColor,
                                    background: cardBg,
                                    onTap: () {
                                      setState(() {
                                        _isHeaderMenuOpen = true;
                                      });
                                    },
                                  ),
                                ),
                              ),
                            ),

                            // FOUR BUTTONS — OPEN STATE
                            Positioned(
                              right: 0,
                              top: -7,
                              child: IgnorePointer(
                                ignoring: !_isHeaderMenuOpen,
                                child: AnimatedOpacity(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeOut,
                                  opacity: _isHeaderMenuOpen ? 1 : 0,
                                  child: AnimatedScale(
                                    duration: const Duration(milliseconds: 400),
                                    curve: _isHeaderMenuOpen
                                        ? Curves.easeOutBack
                                        : Curves.easeInCubic,
                                    alignment: Alignment.topRight,
                                    scale: _isHeaderMenuOpen ? 1 : 0.85,
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            // NOTIFICATIONS
                                            _HeaderButton(
                                              icon: Icons
                                                  .notifications_none_rounded,
                                              color: textColor,
                                              background: cardBg,
                                              onTap: () {},
                                            ),

                                            const SizedBox(width: 10),

                                            // FAVOURITES
                                            _HeaderButton(
                                              icon:
                                                  Icons.favorite_border_rounded,
                                              color: textColor,
                                              background: cardBg,
                                              onTap: _showFavourites,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 9),
                                        Row(
                                          children: [
                                            // CART
                                            _HeaderButton(
                                              icon: Icons.shopping_bag_outlined,
                                              color: textColor,
                                              background: cardBg,
                                              onTap: _showCart,
                                            ),

                                            const SizedBox(width: 10),

                                            // PROFILE
                                            _HeaderButton(
                                              icon:
                                                  Icons.person_outline_rounded,
                                              color: textColor,
                                              background: cardBg,
                                              onTap: widget.onOpenProfile,
                                              child:
                                                  _buyerProfileImageUrl != null
                                                      ? Image.network(
                                                          _buyerProfileImageUrl!,
                                                          width: 44,
                                                          height: 44,
                                                          fit: BoxFit.cover,
                                                          errorBuilder:
                                                              (_, __, ___) {
                                                            return Icon(
                                                              Icons
                                                                  .person_outline_rounded,
                                                              color: textColor,
                                                              size: 22,
                                                            );
                                                          },
                                                        )
                                                      : Icon(
                                                          Icons
                                                              .person_outline_rounded,
                                                          color: textColor,
                                                          size: 22,
                                                        ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // TAP TO CLOSE — TRANSPARENT MENU AREA
                            if (_isHeaderMenuOpen)
                              Positioned(
                                right: 0,
                                top: 0,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.translucent,
                                  onTap: () {
                                    setState(() {
                                      _isHeaderMenuOpen = false;
                                    });
                                  },
                                  child: const SizedBox(
                                    width: 0,
                                    height: 0,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 19),
                // HOMEPAGE INTRODUCTION
                Transform.scale(
                  scaleY: 1.1,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Pre-loved fashion.\nAt its peak.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                      fontFamily: 'serif',
                      height: 1.2,
                    ),
                  ),
                ),

                // const SizedBox(height: 5),

                // Text(
                //   'Discover beautiful finds and give your wardrobe a new story.',
                //   style: TextStyle(
                //     color: subtitleColor,
                //     fontSize: 13,
                //     fontWeight: FontWeight.w400,
                //     height: 1.6,
                //   ),
                // ),

                const SizedBox(height: 2),

                const SizedBox(height: 20),

                // HOMEPAGE SEARCH
                TapRegion(
                  groupId: _searchTapRegionGroup,
                  child: CompositedTransformTarget(
                    link: _searchLayerLink,
                    child: Container(
                      key: _searchBarKey,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: searchBg,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: textColor.withOpacity(0.25),
                          width: 1.2,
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
                              focusNode: _searchFocusNode,
                              onChanged: (_) {
                                setState(() {});
                                _syncSearchOverlay();
                              },
                              style: TextStyle(
                                color: textColor,
                                fontSize: 14,
                              ),
                              decoration: InputDecoration(
                                hintText:
                                    'Search clothes, styles and stores...',
                                hintStyle: TextStyle(
                                  color: subtitleColor,
                                  fontSize: 14,
                                ),
                                border: InputBorder.none,
                                isDense: false,
                                contentPadding:
                                    const EdgeInsets.symmetric(vertical: 8),
                              ),
                            ),
                          ),
                          if (_searchController.text.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                _searchController.clear();
                                setState(() {});
                                _syncSearchOverlay();
                              },
                              child: Icon(
                                Icons.close_rounded,
                                color: subtitleColor,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                // STORE PROFILES
                // _SectionTitle(
                //   title: 'Stores',
                //   textColor: textColor,
                // ),

                const SizedBox(height: 1),

                // SizedBox(
                //   height: 105,
                //   child: ListView.separated(
                //     scrollDirection: Axis.horizontal,
                //     physics: const BouncingScrollPhysics(),
                //     primary: false,
                //     itemCount: _stores.length,
                //     separatorBuilder: (_, __) => const SizedBox(width: 20),
                //     itemBuilder: (context, index) {
                //       final store = _stores[index];

                //       return GestureDetector(
                //         onTap: () {
                //           final storeProducts = _products
                //               .where(
                //                   (product) => product.storeName == store.name)
                //               .toList();

                //           Navigator.push(
                //             context,
                //             MaterialPageRoute(
                //               builder: (_) => BuyerStoreScreen(
                //                 store: store,
                //                 products: storeProducts,
                //               ),
                //             ),
                //           );
                //         },
                //         child: SizedBox(
                //           width: 75,
                //           child: Column(
                //             children: [
                //               ClipRRect(
                //                 borderRadius: BorderRadius.circular(50),
                //                 child: Image.network(
                //                   store.image,
                //                   width: 58,
                //                   height: 58,
                //                   fit: BoxFit.cover,
                //                   errorBuilder: (_, __, ___) => Container(
                //                     width: 58,
                //                     height: 58,
                //                     color: cardBg,
                //                     child: Icon(
                //                       Icons.storefront_rounded,
                //                       color: textColor,
                //                     ),
                //                   ),
                //                 ),
                //               ),
                //               const SizedBox(height: 8),
                //               Text(
                //                 store.name,
                //                 maxLines: 1,
                //                 overflow: TextOverflow.ellipsis,
                //                 style: TextStyle(
                //                   color: textColor,
                //                   fontSize: 11,
                //                   fontWeight: FontWeight.w600,
                //                 ),
                //               ),
                //             ],
                //           ),
                //         ),
                //       );
                //     },
                //   ),
                // ),

                // const SizedBox(height: 24),

                // CATEGORY

                _SectionTitle(
                  title: 'Category',
                  textColor: textColor,
                ),

                const SizedBox(height: 14),

                SizedBox(
                  height: 54,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    primary: false,
                    itemCount: visibleCategories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final categoryEntry = visibleCategories[index];
                      final categoryIndex = categoryEntry.key;
                      final category = categoryEntry.value;

                      final selected =
                          effectiveSelectedCategoryIndex == categoryIndex;

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedCategoryIndex = categoryIndex;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 3,
                            vertical: 0,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? (textColor.computeLuminance() > 0.5
                                    ? const Color(0xFFF0EFEB)
                                    : textColor)
                                : cardBg,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // CATEGORY ICON
                              // CATEGORY ICON
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? (isDark ? Colors.black : Colors.white)
                                      : const Color(0xFF505050),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  _getCategoryIcon(category),
                                  color: selected
                                      ? (isDark ? Colors.white : Colors.black)
                                      : Colors.white,
                                  size: 21,
                                ),
                              ),

                              const SizedBox(width: 9),

                              // CATEGORY NAME
                              Padding(
                                padding: const EdgeInsets.only(right: 13),
                                child: Text(
                                  category,
                                  style: TextStyle(
                                    color: selected ? bg : textColor,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 24),

                // NEW IN SECTION
                if (effectiveSelectedCategoryIndex == 0 &&
                    hasNewInProducts) ...[
                  _SectionTitle(
                    title: 'New In',
                    textColor: textColor,
                  ),

                  const SizedBox(height: 14),

                  // RESTORED ASYMMETRICAL FEATURE LAYOUT
                  _NewInShowcase(
                    isDark: isDark,
                    cardBg: cardBg,
                    textColor: textColor,
                    firstProduct: products.isNotEmpty ? products[0] : null,
                    secondProduct: _topsPromoProduct,
                    onFirstTap: products.isNotEmpty
                        ? () => _openProduct(products[0])
                        : null,
                    onSecondTap: _topsPromoProduct != null
                        ? () => _openProduct(_topsPromoProduct!)
                        : null,
                    secondIsFavourite: _topsPromoProduct != null &&
                        _favouriteIds.contains(_topsPromoProduct!.id),
                    onSecondFavourite: _topsPromoProduct != null
                        ? () => _toggleFavourite(_topsPromoProduct!)
                        : null,
                    onSecondAddToCart: _topsPromoProduct != null
                        ? () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => BuyerAddToCartScreen(
                                  product: _topsPromoProduct!,
                                ),
                              ),
                            );
                          }
                        : null,
                    onExploreTap: _scrollToNewInProducts,
                  ),

                  const SizedBox(height: 18),

                  // SEARCH-STYLE ANIMATED PRODUCT CARD

                  if (products.isNotEmpty) ...[
                    _HomeAnimatedProductCard(
                      key: const ValueKey('home-new-in-progress'),
                      product: products[0],
                      cardBg: cardBg,
                      textColor: textColor,
                      subtitleColor: subtitleColor,
                      isDark: isDark,
                      isFavourite: _favouriteIds.contains(products[0].id),
                      onFavourite: () => _toggleFavourite(products[0]),
                      onShopNow: () => _openProduct(products[0]),
                      onAddToCart: () async {
                        try {
                          await CartService.addToCart(
                            productId: products[0].id,
                            quantity: 1,
                          );

                          if (!context.mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Product successfully added to your cart!',
                              ),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        } catch (error) {
                          if (!context.mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                error
                                    .toString()
                                    .replaceFirst('Exception: ', ''),
                              ),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 25),
                  ],
                  const SizedBox(height: 25),
                ],

                // PRODUCT GRID HEADING
                Container(
                  key: _newInProductsKey,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _categories[effectiveSelectedCategoryIndex],
                        style: TextStyle(
                          color: textColor,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${products.length} items',
                        style: TextStyle(
                          color: subtitleColor,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 15),

                // PRODUCT GRID
                // PRODUCT GRID
                if (products.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 50),
                    child: Center(
                      child: Text(
                        'No products available in this category yet.',
                        style: TextStyle(color: subtitleColor),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: products.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.70,
                    ),
                    itemBuilder: (context, index) {
                      final product = products[index];

                      return _ProductGridCard(
                        product: product,
                        isDark: isDark,
                        isFavourite: _favouriteIds.contains(product.id),
                        onTap: () => _openProduct(product),
                        onFavourite: () => _toggleFavourite(product),
                        onAddToCart: () async {
                          try {
                            await CartService.addToCart(
                              productId: product.id,
                              quantity: 1,
                            );

                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Product successfully added to your cart!',
                                ),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          } catch (error) {
                            if (!context.mounted) return;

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
                        },
                      );
                    },
                  ),

                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }

  ShopProduct? get _topsPromoProduct {
    for (final product in _products) {
      final category = product.category.trim().toLowerCase();

      if (category == 'tops' || category == 't-shirts') {
        return product;
      }
    }

    if (_products.length > 1) return _products[1];
    if (_products.isNotEmpty) return _products.first;

    return null;
  }
}

// --------------------------------------------------
// HEADER BUTTON
// --------------------------------------------------

class _HeaderButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color background;
  final VoidCallback onTap;
  final Widget? child;

  const _HeaderButton({
    required this.icon,
    required this.color,
    required this.background,
    required this.onTap,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
        ),
        clipBehavior: Clip.antiAlias,
        child: child ??
            Icon(
              icon,
              color: color,
              size: 22,
            ),
      ),
    );
  }
}
// --------------------------------------------------
// SECTION TITLE
// --------------------------------------------------

class _SectionTitle extends StatelessWidget {
  final String title;
  final Color textColor;

  const _SectionTitle({
    required this.title,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        color: textColor,
        fontSize: 18,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

// --------------------------------------------------
// STORE MODEL
// --------------------------------------------------

class Store {
  final String name;
  final String image;

  Store({
    required this.name,
    required this.image,
  });
}

// --------------------------------------------------
// PRODUCT MODEL
// --------------------------------------------------

// --------------------------------------------------
// NEW IN ASYMMETRICAL SHOWCASE
// --------------------------------------------------

class _NewInShowcase extends StatelessWidget {
  final bool isDark;
  final Color cardBg;
  final Color textColor;
  final ShopProduct? firstProduct;
  final ShopProduct? secondProduct;
  final VoidCallback? onFirstTap;
  final VoidCallback? onSecondTap;
  final VoidCallback onExploreTap;
  final VoidCallback? onSecondFavourite;
  final VoidCallback? onSecondAddToCart;
  final bool secondIsFavourite;

  const _NewInShowcase({
    required this.isDark,
    required this.cardBg,
    required this.textColor,
    required this.firstProduct,
    required this.secondProduct,
    required this.onFirstTap,
    required this.onSecondTap,
    required this.onExploreTap,
    required this.onSecondFavourite,
    required this.onSecondAddToCart,
    required this.secondIsFavourite,
  });

  @override
  Widget build(BuildContext context) {
    final glassBorder = Border.all(
      color: Colors.white.withValues(alpha: 0.25),
      width: 1,
    );

    final glassColor = Colors.white.withValues(alpha: 0.10);

    Widget productImage(ShopProduct product) {
      final image = product.image;

      if (image.isEmpty) {
        debugPrint('NEW IN: Product image is empty for ${product.name}');
        return Container(color: const Color(0xFF303030));
      }

      final imageUrl = ProductService.getImageUrl(image);

      debugPrint('NEW IN PRODUCT: ${product.name}');
      debugPrint('IMAGE PATH: $image');
      debugPrint('IMAGE URL: $imageUrl');

      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          debugPrint('NEW IN IMAGE ERROR: $error');

          return Container(
            color: const Color(0xFF303030),
            child: const Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: Colors.white54,
                size: 30,
              ),
            ),
          );
        },
      );
    }

    return SizedBox(
      height: 235,
      child: Row(
        children: [
          // LEFT: FEATURED NEW ARRIVAL
          Expanded(
            flex: 9,
            child: firstProduct == null
                ? _emptyCard(cardBg, textColor)
                : GestureDetector(
                    onTap: onFirstTap,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(22),
                        border: glassBorder,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: productImage(firstProduct!),
                          ),
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.black.withValues(alpha: 0.8),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 13,
                            right: 10,
                            bottom: 14,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  firstProduct!.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),

                                const SizedBox(height: 5),

                                Text(
                                  '₦${firstProduct!.price.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),

                                const SizedBox(height: 5),

                                Text(
                                  firstProduct!.size,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 10,
                                  ),
                                ),

                                const SizedBox(height: 8),

                                // VIEW PRODUCT
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: glassColor,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'View Product',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      SizedBox(width: 4),
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        color: Colors.white,
                                        size: 13,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),

          const SizedBox(width: 12),

          // RIGHT: TOPS PROMOTION AND EXPLORE MORE
          Expanded(
            flex: 10,
            child: Column(
              children: [
                // TOPS CATEGORY PROMOTION
                Expanded(
                  flex: 8,
                  child: secondProduct == null
                      ? _emptyCard(cardBg, textColor)
                      : GestureDetector(
                          onTap: onSecondTap,
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(22),
                              border: glassBorder,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: productImage(secondProduct!),
                                ),
                                Positioned.fill(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.black.withValues(alpha: 0.7),
                                          Colors.transparent,
                                        ],
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 13,
                                  top: 14,
                                  bottom: 12,
                                  right: 10,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Tops',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      const Text(
                                        'Find your next favourite.',
                                        maxLines: 2,
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 10,
                                        ),
                                      ),
                                      const Spacer(),
                                      const Text(
                                        'Shop Now  →',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                ),

                const SizedBox(height: 10),

                // EXPLORE MORE
                Expanded(
                  flex: 3,
                  child: GestureDetector(
                    onTap: onExploreTap,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: const Color.fromARGB(255, 189, 185, 185),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Explore More',
                                  maxLines: 1,
                                  softWrap: false,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.black,
                              size: 19,
                            ),
                          ),
                        ],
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

  Widget _emptyCard(Color cardBg, Color textColor) {
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
      ),
      alignment: Alignment.center,
      child: Text(
        'New arrivals coming soon',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _HomeAnimatedProductCard extends StatefulWidget {
  final ShopProduct product;
  final Color cardBg;
  final Color textColor;
  final Color subtitleColor;
  final bool isDark;
  final bool isFavourite;
  final VoidCallback onFavourite;
  final VoidCallback onShopNow;
  final VoidCallback onAddToCart;

  const _HomeAnimatedProductCard({
    super.key,
    required this.product,
    required this.cardBg,
    required this.textColor,
    required this.subtitleColor,
    required this.isDark,
    required this.isFavourite,
    required this.onFavourite,
    required this.onShopNow,
    required this.onAddToCart,
  });

  @override
  State<_HomeAnimatedProductCard> createState() =>
      _HomeAnimatedProductCardState();
}

class _HomeAnimatedProductCardState extends State<_HomeAnimatedProductCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<int> _imageDurations;

  int _currentImageIndex = 0;

  List<String> get _productImages => widget.product.imageUrls;

  @override
  void initState() {
    super.initState();

    final random = Random(widget.product.id.hashCode);

    _imageDurations = List.generate(
      _productImages.length,
      (_) => 500 + random.nextInt(1001),
    );

    _controller = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: _imageDurations.isNotEmpty ? _imageDurations[0] : 1000,
      ),
    );

    if (_productImages.isNotEmpty) {
      _controller.addStatusListener(_handleAnimationStatus);
      _controller.forward();
    }
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      if (!mounted || _productImages.isEmpty) return;

      setState(() {
        _currentImageIndex = (_currentImageIndex + 1) % _productImages.length;
      });

      _controller.duration = Duration(
        milliseconds: _imageDurations[_currentImageIndex],
      );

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
    final product = widget.product;
    final images = _productImages;

    final glassBorder = widget.isDark
        ? Colors.white.withValues(alpha: 0.22)
        : Colors.black.withValues(alpha: 0.16);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: glassBorder,
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // LEFT: PRODUCT IMAGE AND ACTION BUTTONS
          SizedBox(
            width: 120,
            height: 155,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // PRODUCT IMAGE FRAME
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 120,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(23),
                      border: Border.all(
                        color: glassBorder,
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: widget.isDark ? 0.30 : 0.12,
                          ),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(19),
                      child: images.isEmpty
                          ? Container(
                              color: Colors.transparent,
                              child: const Icon(
                                Icons.image_not_supported_outlined,
                                size: 35,
                                color: Colors.grey,
                              ),
                            )
                          : AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              switchInCurve: Curves.easeInOut,
                              switchOutCurve: Curves.easeInOut,
                              child: Image.network(
                                ProductService.getImageUrl(
                                  images[_currentImageIndex],
                                ),
                                key: ValueKey(_currentImageIndex),
                                fit: BoxFit.cover,
                                width: 120,
                                height: 120,
                                errorBuilder: (context, error, stackTrace) {
                                  return const Center(
                                    child: Icon(
                                      Icons.image_not_supported_outlined,
                                      size: 35,
                                      color: Colors.grey,
                                    ),
                                  );
                                },
                              ),
                            ),
                    ),
                  ),
                ),

                // TRANSPARENT FAVOURITE BUTTON
                Positioned(
                  top: 9,
                  right: 9,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onFavourite,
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
                              color: glassBorder,
                              width: 1,
                            ),
                          ),
                          child: Icon(
                            widget.isFavourite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 19,
                            color: widget.isFavourite
                                ? Colors.red
                                : widget.textColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // SHOPPING BAG BUTTON
                Positioned(
                  bottom: -1,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onAddToCart,
                    child: Container(
                      width: 60,
                      height: 60,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: glassBorder,
                          width: 3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: widget.isDark ? 0.30 : 0.12,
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
                          child: Center(
                            child: Icon(
                              Icons.shopping_bag_rounded,
                              size: 24,
                              color:
                                  widget.isDark ? Colors.white : Colors.black,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 16),

          // RIGHT: PRODUCT DETAILS
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: widget.textColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  '₦${product.price.toStringAsFixed(0)}',
                  style: TextStyle(
                    color: widget.textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  'Sizes In Stock',
                  style: TextStyle(
                    color: widget.subtitleColor,
                    fontSize: 11,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  product.size,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: widget.subtitleColor,
                    fontSize: 11,
                  ),
                ),

                const SizedBox(height: 12),

                // ANIMATED IMAGE PROGRESS BAR
                if (images.length > 1)
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return Row(
                        children: List.generate(
                          images.length,
                          (index) {
                            double progress;

                            if (index < _currentImageIndex) {
                              progress = 1.0;
                            } else if (index == _currentImageIndex) {
                              progress = _controller.value;
                            } else {
                              progress = 0.0;
                            }

                            return Expanded(
                              child: Container(
                                height: 4,
                                margin: EdgeInsets.only(
                                  right: index == images.length - 1 ? 0 : 6,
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
                          },
                        ),
                      );
                    },
                  ),

                const SizedBox(height: 14),

                // SHOP NOW BUTTON
                GestureDetector(
                  onTap: widget.onShopNow,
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

// --------------------------------------------------
// PRODUCT GRID CARD
// --------------------------------------------------

class _ProductGridCard extends StatelessWidget {
  final ShopProduct product;
  final bool isDark;
  final bool isFavourite;
  final VoidCallback onTap;
  final VoidCallback onFavourite;
  final VoidCallback onAddToCart;

  const _ProductGridCard({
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
        ? Colors.white.withOpacity(0.25)
        : Colors.black.withOpacity(0.12);

    // FAVOURITE BUTTON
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
              color: Colors.transparent,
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

    // DARK, THICK GLASS SHOPPING-BAG BUTTON
    Widget shoppingBagGlass() {
      return Container(
        width: 68,
        height: 68,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: Colors.transparent,
          shape: BoxShape.circle,
          border: Border.all(
            color: isDark
                ? Colors.white.withOpacity(0.22)
                : Colors.black.withOpacity(0.18),
            width: 3,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(
                isDark ? 0.30 : 0.12,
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
              decoration: const BoxDecoration(
                color: Colors.transparent,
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
                // THICK, PLAIN GLASS PRODUCT FRAME
                Positioned.fill(
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(23),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withOpacity(0.22)
                            : Colors.black.withOpacity(0.16),
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(
                            isDark ? 0.30 : 0.12,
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
                          color: Colors.transparent,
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

                // FAVOURITE BUTTON
                Positioned(
                  top: 9,
                  right: 9,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onFavourite,
                    child: favouriteGlass(),
                  ),
                ),

                // SHOPPING-BAG BUTTON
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

          // PRODUCT NAME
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

          // PRODUCT PRICE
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

// --------------------------------------------------
// INDIVIDUAL ADD TO CART SCREEN
// --------------------------------------------------

class BuyerAddToCartScreen extends StatefulWidget {
  final ShopProduct product;

  const BuyerAddToCartScreen({
    super.key,
    required this.product,
  });

  @override
  State<BuyerAddToCartScreen> createState() => _BuyerAddToCartScreenState();
}

class _BuyerAddToCartScreenState extends State<BuyerAddToCartScreen> {
  String? _selectedSize;
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bg = isDark ? const Color(0xFF121212) : const Color(0xFFF4F4F6);

    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;

    final textColor = isDark ? Colors.white : Colors.black87;

    final product = widget.product;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
        title: Text(
          'Product Details',
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(25),
              child: Image.network(
                product.image,
                width: double.infinity,
                height: 340,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 340,
                  color: Colors.grey.shade300,
                  child: const Icon(Icons.image_not_supported),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              product.name,
              style: TextStyle(
                color: textColor,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '\$${product.price.toStringAsFixed(0)}',
              style: TextStyle(
                color: textColor,
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 25),
            Text(
              'Select Size',
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              children: product.sizes.map((size) {
                final selected = _selectedSize == size;

                return ChoiceChip(
                  label: Text(size),
                  selected: selected,
                  onSelected: (_) {
                    setState(() => _selectedSize = size);
                  },
                  selectedColor: textColor,
                  backgroundColor: cardBg,
                  labelStyle: TextStyle(
                    color: selected ? bg : textColor,
                    fontWeight: FontWeight.w600,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 25),
            Text(
              'Quantity',
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                IconButton(
                  onPressed: () {
                    if (_quantity > 1) {
                      setState(() => _quantity--);
                    }
                  },
                  icon: const Icon(Icons.remove_circle_outline),
                  color: textColor,
                ),
                Text(
                  '$_quantity',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  onPressed: () {
                    setState(() => _quantity++);
                  },
                  icon: const Icon(Icons.add_circle_outline),
                  color: textColor,
                ),
              ],
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (_selectedSize == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please select a size first.'),
                      ),
                    );
                    return;
                  }

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '${product.name} added to cart.',
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: textColor,
                  foregroundColor: bg,
                  padding: const EdgeInsets.symmetric(vertical: 17),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: const Text(
                  'Add to Cart',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------
// BUYER STORE SCREEN
// --------------------------------------------------

class BuyerStoreScreen extends StatefulWidget {
  final Store store;
  final List<ShopProduct> products;

  const BuyerStoreScreen({
    super.key,
    required this.store,
    required this.products,
  });

  @override
  State<BuyerStoreScreen> createState() => _BuyerStoreScreenState();
}

class _BuyerStoreScreenState extends State<BuyerStoreScreen> {
  final Set<String> _favouriteIds = {};

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  // LOAD SAVED FAVOURITES FROM BACKEND
  Future<void> _loadFavorites() async {
    try {
      final favorites = await FavoriteService.getFavorites();

      if (!mounted) return;

      setState(() {
        _favouriteIds
          ..clear()
          ..addAll(
            favorites.map(
              (item) => item['product_id'].toString(),
            ),
          );
      });
    } catch (error) {
      debugPrint('Could not load favourites: $error');
    }
  }

  // OPEN PRODUCT
  void _openProduct(ShopProduct product) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BuyerProductViewScreen(
          product: product,
          relatedProducts:
              widget.products.where((item) => item.id != product.id).toList(),
        ),
      ),
    );
  }

  // ADD OR REMOVE FAVOURITE
  Future<void> _toggleFavourite(ShopProduct product) async {
    final isFavourite = _favouriteIds.contains(product.id);

    try {
      if (isFavourite) {
        await FavoriteService.removeFavorite(
          productId: product.id,
        );
      } else {
        await FavoriteService.addFavorite(
          productId: product.id,
        );
      }

      if (!mounted) return;

      setState(() {
        if (isFavourite) {
          _favouriteIds.remove(product.id);
        } else {
          _favouriteIds.add(product.id);
        }
      });
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // YOUR EXISTING BUILD METHOD GOES HERE

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bg = Theme.of(context).scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        foregroundColor: isDark ? Colors.white : Colors.black,
        title: Text(
          widget.store.name,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: widget.products.isEmpty
          ? Center(
              child: Text(
                'No products available in this store yet.',
                style: TextStyle(
                  color: isDark ? Colors.white70 : Colors.black54,
                ),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: widget.products.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 18,
                childAspectRatio: 0.70,
              ),
              itemBuilder: (context, index) {
                final product = widget.products[index];

                return _ProductGridCard(
                  product: product,
                  isDark: isDark,
                  isFavourite: _favouriteIds.contains(product.id),
                  onTap: () => _openProduct(product),
                  onFavourite: () => _toggleFavourite(product),
                  onAddToCart: () async {
                    try {
                      await CartService.addToCart(
                        productId: product.id,
                        quantity: 1,
                      );

                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${product.name} added to cart.',
                          ),
                        ),
                      );
                    } catch (error) {
                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Could not add product to cart: $error',
                          ),
                        ),
                      );
                    }
                  },
                );
              },
            ),
    );
  }
}

class BuyerCategoryScreen extends StatefulWidget {
  final String title;
  final List<ShopProduct> products;

  const BuyerCategoryScreen({
    super.key,
    required this.title,
    required this.products,
  });

  @override
  State<BuyerCategoryScreen> createState() => _BuyerCategoryScreenState();
}

class _BuyerCategoryScreenState extends State<BuyerCategoryScreen> {
  final Set<String> _favouriteIds = {};

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bg = Theme.of(context).scaffoldBackgroundColor;
    final subtitleColor = isDark ? Colors.white70 : Colors.black54;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        foregroundColor: isDark ? Colors.white : Colors.black,
        title: Text(
          widget.title,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: widget.products.isEmpty
          ? Center(
              child: Text(
                'No products available in this collection yet.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 14,
                ),
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.products.length} items',
                    style: TextStyle(
                      color: subtitleColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: GridView.builder(
                      itemCount: widget.products.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 18,
                        childAspectRatio: 0.70,
                      ),
                      itemBuilder: (context, index) {
                        final product = widget.products[index];

                        return _ProductGridCard(
                          product: product,
                          isDark: isDark,
                          isFavourite: _favouriteIds.contains(product.id),
                          onFavourite: () {
                            setState(() {
                              if (_favouriteIds.contains(product.id)) {
                                _favouriteIds.remove(product.id);
                              } else {
                                _favouriteIds.add(product.id);
                              }
                            });
                          },
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => BuyerProductViewScreen(
                                  product: product,
                                  relatedProducts: widget.products
                                      .where(
                                        (item) => item.id != product.id,
                                      )
                                      .toList(),
                                ),
                              ),
                            );
                          },
                          onAddToCart: () async {
                            try {
                              await CartService.addToCart(
                                productId: product.id,
                                quantity: 1,
                              );

                              if (!context.mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${product.name} added to cart.',
                                  ),
                                ),
                              );
                            } catch (error) {
                              if (!context.mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Could not add product to cart: $error',
                                  ),
                                ),
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
