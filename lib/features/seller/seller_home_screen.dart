import 'package:flutter/material.dart';
import 'package:mia/features/authentication/data/auth_service.dart';
import 'package:mia/features/authentication/screens/login/login_screen.dart';
import 'package:mia/features/seller/widgets/seller_bottom_nav.dart';
import 'package:mia/features/seller/seller_products_screen.dart';
import 'package:mia/features/seller/seller_orders_screen.dart';
import 'package:mia/features/seller/seller_wallet_screen.dart';
import 'package:mia/features/seller/seller_profile_screen.dart';
import 'package:mia/features/seller/seller_settings_screen.dart';
import 'dart:ui';
import 'package:mia/main.dart';

class SellerHomeScreen extends StatefulWidget {
  const SellerHomeScreen({super.key});

  @override
  State<SellerHomeScreen> createState() => _SellerHomeScreenState();
}

class _SellerHomeScreenState extends State<SellerHomeScreen> {
  int _selectedIndex = 0;

  bool _hideBalance = true;
  bool _isCardFlipped = false;
  final double _totalEarnings = 0.00;
  final double _availableBalance = 0.00;

  // --------------------------------------------------
  // THEME COLORS
  // --------------------------------------------------

  bool get _isDark => false;

  Color get _pageBackground =>
      _isDark ? const Color(0xFF080808) : const Color(0xFFF7F7F5);

  Color get _primaryText => _isDark ? Colors.white : const Color(0xFF111111);

  Color get _secondaryText => _isDark
      ? Colors.white.withValues(alpha: 0.62)
      : Colors.black.withValues(alpha: 0.58);

  // Transparent glass surface — reserved for the earnings card.
  Color get _glassSurface => _isDark
      ? Colors.white.withValues(alpha: 0.055)
      : Colors.black.withValues(alpha: 0.035);

  Color get _glassBorder => _isDark
      ? Colors.white.withValues(alpha: 0.13)
      : Colors.black.withValues(alpha: 0.10);

  // Solid surfaces for the other dashboard cards.
  Color get _cardSurface => _isDark ? const Color(0xFF171717) : Colors.white;

  Color get _cardBorder => _isDark
      ? Colors.white.withValues(alpha: 0.10)
      : Colors.black.withValues(alpha: 0.07);

  static const Color _green = Color(0xFF668B4E);
  static const Color _softGreen = Color(0xFFE6EDDF);

  Color get _iconBackground =>
      _isDark ? Colors.white.withValues(alpha: 0.10) : const Color(0xFFF3F3F0);

  Color get _dividerColor => _isDark
      ? Colors.white.withValues(alpha: 0.12)
      : Colors.black.withValues(alpha: 0.08);

  Color get _cardShadow =>
      Colors.black.withValues(alpha: _isDark ? 0.14 : 0.045);

  final List<String> _titles = [
    'Dashboard',
    'Products',
    'Orders',
    'Wallet',
    'Profile',
    'Settings',
  ];

  // --------------------------------------------------
  // MAIN BUILD
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: veloriaLightTheme,
      child: Builder(
        builder: (sellerContext) {
          return Scaffold(
            extendBody: true,
            backgroundColor: const Color(0xFFF7F7F5),
            appBar: _selectedIndex == 0
                ? null
                : AppBar(
                    title: Text(
                      _titles[_selectedIndex],
                      style: const TextStyle(
                        color: Color(0xFF111111),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    backgroundColor: const Color(0xFFF7F7F5),
                    foregroundColor: const Color(0xFF111111),
                    elevation: 0,
                    scrolledUnderElevation: 0,
                  ),
            body: SafeArea(
              bottom: false,
              child: _selectedIndex == 0
                  ? _buildDashboard(false)
                  : _selectedIndex == 1
                      ? const SellerProductsScreen()
                      : _selectedIndex == 2
                          ? const SellerOrdersScreen()
                          : _selectedIndex == 3
                              ? const SellerWalletScreen()
                              : _selectedIndex == 4
                                  ? SellerProfileScreen(
                                      onOpenProducts: () {
                                        setState(() {
                                          _selectedIndex = 1;
                                        });
                                      },
                                      onOpenWallet: () {
                                        setState(() {
                                          _selectedIndex = 3;
                                        });
                                      },
                                    )
                                  : _selectedIndex == 5
                                      ? const SellerSettingsScreen()
                                      : _buildPlaceholderPage(),
            ),
            bottomNavigationBar: SellerBottomNav(
              selectedIndex: _selectedIndex,
              onItemSelected: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
            ),
          );
        },
      ),
    );
  }
  // --------------------------------------------------
  // DASHBOARD
  // --------------------------------------------------

  Widget _buildDashboard(bool isDark) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        overscroll: false,
      ),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 30),
              _buildGreeting(),
              const SizedBox(height: 22),
              _buildEarningsCard(),
              // const SizedBox(height: 26),
              const SizedBox(height: 8),
              _buildSectionHeading(
                '',
                'Quick actions',
              ),
              const SizedBox(height: 14),
              _buildQuickActions(),
              const SizedBox(height: 18),
              _buildSectionHeading(
                '',
                'Statistics',
              ),
              const SizedBox(height: 14),
              _buildStatisticsGrid(),
              const SizedBox(height: 28),
              _buildSectionHeading(
                '',
                'Recent orders',
              ),
              const SizedBox(height: 14),
              _buildOrdersCard(),
              const SizedBox(height: 28),
              _buildSectionHeading(
                '',
                'Recent activity',
              ),
              const SizedBox(height: 14),
              _buildActivityCard(),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // HEADER
  // --------------------------------------------------

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: _softGreen,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: _green.withValues(alpha: 0.18),
            ),
          ),
          child: const Icon(
            Icons.eco_rounded,
            color: _green,
            size: 29,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'VELORIA',
                style: TextStyle(
                  color: _primaryText,
                  fontSize: 19,
                  letterSpacing: 2.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        _headerIcon(
          icon: Icons.notifications_none_rounded,
          onTap: () {},
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: () {
            setState(() {
              _selectedIndex = 4;
            });
          },
          child: Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: _cardSurface,
              shape: BoxShape.circle,
              border: Border.all(
                color: _cardBorder,
                width: 1.3,
              ),
              boxShadow: [
                BoxShadow(
                  color: _cardShadow,
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(
              Icons.person_outline_rounded,
              color: _primaryText,
              size: 25,
            ),
          ),
        ),
      ],
    );
  }

  Widget _headerIcon({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _cardSurface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _cardBorder,
            ),
            boxShadow: [
              BoxShadow(
                color: _cardShadow,
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(
            icon,
            color: _primaryText,
            size: 23,
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // GREETING
  // --------------------------------------------------

  Widget _buildGreeting() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hello, Seller',
          style: TextStyle(
            color: _primaryText,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          'Ready to give your pieces a new home?',
          style: TextStyle(
            color: _secondaryText,
            fontSize: 13,
            height: 1.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // EARNINGS CARD — TRANSPARENT GLASS
  // --------------------------------------------------

  Widget _buildEarningsCard() {
    return SizedBox(
      height: 230, // Fixed height for both sides
      child: GestureDetector(
        onTap: () {
          setState(() {
            _isCardFlipped = !_isCardFlipped;
          });
        },
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(
            begin: 0,
            end: _isCardFlipped ? 3.141592653589793 : 0,
          ),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOutCubic,
          builder: (context, angle, child) {
            final showBack = angle >= 1.5707963267948966;

            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.001)
                ..rotateX(angle),
              child: showBack
                  ? Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.rotationX(3.141592653589793),
                      child: _buildCardBack(),
                    )
                  : _buildCardFront(),
            );
          },
        ),
      ),
    );
  }

  String _formatMoney(double amount) {
    return '₦${amount.toStringAsFixed(2)}';
  }

  Widget _buildCardFront() {
    return SizedBox(
      width: double.infinity,
      height: 230,
      child: GlassyGreenContainer(
        borderRadius: 26,
        padding: const EdgeInsets.all(22),
        child: Stack(
          children: [
            Positioned(
              right: -15,
              top: -25,
              child: Icon(
                Icons.eco_rounded,
                size: 135,
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // BRAND NAME AND VISIBILITY BUTTON
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'VELORIA',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          letterSpacing: 3,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _hideBalance = !_hideBalance;
                        });
                      },
                      tooltip: _hideBalance ? 'Show balance' : 'Hide balance',
                      icon: Icon(
                        _hideBalance
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 5),

                // TOTAL EARNINGS
                const Text(
                  'TOTAL EARNINGS',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    letterSpacing: 1.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 9),

                // BALANCE
                SizedBox(
                  height: 42,
                  width: double.infinity,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: child,
                      );
                    },
                    layoutBuilder: (currentChild, previousChildren) {
                      return Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          ...previousChildren,
                          if (currentChild != null) currentChild,
                        ],
                      );
                    },
                    child: Align(
                      key: ValueKey(_hideBalance),
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _hideBalance
                            ? '••••••••'
                            : _formatMoney(_totalEarnings),
                        maxLines: 1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ),

                const Spacer(),

                // DIVIDER
                Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.25),
                ),

                const SizedBox(height: 16),

                // AVAILABLE BALANCE
                Row(
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_outlined,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Available balance',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Text(
                      _hideBalance ? '••••' : _formatMoney(_availableBalance),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardBack() {
    return SizedBox(
      width: double.infinity,
      height: 230,
      child: GlassyGreenContainer(
        borderRadius: 26,
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // BRAND NAME
            const Text(
              'VELORIA',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                letterSpacing: 3,
                fontWeight: FontWeight.w800,
              ),
            ),

            // BARCODE
            SizedBox(
              height: 48,
              width: double.infinity,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(55, (index) {
                  final width = [2.0, 3.0, 1.5, 4.0][index % 4];

                  return Container(
                    width: width,
                    height: index % 5 == 0 ? 34 : 45,
                    color: Colors.white,
                  );
                }),
              ),
            ),

            // MEMBERSHIP NUMBER
            const Text(
              '4444 8271 3906 5528',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                letterSpacing: 3,
                fontWeight: FontWeight.w600,
              ),
            ),

            // VELORIA LOGO
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(
                  Icons.eco_rounded,
                  color: Colors.white.withValues(alpha: 0.85),
                  size: 30,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // SECTION HEADINGS
  // --------------------------------------------------

  Widget _buildSectionHeading(
    String subtitle,
    String title,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                subtitle,
                style: TextStyle(
                  color: _secondaryText,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(
                  color: _primaryText,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _quickAction(
            icon: Icons.add_rounded,
            label: 'Add product',
            onTap: () {},
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _quickAction(
            icon: Icons.inventory_2_outlined,
            label: 'My products',
            onTap: () => setState(
              () => _selectedIndex = 1,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _quickAction(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Wallet',
            onTap: () => setState(
              () => _selectedIndex = 3,
            ),
          ),
        ),
      ],
    );
  }

  Widget _quickAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.black,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 5,
          ),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.black,
            ),
            boxShadow: [
              BoxShadow(
                color: _cardShadow,
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: Colors.white,
                size: 24,
              ),
              const SizedBox(height: 9),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatisticsGrid() {
    return Column(
      children: [
        _statCard(
          title: 'Active products',
          value: '0',
          icon: Icons.checkroom_rounded,
          note: 'Items in your store',
        ),
        const SizedBox(height: 8),
        _statCard(
          title: 'Total likes',
          value: '0',
          icon: Icons.favorite_rounded,
          note: 'Love for your pieces',
        ),
        const SizedBox(height: 8),
        _statCard(
          title: 'Wardrobe saves',
          value: '0',
          icon: Icons.bookmark_rounded,
          note: 'Items buyers saved',
        ),
        const SizedBox(height: 8),
        _statCard(
          title: 'Total orders',
          value: '0',
          icon: Icons.shopping_bag_rounded,
          note: 'Orders received',
        ),
      ],
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
    required String note,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 17,
      ),
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _cardBorder,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _cardShadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(50),
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: 10,
                sigmaY: 10,
              ),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.06),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.08),
                    width: 1,
                  ),
                ),
                child: Icon(
                  icon,
                  color: _primaryText,
                  size: 23,
                ),
              ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: _primaryText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  note,
                  style: TextStyle(
                    color: _secondaryText,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: TextStyle(
              color: _primaryText,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersCard() {
    return Column(
      children: [
        _orderContainer(
          icon: Icons.hourglass_top_rounded,
          title: 'Pending orders',
          subtitle: 'Waiting for your attention',
          count: '0',
        ),
        const SizedBox(height: 8),
        _orderContainer(
          icon: Icons.check_circle_outline_rounded,
          title: 'Approved orders',
          subtitle: 'Orders approved by you',
          count: '0',
        ),
      ],
    );
  }

  Widget _orderContainer({
    required IconData icon,
    required String title,
    required String subtitle,
    required String count,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _cardBorder,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _cardShadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: _orderRow(
        icon: icon,
        title: title,
        subtitle: subtitle,
        count: count,
      ),
    );
  }

  Widget _orderRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required String count,
  }) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(60),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: 10,
              sigmaY: 10,
            ),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.06),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.black.withValues(alpha: 0.08),
                  width: 1,
                ),
              ),
              child: Icon(
                icon,
                color: _primaryText,
                size: 21,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: _primaryText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: _secondaryText,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
        Text(
          count,
          style: TextStyle(
            color: _primaryText,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // RECENT ACTIVITY
  // --------------------------------------------------
  Widget _buildActivityCard() {
    return Column(
      children: [
        _activityContainer(
          icon: Icons.favorite_border_rounded,
          title: 'Product likes',
          subtitle: 'Buyer likes will appear here',
        ),
        const SizedBox(height: 6),
        _activityContainer(
          icon: Icons.bookmark_border_rounded,
          title: 'Wardrobe saves',
          subtitle: 'Saved items will appear here',
        ),
        const SizedBox(height: 12),
        _activityContainer(
          icon: Icons.shopping_bag_outlined,
          title: 'New orders',
          subtitle: 'Your latest orders will appear here',
        ),
      ],
    );
  }

  Widget _activityContainer({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _cardBorder,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _cardShadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: _activityRow(
        icon: icon,
        title: title,
        subtitle: subtitle,
      ),
    );
  }

  Widget _activityRow({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(50),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: 10,
              sigmaY: 10,
            ),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.06),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.black.withValues(alpha: 0.08),
                  width: 1,
                ),
              ),
              child: Icon(
                icon,
                color: _primaryText,
                size: 20,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: _primaryText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: _secondaryText,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
        Icon(
          Icons.chevron_right_rounded,
          color: _secondaryText,
        ),
      ],
    );
  }
  // --------------------------------------------------
  // PLACEHOLDER PAGE
  // --------------------------------------------------

  Widget _buildPlaceholderPage() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _selectedIndex == 1
                  ? Icons.inventory_2_outlined
                  : _selectedIndex == 2
                      ? Icons.shopping_bag_outlined
                      : _selectedIndex == 3
                          ? Icons.account_balance_wallet_outlined
                          : _selectedIndex == 4
                              ? Icons.person_outline_rounded
                              : Icons.settings_outlined,
              color: _primaryText,
              size: 52,
            ),
            const SizedBox(height: 18),
            Text(
              _titles[_selectedIndex],
              style: TextStyle(
                color: _primaryText,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'We will build this section next.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _secondaryText,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: () => setState(
                () => _selectedIndex = 0,
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _primaryText,
                side: BorderSide(
                  color: _glassBorder,
                ),
              ),
              child: const Text('Back to dashboard'),
            ),
            const SizedBox(height: 12),
            // TextButton.icon(
            //   onPressed: _logout,
            //   icon: const Icon(Icons.logout_rounded),
            //   label: const Text('Log out'),
            //   style: TextButton.styleFrom(
            //     foregroundColor: _primaryText,
            //   ),
            // ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // LOGOUT
  // --------------------------------------------------

  // void _logout() {
  //   Navigator.of(context).pushAndRemoveUntil(
  //     MaterialPageRoute(
  //       builder: (_) => const LoginScreen(
  //         role: UserRole.seller,
  //       ),
  //     ),
  //     (route) => false,
  //   );
  // }
}

class GlassyGreenContainer extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  const GlassyGreenContainer({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: 25,
            spreadRadius: 1,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.04),
            blurRadius: 10,
            spreadRadius: -2,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 18,
            sigmaY: 18,
          ),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: const Color(0xFF0A2204).withValues(alpha: 0.82),
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            child: Stack(
              children: [
                // Subtle glass reflection at the top.
                Positioned(
                  top: -22,
                  left: -12,
                  right: -12,
                  height: 75,
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.12),
                            Colors.white.withValues(alpha: 0.04),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Subtle inner glass rim.
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          borderRadius - 2,
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                          width: 0.8,
                        ),
                      ),
                    ),
                  ),
                ),

                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
