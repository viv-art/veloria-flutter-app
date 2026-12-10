import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../data/services/shipping_address_service.dart';

class AddShippingAddressScreen extends StatefulWidget {
  final Map<String, dynamic>? existingAddress;

  const AddShippingAddressScreen({
    super.key,
    this.existingAddress,
  });

  @override
  State<AddShippingAddressScreen> createState() =>
      _AddShippingAddressScreenState();
}

class _AddShippingAddressScreenState extends State<AddShippingAddressScreen> {
  static const Color _deepGreen = Color(0xFFF5F5F5);
  static const Color _cardGreen = Colors.white;
  static const Color _accentGreen = Color(0xFF171717);
  static const Color _softGreen = Color(0xFFEAEAEA);

  final _formKey = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _countryController = TextEditingController();
  final _stateController = TextEditingController();
  final _cityController = TextEditingController();
  final _addressController = TextEditingController();
  final _postalCodeController = TextEditingController();

  bool _isDefaultAddress = false;
  bool _isSaving = false;

  bool get _isEditing => widget.existingAddress != null;

  @override
  void initState() {
    super.initState();

    final address = widget.existingAddress;

    if (address != null) {
      _fullNameController.text = address['full_name'] ?? '';
      _phoneController.text = address['phone_number'] ?? '';
      _countryController.text = address['country'] ?? '';
      _stateController.text = address['state'] ?? '';
      _cityController.text = address['city'] ?? '';
      _addressController.text = address['street_address'] ?? '';
      _postalCodeController.text = address['postal_code'] ?? '';
      _isDefaultAddress = address['is_default'] == true;
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _countryController.dispose();
    _stateController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    _postalCodeController.dispose();
    super.dispose();
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool requiredField = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: TextCapitalization.words,
        style: const TextStyle(
          color: _accentGreen,
          fontSize: 15,
        ),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: const TextStyle(
            color: Colors.grey,
          ),
          hintStyle: const TextStyle(
            color: Colors.grey,
            fontSize: 14,
          ),
          prefixIcon: Icon(
            icon,
            color: _accentGreen,
          ),
          filled: true,
          fillColor: _cardGreen,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(
              color: _softGreen,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(
              color: _softGreen,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(
              color: _accentGreen,
              width: 1.8,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(
              color: Colors.red,
            ),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(
              color: Colors.red,
              width: 1.5,
            ),
          ),
        ),
        validator: (value) {
          if (requiredField && (value == null || value.trim().isEmpty)) {
            return 'Please enter $label';
          }

          return null;
        },
      ),
    );
  }

  Future<void> _saveAddress() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final address = {
        'full_name': _fullNameController.text.trim(),
        'phone_number': _phoneController.text.trim(),
        'country': _countryController.text.trim(),
        'state': _stateController.text.trim(),
        'city': _cityController.text.trim(),
        'street_address': _addressController.text.trim(),
        'postal_code': _postalCodeController.text.trim(),
        'is_default': _isDefaultAddress,
      };

      if (_isEditing) {
        await ShippingAddressService.updateAddress(
          widget.existingAddress!['id'].toString(),
          address,
        );
      } else {
        await ShippingAddressService.addAddress(address);
      }

      Get.back(result: true);

      Get.snackbar(
        'Success',
        _isEditing
            ? 'Shipping address updated successfully.'
            : 'Shipping address saved successfully.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (error) {
      Get.snackbar(
        'Error',
        error.toString().replaceFirst('Exception: ', ''),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _deepGreen,
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Address' : 'Add New Address',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: _accentGreen,
          ),
        ),
        backgroundColor: _deepGreen,
        foregroundColor: _accentGreen,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              Text(
                _isEditing
                    ? 'Update Delivery Information'
                    : 'Delivery Information',
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: _accentGreen,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter the address where you would like your orders delivered.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 24),
              _buildTextField(
                label: 'Full Name',
                hint: 'Name of the recipient',
                controller: _fullNameController,
                icon: Icons.person_outline,
              ),
              _buildTextField(
                label: 'Phone Number',
                hint: 'Delivery contact number',
                controller: _phoneController,
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
              ),
              _buildTextField(
                label: 'Country',
                hint: 'Enter your country',
                controller: _countryController,
                icon: Icons.public_outlined,
              ),
              _buildTextField(
                label: 'State',
                hint: 'Enter your state',
                controller: _stateController,
                icon: Icons.map_outlined,
              ),
              _buildTextField(
                label: 'City',
                hint: 'Enter your city',
                controller: _cityController,
                icon: Icons.location_city_outlined,
              ),
              _buildTextField(
                label: 'Street Address',
                hint: 'House number and street name',
                controller: _addressController,
                icon: Icons.home_outlined,
              ),
              _buildTextField(
                label: 'Postcode',
                hint: 'Enter postcode if applicable',
                controller: _postalCodeController,
                icon: Icons.markunread_mailbox_outlined,
                requiredField: false,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveAddress,
                  icon: Icon(
                    _isEditing ? Icons.edit_outlined : Icons.save_outlined,
                  ),
                  label: Text(
                    _isSaving
                        ? 'Please wait...'
                        : _isEditing
                            ? 'Update Address'
                            : 'Save Address',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey,
                    disabledForegroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 17),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
