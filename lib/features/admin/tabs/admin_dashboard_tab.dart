import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/transaction_provider.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/providers/stock_provider.dart';
import '../../../core/providers/menu_provider.dart';
import '../../../core/models/menu_item_model.dart';
import '../../../core/models/transaction_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kg_widgets.dart';
import '../../../core/utils/formatters.dart';

class AdminDashboardTab extends StatefulWidget {
  const AdminDashboardTab({super.key});

  @override
  State<AdminDashboardTab> createState() => _AdminDashboardTabState();
}

class _AdminDashboardTabState extends State<AdminDashboardTab> {
  String _selectedPeriod = 'Hari Ini'; // 'Hari Ini', 'Minggu Ini', 'Bulan Ini'

  @override
  Widget build(BuildContext context) {
    final txProvider = context.watch<TransactionProvider>();
    final cartProvider = context.watch<CartManagementProvider>();
    final stockProvider = context.watch<StockProvider>();
    final menuProvider = context.watch<MenuProvider>();
    final auth = context.watch<AuthProvider>();

    // Calculate metrics based on selected period
    final List<TransactionModel> periodTransactions;
    final int omzet;
    final int txCount;
    final String periodLabel;

    if (_selectedPeriod == 'Minggu Ini') {
      periodTransactions = txProvider.weeklyTransactions;
      omzet = txProvider.totalOmzetThisWeek;
      txCount = periodTransactions.length;
      periodLabel = 'Minggu Ini';
    } else if (_selectedPeriod == 'Bulan Ini') {
      periodTransactions = txProvider.monthlyTransactions;
      omzet = txProvider.totalOmzetThisMonth;
      txCount = periodTransactions.length;
      periodLabel = 'Bulan Ini';
    } else {
      periodTransactions = txProvider.todaysTransactions;
      omzet = txProvider.totalOmzetToday;
      txCount = txProvider.totalTransactionsToday;
      periodLabel = 'Hari Ini';
    }

    final activeCarts = cartProvider.carts.where((c) => c.isOnline).length;
    final pendingRefills = stockProvider.pendingRefillRequests.length;
    final bestSelling = txProvider.bestSellingFor(periodTransactions);
    final bestCarts = txProvider.bestPerformingCartsFor(
      periodTransactions,
      existingCarts: cartProvider.carts,
    );

    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      body: RefreshIndicator(
        color: const Color(0xFF2196F3),
        backgroundColor: Colors.white,
        onRefresh: () async {
          await Future.wait([
            txProvider.refresh(),
            cartProvider.refresh(),
            stockProvider.refresh(),
            menuProvider.refresh(),
          ]);
        },
        child: CustomScrollView(
          slivers: [
            // ─── Greeting Header ─────────────────────────────────────
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _greeting(),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            auth.currentUser?.name ?? 'Pemilik',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textMain,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (pendingRefills > 0)
                      _NotifBadge(count: pendingRefills),
                  ],
                ),
              ),
            ),

            // ─── Period Selector (Hari Ini / Minggu Ini / Bulan Ini - Spring Pill) ───
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: SmoothSegmentedControl<String>(
                  height: 36,
                  borderRadius: 12,
                  fontSize: 12,
                  selectedValue: _selectedPeriod,
                  onChanged: (period) =>
                      setState(() => _selectedPeriod = period),
                  options: const [
                    SmoothSegmentOption(value: 'Hari Ini', label: 'Hari Ini'),
                    SmoothSegmentOption(
                        value: 'Minggu Ini', label: 'Minggu Ini'),
                    SmoothSegmentOption(value: 'Bulan Ini', label: 'Bulan Ini'),
                  ],
                ),
              ),
            ),

            // ─── Overview Banner (Luminous Yellow-to-Cream Hero Card) ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: KGBrandHeroCard(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: Align(
                                key: ValueKey<String>(periodLabel),
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Total Omzet $periodLabel',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.blackSoft,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 240),
                              switchInCurve: Curves.easeOutCubic,
                              transitionBuilder: (child, anim) =>
                                  FadeTransition(
                                opacity: anim,
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(0, 0.16),
                                    end: Offset.zero,
                                  ).animate(anim),
                                  child: child,
                                ),
                              ),
                              child: Align(
                                key: ValueKey<String>('$periodLabel-$omzet'),
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  Formatters.rupiah(omzet),
                                  style: GoogleFonts.outfit(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.textMain,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _OverviewChip(
                                    icon: Icons.receipt_long_outlined,
                                    label: '$txCount Transaksi'),
                                _OverviewChip(
                                    icon: Icons.shopping_cart_rounded,
                                    label: '$activeCarts Gerobak Aktif'),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppTheme.success.withValues(alpha: 0.35),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.account_balance_wallet_rounded,
                            size: 27,
                            color: AppTheme.success,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ─── KPI Grid ────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.55,
                  children: [
                    KGStatCard(
                      label: 'Total Transaksi',
                      value: '$txCount',
                      icon: Icons.receipt_long_rounded,
                      iconColor: const Color(0xFF8B5CF6),
                      iconBg: const Color(0xFFEDE9FE),
                    ),
                    KGStatCard(
                      label: 'Gerobak Online',
                      value: '$activeCarts/${cartProvider.carts.length}',
                      icon: Icons.store_rounded,
                      iconColor: AppTheme.success,
                      iconBg: AppTheme.successBg,
                    ),
                    KGStatCard(
                      label: 'Refill Tertunda',
                      value: '$pendingRefills',
                      icon: Icons.notifications_none_rounded,
                      iconColor: pendingRefills > 0
                          ? AppTheme.danger
                          : AppTheme.success,
                      iconBg: pendingRefills > 0
                          ? AppTheme.dangerBg
                          : AppTheme.successBg,
                    ),
                    KGStatCard(
                      label: 'Cup Terjual',
                      value: '${periodTransactions.fold(0, (s, t) => s + t.totalQty)}',
                      customIcon: const Center(
                        child: CoffeeCupLogo(
                          size: 20,
                          color: AppTheme.info,
                          sleeveColor: Colors.white,
                        ),
                      ),
                      iconColor: AppTheme.info,
                      iconBg: AppTheme.infoBg,
                    ),
                  ],
                ),
              ),
            ),

            // ─── Best Selling (Menu Terlaris dengan Foto Menu) ─────────
            if (bestSelling.isNotEmpty) ...[
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 22, 20, 10),
                  child: KGSectionHeader(
                    title: 'Menu Terlaris',
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 185,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: bestSelling.length.clamp(0, 5),
                    itemBuilder: (ctx, i) {
                      final entry = bestSelling.entries.elementAt(i);
                      final menuItem = menuProvider.items.cast<MenuItemModel?>().firstWhere(
                        (m) => m?.name.trim().toLowerCase() == entry.key.trim().toLowerCase(),
                        orElse: () => null,
                      );
                      final imageUrl = menuItem?.imageUrl ?? '';

                      return Container(
                        width: 155,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.bgCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.borderColor),
                          boxShadow: AppTheme.cardShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ── Foto Produk Menu dengan Angka Rank Saja (Tanpa Emoji) ──
                            SizedBox(
                              height: 94,
                              width: double.infinity,
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(15),
                                    ),
                                    child: SizedBox(
                                      width: double.infinity,
                                      height: 94,
                                      child: imageUrl.isNotEmpty
                                          ? Image.network(
                                              imageUrl,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) => Container(
                                                color: AppTheme.primaryLight,
                                                child: const Center(
                                                  child: CoffeeCupLogo(
                                                    size: 32,
                                                    color: AppTheme.primary,
                                                    sleeveColor: AppTheme.textMain,
                                                  ),
                                                ),
                                              ),
                                            )
                                          : Container(
                                              color: AppTheme.primaryLight,
                                              child: const Center(
                                                child: CoffeeCupLogo(
                                                  size: 32,
                                                  color: AppTheme.primary,
                                                  sleeveColor: AppTheme.textMain,
                                                ),
                                              ),
                                            ),
                                    ),
                                  ),
                                  // Overlay Rank Badge Pill (Angka saja)
                                  Positioned(
                                    top: 8,
                                    left: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppTheme.textMain.withValues(alpha: 0.85),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '#${i + 1}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // ── Detail Menu: Nama Produk, Cup Terjual, Harga ──
                            Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.key,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textMain,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.local_cafe_outlined,
                                        size: 13,
                                        color: AppTheme.primaryDark,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          '${entry.value} cup terjual',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textAccent,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (menuItem != null) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      Formatters.rupiah(menuItem.price),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.textMain,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],

            // ─── Best Performing Carts (Gerobak Terlaris) ───────────────
            if (bestCarts.isNotEmpty) ...[
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 22, 20, 10),
                  child: KGSectionHeader(
                    title: 'Gerobak Terlaris',
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.bgCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.borderColor),
                    ),
                    child: Column(
                      children: bestCarts.take(5).toList().asMap().entries.map((entry) {
                        final rank = entry.key + 1;
                        final item = entry.value;

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryLight,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppTheme.borderColor),
                                ),
                                child: Center(
                                  child: Text(
                                    '$rank',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.textMain,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item.key,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textMain,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                Formatters.rupiah(item.value),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textMain,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ],

            // ─── Cart Status Summary ──────────────────────────────────
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 22, 20, 10),
                child: KGSectionHeader(
                  title: 'Monitoring Penjualan Setiap Gerobak',
                ),
              ),
            ),

            if (cartProvider.carts.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 80),
                  child: KGEmptyState(
                    icon: Icons.shopping_cart_rounded,
                    title: 'Belum Ada Gerobak',
                    message:
                        'Armada gerobak saat ini masih kosong (0 unit). Tambahkan data gerobak baru melalui tab Kelola Gerobak.',
                  ),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) {
                    final cart = cartProvider.carts[i];
                    final cartTx = periodTransactions
                        .where((t) => t.cartId == cart.id)
                        .toList();
                    final cartOmzet =
                        cartTx.fold<int>(0, (sum, t) => sum + t.totalAmount);

                    return Padding(
                      padding: EdgeInsets.fromLTRB(
                          20, 0, 20, i == cartProvider.carts.length - 1 ? 100 : 8),
                      child: KGCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          _showCartSummarySheet(
                              context, cart, cartTx, cartOmzet, periodLabel);
                        },
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: cart.isOnline
                                    ? AppTheme.successBg
                                    : AppTheme.dangerBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.shopping_cart_rounded,
                                color: cart.isOnline
                                    ? AppTheme.success
                                    : AppTheme.danger,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          cart.name,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textMain,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      cart.isOnline
                                          ? KGBadge.success('Aktif')
                                          : KGBadge.danger('Tutup'),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    cart.sellerName.isNotEmpty
                                        ? '${cart.sellerName} • ${cart.location}'
                                        : 'Belum ada barista • ${cart.location}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.textMuted,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${cartTx.length} Transaksi • ${Formatters.rupiah(cartOmzet)}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textMain,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.chevron_right_rounded,
                                size: 18, color: AppTheme.textDim),
                          ],
                        ),
                      ),
                    );
                  },
                  childCount: cartProvider.carts.length,
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showCartSummarySheet(
    BuildContext context,
    dynamic cart,
    List<TransactionModel> cartTx,
    int cartOmzet,
    String periodLabel,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.borderColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: cart.isOnline
                            ? AppTheme.successBg
                            : AppTheme.bgCardElevated,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.shopping_cart_rounded,
                        color:
                            cart.isOnline ? AppTheme.success : AppTheme.textDim,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  cart.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textMain,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              cart.isOnline
                                  ? KGBadge.success('Aktif')
                                  : const KGBadge(
                                      label: 'Tutup',
                                      color: AppTheme.textDim,
                                      bgColor: AppTheme.bgCardElevated,
                                    ),
                            ],
                          ),
                          Text(
                            cart.sellerName.isNotEmpty
                                ? 'Barista: ${cart.sellerName} • ${cart.location}'
                                : 'Lokasi: ${cart.location}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded,
                          color: AppTheme.textMuted),
                    ),
                  ],
                ),
                const Divider(color: AppTheme.borderColor, height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.bgCardElevated,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Omzet Gerobak',
                                style: TextStyle(
                                    fontSize: 11, color: AppTheme.textMuted)),
                            const SizedBox(height: 4),
                            Text(
                              Formatters.rupiah(cartOmzet),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textMain,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.bgCardElevated,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Total Pesanan',
                                style: TextStyle(
                                    fontSize: 11, color: AppTheme.textMuted)),
                            const SizedBox(height: 4),
                            Text(
                              '${cartTx.length} Transaksi',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textMain,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Transaksi Terbaru Gerobak Ini (Ketuk untuk Struk):',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMain,
                  ),
                ),
                const SizedBox(height: 8),
                if (cartTx.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    decoration: BoxDecoration(
                      color: AppTheme.bgCardElevated,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        'Belum ada transaksi di gerobak ini (${periodLabel.toLowerCase()}).',
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.textMuted),
                      ),
                    ),
                  )
                else
                  ...cartTx.take(5).map((tx) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: AppTheme.bgCardElevated,
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _showTxReceiptDialog(ctx, tx),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppTheme.borderColor),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tx.items
                                            .map((i) => '${i.qty}x ${i.name}')
                                            .join(', '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.textMain,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${Formatters.dateTime(tx.createdAt)} • ${tx.paymentMethod}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  Formatters.currency(tx.totalAmount),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textMain,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.receipt_outlined,
                                    size: 14, color: AppTheme.textDim),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showTxReceiptDialog(BuildContext context, TransactionModel tx) {
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Expanded(
              child: Text(
                'Struk Transaksi',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textMain,
                ),
              ),
            ),
            tx.paymentMethod == 'QRIS'
                ? KGBadge.info('QRIS')
                : KGBadge.warning('Tunai'),
          ],
        ),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(dCtx).size.height * 0.6,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${Formatters.dateTime(tx.createdAt)} • ${tx.cartName}',
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textMuted),
                ),
                if (tx.sellerName.isNotEmpty)
                  Text(
                    'Barista: ${tx.sellerName}',
                    style:
                        const TextStyle(fontSize: 12, color: AppTheme.textDim),
                  ),
                const Divider(color: AppTheme.borderColor, height: 20),
                ...tx.items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            '${item.qty}x ${item.name}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textMain,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          Formatters.rupiah(item.subtotal),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMain,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(color: AppTheme.borderColor, height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textMain,
                      ),
                    ),
                    Text(
                      Formatters.rupiah(tx.totalAmount),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textMain,
                      ),
                    ),
                  ],
                ),
                if (tx.paymentMethod == 'Tunai' && tx.cashAmount > 0) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Uang Diterima',
                          style: TextStyle(
                              fontSize: 12, color: AppTheme.textMuted)),
                      Text(Formatters.rupiah(tx.cashAmount),
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.textMuted)),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Kembalian',
                          style: TextStyle(
                              fontSize: 12, color: AppTheme.textMuted)),
                      Text(Formatters.rupiah(tx.changeAmount),
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.textMuted)),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(dCtx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 10) return 'Selamat Pagi';
    if (hour < 15) return 'Selamat Siang';
    if (hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }
}

class _NotifBadge extends StatelessWidget {
  final int count;
  const _NotifBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.dangerBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.danger.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.notifications_active_outlined,
              size: 13, color: AppTheme.danger),
          const SizedBox(width: 4),
          Text(
            '$count Refill',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppTheme.danger,
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _OverviewChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppTheme.textMain),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppTheme.textMain,
            ),
          ),
        ],
      ),
    );
  }
}
