import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kg_widgets.dart';
import '../../../core/widgets/smooth_bottom_nav_bar.dart';
import '../../auth/screens/login_screen.dart';
import '../tabs/admin_dashboard_tab.dart';
import '../tabs/menu_management_tab.dart';
import '../tabs/sellers_management_tab.dart';
import '../tabs/stock_monitoring_tab.dart';
import '../tabs/sales_report_tab.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _selectedIndex = 0;

  final List<SmoothNavItem> _navItems = const [
    SmoothNavItem(
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      label: 'Dashboard',
    ),
    SmoothNavItem(
      icon: Icons.local_cafe_outlined,
      activeIcon: Icons.local_cafe_rounded,
      label: 'Menu',
    ),
    SmoothNavItem(
      icon: Icons.people_outline_rounded,
      activeIcon: Icons.people_rounded,
      label: 'Penjual',
    ),
    SmoothNavItem(
      icon: Icons.inventory_2_outlined,
      activeIcon: Icons.inventory_2_rounded,
      label: 'Stok',
    ),
    SmoothNavItem(
      icon: Icons.bar_chart_outlined,
      activeIcon: Icons.bar_chart_rounded,
      label: 'Laporan',
    ),
  ];

  final List<Widget> _screens = const [
    AdminDashboardTab(),
    MenuManagementTab(),
    SellersManagementTab(),
    StockMonitoringTab(),
    SalesReportTab(),
  ];

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;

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
                    style: AppTheme.brandTitle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textMain,
                      letterSpacing: -0.3,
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
                    child: Text(
                      user?.name ?? 'Admin',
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
      message: 'Sesi admin akan ditutup.',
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
