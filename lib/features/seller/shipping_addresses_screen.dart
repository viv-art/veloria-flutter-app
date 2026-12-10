import 'dart:ui';
import 'package:flutter/material.dart';
import '../../data/services/shipping_address_service.dart';
import 'add_shipping-address_screen.dart';

class ShippingAddressesScreen {
  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.45),
      isScrollControlled: true,
      builder: (_) => _ShippingAddressesSheet(parentContext: context),
    );
  }
}

class _ShippingAddressesSheet extends StatefulWidget {
  final BuildContext parentContext;

  const _ShippingAddressesSheet({required this.parentContext});

  @override
  State<_ShippingAddressesSheet> createState() =>
      _ShippingAddressesSheetState();
}

class _ShippingAddressesSheetState extends State<_ShippingAddressesSheet> {
  late Future<List<dynamic>> _addressesFuture;

  @override
  void initState() {
    super.initState();
    _loadAddresses();
  }

  void _loadAddresses() {
    _addressesFuture = ShippingAddressService.getAddresses();
  }

  void _refreshAddresses() {
    setState(() => _loadAddresses());
  }

  Future<void> _openAddressForm(Map<String, dynamic>? address) async {
    Navigator.pop(context);

    final result = await Navigator.push<bool>(
      widget.parentContext,
      MaterialPageRoute(
        builder: (_) => AddShippingAddressScreen(
          existingAddress: address,
        ),
      ),
    );

    if (result == true && widget.parentContext.mounted) {
      ShippingAddressesScreen.show(widget.parentContext);
    }
  }

  Future<void> _deleteAddress(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          'Delete Address',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          'Are you sure you want to delete this shipping address?',
          style: TextStyle(
            color: Colors.black87,
          ),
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
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await ShippingAddressService.deleteAddress(id);

      if (!mounted) return;

      _refreshAddresses();

      ScaffoldMessenger.of(widget.parentContext).showSnackBar(
        const SnackBar(
          content: Text('Address deleted successfully.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not delete address: $e'),
        ),
      );
    }
  }

  Widget _buildDetailContainer(String label, String value) {
    if (value.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFE5E5E5),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.black54,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressCard(Map<String, dynamic> address) {
    final name = address['full_name']?.toString() ?? '';
    final phone = address['phone_number']?.toString() ?? '';
    final street = address['street_address']?.toString() ?? '';
    final city = address['city']?.toString() ?? '';
    final state = address['state']?.toString() ?? '';
    final country = address['country']?.toString() ?? '';
    final postal = address['postal_code']?.toString() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Saved Address',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Delete address',
              onPressed: () => _deleteAddress(
                address['id'].toString(),
              ),
              icon: const Icon(
                Icons.delete_outline,
                color: Colors.red,
                size: 23,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        _buildDetailContainer('Full Name', name),
        _buildDetailContainer('Phone Number', phone),
        _buildDetailContainer('Street Address', street),
        _buildDetailContainer('City', city),
        _buildDetailContainer('State', state),
        _buildDetailContainer('Country', country),
        _buildDetailContainer('Postal Code', postal),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(26),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 18,
          sigmaY: 18,
        ),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(26),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                const SizedBox(height: 18),

                const Icon(
                  Icons.location_on_outlined,
                  size: 36,
                  color: Colors.black,
                ),

                const SizedBox(height: 8),

                const Text(
                  'Your Shipping Address',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),

                const SizedBox(height: 5),

                const Text(
                  'Manage your delivery address for faster checkout.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.black54,
                  ),
                ),

                const SizedBox(height: 18),

                Flexible(
                  child: FutureBuilder<List<dynamic>>(
                    future: _addressesFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SizedBox(
                          height: 75,
                          child: Center(
                            child: CircularProgressIndicator(
                              color: Colors.black,
                            ),
                          ),
                        );
                      }

                      if (snapshot.hasError) {
                        return SizedBox(
                          height: 75,
                          child: Center(
                            child: TextButton(
                              onPressed: _refreshAddresses,
                              child: const Text(
                                'Could not load address. Try again.',
                                style: TextStyle(
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ),
                        );
                      }

                      final addresses = snapshot.data ?? [];

                      if (addresses.isEmpty) {
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFE5E5E5),
                            ),
                          ),
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.location_off_outlined,
                                size: 32,
                                color: Colors.black54,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'You have not added a shipping address yet.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.black87,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      final address =
                          Map<String, dynamic>.from(addresses.first);

                      return SingleChildScrollView(
                        child: _buildAddressCard(address),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 14),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FutureBuilder<List<dynamic>>(
                    future: _addressesFuture,
                    builder: (context, snapshot) {
                      final hasAddress =
                          snapshot.hasData && snapshot.data!.isNotEmpty;

                      return ElevatedButton(
                        onPressed:
                            snapshot.connectionState == ConnectionState.waiting
                                ? null
                                : () {
                                    if (hasAddress) {
                                      _openAddressForm(
                                        Map<String, dynamic>.from(
                                          snapshot.data!.first,
                                        ),
                                      );
                                    } else {
                                      _openAddressForm(null);
                                    }
                                  },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.black26,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          hasAddress ? 'Edit Address' : 'Add New Address',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
