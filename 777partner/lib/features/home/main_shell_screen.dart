import "dart:async";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "../../core/theme/theme.dart";
import "../dashboard/dashboard_screen.dart";
import "../dashboard/partner_providers.dart";
import "../merchants/merchants_screen.dart";
import "../onboard/onboard_seller_screen.dart";
import "../transactions/transactions_screen.dart";
import "../profile/profile_screen.dart";

class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  Timer? _realtimeSyncTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startRealtimeSync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _realtimeSyncTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncAllData();
    }
  }

  void _startRealtimeSync() {
    _realtimeSyncTimer?.cancel();
    // Fast 3-second heartbeat to ensure admin approvals reflect in partner app instantly
    _realtimeSyncTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) {
        ref.invalidate(partnerDashboardProvider);
        if (_currentIndex == 1) ref.invalidate(partnerMerchantsProvider);
        if (_currentIndex == 3) ref.invalidate(partnerTransactionsProvider);
      }
    });
  }

  void _syncAllData() {
    if (!mounted) return;
    ref.invalidate(partnerDashboardProvider);
    ref.invalidate(partnerMerchantsProvider);
    ref.invalidate(partnerTransactionsProvider);
  }

  void _onItemTapped(int index) {
    setState(() => _currentIndex = index);
    if (index == 0) ref.invalidate(partnerDashboardProvider);
    if (index == 1) ref.invalidate(partnerMerchantsProvider);
    if (index == 3) ref.invalidate(partnerTransactionsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      DashboardScreen(
        onNavigateToOnboard: () => _onItemTapped(2),
        onNavigateToProfile: () => setState(() => _currentIndex = 4),
        onNavigateToMerchants: () => setState(() => _currentIndex = 1),
      ),
      const MerchantsScreen(),
      OnboardSellerScreen(
        onNavigateToProfile: () => setState(() => _currentIndex = 4),
      ),
      const TransactionsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: AppTheme.darkBackgroundColor,
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
          child: Container(
            height: 70,
            decoration: BoxDecoration(
              color: AppTheme.darkSurfaceColor.withValues(alpha: 0.98),
              borderRadius: BorderRadius.circular(35),
              border: Border.all(color: AppTheme.darkBorderColor, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.6),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: AppTheme.primaryColor.withValues(alpha: 0.15),
                  blurRadius: 10,
                  spreadRadius: -2,
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildNavItem(0, Icons.dashboard_rounded, "Dashboard"),
                _buildNavItem(1, Icons.storefront_rounded, "Merchants"),

                // ==============================================================
                // ⭐ HIGHLIGHTED ONBOARD CENTER BUTTON (Seller App Style) ⭐
                // ==============================================================
                GestureDetector(
                  onTap: () => _onItemTapped(2),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF9933), Color(0xFF138808)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF138808).withValues(alpha: 0.45),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.person_add_alt_1_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        SizedBox(width: 6),
                        Text(
                          "ONBOARD",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.1,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                _buildNavItem(3, Icons.receipt_long_rounded, "Ledger"),
                _buildNavItem(4, Icons.person_rounded, "Profile"),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => _onItemTapped(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? AppTheme.primaryColor : AppTheme.darkTextSecondary,
              size: isSelected ? 24 : 22,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppTheme.primaryColor : AppTheme.darkTextSecondary,
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(height: 2),
              Container(
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: AppTheme.primaryColor,
                  shape: BoxShape.circle,
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}
