import 'dart:ui';
import '../../data/services/order_service.dart';
import 'package:flutter/material.dart';
import '../../data/services/cart_service.dart';
import '../../data/models/shop_product.dart';
import '../../data/services/product_service.dart';

class BuyerProductViewScreen extends StatefulWidget {
  final ShopProduct product;
  final List<ShopProduct> relatedProducts;

  const BuyerProductViewScreen({
    super.key,
    required this.product,
    required this.relatedProducts,
  });

  @override
  State<BuyerProductViewScreen> createState() => _BuyerProductViewScreenState();
}

class _BuyerProductViewScreenState extends State<BuyerProductViewScreen> {
  bool get _isDarkMode => Theme.of(context).brightness == Brightness.dark;

  Color get _pageBackground =>
      _isDarkMode ? const Color(0xFF121212) : const Color(0xFFF4F4F6);

  Color get _primaryText =>
      _isDarkMode ? Colors.white : const Color(0xFF171717);

  Color get _secondaryText => _isDarkMode ? Colors.white54 : Colors.black54;

  Color get _glassSurface => _isDarkMode
      ? Colors.black.withValues(alpha: 0.35)
      : Colors.white.withValues(alpha: 0.72);

  Color get _glassBorder => _isDarkMode
      ? Colors.white.withValues(alpha: 0.25)
      : Colors.white.withValues(alpha: 0.9);
  late ShopProduct _selectedProduct;

  final ScrollController _thumbnailScrollController = ScrollController();

  final Set<String> _favorites = {};

  @override
  void initState() {
    super.initState();
    _selectedProduct = widget.product;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _centreInitialThumbnail();
    });
  }

  @override
  void didUpdateWidget(covariant BuyerProductViewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.product.id != widget.product.id) {
      _selectedProduct = widget.product;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _centreInitialThumbnail();
      });
    }
  }

  @override
  void dispose() {
    _thumbnailScrollController.dispose();
    super.dispose();
  }

  // KEEP ORIGINAL PRODUCT ORDER

  List<ShopProduct> get _thumbnailProducts {
    final products = widget.relatedProducts;

    if (products.any(
      (product) => product.id == _selectedProduct.id,
    )) {
      return products;
    }

    return [...products, _selectedProduct];
  }

  // PRICE FORMAT

  String _formatPrice(double price) {
    return '₦${price.toStringAsFixed(2).replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+\.)'),
          (match) => '${match[1]},',
        )}';
  }

  String _getImageUrl(String image) {
    return ProductService.getImageUrl(image);
  }

  // INITIAL THUMBNAIL CENTRING

  void _centreInitialThumbnail() {
    if (!_thumbnailScrollController.hasClients) return;

    final products = _thumbnailProducts;

    final selectedIndex = products.indexWhere(
      (product) => product.id == _selectedProduct.id,
    );

    if (selectedIndex == -1) return;

    const double itemWidth = 90;

    final double targetOffset = selectedIndex * itemWidth;

    final double maxScroll =
        _thumbnailScrollController.position.maxScrollExtent;

    final double finalOffset = targetOffset.clamp(0.0, maxScroll).toDouble();

    _thumbnailScrollController.jumpTo(finalOffset);
  }

  // SELECT PRODUCT AND CENTRE THUMBNAIL

  void _selectProduct(
    ShopProduct product,
    int index,
    double viewportWidth,
  ) {
    setState(() {
      _selectedProduct = product;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_thumbnailScrollController.hasClients) {
        return;
      }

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

  void _toggleFavorite() {
    setState(() {
      if (_favorites.contains(_selectedProduct.id)) {
        _favorites.remove(_selectedProduct.id);
        _showMessage('Removed from favorites');
      } else {
        _favorites.add(_selectedProduct.id);
        _showMessage('Added to favorites');
      }
    });
  }

  // SNACKBAR

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ADD TO CART

  Future<void> _addToCart() async {
    try {
      await CartService.addToCart(
        productId: _selectedProduct.id,
        quantity: 1,
      );

      if (!mounted) return;

      _showMessage(
        '${_selectedProduct.name} added to your cart successfully!',
      );
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  // CHECKOUT FLOW

  void _buyNow() {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();
    final cityController = TextEditingController();
    final stateController = TextEditingController();
    final countryController = TextEditingController();

    bool isSubmitting = false;
    bool showPaymentDetails = false;
    bool showDeliveryError = false;
    String selectedPayment = 'Bank Transfer';

    showModalBottomSheet(
      context: context,
      isScrollControlled: false,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final product = _selectedProduct;
            final isDark = Theme.of(sheetContext).brightness == Brightness.dark;

            final backgroundColor =
                isDark ? const Color(0xFF171717) : Colors.white;

            final primaryText = isDark ? Colors.white : Colors.black;
            final secondaryText = isDark ? Colors.white60 : Colors.black54;
            final mutedText = isDark ? Colors.white38 : Colors.black38;

            final glassSurface = isDark
                ? Colors.white.withValues(alpha: 0.045)
                : Colors.black.withValues(alpha: 0.035);

            final glassBorder = isDark
                ? Colors.white.withValues(alpha: 0.18)
                : Colors.black.withValues(alpha: 0.12);

            final buttonBackground = isDark ? Colors.white : Colors.black;
            final buttonText = isDark ? Colors.black : Colors.white;

            Widget checkoutButton({
              required String title,
              required VoidCallback onTap,
            }) {
              return GestureDetector(
                onTap: onTap,
                child: Container(
                  width: double.infinity,
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: buttonBackground,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    title,
                    style: TextStyle(
                      color: buttonText,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            }

            Widget sectionTitle(String title) {
              return Text(
                title,
                style: TextStyle(
                  color: primaryText,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              );
            }

            Widget paymentInformationBox({
              required String label,
              required String value,
              required IconData icon,
            }) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: glassSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: glassBorder),
                ),
                child: Row(
                  children: [
                    Icon(icon, color: secondaryText, size: 19),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              color: secondaryText,
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            value,
                            style: TextStyle(
                              color: primaryText,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }

            Widget cardInputBox({
              required String label,
              required String hint,
              required IconData icon,
            }) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: glassSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: glassBorder),
                ),
                child: Row(
                  children: [
                    Icon(icon, color: secondaryText, size: 19),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              color: secondaryText,
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            hint,
                            style: TextStyle(
                              color: mutedText,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.lock_outline,
                      color: mutedText,
                      size: 15,
                    ),
                  ],
                ),
              );
            }

            return Container(
              height: MediaQuery.of(context).size.height * 0.55,
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(30),
                ),
                border: Border.all(color: glassBorder),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),

                  // DRAG INDICATOR

                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: mutedText,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  // HEADER

                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
                    child: Row(
                      children: [
                        if (showPaymentDetails)
                          GestureDetector(
                            onTap: () {
                              setSheetState(() {
                                showPaymentDetails = false;
                              });
                            },
                            child: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: secondaryText,
                              size: 19,
                            ),
                          ),
                        if (showPaymentDetails) const SizedBox(width: 13),
                        Expanded(
                          child: Text(
                            showPaymentDetails ? 'Payment Details' : 'Checkout',
                            style: TextStyle(
                              color: primaryText,
                              fontSize: 21,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'serif',
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.pop(sheetContext);
                          },
                          child: Icon(
                            Icons.close_rounded,
                            color: secondaryText,
                            size: 23,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Divider(
                    color: glassBorder,
                    height: 1,
                  ),

                  // CHECKOUT CONTENT

                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!showPaymentDetails) ...[
                            // DELIVERY INFORMATION

                            sectionTitle('Delivery Information'),

                            const SizedBox(height: 12),

                            _checkoutField(
                              controller: nameController,
                              hint: 'Full Name',
                              icon: Icons.person_outline,
                            ),

                            const SizedBox(height: 10),

                            _checkoutField(
                              controller: phoneController,
                              hint: 'Phone Number',
                              icon: Icons.phone_outlined,
                              keyboardType: TextInputType.phone,
                            ),

                            const SizedBox(height: 10),

                            _checkoutField(
                              controller: addressController,
                              hint: 'Delivery Address',
                              icon: Icons.location_on_outlined,
                            ),

                            const SizedBox(height: 10),

                            Row(
                              children: [
                                Expanded(
                                  child: _checkoutField(
                                    controller: cityController,
                                    hint: 'City',
                                    icon: Icons.location_city_outlined,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _checkoutField(
                                    controller: stateController,
                                    hint: 'State',
                                    icon: Icons.map_outlined,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 10),

                            _checkoutField(
                              controller: countryController,
                              hint: 'Country',
                              icon: Icons.public_outlined,
                            ),

                            const SizedBox(height: 22),

                            // ORDER SUMMARY

                            sectionTitle('Order Summary'),

                            const SizedBox(height: 12),

                            ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: glassSurface,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: glassBorder,
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        width: 65,
                                        height: 70,
                                        color: glassSurface,
                                        child: product.image.isNotEmpty
                                            ? Image.network(
                                                _getImageUrl(product.image),
                                                fit: BoxFit.contain,
                                                errorBuilder: (_, __, ___) {
                                                  return Icon(
                                                    Icons.image_outlined,
                                                    color: mutedText,
                                                  );
                                                },
                                              )
                                            : Icon(
                                                Icons.image_outlined,
                                                color: mutedText,
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            product.name,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: primaryText,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            'Size: ${product.size}',
                                            style: TextStyle(
                                              color: secondaryText,
                                              fontSize: 11,
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            _formatPrice(product.price),
                                            style: TextStyle(
                                              color: primaryText,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      'Qty: 1',
                                      style: TextStyle(
                                        color: secondaryText,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 18),

                            _checkoutPriceRow(
                              'Subtotal',
                              _formatPrice(product.price),
                            ),

                            const SizedBox(height: 9),

                            _checkoutPriceRow(
                              'Delivery Fee',
                              'Calculated at confirmation',
                            ),

                            const SizedBox(height: 12),

                            Divider(color: glassBorder),

                            const SizedBox(height: 8),

                            _checkoutPriceRow(
                              'Total',
                              _formatPrice(product.price),
                              isTotal: true,
                            ),

                            const SizedBox(height: 22),

                            // PAYMENT METHOD

                            sectionTitle('Payment Method'),

                            const SizedBox(height: 12),

                            ...[
                              'Bank Transfer',
                              'Card Payment',
                            ].map((method) {
                              final isSelected = selectedPayment == method;

                              return GestureDetector(
                                onTap: () {
                                  setSheetState(() {
                                    selectedPayment = method;
                                  });
                                },
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 13,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? (isDark
                                            ? Colors.white.withValues(
                                                alpha: 0.10,
                                              )
                                            : Colors.black.withValues(
                                                alpha: 0.06,
                                              ))
                                        : glassSurface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isSelected
                                          ? primaryText.withValues(alpha: 0.55)
                                          : glassBorder,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        method == 'Bank Transfer'
                                            ? Icons.account_balance_outlined
                                            : Icons.credit_card_outlined,
                                        color: primaryText,
                                        size: 19,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          method,
                                          style: TextStyle(
                                            color: primaryText,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        isSelected
                                            ? Icons.radio_button_checked
                                            : Icons.radio_button_off,
                                        color: primaryText,
                                        size: 19,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),

                            if (showDeliveryError) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: Colors.red.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.red.withValues(alpha: 0.5),
                                  ),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(
                                      Icons.error_outline_rounded,
                                      color: Colors.redAccent,
                                      size: 20,
                                    ),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Please complete all delivery information before continuing.',
                                        style: TextStyle(
                                          color: Colors.redAccent,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: 18),

                            // CONTINUE BUTTON

                            checkoutButton(
                              title: 'Continue',
                              onTap: () {
                                if (nameController.text.trim().isEmpty ||
                                    phoneController.text.trim().isEmpty ||
                                    addressController.text.trim().isEmpty ||
                                    cityController.text.trim().isEmpty ||
                                    stateController.text.trim().isEmpty ||
                                    countryController.text.trim().isEmpty) {
                                  setSheetState(() {
                                    showDeliveryError = true;
                                  });
                                  return;
                                }

                                setSheetState(() {
                                  showDeliveryError = false;
                                  showPaymentDetails = true;
                                });
                              },
                            ),
                          ] else ...[
                            // PAYMENT DETAILS

                            Text(
                              selectedPayment == 'Bank Transfer'
                                  ? 'Bank Transfer'
                                  : 'Card Payment',
                              style: TextStyle(
                                color: primaryText,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),

                            const SizedBox(height: 8),

                            Text(
                              selectedPayment == 'Bank Transfer'
                                  ? 'Use the account details below to make your transfer.'
                                  : 'Fill in your card information to continue.',
                              style: TextStyle(
                                color: secondaryText,
                                fontSize: 12,
                              ),
                            ),

                            const SizedBox(height: 20),

                            if (selectedPayment == 'Bank Transfer') ...[
                              paymentInformationBox(
                                label: 'Bank Name',
                                value: 'DEMO BANK',
                                icon: Icons.account_balance_outlined,
                              ),
                              paymentInformationBox(
                                label: 'Account Name',
                                value: 'VELORIA FASHION WORLD',
                                icon: Icons.person_outline,
                              ),
                              paymentInformationBox(
                                label: 'Account Number',
                                value: '123#########',
                                icon: Icons.numbers_rounded,
                              ),
                              const SizedBox(height: 5),
                              Container(
                                padding: const EdgeInsets.all(13),
                                decoration: BoxDecoration(
                                  color: glassSurface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: glassBorder),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      color: secondaryText,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'These are demonstration bank details. Actual payment information will be added later.',
                                        style: TextStyle(
                                          color: secondaryText,
                                          fontSize: 11,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ] else ...[
                              // NON-EDITABLE CARD DESIGN

                              Container(
                                width: double.infinity,
                                height: 165,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.black.withValues(alpha: 0.45)
                                      : const Color(0xFFECECEC),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: glassBorder,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'VELORIA',
                                          style: TextStyle(
                                            color: primaryText,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 2,
                                          ),
                                        ),
                                        Icon(
                                          Icons.credit_card_rounded,
                                          color: secondaryText,
                                          size: 27,
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '••••  ••••  ••••  ••••',
                                      style: TextStyle(
                                        color: primaryText,
                                        fontSize: 20,
                                        letterSpacing: 2,
                                      ),
                                    ),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'CARD HOLDER',
                                              style: TextStyle(
                                                color: secondaryText,
                                                fontSize: 8,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'YOUR NAME',
                                              style: TextStyle(
                                                color: primaryText,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'EXPIRES',
                                              style: TextStyle(
                                                color: secondaryText,
                                                fontSize: 8,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '•• / ••',
                                              style: TextStyle(
                                                color: primaryText,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 18),

                              // NON-EDITABLE CARD FIELDS

                              cardInputBox(
                                label: 'Cardholder Name',
                                hint: 'Enter cardholder name',
                                icon: Icons.person_outline,
                              ),

                              cardInputBox(
                                label: 'Card Number',
                                hint: '0000 0000 0000 0000',
                                icon: Icons.credit_card_outlined,
                              ),

                              Row(
                                children: [
                                  Expanded(
                                    child: cardInputBox(
                                      label: 'Expiry Date',
                                      hint: 'MM / YY',
                                      icon: Icons.calendar_today_outlined,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: cardInputBox(
                                      label: 'CVV',
                                      hint: '•••',
                                      icon: Icons.lock_outline,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 3),

                              Text(
                                'Card payment will be activated when the payment gateway is connected.',
                                style: TextStyle(
                                  color: secondaryText,
                                  fontSize: 11,
                                  height: 1.4,
                                ),
                              ),
                            ],

                            const SizedBox(height: 22),

                            // ORDER TOTAL

                            _checkoutPriceRow(
                              'Order Total',
                              _formatPrice(product.price),
                              isTotal: true,
                            ),

                            const SizedBox(height: 20),

                            // CHECKOUT BUTTON

                            checkoutButton(
                              title:
                                  isSubmitting ? 'Processing...' : 'Checkout',
                              onTap: isSubmitting
                                  ? () {}
                                  : () async {
                                      setSheetState(() {
                                        isSubmitting = true;
                                      });

                                      try {
                                        await OrderService.createOrder(
                                          productId: _selectedProduct.id,
                                          quantity: 1,
                                          shippingAddress: {
                                            'full_name':
                                                nameController.text.trim(),
                                            'phone_number':
                                                phoneController.text.trim(),
                                            'street_address':
                                                addressController.text.trim(),
                                            'city': cityController.text.trim(),
                                            'state':
                                                stateController.text.trim(),
                                            'country':
                                                countryController.text.trim(),
                                          },
                                          paymentMethod: selectedPayment,
                                        );

                                        if (!mounted) return;

                                        Navigator.pop(sheetContext);

                                        _showMessage(
                                          'Your order has been placed successfully!',
                                        );
                                      } catch (error) {
                                        setSheetState(() {
                                          isSubmitting = false;
                                        });

                                        if (!mounted) return;

                                        _showMessage(
                                          error.toString().replaceFirst(
                                                'Exception: ',
                                                '',
                                              ),
                                        );
                                      }
                                    },
                            ),
                          ],
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      nameController.dispose();
      phoneController.dispose();
      addressController.dispose();
      cityController.dispose();
      stateController.dispose();
      countryController.dispose();
    });
  }

// CHECKOUT INPUT FIELD

  Widget _checkoutField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    final textColor = isDarkMode ? Colors.white : Colors.black;
    final hintColor = isDarkMode ? Colors.white54 : Colors.black45;
    final iconColor = isDarkMode ? Colors.white60 : Colors.black54;

    final fieldBackground = isDarkMode
        ? Colors.white.withValues(alpha: 0.05)
        : const Color(0xFFF2F2F2);

    final borderColor = isDarkMode
        ? Colors.white.withValues(alpha: 0.18)
        : Colors.black.withValues(alpha: 0.15);

    return Container(
      decoration: BoxDecoration(
        color: fieldBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
        ),
        cursorColor: textColor,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: hintColor,
            fontSize: 12,
          ),
          prefixIcon: Icon(
            icon,
            color: iconColor,
            size: 18,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 14,
          ),
        ),
      ),
    );
  }

// CHECKOUT PRICE ROW

  Widget _checkoutPriceRow(
    String label,
    String amount, {
    bool isTotal = false,
  }) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    final primaryColor = isDarkMode ? Colors.white : Colors.black;
    final secondaryColor = isDarkMode ? Colors.white60 : Colors.black54;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isTotal ? primaryColor : secondaryColor,
              fontSize: isTotal ? 14 : 12,
              fontWeight: isTotal ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              color: primaryColor,
              fontSize: isTotal ? 15 : 12,
              fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBackground,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: Container(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: _isDarkMode ? 0.08 : 0.035,
                      ),
                      blurRadius: 30,
                      spreadRadius: 2,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // HEADER

                    SizedBox(
                      height: 43,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Center(
                            child: Text(
                              'Products',
                              style: TextStyle(
                                color: _primaryText,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'serif',
                              ),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _buildTopButton(
                              Icons.arrow_back_ios_rounded,
                              () => Navigator.pop(context),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // MAIN PRODUCT IMAGE

                    Expanded(
                      flex: 5,
                      child: _buildMainProductImage(),
                    ),

                    const SizedBox(height: 10),

                    // PRODUCT THUMBNAILS

                    SizedBox(
                      height: 100,
                      child: _buildProductThumbnails(),
                    ),

                    const SizedBox(height: 10),

                    // PRODUCT INFORMATION

                    Expanded(
                      flex: 6,
                      child: _buildProductInformation(),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // MAIN PRODUCT IMAGE

  Widget _buildMainProductImage() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 12,
          sigmaY: 12,
        ),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: _glassSurface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: _glassBorder,
              width: 1.1,
            ),
            boxShadow: _isDarkMode
                ? []
                : [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: _isDarkMode ? 0.16 : 0.09,
                      ),
                      blurRadius: 22,
                      spreadRadius: 1,
                      offset: const Offset(0, 7),
                    ),
                  ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (_selectedProduct.image.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Image.network(
                    _getImageUrl(_selectedProduct.image),
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) {
                      return Icon(
                        Icons.image_not_supported_outlined,
                        color: _secondaryText,
                        size: 45,
                      );
                    },
                  ),
                )
              else
                Icon(
                  Icons.image_outlined,
                  color: _secondaryText,
                  size: 45,
                ),

              // FAVOURITE BUTTON

              Positioned(
                top: 14,
                right: 14,
                child: GestureDetector(
                  onTap: _toggleFavorite,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(
                        sigmaX: 12,
                        sigmaY: 12,
                      ),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: _isDarkMode
                              ? Colors.black.withValues(alpha: 0.35)
                              : Colors.white.withValues(alpha: 0.8),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                            width: 1,
                          ),
                        ),
                        child: Icon(
                          _favorites.contains(_selectedProduct.id)
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: _favorites.contains(_selectedProduct.id)
                              ? Colors.red
                              : _primaryText,
                          size: 22,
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
    );
  }

  // PRODUCT THUMBNAILS

  Widget _buildProductThumbnails() {
    final products = _thumbnailProducts;

    return LayoutBuilder(
      builder: (context, constraints) {
        const double itemWidth = 90;

        final double sidePadding = (constraints.maxWidth - itemWidth) / 2;

        return ListView.builder(
          controller: _thumbnailScrollController,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: products.length,
          padding: EdgeInsets.symmetric(
            horizontal: sidePadding > 0 ? sidePadding : 0,
          ),
          itemBuilder: (context, index) {
            final product = products[index];

            final bool isSelected = product.id == _selectedProduct.id;

            final double circleSize = isSelected ? 92 : 65;

            return SizedBox(
              width: itemWidth,
              child: Center(
                child: GestureDetector(
                  onTap: () {
                    _selectProduct(
                      product,
                      index,
                      constraints.maxWidth,
                    );
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeInOut,
                    width: circleSize,
                    height: circleSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isDarkMode
                          ? Colors.black.withValues(alpha: 0.35)
                          : Colors.white.withValues(alpha: 0.8),
                      border: Border.all(
                        color: isSelected
                            ? (_isDarkMode
                                ? Colors.white.withValues(alpha: 0.75)
                                : Colors.black.withValues(alpha: 0.55))
                            : (_isDarkMode
                                ? Colors.white.withValues(alpha: 0.25)
                                : Colors.black.withValues(alpha: 0.10)),
                        width: isSelected ? 1.5 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: _isDarkMode ? 0.18 : 0.09,
                          ),
                          blurRadius: isSelected ? 15 : 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(
                          sigmaX: 12,
                          sigmaY: 12,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: product.image.isNotEmpty
                              ? Image.network(
                                  _getImageUrl(product.image),
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) {
                                    return Icon(
                                      Icons.image_not_supported_outlined,
                                      color: _secondaryText,
                                      size: 22,
                                    );
                                  },
                                )
                              : Icon(
                                  Icons.image_outlined,
                                  color: _secondaryText,
                                  size: 22,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // PRODUCT INFORMATION

  Widget _buildProductInformation() {
    final bool dark = _isDarkMode;

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 12,
          sigmaY: 12,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 13),
          decoration: BoxDecoration(
            color: dark
                ? Colors.black.withValues(alpha: 0.35)
                : Colors.white.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: dark
                  ? Colors.white.withValues(alpha: 0.25)
                  : Colors.white.withValues(alpha: 0.95),
              width: 1.1,
            ),
            boxShadow: dark
                ? []
                : [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: dark ? 0.16 : 0.09,
                      ),
                      blurRadius: 24,
                      spreadRadius: 1,
                      offset: const Offset(0, 7),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // SCROLLABLE PRODUCT INFORMATION

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // PRODUCT NAME AND PRICE

                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              _selectedProduct.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _primaryText,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _formatPrice(_selectedProduct.price),
                            style: TextStyle(
                              color: _primaryText,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      // CATEGORY

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: dark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.black.withValues(alpha: 0.045),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: dark
                                ? Colors.white.withValues(alpha: 0.18)
                                : Colors.black.withValues(alpha: 0.07),
                          ),
                        ),
                        child: Text(
                          _selectedProduct.category,
                          style: TextStyle(
                            color: _secondaryText,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),

                      const SizedBox(height: 13),

                      // PRODUCT INFORMATION

                      Text(
                        'Product Information',
                        style: TextStyle(
                          color: _primaryText,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 10),

                      // FIRST ROW

                      Row(
                        children: [
                          Expanded(
                            child: _buildCompactDetail(
                              'Brand',
                              _selectedProduct.brand,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildCompactDetail(
                              'Size',
                              _selectedProduct.size,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 9),

                      // SECOND ROW

                      Row(
                        children: [
                          Expanded(
                            child: _buildCompactDetail(
                              'Condition',
                              _selectedProduct.condition,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildCompactDetail(
                              'Available Stock',
                              _selectedProduct.stock.toString(),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 9),

                      // STORE

                      _buildCompactDetail(
                        'Store',
                        _selectedProduct.storeName,
                      ),

                      const SizedBox(height: 13),

                      Divider(
                        color: dark
                            ? Colors.white.withValues(alpha: 0.18)
                            : Colors.black.withValues(alpha: 0.10),
                        height: 1,
                      ),

                      const SizedBox(height: 11),

                      // PRODUCT DESCRIPTION

                      Text(
                        'Product Description',
                        style: TextStyle(
                          color: _primaryText,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 7),

                      Text(
                        _selectedProduct.description.isNotEmpty
                            ? _selectedProduct.description
                            : 'No product description available.',
                        style: TextStyle(
                          color: _secondaryText,
                          fontSize: 11,
                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // FIXED ACTION BUTTONS

              Row(
                children: [
                  // ADD TO CART

                  Expanded(
                    child: GestureDetector(
                      onTap: _addToCart,
                      child: Container(
                        height: 43,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: dark
                              ? Colors.black.withValues(alpha: 0.35)
                              : Colors.white.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(25),
                          border: Border.all(
                            color: dark
                                ? Colors.white.withValues(alpha: 0.30)
                                : Colors.black.withValues(alpha: 0.20),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.shopping_bag_outlined,
                              color: _primaryText,
                              size: 17,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              'Add to Cart',
                              style: TextStyle(
                                color: _primaryText,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  // SHOP NOW

                  Expanded(
                    child: GestureDetector(
                      onTap: _buyNow,
                      child: Container(
                        height: 43,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: dark ? Colors.white : const Color(0xFF171717),
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: Text(
                          'Shop Now',
                          style: TextStyle(
                            color: dark ? Colors.black : Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactDetail(String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: _glassSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _glassBorder,
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: _isDarkMode ? 0.14 : 0.07,
            ),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: _secondaryText,
              fontSize: 9,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value.isNotEmpty ? value : 'Not specified',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _primaryText,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopButton(
    IconData icon,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 12,
            sigmaY: 12,
          ),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _isDarkMode
                  ? Colors.black.withValues(alpha: 0.35)
                  : Colors.white.withValues(alpha: 0.8),
              shape: BoxShape.circle,
              border: Border.all(
                color: _isDarkMode
                    ? Colors.white.withValues(alpha: 0.25)
                    : Colors.white.withValues(alpha: 0.9),
                width: 1,
              ),
            ),
            child: Icon(
              icon,
              color: _primaryText,
              size: 18,
            ),
          ),
        ),
      ),
    );
  }
}
