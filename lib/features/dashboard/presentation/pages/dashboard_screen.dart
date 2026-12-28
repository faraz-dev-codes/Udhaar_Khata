import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:udhaar_khata/features/auth/domain/entities/app_user.dart';
import 'package:udhaar_khata/features/auth/presentation/providers/auth_provider.dart';
import 'package:udhaar_khata/features/customers/presentation/pages/add_customer_screen.dart';
import 'package:udhaar_khata/features/customers/presentation/pages/customer_list_screen.dart';
import 'package:udhaar_khata/features/reports/presentation/providers/daily_summary_provider.dart';
import 'package:udhaar_khata/features/reports/presentation/pages/daily_summary_screen.dart';
import 'package:udhaar_khata/features/settings/presentation/pages/settings_screen.dart';
import 'package:udhaar_khata/features/voice_entry/presentation/pages/voice_entry_screen.dart';

const _green = Color(0xFF1F6B3A);
const _background = Color(0xFFF6F8F3);
const _border = Color(0xFFE3E8DF);
const _creditColor = Color(0xFF9A3B12);

class DashboardScreen extends ConsumerStatefulWidget {
  final AppUser user;

  const DashboardScreen({super.key, required this.user});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  Future<void> _open(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );

    // Reload today's totals after coming back.
    if (mounted) ref.invalidate(dailySummaryProvider);
  }

  Future<void> _logout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout?'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !mounted) return;

    try {
      await ref.read(authRepositoryProvider).signOut();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Logout failed: $error')),
      );
    }
  }

  String _formatRupees(int paisa) {
    final rupees = (paisa.abs() ~/ 100).toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => ',',
    );
    final rest = paisa.abs() % 100;
    final decimals = rest == 0 ? '' : '.${rest.toString().padLeft(2, '0')}';

    return 'Rs. ${paisa < 0 ? '-' : ''}$rupees$decimals';
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final now = DateTime.now();

    final params = (
    ownerUid: user.uid,
    date: DateTime(now.year, now.month, now.day),
    );
    final summaryAsync = ref.watch(dailySummaryProvider(params));
    final summary = summaryAsync.value;

    String amount(int? paisa) {
      if (paisa != null) return _formatRupees(paisa);
      return summaryAsync.hasError ? 'Error' : '...';
    }

    return Scaffold(
      backgroundColor: _background,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: SizedBox.square(
        dimension: 68,
        child: FloatingActionButton(
          tooltip: 'Record transaction',
          backgroundColor: _green,
          foregroundColor: Colors.white,
          shape: const CircleBorder(),
          onPressed: () => _open(const VoiceEntryScreen()),
          child: const Icon(Icons.mic, size: 32),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(dailySummaryProvider(params).future),
        child: ListView(
          padding: EdgeInsets.zero,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _buildHeader(context),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                18,
                20,
                100 + MediaQuery.of(context).padding.bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Today', style: TextStyle(fontSize: 15)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _totalCard(
                        'Credit given',
                        amount(summary?.totalCreditPaisa),
                        _creditColor,
                      ),
                      const SizedBox(width: 10),
                      _totalCard(
                        'Payments received',
                        amount(summary?.totalPaymentsPaisa),
                        _green,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _open(const VoiceEntryScreen()),
                    icon: const Icon(Icons.mic_none),
                    label: const Text('Voice entry'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _green,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(58),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _menuTile(
                        Icons.people_outline,
                        'Customers',
                            () => _open(CustomerListScreen(ownerUid: user.uid)),
                      ),
                      const SizedBox(width: 10),
                      _menuTile(
                        Icons.person_add_alt,
                        'Add customer',
                            () => _open(AddCustomerScreen(ownerUid: user.uid)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _menuTile(
                        Icons.bar_chart,
                        'Daily summary',
                            () => _open(DailySummaryScreen(ownerUid: user.uid)),
                      ),
                      const SizedBox(width: 10),
                      _menuTile(
                        Icons.tune,
                        'Settings',
                            () => _open(SettingsScreen(user: user)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final user = widget.user;

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 16,
        20,
        24,
      ),
      decoration: const BoxDecoration(
        color: _green,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Udhaar Khata',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Logout',
                onPressed: _logout,
                icon: const Icon(Icons.logout, color: Colors.white),
                style: IconButton.styleFrom(backgroundColor: Colors.white12),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Welcome back,', style: TextStyle(color: Colors.white)),
          Text(
            user.ownerName.isEmpty ? 'Shopkeeper' : user.ownerName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (user.shopName.isNotEmpty)
            Text(user.shopName, style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }

  Widget _totalCard(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: _border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 4),
            FittedBox(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuTile(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: _border),
          borderRadius: BorderRadius.circular(14),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
            child: Column(
              children: [
                Icon(icon, color: _green, size: 30),
                const SizedBox(height: 8),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.black87),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}