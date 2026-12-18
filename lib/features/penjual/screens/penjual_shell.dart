import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kg_widgets.dart';
import '../../../core/widgets/smooth_bottom_nav_bar.dart';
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
  late final List<Widget> _screens;

  final List<SmoothNavItem> _navItems = const [
    SmoothNavItem(
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      label: 'Dashboard',
    ),
    SmoothNavItem(
      icon: Icons.point_of_sale_outlined,
      activeIcon: Icons.point_of_sale_rounded,
      label: 'Kasir',
    ),
    SmoothNavItem(
      icon: Icons.local_cafe_outlined,
      activeIcon: Icons.local_cafe_rounded,
      label: 'Menu',
    ),
    SmoothNavItem(
      icon: Icons.inventory_2_outlined,
      activeIcon: Icons.inventory_2_rounded,
      label: 'Stok',
    ),
    SmoothNavItem(
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      label: 'Riwayat',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialTabIndex.clamp(0, _navItems.length - 1);
    _screens = [
      PenjualDashboardTab(onNavigateToTab: switchTab),
      const PenjualPosTab(),
      const PenjualMenuTab(),
      const PenjualStockTab(),
      const PenjualHistoryTab(),
    ];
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

    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      appBar: AppBar(
        backgroundColor: AppTheme.bgSidebar,
        toolbarHeight: 66,
        title: Row(
          children: [
            AppLogo(
              size: 42,
              borderRadius: 12,
              border: Border.all(color: Colors.white, width: 2.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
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
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textMain,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.black.withValues(alpha: 0.06),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color.fromRGBO(0, 0, 0, 0.05),
                          blurRadius: 4,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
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
                        Flexible(
                          child: Text(
                            '$cartName • $sellerName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppTheme.textMain,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SmoothPressScale(
              pressedScale: 0.90,
              onTap: () => _confirmLogout(context),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.07),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color.fromRGBO(0, 0, 0, 0.08),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  size: 19,
                  color: AppTheme.textMain,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SmoothTabView(
        currentIndex: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: SmoothBottomNavBar(
        items: _navItems,
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showLogoutConfirmDialog(
      context,
      message: 'Sesi kasir penjual akan ditutup.',
    );

    if (confirmed && mounted) {
      if (!context.mounted) return;
      await context.read<AuthProvider>().signOut();
      if (!context.mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }
}
