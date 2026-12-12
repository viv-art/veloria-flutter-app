import 'package:flutter/material.dart';
import 'package:mia/web_background.dart';

import 'buyer_store_discovery_screen.dart';
import 'buyer_home_screen.dart';
import 'buyer_profile_screen.dart';
import 'buyer_search_screen.dart';
import 'buyer_product_screen.dart';
import 'widgets/buyer_bottom_nav.dart';

class BuyerMainScreen extends StatefulWidget {
  const BuyerMainScreen({super.key});

  @override
  State<BuyerMainScreen> createState() => _BuyerMainScreenState();
}

class _BuyerMainScreenState extends State<BuyerMainScreen> {
  int _currentIndex = 0;

  String? _selectedCategory;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setWebBackgroundColor(isDark ? '#000000' : '#FFFFFF');
      }
    });
  }

  List<Widget> get _screens => [
        BuyerHomeScreen(
          onOpenProfile: _openProfile,
        ),
        BuyerSearchScreen(
          onOpenCategory: _openCategory,
        ),
        BuyerProductScreen(
          key: ValueKey(_selectedCategory),
          category: _selectedCategory,
        ),
        const BuyerStoreDiscoveryScreen(),
        const BuyerProfileScreen(),
      ];

  void _openProfile() {
    setState(() {
      _currentIndex = 4;
    });
  }

  void _openCategory(String category) {
    setState(() {
      _selectedCategory = category;
      _currentIndex = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(
              index: _currentIndex,
              children: _screens,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: MediaQuery.of(context).padding.bottom + 12,
            child: BuyerBottomNav(
              selectedIndex: _currentIndex,
              onItemSelected: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
            ),
          ),
        ],
      ),
    );
  }
}

class BuyerPlaceholderScreen extends StatelessWidget {
  final String title;
  final IconData icon;

  const BuyerPlaceholderScreen({
    super.key,
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 55,
              color: isDark ? Colors.white : Colors.black87,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
