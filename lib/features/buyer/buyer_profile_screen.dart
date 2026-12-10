import 'dart:typed_data';
import 'dart:ui';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../../../main.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/services/order_service.dart';
import '../../data/services/shipping_address_service.dart';
import '../../data/services/buyer_profile_service.dart';
import 'package:mia/features/authentication/data/auth_service.dart';
import 'package:mia/features/authentication/screens/login/login_screen.dart';

class BuyerProfileScreen extends StatefulWidget {
  const BuyerProfileScreen({super.key});

  @override
  State<BuyerProfileScreen> createState() => _BuyerProfileScreenState();
}

class _BuyerProfileScreenState extends State<BuyerProfileScreen> {
  String _name = '';
  String _email = '';

  Uint8List? _profileImage;
  String? _profileImageUrl;

  bool _isLoadingProfile = true;
  bool _isUploadingImage = false;
  bool _isLoggingOut = false;

  final List<String> _statuses = [
    'Pending',
    'Processing',
    'Confirmed',
    'Shipped',
    'Delivered',
    'Cancelled',
  ];
// BUYER ORDERS

  List<Map<String, dynamic>> _orders = [];

  bool _isLoadingOrders = false;

  String? _ordersError;

  Map<String, dynamic>? _shippingAddress;

  @override
  void initState() {
    super.initState();
    _loadBuyerProfile();
  }

  // THEME COLOURS

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _background =>
      _isDark ? const Color(0xFF080808) : const Color(0xFFF5F5F5);

  Color get _text => _isDark ? Colors.white : const Color(0xFF151515);

  Color get _muted => _isDark ? Colors.white60 : Colors.black54;

  Color get _glassColor => _isDark
      ? Colors.white.withValues(alpha: 0.055)
      : Colors.white.withValues(alpha: 0.65);

  Color get _border => _isDark
      ? Colors.white.withValues(alpha: 0.18)
      : Colors.black.withValues(alpha: 0.10);

  Color get _iconBackground => _isDark
      ? Colors.white.withValues(alpha: 0.08)
      : Colors.black.withValues(alpha: 0.045);

  // LOAD PROFILE

  Future<void> _loadBuyerProfile() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please log in to view your profile.');
      }

      final firestoreProfile = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final firestoreName = firestoreProfile.data()?['fullName'] as String?;

      var backendProfile = await BuyerProfileService.getBuyerProfile();

      if (backendProfile == null) {
        final initialName = firestoreName ?? user.displayName ?? '';

        backendProfile = await BuyerProfileService.saveBuyerProfile(
          fullName: initialName,
        );
      }

      List<dynamic> addresses = [];

      try {
        addresses = await ShippingAddressService.getAddresses();
      } catch (error) {
        debugPrint('Could not load shipping address: $error');
      }

      if (!mounted) return;

      setState(() {
        _name = (backendProfile?['full_name'] as String?) ??
            firestoreName ??
            user.displayName ??
            '';

        _email = user.email ?? '';

        _profileImageUrl = backendProfile?['profile_image_url'] as String?;

        _shippingAddress = addresses.isNotEmpty
            ? Map<String, dynamic>.from(addresses.first)
            : null;

        _isLoadingProfile = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoadingProfile = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load profile: $error'),
        ),
      );
    }
  }

  // LOAD BUYER ORDERS FROM BACKEND

  Future<void> _loadBuyerOrders() async {
    if (mounted) {
      setState(() {
        _isLoadingOrders = true;
        _ordersError = null;
      });
    }

    try {
      final orders = await OrderService.getMyOrders();

      if (!mounted) return;

      setState(() {
        _orders = orders;
        _isLoadingOrders = false;
      });

      debugPrint('BUYER ORDERS: ${_orders.length} orders retrieved.');
      debugPrint('BUYER ORDERS DATA: $_orders');
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _ordersError = error.toString().replaceFirst(
              'Exception: ',
              '',
            );

        _isLoadingOrders = false;
      });

      debugPrint('BUYER ORDERS ERROR: $error');
    }
  }

  // MAIN SCREEN

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 950),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                20,
                25,
                20,
                35,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 25),
                  _buildProfileCard(),
                  const SizedBox(height: 32),
                  _sectionHeading(
                    '',
                    'Your Account',
                  ),
                  const SizedBox(height: 16),
                  _buildOrdersSection(),
                  const SizedBox(height: 17),
                  _buildSavedSection(),
                  const SizedBox(height: 17),
                  _buildAddressSection(),
                  const SizedBox(height: 32),
                  _sectionHeading(
                    '',
                    'Your Store',
                  ),
                  const SizedBox(height: 16),
                  _buildSellerPageCard(),
                  const SizedBox(height: 32),
                  _buildSecuritySection(),
                  const SizedBox(height: 32),
                  _buildSettingsSection(),
                  const SizedBox(height: 32),
                  _buildSupportSection(),
                  const SizedBox(height: 32),
                  _buildLogoutButton(),
                  const SizedBox(height: 25),
                  Center(
                    child: Text(
                      'VELORIA FASHION WORLD',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 10,
                        letterSpacing: 2.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // GLASS CONTAINER

  Widget _glassContainer({
    required Widget child,
    double radius = 20,
    EdgeInsetsGeometry padding = const EdgeInsets.all(15),
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 12,
          sigmaY: 12,
        ),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: _glassColor,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: _border,
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }

  // HEADER

  Widget _buildHeader() {
    return Center(
      child: Column(
        children: [
          Text(
            'Profile',
            style: TextStyle(
              color: _text,
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Manage your account',
            style: TextStyle(
              color: _muted,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // PROFILE CARD

  Widget _buildProfileCard() {
    return _glassContainer(
      radius: 24,
      padding: const EdgeInsets.all(19),
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 76,
                height: 76,
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _isDark ? Colors.white70 : Colors.black54,
                    width: 1.5,
                  ),
                ),
                child: CircleAvatar(
                  backgroundColor: _iconBackground,
                  backgroundImage: _profileImage != null
                      ? MemoryImage(_profileImage!)
                      : (_profileImageUrl != null &&
                              _profileImageUrl!.isNotEmpty)
                          ? NetworkImage(_profileImageUrl!)
                          : null,
                  child: _isUploadingImage
                      ? CircularProgressIndicator(
                          color: _text,
                          strokeWidth: 2,
                        )
                      : _profileImage == null &&
                              (_profileImageUrl == null ||
                                  _profileImageUrl!.isEmpty)
                          ? Icon(
                              Icons.person_rounded,
                              size: 38,
                              color: _text,
                            )
                          : null,
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: GestureDetector(
                  onTap: _isUploadingImage ? null : _pickProfileImage,
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: _text,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _background,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.camera_alt_rounded,
                      size: 13,
                      color: _background,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _isLoadingProfile
                    ? SizedBox(
                        width: 120,
                        height: 16,
                        child: LinearProgressIndicator(
                          backgroundColor: _border,
                          valueColor: AlwaysStoppedAnimation(_text),
                        ),
                      )
                    : Text(
                        _name.isEmpty ? 'Veloria Member' : _name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _text,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                const SizedBox(height: 5),
                Text(
                  _email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'VELORIA MEMBER',
                  style: TextStyle(
                    fontSize: 9,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800,
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _editProfile,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _iconBackground,
                shape: BoxShape.circle,
                border: Border.all(color: _border),
              ),
              child: Icon(
                Icons.edit_outlined,
                color: _text,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // PROFILE IMAGE UPLOAD

  Future<void> _pickProfileImage() async {
    final picker = ImagePicker();

    try {
      final source = await showModalBottomSheet<ImageSource>(
        context: context,
        backgroundColor: _background,
        builder: (sheetContext) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _sheetHandle(),
              ListTile(
                leading: Icon(
                  Icons.camera_alt_outlined,
                  color: _text,
                ),
                title: Text(
                  'Take a Photo',
                  style: TextStyle(color: _text),
                ),
                onTap: () {
                  Navigator.pop(
                    sheetContext,
                    ImageSource.camera,
                  );
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.photo_library_outlined,
                  color: _text,
                ),
                title: Text(
                  'Choose from Gallery',
                  style: TextStyle(color: _text),
                ),
                onTap: () {
                  Navigator.pop(
                    sheetContext,
                    ImageSource.gallery,
                  );
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      );

      if (source == null) return;

      final image = await picker.pickImage(
        source: source,
        imageQuality: 75,
      );

      if (image == null) return;

      if (!mounted) return;

      setState(() {
        _isUploadingImage = true;
      });

      final imageUrl = await BuyerProfileService.uploadProfileImage(image);

      if (!mounted) return;

      setState(() {
        _profileImage = null;
        _profileImageUrl = imageUrl;
        _isUploadingImage = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Profile picture updated successfully!',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isUploadingImage = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Image upload failed: $error'),
        ),
      );
    }
  }

  // EDIT PROFILE

  void _editProfile() {
    final nameController = TextEditingController(text: _name);

    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                22,
                25,
                22,
                MediaQuery.of(context).viewInsets.bottom + 25,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _sheetHandle(),
                    _sheetTitle('Edit Profile'),
                    const SizedBox(height: 20),
                    _inputField(
                      'Full Name',
                      nameController,
                    ),
                    const SizedBox(height: 22),
                    _primaryButton(
                      isSaving ? 'Saving...' : 'Save Changes',
                      isSaving
                          ? null
                          : () async {
                              final newName = nameController.text.trim();

                              if (newName.isEmpty) {
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Please enter your full name.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              setSheetState(() {
                                isSaving = true;
                              });

                              try {
                                final result =
                                    await BuyerProfileService.saveBuyerProfile(
                                  fullName: newName,
                                );

                                if (!mounted) return;

                                setState(() {
                                  _name = result['full_name'] ?? newName;
                                });

                                Navigator.pop(sheetContext);

                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Profile updated successfully!',
                                    ),
                                  ),
                                );
                              } catch (error) {
                                setSheetState(() {
                                  isSaving = false;
                                });

                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Could not save profile: $error',
                                    ),
                                  ),
                                );
                              }
                            },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(nameController.dispose);
  }

  // PART 2 CONTINUES BELOW

  // ORDERS

  // MY ORDERS

  Widget _buildOrdersSection() {
    return GestureDetector(
      onTap: () async {
        await _loadBuyerOrders();
        if (!mounted) return;
        _showOrders();
      },
      child: _glassContainer(
        radius: 20,
        padding: const EdgeInsets.all(17),
        child: Row(
          children: [
            _iconContainer(
              Icons.shopping_bag_outlined,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My Orders',
                    style: TextStyle(
                      color: _text,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Track and manage your purchases',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: _muted,
              size: 14,
            ),
          ],
        ),
      ),
    );
  }

// ORDERS BOTTOM SHEET

  void _showOrders() {
    String selectedStatus = 'Pending';

    final statusColors = {
      'Pending': _text,
      'Processing': _text,
      'Confirmed': _text,
      'Shipped': _text,
      'Delivered': _text,
      'Cancelled': _text,
    };

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final matchingOrders = _orders.where((order) {
              return order['status']?.toString().toLowerCase() ==
                  selectedStatus.toLowerCase();
            }).toList();

            final selectedColor = statusColors[selectedStatus]!;

            return SizedBox(
              height: MediaQuery.of(sheetContext).size.height * 0.78,
              child: Container(
                decoration: BoxDecoration(
                  color: _isDark
                      ? const Color(0xFF111114)
                      : const Color(0xFFF8F8FA),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(30),
                  ),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.16),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 30,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(30),
                  ),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: 22,
                      sigmaY: 22,
                    ),
                    child: Column(
                      children: [
                        // FIXED HEADER

                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            20,
                            15,
                            20,
                            0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _sheetHandle(),

                              _sheetTitle('My Orders'),

                              const SizedBox(height: 7),

                              Text(
                                'Track the progress of your purchases.',
                                style: TextStyle(
                                  color: _muted,
                                  fontSize: 11,
                                ),
                              ),

                              const SizedBox(height: 23),

                              // FIXED HORIZONTAL STATUS BUTTONS

                              SizedBox(
                                height: 43,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: _statuses.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 9),
                                  itemBuilder: (context, index) {
                                    final status = _statuses[index];
                                    final isSelected = selectedStatus == status;
                                    final color = statusColors[status]!;

                                    return GestureDetector(
                                      onTap: () {
                                        setSheetState(() {
                                          selectedStatus = status;
                                        });
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 200,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 18,
                                          vertical: 11,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? color.withOpacity(0.20)
                                              : _glassColor,
                                          borderRadius:
                                              BorderRadius.circular(30),
                                          border: Border.all(
                                            color: isSelected
                                                ? color.withOpacity(0.8)
                                                : _border,
                                            width: isSelected ? 1.3 : 0.8,
                                          ),
                                        ),
                                        child: Text(
                                          status,
                                          style: TextStyle(
                                            color: isSelected ? color : _muted,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),

                              const SizedBox(height: 25),

                              // FIXED SELECTED STATUS HEADING

                              Row(
                                children: [
                                  Container(
                                    width: 9,
                                    height: 9,
                                    decoration: BoxDecoration(
                                      color: selectedColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 9),
                                  Text(
                                    '$selectedStatus Orders',
                                    style: TextStyle(
                                      color: _text,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${matchingOrders.length} orders',
                                    style: TextStyle(
                                      color: _muted,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 17),
                            ],
                          ),
                        ),

                        // ONLY THIS SECTION SCROLLS

                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(
                              20,
                              0,
                              20,
                              30,
                            ),
                            children: [
                              // LOADING STATE

                              if (_isLoadingOrders)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 45,
                                  ),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: selectedColor,
                                    ),
                                  ),
                                )

                              // ERROR STATE

                              else if (_ordersError != null)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(25),
                                  decoration: BoxDecoration(
                                    color: selectedColor.withOpacity(0.06),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: selectedColor.withOpacity(0.18),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.cloud_off_outlined,
                                        color: selectedColor,
                                        size: 38,
                                      ),
                                      const SizedBox(height: 13),
                                      Text(
                                        'Unable to load orders',
                                        style: TextStyle(
                                          color: _text,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        _ordersError!,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: _muted,
                                          fontSize: 11,
                                        ),
                                      ),
                                      const SizedBox(height: 17),
                                      TextButton.icon(
                                        onPressed: () async {
                                          await _loadBuyerOrders();

                                          if (!mounted) return;

                                          setSheetState(() {});
                                        },
                                        icon: const Icon(
                                          Icons.refresh,
                                          size: 17,
                                        ),
                                        label: const Text('Try Again'),
                                        style: TextButton.styleFrom(
                                          foregroundColor: selectedColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                )

                              // EMPTY STATE

                              else if (matchingOrders.isEmpty)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 40,
                                    horizontal: 20,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selectedColor.withOpacity(0.06),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: selectedColor.withOpacity(0.18),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.shopping_bag_outlined,
                                        color: selectedColor.withOpacity(0.8),
                                        size: 38,
                                      ),
                                      const SizedBox(height: 13),
                                      Text(
                                        'No $selectedStatus orders',
                                        style: TextStyle(
                                          color: _text,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Your $selectedStatus purchases will appear here.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: _muted,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                )

                              // ACTUAL ORDERS

                              else
                                ...matchingOrders.map(
                                  (order) => _orderTile(order),
                                ),
                            ],
                          ),
                        ),
                      ],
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

  //  INDIVIDUAL ORDER DETAILS
  Widget _orderTile(Map<String, dynamic> order) {
    // Collect products from the order response.

    final List<Map<String, dynamic>> items = [];

    // Check for top-level items first.
    final rawItems = order['items'] ?? order['order_items'];

    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map) {
          items.add(Map<String, dynamic>.from(item));
        }
      }
    }

    // Your backend currently stores items inside seller_orders.
    if (items.isEmpty && order['seller_orders'] is List) {
      for (final sellerOrder in order['seller_orders']) {
        if (sellerOrder is Map && sellerOrder['items'] is List) {
          for (final item in sellerOrder['items']) {
            if (item is Map) {
              items.add(Map<String, dynamic>.from(item));
            }
          }
        }
      }
    }

    // Get the first product.
    final firstItem = items.isNotEmpty ? items.first : <String, dynamic>{};

    // Product details.
    final productName = firstItem['product_name'] ??
        order['product_name'] ??
        order['name'] ??
        'Order';

    final orderId = order['order_number'] ?? order['id'] ?? 'N/A';

    final rawDate = order['created_at'] ?? order['date'];

    String orderDate = '';

    if (rawDate != null) {
      final parsedDate = DateTime.tryParse(rawDate.toString());

      if (parsedDate != null) {
        orderDate = '${parsedDate.day}/${parsedDate.month}/${parsedDate.year}';
      } else {
        orderDate = rawDate.toString();
      }
    }

    final total = order['total'] ?? order['price'] ?? 0;

    // Get the actual product image.
    final rawImageUrl = (firstItem['product_image'] ??
            firstItem['image_url'] ??
            firstItem['image'] ??
            '')
        .toString()
        .trim();

    String imageUrl = '';

    if (rawImageUrl.isNotEmpty) {
      final parsedImage = Uri.tryParse(rawImageUrl);

      if (parsedImage != null &&
          (parsedImage.scheme == 'http' || parsedImage.scheme == 'https')) {
        imageUrl = rawImageUrl;
      } else {
        final imagePath = parsedImage != null && parsedImage.scheme == 'file'
            ? parsedImage.path
            : rawImageUrl;

        final apiUri = Uri.parse(OrderService.baseUrl);

        final serverOrigin = '${apiUri.scheme}://${apiUri.authority}';

        imageUrl =
            '$serverOrigin${imagePath.startsWith('/') ? imagePath : '/$imagePath'}';
      }
    }

    final hasImage = imageUrl.isNotEmpty;

    debugPrint('========== BUYER ORDER IMAGE DEBUG ==========');
    debugPrint('ORDER DATA: $order');
    debugPrint('ORDER ITEMS: $items');
    debugPrint('IMAGE URL: $imageUrl');
    debugPrint('HAS IMAGE: $hasImage');
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _glassColor,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 75,
                height: 75,
                decoration: BoxDecoration(
                  color: _iconBackground,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: _border),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: hasImage
                      ? Image.network(
                          imageUrl.toString(),
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            debugPrint('ORDER IMAGE LOADING ERROR: $error');

                            return Icon(
                              Icons.shopping_bag_outlined,
                              color: _muted,
                              size: 28,
                            );
                          },
                        )
                      : Icon(
                          Icons.shopping_bag_outlined,
                          color: _muted,
                          size: 28,
                        ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      productName.toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _text,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Order ID: $orderId',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      orderDate,
                      style: TextStyle(
                        color: _muted,
                        fontSize: 10,
                      ),
                    ),
                    if (items.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${items.length} ${items.length == 1 ? 'item' : 'items'}',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Divider(
            color: _border,
            height: 1,
          ),
          const SizedBox(height: 13),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Order Total',
                style: TextStyle(
                  color: _muted,
                  fontSize: 11,
                ),
              ),
              Text(
                '₦${total.toString()}',
                style: TextStyle(
                  color: _text,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSavedSection() {
    return GestureDetector(
      onTap: () {
        _showInfoSheet('Saved Items');
      },
      child: _glassContainer(
        radius: 19,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _iconContainer(
              Icons.favorite_border_rounded,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Saved Items',
                    style: TextStyle(
                      color: _text,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'View your favourite pieces',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: _muted,
            ),
          ],
        ),
      ),
    );
  }

  // ADDRESSES

  Widget _buildAddressSection() {
    return GestureDetector(
      onTap: _showAddressDetailsSheet,
      child: _glassContainer(
        radius: 19,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _iconContainer(
              Icons.location_on_outlined,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My Addresses',
                    style: TextStyle(
                      color: _text,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _shippingAddress == null
                        ? 'Add your delivery address'
                        : 'View or edit your saved address',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: _muted,
            ),
          ],
        ),
      ),
    );
  }

  // ADDRESS DETAILS BOTTOM SHEET

  // ADDRESS DETAILS BOTTOM SHEET

  void _showAddressDetailsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              22,
              20,
              22,
              30,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sheetHandle(),
                _sheetTitle('My Address'),
                const SizedBox(height: 20),
                if (_shippingAddress == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 20,
                    ),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.location_off_outlined,
                            color: _muted,
                            size: 42,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'You have not added an address yet.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _addressDetailRow(
                        'Full Name',
                        _shippingAddress!['full_name'],
                      ),
                      _addressDetailRow(
                        'Phone Number',
                        _shippingAddress!['phone_number'],
                      ),
                      _addressDetailRow(
                        'Street Address',
                        _shippingAddress!['street_address'],
                      ),
                      _addressDetailRow(
                        'City',
                        _shippingAddress!['city'],
                      ),
                      _addressDetailRow(
                        'State',
                        _shippingAddress!['state'],
                      ),
                      _addressDetailRow(
                        'Country',
                        _shippingAddress!['country'],
                      ),
                      _addressDetailRow(
                        'Postal Code',
                        _shippingAddress!['postal_code'],
                      ),
                    ],
                  ),
                const SizedBox(height: 20),
                _primaryButton(
                  _shippingAddress == null ? 'Add New Address' : 'Edit Address',
                  () {
                    Navigator.pop(sheetContext);
                    _showAddressSheet();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _addressDetailRow(
    String label,
    dynamic value,
  ) {
    final displayValue = value?.toString().trim() ?? '';

    if (displayValue.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: _glassColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: _border,
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            displayValue,
            style: TextStyle(
              color: _text,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  void _showAddressSheet() {
    final existingAddress = _shippingAddress;

    final nameController = TextEditingController(
      text: existingAddress?['full_name']?.toString() ?? _name,
    );

    final phoneController = TextEditingController(
      text: existingAddress?['phone_number']?.toString() ?? '',
    );

    final countryController = TextEditingController(
      text: existingAddress?['country']?.toString() ?? 'Nigeria',
    );

    final stateController = TextEditingController(
      text: existingAddress?['state']?.toString() ?? '',
    );

    final cityController = TextEditingController(
      text: existingAddress?['city']?.toString() ?? '',
    );

    final streetController = TextEditingController(
      text: existingAddress?['street_address']?.toString() ?? '',
    );

    final postalController = TextEditingController(
      text: existingAddress?['postal_code']?.toString() ?? '',
    );

    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                22,
                25,
                22,
                MediaQuery.of(context).viewInsets.bottom + 25,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _sheetHandle(),
                    _sheetTitle(
                      existingAddress == null
                          ? 'Add New Address'
                          : 'Edit Shipping Address',
                    ),
                    const SizedBox(height: 20),
                    _inputField(
                      'Full Name',
                      nameController,
                    ),
                    const SizedBox(height: 13),
                    _inputField(
                      'Phone Number',
                      phoneController,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 13),
                    _inputField(
                      'Country',
                      countryController,
                    ),
                    const SizedBox(height: 13),
                    _inputField(
                      'State',
                      stateController,
                    ),
                    const SizedBox(height: 13),
                    _inputField(
                      'City',
                      cityController,
                    ),
                    const SizedBox(height: 13),
                    _inputField(
                      'Street Address',
                      streetController,
                    ),
                    const SizedBox(height: 13),
                    _inputField(
                      'Postal Code (Optional)',
                      postalController,
                    ),
                    const SizedBox(height: 22),
                    _primaryButton(
                      isSaving ? 'Saving...' : 'Save Address',
                      isSaving
                          ? null
                          : () async {
                              final fullName = nameController.text.trim();
                              final phone = phoneController.text.trim();
                              final country = countryController.text.trim();
                              final state = stateController.text.trim();
                              final city = cityController.text.trim();
                              final street = streetController.text.trim();

                              if (fullName.isEmpty ||
                                  phone.isEmpty ||
                                  country.isEmpty ||
                                  state.isEmpty ||
                                  city.isEmpty ||
                                  street.isEmpty) {
                                ScaffoldMessenger.of(
                                  this.context,
                                ).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Please complete all required address fields.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              setSheetState(() {
                                isSaving = true;
                              });

                              final addressData = {
                                'full_name': fullName,
                                'phone_number': phone,
                                'country': country,
                                'state': state,
                                'city': city,
                                'street_address': street,
                                'postal_code': postalController.text.trim(),
                              };

                              try {
                                final Map<String, dynamic> result;

                                if (existingAddress == null) {
                                  result =
                                      await ShippingAddressService.addAddress(
                                          addressData);
                                } else {
                                  result = await ShippingAddressService
                                      .updateAddress(
                                    existingAddress['id'].toString(),
                                    addressData,
                                  );
                                }

                                if (!mounted) return;

                                setState(() {
                                  _shippingAddress = result;
                                });

                                Navigator.pop(sheetContext);

                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      existingAddress == null
                                          ? 'Shipping address saved successfully!'
                                          : 'Shipping address updated successfully!',
                                    ),
                                  ),
                                );
                              } catch (error) {
                                setSheetState(() {
                                  isSaving = false;
                                });

                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Could not save address: $error',
                                    ),
                                  ),
                                );
                              }
                            },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      nameController.dispose();
      phoneController.dispose();
      countryController.dispose();
      stateController.dispose();
      cityController.dispose();
      streetController.dispose();
      postalController.dispose();
    });
  }

  // SELLER PAGE

  Widget _buildSellerPageCard() {
    return GestureDetector(
      onTap: _showSellerConfirmation,
      child: _glassContainer(
        radius: 20,
        padding: const EdgeInsets.all(17),
        child: Row(
          children: [
            _iconContainer(
              Icons.storefront_rounded,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Seller's Page",
                    style: TextStyle(
                      color: _text,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Switch to your seller account',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: _muted,
              size: 15,
            ),
          ],
        ),
      ),
    );
  }

  void _showSellerConfirmation() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: _border),
          ),
          title: Text(
            "Go to Seller's Page?",
            style: TextStyle(
              color: _text,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'You will be signed out of your buyer account and taken to the seller login page. Do you want to continue?',
            style: TextStyle(
              color: _muted,
              fontSize: 13,
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                    },
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      side: const BorderSide(
                        color: Colors.black,
                        width: 1,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(dialogContext);

                      try {
                        await AuthService.signOut();

                        if (!mounted) return;

                        Navigator.pushAndRemoveUntil(
                          this.context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(
                              role: UserRole.seller,
                            ),
                          ),
                          (route) => false,
                        );
                      } catch (error) {
                        if (!mounted) return;

                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Could not switch accounts: $error',
                            ),
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Continue',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  // ACCOUNT SECURITY

  Widget _buildSecuritySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading('', 'Account Security'),
        const SizedBox(height: 14),
        _glassContainer(
          radius: 19,
          child: Column(
            children: [
              _actionRow(
                icon: Icons.email_outlined,
                title: 'Change Email',
                subtitle: 'Update your account email address',
                onTap: _showChangeEmailSheet,
              ),
              _divider(),
              _actionRow(
                icon: Icons.lock_outline_rounded,
                title: 'Change Password',
                subtitle: 'Update your account password',
                onTap: _showChangePasswordSheet,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // CHANGE EMAIL

  void _showChangeEmailSheet() {
    final emailController = TextEditingController();
    final passwordController = TextEditingController();

    bool isSaving = false;
    bool obscurePassword = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                22,
                25,
                22,
                MediaQuery.of(context).viewInsets.bottom + 25,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _sheetHandle(),
                    _sheetTitle('Change Email'),
                    const SizedBox(height: 8),
                    Text(
                      'Enter your new email address and current password to confirm this change.',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 22),
                    _inputField(
                      'New Email Address',
                      emailController,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 14),
                    _inputField(
                      'Current Password',
                      passwordController,
                      obscureText: obscurePassword,
                      suffixIcon: IconButton(
                        onPressed: () {
                          setSheetState(() {
                            obscurePassword = !obscurePassword;
                          });
                        },
                        icon: Icon(
                          obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: _muted,
                          size: 19,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    _primaryButton(
                      isSaving ? 'Updating...' : 'Update Email',
                      isSaving
                          ? null
                          : () async {
                              final newEmail = emailController.text.trim();
                              final password = passwordController.text.trim();

                              if (newEmail.isEmpty || password.isEmpty) {
                                ScaffoldMessenger.of(
                                  this.context,
                                ).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Please complete all fields.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              if (!newEmail.contains('@') ||
                                  !newEmail.contains('.')) {
                                ScaffoldMessenger.of(
                                  this.context,
                                ).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Please enter a valid email address.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              setSheetState(() {
                                isSaving = true;
                              });

                              try {
                                await AuthService.changeEmail(
                                  currentPassword: password,
                                  newEmail: newEmail,
                                );

                                if (!mounted) return;

                                setState(() {
                                  _email = newEmail;
                                });

                                Navigator.pop(sheetContext);

                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Email updated successfully.',
                                    ),
                                  ),
                                );
                              } catch (error) {
                                setSheetState(() {
                                  isSaving = false;
                                });

                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Could not update email: $error',
                                    ),
                                  ),
                                );
                              }
                            },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      emailController.dispose();
      passwordController.dispose();
    });
  }

  // CHANGE PASSWORD

  void _showChangePasswordSheet() {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();

    bool isSaving = false;
    bool obscureCurrentPassword = true;
    bool obscureNewPassword = true;
    bool obscureConfirmPassword = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                22,
                25,
                22,
                MediaQuery.of(context).viewInsets.bottom + 25,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _sheetHandle(),
                    _sheetTitle('Change Password'),
                    const SizedBox(height: 8),
                    Text(
                      'Choose a new password to keep your account secure.',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 22),
                    _inputField(
                      'Current Password',
                      currentPasswordController,
                      obscureText: obscureCurrentPassword,
                      suffixIcon: IconButton(
                        onPressed: () {
                          setSheetState(() {
                            obscureCurrentPassword = !obscureCurrentPassword;
                          });
                        },
                        icon: Icon(
                          obscureCurrentPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: _muted,
                          size: 19,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _inputField(
                      'New Password',
                      newPasswordController,
                      obscureText: obscureNewPassword,
                      suffixIcon: IconButton(
                        onPressed: () {
                          setSheetState(() {
                            obscureNewPassword = !obscureNewPassword;
                          });
                        },
                        icon: Icon(
                          obscureNewPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: _muted,
                          size: 19,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _inputField(
                      'Confirm New Password',
                      confirmPasswordController,
                      obscureText: obscureConfirmPassword,
                      suffixIcon: IconButton(
                        onPressed: () {
                          setSheetState(() {
                            obscureConfirmPassword = !obscureConfirmPassword;
                          });
                        },
                        icon: Icon(
                          obscureConfirmPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: _muted,
                          size: 19,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    _primaryButton(
                      isSaving ? 'Updating...' : 'Update Password',
                      isSaving
                          ? null
                          : () async {
                              final currentPassword =
                                  currentPasswordController.text;
                              final newPassword = newPasswordController.text;
                              final confirmPassword =
                                  confirmPasswordController.text;

                              if (currentPassword.isEmpty ||
                                  newPassword.isEmpty ||
                                  confirmPassword.isEmpty) {
                                ScaffoldMessenger.of(
                                  this.context,
                                ).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Please complete all fields.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              if (newPassword.length < 6) {
                                ScaffoldMessenger.of(
                                  this.context,
                                ).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Your new password must contain at least 6 characters.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              if (newPassword != confirmPassword) {
                                ScaffoldMessenger.of(
                                  this.context,
                                ).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Your new passwords do not match.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              setSheetState(() {
                                isSaving = true;
                              });

                              try {
                                await AuthService.changePassword(
                                  currentPassword: currentPassword,
                                  newPassword: newPassword,
                                );

                                if (!mounted) return;

                                Navigator.pop(sheetContext);

                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Password changed successfully.',
                                    ),
                                  ),
                                );
                              } catch (error) {
                                setSheetState(() {
                                  isSaving = false;
                                });

                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Could not change password: $error',
                                    ),
                                  ),
                                );
                              }
                            },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      currentPasswordController.dispose();
      newPasswordController.dispose();
      confirmPasswordController.dispose();
    });
  }

  // SETTINGS
  Widget _buildSettingsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading('', 'Settings'),
        const SizedBox(height: 14),
        _glassContainer(
          radius: 19,
          child: Column(
            children: [
              Obx(() {
                final currentMode = ThemeController.to.themeMode.value;

                final isDark = currentMode == ThemeMode.dark ||
                    (currentMode == ThemeMode.system &&
                        MediaQuery.platformBrightnessOf(context) ==
                            Brightness.dark);

                return _actionRow(
                  icon: isDark
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  title: isDark ? 'Dark Mode' : 'Light Mode',
                  subtitle: 'Manage your display preferences',
                  trailing: GestureDetector(
                    onTap: () {
                      ThemeController.to.changeTheme(
                        isDark ? ThemeMode.light : ThemeMode.dark,
                      );
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(
                          sigmaX: 12,
                          sigmaY: 12,
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                          width: 76,
                          height: 40,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: isDark
                                  ? [
                                      Colors.white.withOpacity(0.18),
                                      Colors.white.withOpacity(0.05),
                                    ]
                                  : [
                                      Colors.black.withOpacity(0.08),
                                      Colors.black.withOpacity(0.02),
                                    ],
                            ),
                            border: Border.all(
                              color: _border,
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: AnimatedAlign(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                            alignment: isDark
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Colors.white,
                                    isDark
                                        ? const Color(0xFFD8D8D8)
                                        : const Color(0xFFF0F0F0),
                                  ],
                                ),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.8),
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.18),
                                    blurRadius: 7,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Icon(
                                isDark
                                    ? Icons.dark_mode_rounded
                                    : Icons.wb_sunny_rounded,
                                size: 17,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  onTap: () {
                    ThemeController.to.changeTheme(
                      isDark ? ThemeMode.light : ThemeMode.dark,
                    );
                  },
                );
              }),
              _divider(),
              _actionRow(
                icon: Icons.language_rounded,
                title: 'Language',
                subtitle: 'Choose your preferred language',
                trailing: Text(
                  'Coming Soon',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  _showComingSoon('Language');
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSupportSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading('', 'Support'),
        const SizedBox(height: 14),
        _glassContainer(
          radius: 19,
          child: Column(
            children: [
              _actionRow(
                icon: Icons.help_outline_rounded,
                title: 'Help & Support',
                subtitle: 'Get assistance with your account',
                onTap: () {
                  _showInfoSheet('Help & Support');
                },
              ),
              _divider(),
              _actionRow(
                icon: Icons.policy_outlined,
                title: 'Legal Policies',
                subtitle: 'Read our terms and policies',
                onTap: () {
                  _showInfoSheet('Legal Policies');
                },
              ),
              _divider(),
              _actionRow(
                icon: Icons.star_outline_rounded,
                title: 'Rate the App',
                subtitle: 'Share your experience with Veloria',
                onTap: () {
                  _showInfoSheet('Rate the App');
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  // LOGOUT

  Widget _buildLogoutButton() {
    return GestureDetector(
      onTap: _showLogoutConfirmation,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          vertical: 17,
        ),
        decoration: BoxDecoration(
          color: _glassColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.red.withOpacity(0.35),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.logout_rounded,
              color: Colors.redAccent,
              size: 19,
            ),
            const SizedBox(width: 10),
            const Text(
              'Log Out',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: _border),
          ),
          title: Text(
            'Log Out?',
            style: TextStyle(
              color: _text,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'Are you sure you want to log out of your buyer account?',
            style: TextStyle(
              color: _muted,
              fontSize: 13,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: Text(
                'Cancel',
                style: TextStyle(color: _muted),
              ),
            ),
            TextButton(
              onPressed: _isLoggingOut
                  ? null
                  : () async {
                      Navigator.pop(dialogContext);

                      if (!mounted) return;

                      setState(() {
                        _isLoggingOut = true;
                      });

                      try {
                        await AuthService.signOut();

                        if (!mounted) return;

                        Navigator.pushAndRemoveUntil(
                          this.context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(
                              role: UserRole.buyer,
                            ),
                          ),
                          (route) => false,
                        );
                      } catch (error) {
                        if (!mounted) return;

                        setState(() {
                          _isLoggingOut = false;
                        });

                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Could not log out: $error',
                            ),
                          ),
                        );
                      }
                    },
              child: const Text(
                'Yes, Log Out',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // REUSABLE SECTION HEADING

  Widget _sectionHeading(
    String eyebrow,
    String title,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow.trim().isNotEmpty) ...[
          Text(
            eyebrow,
            style: TextStyle(
              color: _muted,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.8,
            ),
          ),
          const SizedBox(height: 5),
        ],
        Text(
          title,
          style: TextStyle(
            color: _text,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  // SETTINGS CARD

  Widget _settingsCard({
    required List<Widget> children,
  }) {
    return _glassContainer(
      radius: 19,
      child: Column(
        children: children,
      ),
    );
  }

  // ACTION ROW

  Widget _actionRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 15,
        ),
        child: Row(
          children: [
            _iconContainer(icon),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: _text,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: _muted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            trailing ??
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: _muted,
                  size: 13,
                ),
          ],
        ),
      ),
    );
  }

  // ICON CONTAINER

  Widget _iconContainer(IconData icon) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: _iconBackground,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _border),
      ),
      child: Icon(
        icon,
        color: _text,
        size: 19,
      ),
    );
  }

  // DIVIDER

  Widget _divider() {
    return Divider(
      height: 1,
      thickness: 0.7,
      indent: 15,
      endIndent: 15,
      color: _border,
    );
  }

  // BOTTOM SHEET HANDLE

  Widget _sheetHandle() {
    return Center(
      child: Container(
        width: 42,
        height: 4,
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: _muted.withOpacity(0.4),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  // BOTTOM SHEET TITLE

  Widget _sheetTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: _text,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  // INPUT FIELD

  Widget _inputField(
    String label,
    TextEditingController controller, {
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: _text,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          style: TextStyle(
            color: _text,
            fontSize: 13,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: _glassColor,
            suffixIcon: suffixIcon,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 15,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: _border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: _text,
                width: 1.2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // PRIMARY BUTTON

  Widget _primaryButton(
    String title,
    VoidCallback? onPressed,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _isDark ? Colors.white : Colors.black,
          foregroundColor: _isDark ? Colors.black : Colors.white,
          disabledBackgroundColor: _muted.withOpacity(0.3),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  // INFORMATION BOTTOM SHEET

  void _showInfoSheet(String title) {
    String message;

    switch (title) {
      case 'Saved Items':
        message =
            'Your saved products will appear here once your favourites feature is connected to your account.';
        break;

      case 'Help & Support':
        message = 'Our support information will be available here soon.';
        break;

      case 'Legal Policies':
        message = 'Our terms and privacy policies will be available here soon.';
        break;

      case 'Rate the App':
        message =
            'Thank you for using Veloria! App rating will be available here soon.';
        break;

      default:
        message = 'This section will be available soon.';
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: _background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              22,
              20,
              22,
              35,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sheetHandle(),
                _sheetTitle(title),
                const SizedBox(height: 14),
                Text(
                  message,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 22),
                _primaryButton(
                  'Close',
                  () {
                    Navigator.pop(sheetContext);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // COMING SOON

  void _showComingSoon(String feature) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              22,
              20,
              22,
              35,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sheetHandle(),
                _sheetTitle(feature),
                const SizedBox(height: 14),
                Text(
                  'This feature is currently being worked on and will be available in a future update.',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 22),
                _primaryButton(
                  'Close',
                  () {
                    Navigator.pop(sheetContext);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
