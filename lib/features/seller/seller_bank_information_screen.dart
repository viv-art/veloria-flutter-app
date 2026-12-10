import 'package:flutter/material.dart';
import 'package:mia/data/services/seller_payout_service.dart';

class SellerBankInformationScreen extends StatefulWidget {
  const SellerBankInformationScreen({super.key});

  @override
  State<SellerBankInformationScreen> createState() =>
      _SellerBankInformationScreenState();
}

class _SellerBankInformationScreenState
    extends State<SellerBankInformationScreen> {
  static const Color _deepGreen = Color(0xFFF5F5F5);
  static const Color _cardGreen = Colors.white;
  static const Color _accentGreen = Color(0xFF171717);
  static const Color _softGreen = Color(0xFFEAEAEA);

  final TextEditingController _accountNumberController =
      TextEditingController();

  final TextEditingController _accountNameController = TextEditingController();

  String? _selectedBank;
  bool _isSaving = false;
  bool _isLoadingDetails = true;
  String? _savedAccountLast4;

  final List<String> _banks = [
    'Access Bank',
    'Citibank Nigeria',
    'Ecobank Nigeria',
    'Fidelity Bank',
    'First Bank of Nigeria',
    'FCMB',
    'Globus Bank',
    'GTBank',
    'Heritage Bank',
    'Jaiz Bank',
    'Keystone Bank',
    'Kuda Bank',
    'Moniepoint MFB',
    'OPay',
    'PalmPay',
    'Parallex Bank',
    'Polaris Bank',
    'PremiumTrust Bank',
    'Providus Bank',
    'Stanbic IBTC Bank',
    'Standard Chartered Bank',
    'Sterling Bank',
    'SunTrust Bank',
    'TAJBank',
    'Titan Trust Bank',
    'Union Bank of Nigeria',
    'United Bank for Africa (UBA)',
    'Unity Bank',
    'Wema Bank',
    'VFD Microfinance Bank',
    'Zenith Bank',
  ];

  @override
  void initState() {
    super.initState();
    _loadBankDetails();
  }

  Future<void> _loadBankDetails() async {
    try {
      final details = await SellerPayoutService.getBankDetails();

      if (!mounted) return;

      if (details != null) {
        setState(() {
          _selectedBank = details['bank_name'];
          _accountNameController.text = details['account_name'] ?? '';
          _savedAccountLast4 = details['account_number_last4'];
        });
      }
    } catch (e) {
      debugPrint('Error loading bank details: $e');

      if (mounted) {
        _showMessage('Could not load saved bank details.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingDetails = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _accountNumberController.dispose();
    _accountNameController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: _accentGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _selectBank() async {
    List<String> filteredBanks = List<String>.from(_banks);

    final String? selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _cardGreen,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return FractionallySizedBox(
              heightFactor: 0.75,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Select your bank',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      style: const TextStyle(
                        color: Colors.black,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search Nigerian banks',
                        hintStyle: const TextStyle(
                          color: Colors.black45,
                        ),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: _accentGreen,
                        ),
                        filled: true,
                        fillColor: _deepGreen,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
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
                            width: 1.5,
                          ),
                        ),
                      ),
                      onChanged: (value) {
                        setSheetState(() {
                          filteredBanks = _banks
                              .where(
                                (bank) => bank.toLowerCase().contains(
                                      value.trim().toLowerCase(),
                                    ),
                              )
                              .toList();
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: filteredBanks.isEmpty
                          ? const Center(
                              child: Text(
                                'No matching bank found.',
                                style: TextStyle(
                                  color: Colors.black54,
                                ),
                              ),
                            )
                          : ListView.separated(
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              itemCount: filteredBanks.length,
                              separatorBuilder: (_, __) => const Divider(
                                color: _softGreen,
                                height: 1,
                              ),
                              itemBuilder: (context, index) {
                                final bank = filteredBanks[index];

                                return ListTile(
                                  title: Text(
                                    bank,
                                    style: const TextStyle(
                                      color: Colors.black,
                                    ),
                                  ),
                                  trailing: const Icon(
                                    Icons.arrow_forward_ios,
                                    size: 15,
                                    color: _accentGreen,
                                  ),
                                  onTap: () {
                                    Navigator.of(sheetContext).pop(
                                      bank,
                                    );
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (!mounted || selected == null) return;

    setState(() {
      _selectedBank = selected;
    });
  }

  Future<void> _saveBankDetails() async {
    final accountNumber = _accountNumberController.text.trim();

    final accountName = _accountNameController.text.trim();

    if (_selectedBank == null) {
      _showMessage('Please select your bank.');
      return;
    }

    if (!RegExp(r'^\d{10}$').hasMatch(accountNumber)) {
      _showMessage(
        'Please enter a valid 10-digit account number.',
      );
      return;
    }

    if (accountName.isEmpty) {
      _showMessage('Please enter the account name.');
      return;
    }

    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await SellerPayoutService.saveBankDetails(
        bankName: _selectedBank!,
        accountName: accountName,
        accountNumber: accountNumber,
      );

      if (!mounted) return;

      setState(() {
        _savedAccountLast4 = accountNumber.substring(6);
        _accountNumberController.clear();
      });

      _showMessage(
        'Your bank details have been saved successfully.',
      );

      Navigator.of(context).pop();
    } catch (e) {
      debugPrint('Bank details save error: $e');

      if (!mounted) return;

      _showMessage(
        'Could not save bank details. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  InputDecoration _inputDecoration({
    required String hint,
    Widget? prefixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Colors.black45,
        fontSize: 14,
      ),
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: _cardGreen,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 17,
      ),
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
          width: 1.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _deepGreen,
      appBar: AppBar(
        backgroundColor: _deepGreen,
        foregroundColor: Colors.black,
        elevation: 0,
        title: const Text(
          'Bank Information',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ),
      body: _isLoadingDetails
          ? const Center(
              child: CircularProgressIndicator(
                color: _accentGreen,
              ),
            )
          : SafeArea(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: _cardGreen,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _softGreen,
                        ),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.account_balance_rounded,
                            color: _accentGreen,
                            size: 34,
                          ),
                          SizedBox(height: 14),
                          Text(
                            'Set up your payout account',
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Enter your Nigerian bank details so your '
                            'account can be prepared for future payouts.',
                            style: TextStyle(
                              color: Colors.black54,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'Bank name',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 9),
                    InkWell(
                      onTap: _selectBank,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 18,
                        ),
                        decoration: BoxDecoration(
                          color: _cardGreen,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _softGreen,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.account_balance_outlined,
                              color: _accentGreen,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _selectedBank ?? 'Select your bank',
                                style: TextStyle(
                                  color: _selectedBank == null
                                      ? Colors.black45
                                      : Colors.black,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: _accentGreen,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_savedAccountLast4 != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _cardGreen,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _softGreen,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.verified_user_rounded,
                              color: _accentGreen,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Saved payout account',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Account ending in •••• '
                                    '$_savedAccountLast4',
                                    style: const TextStyle(
                                      color: Colors.black54,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    const Text(
                      'Account number',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 9),
                    TextField(
                      controller: _accountNumberController,
                      keyboardType: TextInputType.number,
                      maxLength: 10,
                      style: const TextStyle(
                        color: Colors.black,
                        letterSpacing: 1.5,
                      ),
                      decoration: _inputDecoration(
                        hint: 'Enter your 10-digit account number',
                        prefixIcon: const Icon(
                          Icons.numbers_rounded,
                          color: _accentGreen,
                        ),
                      ).copyWith(
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Account name',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 9),
                    TextField(
                      controller: _accountNameController,
                      keyboardType: TextInputType.name,
                      textCapitalization: TextCapitalization.words,
                      style: const TextStyle(
                        color: Colors.black,
                      ),
                      decoration: _inputDecoration(
                        hint: 'Enter the name registered to your account',
                        prefixIcon: const Icon(
                          Icons.person_outline_rounded,
                          color: _accentGreen,
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveBankDetails,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.black54,
                          disabledForegroundColor: Colors.white70,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          elevation: 0,
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Save Bank Details',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: _cardGreen,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _softGreen,
                        ),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: _accentGreen,
                            size: 22,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Please check that your bank, account '
                              'number, and account name are correct. '
                              'Automatic bank verification and permanent '
                              'saving are not connected yet.',
                              style: TextStyle(
                                color: Colors.black54,
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
