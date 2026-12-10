import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';

import 'package:mia/features/authentication/screens/login/login_screen.dart';
import 'package:mia/features/authentication/data/auth_service.dart';
import 'package:mia/features/seller/seller_bank_information_screen.dart';
import 'package:mia/data/services/seller_profile_service.dart';

class SellerProfileScreen extends StatefulWidget {
  final VoidCallback onOpenProducts;
  final VoidCallback onOpenWallet;

  const SellerProfileScreen({
    super.key,
    required this.onOpenProducts,
    required this.onOpenWallet,
  });

  @override
  State<SellerProfileScreen> createState() => _SellerProfileScreenState();
}

class _SellerProfileScreenState extends State<SellerProfileScreen> {
  static const Color _deepGreen = Color(0xFFF5F5F5);
  static const Color _cardGreen = Colors.white;
  static const Color _accentGreen = Color(0xFF171717);
  static const Color _softGreen = Color(0xFFEAEAEA);

  // These will eventually come from the seller's saved Firebase profile.
  String _displayName = '';
  String _storeName = '';
  String _storeDescription = '';
  String _storeCategory = '';
  String _storeLocation = '';

  // No invented profile image or store details.
  // Image selection will be connected when we add image upload support.
  String? _profileImageUrl;

  Uint8List? _profileImageBytes;

  bool _isLoadingProfile = true;
  bool _isSavingProfile = false;
  bool _isUploadingProfileImage = false;

  Future<void> _showProfilePictureOptions() async {
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: _cardGreen,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Change Profile Picture',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt_rounded,
                    color: _accentGreen,
                  ),
                  title: const Text(
                    'Take a Photo',
                    style: TextStyle(color: Colors.black),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext, ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_rounded,
                    color: _accentGreen,
                  ),
                  title: const Text(
                    'Choose from Gallery',
                    style: TextStyle(color: Colors.black),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext, ImageSource.gallery);
                  },
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );

    if (source == null || !mounted) return;

    try {
      final XFile? image = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
      );

      if (image == null || !mounted) return;

      final imageBytes = await image.readAsBytes();

      if (!mounted) return;

      setState(() {
        _profileImageBytes = imageBytes;
        _isUploadingProfileImage = true;
      });

      try {
        final uploadedImageUrl =
            await SellerProfileService.uploadProfileImage(image);

        if (!mounted) return;

        setState(() {
          _profileImageUrl = uploadedImageUrl;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile picture updated successfully!'),
          ),
        );
      } catch (error) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Image upload failed: $error'),
          ),
        );
      } finally {
        if (mounted) {
          setState(() {
            _isUploadingProfileImage = false;
          });
        }
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not select a picture. Please try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingProfile) {
      return Container(
        color: _deepGreen,
        child: const Center(
          child: CircularProgressIndicator(
            color: _accentGreen,
          ),
        ),
      );
    }

    return Container(
      color: _deepGreen,
      child: SafeArea(
        top: false,
        bottom: false,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            overscroll: false,
          ),
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // _buildIntro(),
                const SizedBox(height: 22),
                _buildProfileCard(),
                const SizedBox(height: 24),
                _buildSectionTitle(
                  '',
                  'Store identity',
                ),
                const SizedBox(height: 12),
                _buildStoreCard(),
                const SizedBox(height: 26),
                _buildSectionTitle(
                  '',
                  'Product inventory',
                ),
                const SizedBox(height: 12),
                _buildInventoryCard(),
                const SizedBox(height: 26),
                _buildSectionTitle(
                  '',
                  'Account & payouts',
                ),
                const SizedBox(height: 12),
                _buildAccountCard(),
                const SizedBox(height: 26),
                _buildSectionTitle(
                  '',
                  'Support',
                ),
                const SizedBox(height: 12),
                _buildSupportCard(),
                const SizedBox(height: 26),
                _buildLogoutCard(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadSellerProfile();
  }

  Future<void> _loadSellerProfile() async {
    try {
      final profile = await SellerProfileService.getSellerProfile();

      if (!mounted) return;

      if (profile != null) {
        setState(() {
          _displayName = profile['full_name'] ?? '';
          _storeName = profile['store_name'] ?? '';
          _storeDescription = profile['store_description'] ?? '';
          _storeCategory = profile['store_category'] ?? '';
          _storeLocation = profile['store_location'] ?? '';
          _profileImageUrl = profile['profile_image_url'];
        });
      }
    } catch (e) {
      debugPrint('Error loading seller profile: $e');

      if (mounted) {
        _showMessage('Could not load your saved profile.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingProfile = false;
        });
      }
    }
  }

  // Widget _buildIntro() {
  //   return Column(
  //     crossAxisAlignment: CrossAxisAlignment.start,
  //     children: [
  //       const Text(
  //         'MAKE IT YOURS',
  //         style: TextStyle(
  //           color: _accentGreen,
  //           fontSize: 10,
  //           letterSpacing: 2,
  //           fontWeight: FontWeight.w700,
  //         ),
  //       ),
  //       const SizedBox(height: 8),
  //       const Text(
  //         'Your profile',
  //         style: TextStyle(
  //           color: Colors.black,
  //           fontSize: 29,
  //           fontWeight: FontWeight.w800,
  //           letterSpacing: -0.7,
  //         ),
  //       ),
  //       const SizedBox(height: 7),
  //       Text(
  //         'Manage your identity, store and account.',
  //         style: TextStyle(
  //           color: Colors.grey.shade600,
  //           fontSize: 13,
  //         ),
  //       ),
  //     ],
  //   );
  // }

  Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardGreen,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Stack(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _softGreen,
                      border: Border.all(
                        color: Colors.grey.shade300,
                        width: 2,
                      ),
                    ),
                    child: ClipOval(
                      child: _profileImageBytes != null
                          ? Image.memory(
                              _profileImageBytes!,
                              width: 76,
                              height: 76,
                              fit: BoxFit.cover,
                            )
                          : _profileImageUrl != null &&
                                  _profileImageUrl!.isNotEmpty
                              ? Image.network(
                                  _profileImageUrl!,
                                  width: 76,
                                  height: 76,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return const Icon(
                                      Icons.person_rounded,
                                      size: 42,
                                      color: _accentGreen,
                                    );
                                  },
                                )
                              : const Icon(
                                  Icons.person_rounded,
                                  size: 42,
                                  color: _accentGreen,
                                ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 27,
                      height: 27,
                      decoration: BoxDecoration(
                        color: _accentGreen,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _cardGreen,
                          width: 2,
                        ),
                      ),
                      child: GestureDetector(
                        onTap: _showProfilePictureOptions,
                        child: _isUploadingProfileImage
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.camera_alt_rounded,
                                size: 14,
                                color: Colors.white,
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
                    Text(
                      _displayName.isEmpty ? 'Your name' : _displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _storeName.isEmpty ? 'Your store name' : _storeName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      children: [
                        Icon(
                          Icons.storefront_rounded,
                          color: _accentGreen,
                          size: 14,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'VELORIA SELLER',
                          style: TextStyle(
                            color: _accentGreen,
                            fontSize: 9,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _editProfile,
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: const Text('Edit profile'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.black,
                side: BorderSide(
                  color: Colors.grey.shade300,
                ),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String eyebrow, String title) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: const TextStyle(
            color: _accentGreen,
            fontSize: 9,
            letterSpacing: 1.6,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          title,
          style: const TextStyle(
            color: Colors.black,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildStoreCard() {
    return Container(
      decoration: _cardDecoration(),
      child: Column(
        children: [
          _infoRow(
            icon: Icons.storefront_rounded,
            title: 'Store name',
            subtitle: _storeName.isEmpty ? 'Add your store name' : _storeName,
          ),
          _divider(),
          _infoRow(
            icon: Icons.notes_rounded,
            title: 'Store description',
            subtitle: _storeDescription.isEmpty
                ? 'Tell buyers about your store'
                : _storeDescription,
          ),
          _divider(),
          _infoRow(
            icon: Icons.category_outlined,
            title: 'Store category',
            subtitle: _storeCategory.isEmpty
                ? 'Choose what you specialise in'
                : _storeCategory,
          ),
          _divider(),
          _infoRow(
            icon: Icons.location_on_outlined,
            title: 'Store location',
            subtitle: _storeLocation.isEmpty
                ? 'Add your city and state'
                : _storeLocation,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _editStoreDetails,
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: const Text('Edit store details'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInventoryCard() {
    return Container(
      decoration: _cardDecoration(),
      child: _actionRow(
        icon: Icons.inventory_2_rounded,
        title: 'My products',
        subtitle: 'Manage your listed clothing',
        trailing: const Text(
          'View',
          style: TextStyle(
            color: _accentGreen,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        onTap: widget.onOpenProducts,
      ),
    );
  }

  Widget _buildAccountCard() {
    return Container(
      decoration: _cardDecoration(),
      child: Column(
        children: [
          _actionRow(
            icon: Icons.account_balance_rounded,
            title: 'Bank information',
            subtitle: 'Manage your payout account',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const SellerBankInformationScreen(),
                ),
              );
            },
          ),
          _divider(),
          _actionRow(
            icon: Icons.receipt_long_rounded,
            title: 'Payout history',
            subtitle: 'View your wallet and transactions',
            onTap: widget.onOpenWallet,
          ),
          _divider(),
          _actionRow(
            icon: Icons.shopping_bag_outlined,
            title: 'Switch to buyer account',
            subtitle: 'Sign in to shop on Veloria',
            onTap: () async {
              final shouldSwitch = await showDialog<bool>(
                context: context,
                builder: (dialogContext) {
                  return AlertDialog(
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    title: const Text(
                      'Switch to buyer account?',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    content: const Text(
                      'Are you sure you want to switch to your buyer account?',
                      style: TextStyle(
                        color: Colors.black87,
                        fontSize: 13,
                      ),
                    ),
                    actions: [
                      OutlinedButton(
                        onPressed: () {
                          Navigator.pop(dialogContext, false);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.black,
                          side: const BorderSide(
                            color: Colors.black,
                            width: 1,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('No'),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(dialogContext, true);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Yes'),
                      ),
                    ],
                  );
                },
              );

              if (shouldSwitch != true || !mounted) return;

              try {
                await AuthService.signOut();

                if (!mounted) return;

                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => const LoginScreen(
                      role: UserRole.buyer,
                    ),
                  ),
                  (route) => false,
                );
              } catch (e) {
                if (!mounted) return;

                _showMessage('Could not switch accounts. Please try again.');
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSupportCard() {
    return Container(
      decoration: _cardDecoration(),
      child: Column(
        children: [
          _actionRow(
            icon: Icons.support_agent_rounded,
            title: 'Help & support',
            subtitle: 'Get assistance with your account',
            onTap: () {
              _showMessage('Help & support will be available here.');
            },
          ),
          _divider(),
          _actionRow(
            icon: Icons.gavel_rounded,
            title: 'Legal & policies',
            subtitle: 'Terms, privacy and seller policies',
            onTap: () {
              _showMessage('Veloria policies will appear here.');
            },
          ),
          _divider(),
          _actionRow(
            icon: Icons.star_outline_rounded,
            title: 'Rate Veloria',
            subtitle: 'Share your experience with us',
            onTap: () {
              _showMessage(
                'App-store rating will be connected before launch.',
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutCard() {
    return Container(
      decoration: BoxDecoration(
        color: _cardGreen,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.red.shade100,
        ),
      ),
      child: _actionRow(
        icon: Icons.logout_rounded,
        title: 'Log out',
        subtitle: 'Sign out of your seller account',
        iconColor: Colors.red.shade700,
        titleColor: Colors.red.shade700,
        onTap: () async {
          try {
            await AuthService.signOut();

            if (!mounted) return;

            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (_) => const LoginScreen(
                  role: UserRole.seller,
                ),
              ),
              (route) => false,
            );
          } catch (e) {
            if (!mounted) return;

            _showMessage('Could not log out. Please try again.');
          }
        },
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: _cardGreen,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(
        color: Colors.grey.shade200,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.025),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  Widget _infoRow({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 15,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _iconBox(icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Widget? trailing,
    Color? iconColor,
    Color? titleColor,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          child: Row(
            children: [
              _iconBox(icon, color: iconColor),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: titleColor ?? Colors.black,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 10,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing,
              ],
              if (trailing == null)
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.grey.shade500,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconBox(IconData icon, {Color? color}) {
    final effectiveColor = color ?? _accentGreen;

    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: _softGreen,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        icon,
        color: effectiveColor,
        size: 21,
      ),
    );
  }

  Widget _divider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Divider(
        height: 1,
        color: Colors.grey.shade200,
      ),
    );
  }

  Future<void> _editProfile() async {
    final nameController = TextEditingController(text: _displayName);

    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _cardGreen,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(26),
        ),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            24,
            20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Edit profile',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Choose the name you want to see in your seller dashboard.',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 20),
              _textField(
                controller: nameController,
                label: 'Display name',
                hint: 'Enter your name',
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(
                      sheetContext,
                      nameController.text.trim(),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  child: const Text('Save name'),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (result != null && mounted) {
      setState(() {
        _isSavingProfile = true;
      });

      try {
        await SellerProfileService.saveSellerProfile(
          fullName: result,
          storeName: _storeName,
          storeDescription: _storeDescription,
          storeCategory: _storeCategory,
          storeLocation: _storeLocation,
          profileImageUrl: _profileImageUrl,
        );

        if (!mounted) return;

        setState(() {
          _displayName = result;
        });

        _showMessage('Your name has been saved successfully.');
      } catch (e) {
        if (!mounted) return;

        _showMessage('Could not save your name. Please try again.');
        debugPrint('Profile save error: $e');
      } finally {
        if (mounted) {
          setState(() {
            _isSavingProfile = false;
          });
        }
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      nameController.dispose();
    });
  }

  Future<void> _editStoreDetails() async {
    final nameController = TextEditingController(text: _storeName);
    final descriptionController =
        TextEditingController(text: _storeDescription);
    final categoryController = TextEditingController(text: _storeCategory);
    final locationController = TextEditingController(text: _storeLocation);

    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _cardGreen,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(26),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              24,
              20,
              MediaQuery.of(sheetContext).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Edit store details',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Help buyers learn about your store.',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _textField(
                    controller: nameController,
                    label: 'Store name',
                    hint: 'e.g. Vivian’s Closet',
                  ),
                  const SizedBox(height: 14),
                  _textField(
                    controller: descriptionController,
                    label: 'Store description',
                    hint: 'Tell buyers what makes your store special',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 14),
                  _textField(
                    controller: categoryController,
                    label: 'Store category',
                    hint: 'e.g. Women’s clothing',
                  ),
                  const SizedBox(height: 14),
                  _textField(
                    controller: locationController,
                    label: 'City and state',
                    hint: 'e.g. Port Harcourt, Rivers State',
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(
                          sheetContext,
                          [
                            nameController.text.trim(),
                            descriptionController.text.trim(),
                            categoryController.text.trim(),
                            locationController.text.trim(),
                          ],
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      child: const Text('Save store details'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      nameController.dispose();
      descriptionController.dispose();
      categoryController.dispose();
      locationController.dispose();
    });

    if (result != null && mounted) {
      setState(() {
        _isSavingProfile = true;
      });

      try {
        await SellerProfileService.saveSellerProfile(
          fullName: _displayName,
          storeName: result[0],
          storeDescription: result[1],
          storeCategory: result[2],
          storeLocation: result[3],
          profileImageUrl: _profileImageUrl,
        );

        if (!mounted) return;

        setState(() {
          _storeName = result[0];
          _storeDescription = result[1];
          _storeCategory = result[2];
          _storeLocation = result[3];
        });

        _showMessage('Your store details have been saved successfully.');
      } catch (e) {
        if (!mounted) return;

        _showMessage('Could not save your store details. Please try again.');
        debugPrint('Store details save error: $e');
      } finally {
        if (mounted) {
          setState(() {
            _isSavingProfile = false;
          });
        }
      }
    }
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.black,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: const TextStyle(
            color: Colors.black,
            fontSize: 13,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 12,
            ),
            filled: true,
            fillColor: _deepGreen,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 15,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Colors.grey.shade200,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: _accentGreen,
                width: 1.2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.black,
      ),
    );
  }
}
