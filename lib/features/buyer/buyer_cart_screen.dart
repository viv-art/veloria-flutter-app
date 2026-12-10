import 'package:flutter/material.dart';
import '../../data/services/order_service.dart';
import '../../data/services/cart_service.dart';
import '../../data/services/product_service.dart';

class BuyerCartScreen extends StatefulWidget {
  final bool openCheckoutOnLoad;

  const BuyerCartScreen({
    super.key,
    this.openCheckoutOnLoad = false,
  });

  @override
  State<BuyerCartScreen> createState() => _BuyerCartScreenState();
}

class _BuyerCartScreenState extends State<BuyerCartScreen> {
  bool _isLoading = true;
  bool _checkoutOpened = false;
  String? _errorMessage;

  List<Map<String, dynamic>> _items = [];
  double _subtotal = 0;

  final Set<String> _busyItems = {};

  @override
  void initState() {
    super.initState();
    _loadCart();
  }

  String _formatPrice(double amount) {
    final formatted = amount.toStringAsFixed(0);

    final result = formatted.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );

    return '₦$result';
  }

  Future<void> _loadCart() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await CartService.getCart();

      if (!mounted) return;

      setState(() {
        _items = result['items'];

        _subtotal = double.tryParse(
              result['subtotal'].toString(),
            ) ??
            0;

        _isLoading = false;
      });

      if (widget.openCheckoutOnLoad && !_checkoutOpened && _items.isNotEmpty) {
        _checkoutOpened = true;

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _showCartCheckout();
          }
        });
      }
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');

        _isLoading = false;
      });
    }
  }

  Future<void> _showCartCheckout() async {
    if (_items.isEmpty) return;

    final orderPlaced = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (_) {
        return CartCheckoutSheet(
          subtotal: _subtotal,
          items: _items,
          formatPrice: _formatPrice,
        );
      },
    );

    if (!mounted || orderPlaced != true) return;

    await _loadCart();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Your order has been placed successfully!',
        ),
      ),
    );
  }

  Future<void> _updateQuantity(
    Map<String, dynamic> item,
    int newQuantity,
  ) async {
    final itemId = item['cart_item_id'].toString();

    if (newQuantity < 1) return;

    setState(() {
      _busyItems.add(itemId);
    });

    try {
      await CartService.updateQuantity(
        cartItemId: itemId,
        quantity: newQuantity,
      );

      await _loadCart();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyItems.remove(itemId);
        });
      }
    }
  }

  Future<void> _removeItem(
    Map<String, dynamic> item,
  ) async {
    final itemId = item['cart_item_id'].toString();

    setState(() {
      _busyItems.add(itemId);
    });

    try {
      await CartService.removeFromCart(
        cartItemId: itemId,
      );

      await _loadCart();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product removed from cart.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyItems.remove(itemId);
        });
      }
    }
  }

  String? _getProductImage(Map<String, dynamic> item) {
    final imageUrl = item['image_url']?.toString();

    if (imageUrl != null && imageUrl.isNotEmpty) {
      return ProductService.getImageUrl(imageUrl);
    }

    final images = item['image_urls'];

    if (images is List && images.isNotEmpty) {
      return ProductService.getImageUrl(
        images.first.toString(),
      );
    }

    return null;
  }

  Widget _buildEmptyCart(
    Color textColor,
    Color subtitleColor,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.shopping_cart_outlined,
              size: 75,
              color: subtitleColor,
            ),
            const SizedBox(height: 20),
            Text(
              'Your cart is empty',
              style: TextStyle(
                color: textColor,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Products you add to your cart will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: subtitleColor,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 22),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Continue Shopping'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartItem(
    Map<String, dynamic> item,
    Color cardBg,
    Color textColor,
    Color subtitleColor,
    bool isDark,
  ) {
    final itemId = item['cart_item_id'].toString();

    final name = item['name']?.toString() ?? 'Product';

    final storeName = item['store_name']?.toString() ?? 'Veloria Store';

    final price = double.tryParse(item['price'].toString()) ?? 0;

    final quantity = int.tryParse(item['quantity'].toString()) ?? 1;

    final stock = int.tryParse(item['stock'].toString()) ?? quantity;

    final imageUrl = _getProductImage(item);

    final isBusy = _busyItems.contains(itemId);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: imageUrl != null
                ? Image.network(
                    imageUrl,
                    width: 105,
                    height: 125,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) {
                      return Container(
                        width: 105,
                        height: 125,
                        color: Colors.grey.shade300,
                        child: const Icon(
                          Icons.image_not_supported,
                        ),
                      );
                    },
                  )
                : Container(
                    width: 105,
                    height: 125,
                    color: Colors.grey.shade300,
                    child: const Icon(
                      Icons.shopping_bag_outlined,
                    ),
                  ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  storeName,
                  style: TextStyle(
                    color: subtitleColor,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  _formatPrice(price),
                  style: TextStyle(
                    color: textColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _quantityButton(
                      icon: Icons.remove,
                      enabled: quantity > 1 && !isBusy,
                      onTap: () {
                        _updateQuantity(
                          item,
                          quantity - 1,
                        );
                      },
                      textColor: textColor,
                      isDark: isDark,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                      ),
                      child: Text(
                        '$quantity',
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _quantityButton(
                      icon: Icons.add,
                      enabled: quantity < stock && !isBusy,
                      onTap: () {
                        _updateQuantity(
                          item,
                          quantity + 1,
                        );
                      },
                      textColor: textColor,
                      isDark: isDark,
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: isBusy ? null : () => _removeItem(item),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quantityButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
    required Color textColor,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 29,
        height: 29,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF303030) : const Color(0xFFEAEAEA),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(
          icon,
          size: 17,
          color: enabled ? textColor : Colors.grey,
        ),
      ),
    );
  }

  Widget _buildCheckoutSummary(
    Color cardBg,
    Color textColor,
    Color subtitleColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Subtotal',
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 14,
                ),
              ),
              Text(
                _formatPrice(_subtotal),
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Delivery fee',
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 13,
                ),
              ),
              Text(
                'Calculated at checkout',
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const Divider(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total',
                style: TextStyle(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                _formatPrice(_subtotal),
                style: TextStyle(
                  color: textColor,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _items.isEmpty ? null : _showCartCheckout,
              style: ElevatedButton.styleFrom(
                backgroundColor: textColor,
                foregroundColor: cardBg,
                padding: const EdgeInsets.symmetric(
                  vertical: 17,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: const Text(
                'Shop Now',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bg = isDark ? const Color(0xFF121212) : const Color(0xFFF4F4F6);

    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;

    final textColor = isDark ? Colors.white : Colors.black87;

    final subtitleColor = isDark ? Colors.white60 : Colors.black54;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: textColor,
            size: 20,
          ),
        ),
        title: Text(
          'My Cart',
          style: TextStyle(
            color: textColor,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _loadCart,
            icon: Icon(
              Icons.refresh_rounded,
              color: textColor,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: textColor,
              ),
            )
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(25),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 45,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 15),
                        ElevatedButton(
                          onPressed: _loadCart,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : _items.isEmpty
                  ? _buildEmptyCart(
                      textColor,
                      subtitleColor,
                    )
                  : RefreshIndicator(
                      onRefresh: _loadCart,
                      child: ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          Text(
                            '${_items.length} products in your cart',
                            style: TextStyle(
                              color: subtitleColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 17),
                          ..._items.map(
                            (item) => _buildCartItem(
                              item,
                              cardBg,
                              textColor,
                              subtitleColor,
                              isDark,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildCheckoutSummary(
                            cardBg,
                            textColor,
                            subtitleColor,
                          ),
                          const SizedBox(height: 25),
                        ],
                      ),
                    ),
    );
  }
// jggj
}

class CartCheckoutSheet extends StatefulWidget {
  final double subtotal;
  final List<Map<String, dynamic>> items;
  final String Function(double) formatPrice;

  const CartCheckoutSheet({
    super.key,
    required this.subtotal,
    required this.items,
    required this.formatPrice,
  });

  @override
  State<CartCheckoutSheet> createState() => _CartCheckoutSheetState();
}

class _CartCheckoutSheetState extends State<CartCheckoutSheet> {
  // CHECKOUT CONTROLLERS

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _countryController = TextEditingController();
  final TextEditingController _postalController = TextEditingController();

  String _selectedPayment = 'Bank Transfer';

  bool _isSubmitting = false;
  bool _showPaymentDetails = false;
  bool _showDeliveryError = false;

  // DISPOSE CONTROLLERS

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _countryController.dispose();
    _postalController.dispose();

    super.dispose();
  }

  // CHECKOUT INPUT FIELD

  Widget _checkoutField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final textColor = isDark ? Colors.white : Colors.black;
    final hintColor = isDark ? Colors.white54 : Colors.black45;
    final iconColor = isDark ? Colors.white60 : Colors.black54;

    final fieldBackground =
        isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF2F2F2);

    final borderColor = isDark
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
        enabled: !_isSubmitting,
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

  // SECTION TITLE

  Widget _sectionTitle(String title, Color color) {
    return Text(
      title,
      style: TextStyle(
        color: color,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  // PRICE ROW

  Widget _checkoutPriceRow(
    String label,
    String amount,
    Color primaryText,
    Color secondaryText, {
    bool isTotal = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isTotal ? primaryText : secondaryText,
              fontSize: isTotal ? 14 : 12,
              fontWeight: isTotal ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              color: primaryText,
              fontSize: isTotal ? 15 : 12,
              fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ORDER SUMMARY

  Widget _buildOrderSummary({
    required bool isDark,
    required Color primaryText,
    required Color secondaryText,
    required Color glassSurface,
    required Color glassBorder,
    required Color mutedText,
  }) {
    return Column(
      children: [
        ...widget.items.map((item) {
          final name = item['name']?.toString() ?? 'Product';

          final price = double.tryParse(item['price'].toString()) ?? 0;

          final quantity = int.tryParse(item['quantity'].toString()) ?? 1;

          final size = item['size']?.toString();

          final imageUrl = _getProductImage(item);

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: glassSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: glassBorder),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 65,
                    height: 70,
                    color: glassSurface,
                    child: imageUrl != null
                        ? Image.network(
                            imageUrl,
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: primaryText,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (size != null && size.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          'Size: $size',
                          style: TextStyle(
                            color: secondaryText,
                            fontSize: 11,
                          ),
                        ),
                      ],
                      const SizedBox(height: 5),
                      Text(
                        widget.formatPrice(price),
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
                  'Qty: $quantity',
                  style: TextStyle(
                    color: secondaryText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // PRODUCT IMAGE

  String? _getProductImage(Map<String, dynamic> item) {
    final imageUrl = item['image_url']?.toString();

    if (imageUrl != null && imageUrl.isNotEmpty) {
      return ProductService.getImageUrl(imageUrl);
    }

    final images = item['image_urls'];

    if (images is List && images.isNotEmpty) {
      return ProductService.getImageUrl(
        images.first.toString(),
      );
    }

    return null;
  }

  // PAYMENT INFORMATION BOX

  Widget _paymentInformationBox({
    required String label,
    required String value,
    required IconData icon,
    required Color primaryText,
    required Color secondaryText,
    required Color glassSurface,
    required Color glassBorder,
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
          Icon(
            icon,
            color: secondaryText,
            size: 19,
          ),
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

  // NON-EDITABLE CARD INPUT BOX

  Widget _cardInputBox({
    required String label,
    required String hint,
    required IconData icon,
    required Color secondaryText,
    required Color mutedText,
    required Color glassSurface,
    required Color glassBorder,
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
          Icon(
            icon,
            color: secondaryText,
            size: 19,
          ),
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

  // PAYMENT METHOD SELECTION

  Widget _buildPaymentMethods({
    required bool isDark,
    required Color primaryText,
    required Color glassSurface,
    required Color glassBorder,
  }) {
    return Column(
      children: [
        ...[
          'Bank Transfer',
          'Card Payment',
        ].map((method) {
          final isSelected = _selectedPayment == method;

          return GestureDetector(
            onTap: _isSubmitting
                ? null
                : () {
                    setState(() {
                      _selectedPayment = method;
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
                        ? Colors.white.withValues(alpha: 0.10)
                        : Colors.black.withValues(alpha: 0.06))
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
      ],
    );
  }

  // PLACE ORDER

  Future<void> _placeOrder() async {
    if (_isSubmitting) return;

    if (_nameController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty ||
        _addressController.text.trim().isEmpty ||
        _cityController.text.trim().isEmpty ||
        _stateController.text.trim().isEmpty ||
        _countryController.text.trim().isEmpty) {
      setState(() {
        _showDeliveryError = true;
      });

      return;
    }

    final shippingAddress = {
      'full_name': _nameController.text.trim(),
      'phone_number': _phoneController.text.trim(),
      'street_address': _addressController.text.trim(),
      'city': _cityController.text.trim(),
      'state': _stateController.text.trim(),
      'country': _countryController.text.trim(),
      'postal_code': _postalController.text.trim(),
    };

    final paymentMethod = _selectedPayment;

    setState(() {
      _isSubmitting = true;
    });

    try {
      await OrderService.checkoutCart(
        shippingAddress: shippingAddress,
        paymentMethod: paymentMethod,
      );

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst(
                  'Exception: ',
                  '',
                ),
          ),
        ),
      );
    }
  }

  // BUILD CHECKOUT

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final backgroundColor = isDark ? const Color(0xFF171717) : Colors.white;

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

    return Container(
      height: MediaQuery.of(context).size.height * 0.70,
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(30),
        ),
        border: Border.all(color: glassBorder),
      ),
      child: Column(
        children: [
          const SizedBox(height: 2),

          // DRAG INDICATOR

          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: mutedText,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

          // HEADER

          Padding(
            padding: const EdgeInsets.fromLTRB(0, 14, 0, 12),
            child: Row(
              children: [
                if (_showPaymentDetails) ...[
                  GestureDetector(
                    onTap: _isSubmitting
                        ? null
                        : () {
                            setState(() {
                              _showPaymentDetails = false;
                            });
                          },
                    child: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: secondaryText,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 13),
                ],
                Expanded(
                  child: Text(
                    _showPaymentDetails ? 'Payment Details' : 'Checkout',
                    style: TextStyle(
                      color: primaryText,
                      fontSize: 21,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'serif',
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _isSubmitting ? null : () => Navigator.pop(context),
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
              padding: const EdgeInsets.fromLTRB(0, 16, 0, 20),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!_showPaymentDetails) ...[
                    // DELIVERY INFORMATION

                    _sectionTitle(
                      'Delivery Information',
                      primaryText,
                    ),

                    const SizedBox(height: 12),

                    _checkoutField(
                      controller: _nameController,
                      hint: 'Full Name',
                      icon: Icons.person_outline,
                    ),

                    const SizedBox(height: 10),

                    _checkoutField(
                      controller: _phoneController,
                      hint: 'Phone Number',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                    ),

                    const SizedBox(height: 10),

                    _checkoutField(
                      controller: _addressController,
                      hint: 'Delivery Address',
                      icon: Icons.location_on_outlined,
                    ),

                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Expanded(
                          child: _checkoutField(
                            controller: _cityController,
                            hint: 'City',
                            icon: Icons.location_city_outlined,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _checkoutField(
                            controller: _stateController,
                            hint: 'State',
                            icon: Icons.map_outlined,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    _checkoutField(
                      controller: _countryController,
                      hint: 'Country',
                      icon: Icons.public_outlined,
                    ),

                    const SizedBox(height: 10),

                    _checkoutField(
                      controller: _postalController,
                      hint: 'Postal Code (Optional)',
                      icon: Icons.markunread_mailbox_outlined,
                      keyboardType: TextInputType.number,
                    ),

                    const SizedBox(height: 22),

                    // ORDER SUMMARY

                    _sectionTitle(
                      'Order Summary',
                      primaryText,
                    ),

                    const SizedBox(height: 12),

                    _buildOrderSummary(
                      isDark: isDark,
                      primaryText: primaryText,
                      secondaryText: secondaryText,
                      glassSurface: glassSurface,
                      glassBorder: glassBorder,
                      mutedText: mutedText,
                    ),

                    const SizedBox(height: 8),

                    _checkoutPriceRow(
                      'Subtotal',
                      widget.formatPrice(widget.subtotal),
                      primaryText,
                      secondaryText,
                    ),

                    const SizedBox(height: 9),

                    _checkoutPriceRow(
                      'Delivery Fee',
                      'Calculated at confirmation',
                      primaryText,
                      secondaryText,
                    ),

                    const SizedBox(height: 12),

                    Divider(color: glassBorder),

                    const SizedBox(height: 8),

                    _checkoutPriceRow(
                      'Total',
                      widget.formatPrice(widget.subtotal),
                      primaryText,
                      secondaryText,
                      isTotal: true,
                    ),

                    const SizedBox(height: 22),

                    // PAYMENT METHOD

                    _sectionTitle(
                      'Payment Method',
                      primaryText,
                    ),

                    const SizedBox(height: 12),

                    _buildPaymentMethods(
                      isDark: isDark,
                      primaryText: primaryText,
                      glassSurface: glassSurface,
                      glassBorder: glassBorder,
                    ),

                    // DELIVERY ERROR

                    if (_showDeliveryError) ...[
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

                    _buildActionButton(
                      title: 'Continue',
                      backgroundColor: buttonBackground,
                      textColor: buttonText,
                      onTap: () {
                        if (_nameController.text.trim().isEmpty ||
                            _phoneController.text.trim().isEmpty ||
                            _addressController.text.trim().isEmpty ||
                            _cityController.text.trim().isEmpty ||
                            _stateController.text.trim().isEmpty ||
                            _countryController.text.trim().isEmpty) {
                          setState(() {
                            _showDeliveryError = true;
                          });
                          return;
                        }

                        setState(() {
                          _showDeliveryError = false;
                          _showPaymentDetails = true;
                        });
                      },
                    ),
                  ] else ...[
                    // PAYMENT DETAILS SCREEN

                    Text(
                      _selectedPayment == 'Bank Transfer'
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
                      _selectedPayment == 'Bank Transfer'
                          ? 'Use the account details below to make your transfer.'
                          : 'Fill in your card information to continue.',
                      style: TextStyle(
                        color: secondaryText,
                        fontSize: 12,
                      ),
                    ),

                    const SizedBox(height: 20),

                    if (_selectedPayment == 'Bank Transfer') ...[
                      _paymentInformationBox(
                        label: 'Bank Name',
                        value: 'DEMO BANK',
                        icon: Icons.account_balance_outlined,
                        primaryText: primaryText,
                        secondaryText: secondaryText,
                        glassSurface: glassSurface,
                        glassBorder: glassBorder,
                      ),
                      _paymentInformationBox(
                        label: 'Account Name',
                        value: 'VELORIA FASHION WORLD',
                        icon: Icons.person_outline,
                        primaryText: primaryText,
                        secondaryText: secondaryText,
                        glassSurface: glassSurface,
                        glassBorder: glassBorder,
                      ),
                      _paymentInformationBox(
                        label: 'Account Number',
                        value: '123#########',
                        icon: Icons.numbers_rounded,
                        primaryText: primaryText,
                        secondaryText: secondaryText,
                        glassSurface: glassSurface,
                        glassBorder: glassBorder,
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
                      // CARD DESIGN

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
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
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

                      _cardInputBox(
                        label: 'Cardholder Name',
                        hint: 'Enter cardholder name',
                        icon: Icons.person_outline,
                        secondaryText: secondaryText,
                        mutedText: mutedText,
                        glassSurface: glassSurface,
                        glassBorder: glassBorder,
                      ),

                      _cardInputBox(
                        label: 'Card Number',
                        hint: '0000 0000 0000 0000',
                        icon: Icons.credit_card_outlined,
                        secondaryText: secondaryText,
                        mutedText: mutedText,
                        glassSurface: glassSurface,
                        glassBorder: glassBorder,
                      ),

                      Row(
                        children: [
                          Expanded(
                            child: _cardInputBox(
                              label: 'Expiry Date',
                              hint: 'MM / YY',
                              icon: Icons.calendar_today_outlined,
                              secondaryText: secondaryText,
                              mutedText: mutedText,
                              glassSurface: glassSurface,
                              glassBorder: glassBorder,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _cardInputBox(
                              label: 'CVV',
                              hint: '•••',
                              icon: Icons.lock_outline,
                              secondaryText: secondaryText,
                              mutedText: mutedText,
                              glassSurface: glassSurface,
                              glassBorder: glassBorder,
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
                      widget.formatPrice(widget.subtotal),
                      primaryText,
                      secondaryText,
                      isTotal: true,
                    ),

                    const SizedBox(height: 20),

                    // CHECKOUT BUTTON

                    _buildActionButton(
                      title: _isSubmitting ? 'Processing...' : 'Checkout',
                      backgroundColor: buttonBackground,
                      textColor: buttonText,
                      onTap: _isSubmitting ? null : _placeOrder,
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
  }

  // ACTION BUTTON

  Widget _buildActionButton({
    required String title,
    required Color backgroundColor,
    required Color textColor,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: onTap == null
              ? backgroundColor.withValues(alpha: 0.5)
              : backgroundColor,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: textColor,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
