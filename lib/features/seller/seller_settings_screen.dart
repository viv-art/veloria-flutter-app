import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'change_email_screen.dart';
import 'change_password_screen.dart';
import 'shipping_addresses_screen.dart';

const Color _deepGreen = Color(0xFFF5F5F5);
const Color _cardGreen = Colors.white;
const Color _accentGreen = Color(0xFF171717);
const Color _softGreen = Color(0xFFEAEAEA);

class SellerSettingsScreen extends StatefulWidget {
  const SellerSettingsScreen({super.key});

  @override
  State<SellerSettingsScreen> createState() => _SellerSettingsScreenState();
}

class _SellerSettingsScreenState extends State<SellerSettingsScreen> {
  final GetStorage _storage = GetStorage();

  String get _selectedLanguage {
    final languageCode = Get.locale?.languageCode ?? 'en';

    const languageNames = {
      'en': 'English',
      'fr': 'French',
      'nl': 'Dutch',
      'es': 'Spanish',
      'pt': 'Portuguese',
      'de': 'German',
      'ar': 'Arabic',
    };

    return languageNames[languageCode] ?? 'English';
  }

  final List<Map<String, String>> _languages = [
    {'name': 'English', 'code': 'en'},
    {'name': 'French', 'code': 'fr'},
    {'name': 'Dutch', 'code': 'nl'},
    {'name': 'Spanish', 'code': 'es'},
    {'name': 'Portuguese', 'code': 'pt'},
    {'name': 'German', 'code': 'de'},
    {'name': 'Arabic', 'code': 'ar'},
  ];

  Future<void> _changeLanguage(String languageCode) async {
    try {
      await _storage.write('languageCode', languageCode);

      Get.updateLocale(Locale(languageCode));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            {
                  'en': 'Language changed to English.',
                  'fr': 'Langue changée en français.',
                  'nl': 'Taal gewijzigd naar Nederlands.',
                  'es': 'Idioma cambiado a español.',
                  'pt': 'Idioma alterado para português.',
                  'de': 'Sprache auf Deutsch geändert.',
                  'ar': 'تم تغيير اللغة إلى العربية.',
                }[languageCode] ??
                'Language changed.',
          ),
          backgroundColor: Colors.black,
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save the language selection.'),
          backgroundColor: Colors.black,
        ),
      );
    }
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature ${'coming_soon'.tr}'),
        backgroundColor: Colors.black,
      ),
    );
  }

  void _showLanguagePicker() {
    showModalBottomSheet(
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'choose_language'.tr,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 16),
                ..._languages.map((language) {
                  final name = language['name']!;
                  final code = language['code']!;
                  final isSelected = Get.locale?.languageCode == code;

                  return ListTile(
                    title: Text(
                      name,
                      style: const TextStyle(
                        color: Colors.black,
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(
                            Icons.check_circle,
                            color: _accentGreen,
                          )
                        : null,
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      await _changeLanguage(code);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSettingsDetails(
    String title,
    String description,
    IconData icon,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _cardGreen,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 46,
                  color: _accentGreen,
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                    ),
                    child: Text('close'.tr),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 4,
        top: 26,
        bottom: 12,
      ),
      child: Text(
        title,
        style: const TextStyle(
          color: _accentGreen,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _settingsCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: _cardGreen,
        borderRadius: BorderRadius.circular(20),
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
      ),
      child: Column(children: children),
    );
  }

  Widget _settingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
    Widget? trailing,
    bool enabled = true,
  }) {
    return Opacity(
      opacity: enabled ? 1 : 0.48,
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 4,
          ),
          leading: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _softGreen,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: _accentGreen,
              size: 21,
            ),
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: Colors.black,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: subtitle == null
              ? null
              : Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                  ),
                ),
          trailing: trailing ??
              Icon(
                Icons.chevron_right_rounded,
                color: enabled ? Colors.grey.shade600 : Colors.grey.shade400,
              ),
          onTap: enabled ? onTap : null,
        ),
      ),
    );
  }

  Widget _divider() {
    return Divider(
      height: 1,
      indent: 72,
      color: Colors.grey.shade200,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _deepGreen,
      body: SafeArea(
        child: ScrollConfiguration(
          behavior: const ScrollBehavior().copyWith(
            overscroll: false,
          ),
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle('preferences'.tr),
                  _settingsCard([
                    _settingsTile(
                      icon: Icons.palette_outlined,
                      title: 'appearance'.tr,
                      subtitle: 'appearance_subtitle'.tr,
                      enabled: false,
                      trailing: Icon(
                        Icons.lock_outline,
                        color: Colors.grey.shade400,
                        size: 19,
                      ),
                    ),
                    _divider(),
                    _settingsTile(
                      icon: Icons.language_rounded,
                      title: 'language'.tr,
                      subtitle: _selectedLanguage,
                      onTap: _showLanguagePicker,
                    ),
                  ]),
                  _sectionTitle('security_account'.tr),
                  _settingsCard([
                    _settingsTile(
                      icon: Icons.manage_accounts_outlined,
                      title: 'manage_account'.tr,
                      subtitle: 'manage_account_subtitle'.tr,
                      onTap: () => _showSettingsDetails(
                        'manage_account'.tr,
                        'manage_account_subtitle'.tr,
                        Icons.manage_accounts_outlined,
                      ),
                    ),
                    _divider(),
                    _settingsTile(
                      icon: Icons.alternate_email_rounded,
                      title: 'change_email'.tr,
                      onTap: () {
                        Get.to(() => const ChangeEmailScreen());
                      },
                    ),
                    _divider(),
                    _settingsTile(
                      icon: Icons.lock_outline_rounded,
                      title: 'change_password'.tr,
                      subtitle: 'Update your account password',
                      onTap: () {
                        Get.to(() => const ChangePasswordScreen());
                      },
                    ),
                    _divider(),
                    _settingsTile(
                      icon: Icons.verified_user_outlined,
                      title: 'two_factor'.tr,
                      subtitle: 'two_factor_subtitle'.tr,
                      onTap: () => _showComingSoon(
                        'two_factor'.tr,
                      ),
                    ),
                  ]),
                  _sectionTitle('delivery'.tr),
                  _settingsCard([
                    _settingsTile(
                      icon: Icons.location_on_outlined,
                      title: 'shipping_addresses'.tr,
                      subtitle: 'shipping_subtitle'.tr,
                      onTap: () {
                        ShippingAddressesScreen.show(context);
                      },
                    ),
                  ]),
                  _sectionTitle('resources'.tr),
                  _settingsCard([
                    _settingsTile(
                      icon: Icons.support_agent_rounded,
                      title: 'help_support'.tr,
                      onTap: () => _showSettingsDetails(
                        'help_support'.tr,
                        'help_support'.tr,
                        Icons.support_agent_rounded,
                      ),
                    ),
                    _divider(),
                    _settingsTile(
                      icon: Icons.policy_outlined,
                      title: 'legal_policies'.tr,
                      onTap: () => _showComingSoon(
                        'legal_policies'.tr,
                      ),
                    ),
                    _divider(),
                    _settingsTile(
                      icon: Icons.description_outlined,
                      title: 'terms_conditions'.tr,
                      onTap: () => _showComingSoon(
                        'terms_conditions'.tr,
                      ),
                    ),
                    _divider(),
                    _settingsTile(
                      icon: Icons.star_outline_rounded,
                      title: 'rate_veloria'.tr,
                      subtitle: 'rate_subtitle'.tr,
                      onTap: () => _showComingSoon(
                        'rate_veloria'.tr,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
