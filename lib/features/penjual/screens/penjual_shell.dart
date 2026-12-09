import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kg_widgets.dart';
import '../../auth/screens/login_screen.dart';
import '../tabs/penjual_dashboard_tab.dart';
import '../tabs/penjual_pos_tab.dart';
import '../tabs/penjual_menu_tab.dart';
import '../tabs/penjual_stock_tab.dart';
import '../tabs/penjual_history_tab.dart';

class PenjualShell extends StatefulWidget {
  final int initialTabIndex;
  const PenjualShell({super.key, this.initialTabIndex = 0});

  @override
  State<PenjualShell> createState() => _PenjualShellState();
}

class _PenjualShellState extends State<PenjualShell> {
  late int _selectedIndex;

  final List<_PenjualNavItem> _navItems = const [
    _PenjualNavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded, label: 'Dashboard'),
    _PenjualNavItem(icon: Icons.point_of_sale_outlined, activeIcon: Icons.point_of_sale_rounded, label: 'Kasir'),
    _PenjualNavItem(
      icon: Icons.local_cafe_outlined,
      activeIcon: Icons.local_cafe_rounded,
      label: 'Menu',
    ),
    _PenjualNavItem(icon: Icons.inventory_2_outlined, activeIcon: Icons.inventory_2_rounded, label: 'Stok'),
    _PenjualNavItem(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long_rounded, label: 'Riwayat'),
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialTabIndex.clamp(0, _navItems.length - 1);
  }

  void switchTab(int index) {
    if (mounted && index >= 0 && index < _navItems.length) {
      setState(() => _selectedIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cartMgr = context.watch<CartManagementProvider>();
    final user = auth.currentUser;
    final userCart = cartMgr.resolveActiveCart(user);

    final cartName = userCart?.name ?? 'Gerobak';
    final sellerName = user?.name ?? 'Penjual';

    final List<Widget> screens = [
      PenjualDashboardTab(onNavigateToTab: switchTab),
      const PenjualPosTab(),
      const PenjualMenuTab(),
      const PenjualStockTab(),
      const PenjualHistoryTab(),
    ];

    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      appBar: AppBar(
        backgroundColor: AppTheme.bgSidebar,
        toolbarHeight: 60,
        title: Row(
          children: [
            const CoffeeCupBadge(size: 38, cupSize: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Jurnalku Coffee Bikes',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textMain,
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (userCart != null && userCart.isOnline)
                              ? AppTheme.success
                              : AppTheme.danger,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          '$cartName • $sellerName',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black87,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => _confirmLogout(context),
            icon: const Icon(Icons.logout_rounded, size: 20, color: Colors.black),
            tooltip: 'Keluar',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(top: BorderSide(color: AppTheme.borderColor)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (i) => setState(() => _selectedIndex = i),
          backgroundColor: Colors.transparent,
          indicatorColor: AppTheme.primary,
          surfaceTintColor: Colors.transparent,
          destinations: _navItems
              .map(
                (item) => NavigationDestination(
                  icon: Icon(item.icon, size: 22),
                  selectedIcon:
                      Icon(item.activeIcon, size: 22, color: AppTheme.textMain),
                  label: item.label,
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        title: const Text('Keluar?',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        content: const Text(
          'Sesi kasir penjual akan ditutup.',
          style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: AppTheme.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.danger,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      if (!context.mounted) return;
      await context.read<AuthProvider>().signOut();
      if (!context.mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }
}

class _PenjualNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _PenjualNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}
