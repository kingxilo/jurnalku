import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/models/transaction_model.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/providers/menu_provider.dart';
import '../../../core/providers/transaction_provider.dart';
import '../../../core/providers/stock_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kg_widgets.dart';
import '../../../core/utils/formatters.dart';
import '../widgets/change_cart_modal.dart';

class PenjualDashboardTab extends StatelessWidget {
  final void Function(int index)? onNavigateToTab;

  const PenjualDashboardTab({super.key, this.onNavigateToTab});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cartMgr = context.watch<CartManagementProvider>();
    final txProvider = context.watch<TransactionProvider>();
    final stockProvider = context.watch<StockProvider>();
    final menuProvider = context.watch<MenuProvider>();

    final user = auth.currentUser;
    final cart = cartMgr.resolveActiveCart(user);
    final cartId = cart?.id ?? '';

    final todayTransactions = txProvider.forCart(cartId);
    final totalOmzet = txProvider.omzetForCart(cartId);
    final txCount = todayTransactions.length;

    // Calculate low stock count for this cart (< 20) aligned with PenjualStockTab
    final cartStockMap = stockProvider.getCartStockMap(cartId);
    final lowStockCount = cartId.isEmpty
        ? 0
        : menuProvider.items
            .where((menu) => (cartStockMap[menu.id] ?? 0) < 20)
            .length;

    return RefreshIndicator(
      color: const Color(0xFF2196F3),
      backgroundColor: Colors.white,
      onRefresh: () async {
        await Future.wait([
          txProvider.refresh(),
          cartMgr.refresh(),
          stockProvider.refresh(),
          menuProvider.refresh(),
        ]);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome & Cart Status Card (Solid clean modern container)
            _buildCartHeroCard(context, cart, user?.name ?? 'Penjual'),

            const SizedBox(height: 14),

            // Omzet & Transaksi Cards (KPI)
            Row(
              children: [
                Expanded(
                  child: KGStatCard(
                    label: 'Omzet Hari Ini',
                    value: Formatters.currency(totalOmzet),
                    icon: Icons.payments_rounded,
                    iconColor: AppTheme.success,
                    iconBg: AppTheme.successBg,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: KGStatCard(
                    label: 'Transaksi',
                    value: '$txCount',
                    icon: Icons.receipt_long_outlined,
                    iconColor: AppTheme.info,
                    iconBg: AppTheme.infoBg,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Low Stock Alert Banner (if any)
            if (lowStockCount > 0)
              GestureDetector(
                onTap: () => onNavigateToTab?.call(3), // Switch to Stok tab
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.dangerBg,
                    borderRadius: BorderRadius.circular(10),
                    border:
                        Border.all(color: AppTheme.danger.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFEE2E2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.warning_amber_rounded,
                            color: AppTheme.danger, size: 18),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$lowStockCount menu dengan stok menipis',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.danger,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          color: AppTheme.danger, size: 18),
                    ],
                  ),
                ),
              ),

            // Tombol Utama: Buka Kasir
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                onNavigateToTab?.call(1);
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: AppTheme.yellowButtonGradient,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primary.withValues(alpha: 0.35),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.point_of_sale_rounded,
                          color: Colors.black, size: 24),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Buka Kasir',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textMain,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Mulai mencatat pesanan & transaksi pelanggan',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppTheme.bgMain,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.borderColor),
                      ),
                      child: const Icon(Icons.arrow_forward_rounded,
                          color: AppTheme.textMain, size: 18),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Recent Transactions Section Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Transaksi Terakhir Hari Ini',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMain,
                  ),
                ),
                if (todayTransactions.isNotEmpty)
                  TextButton(
                    onPressed: () => onNavigateToTab?.call(4),
                    child: const Text('Lihat Semua',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMain,
                          fontWeight: FontWeight.w700,
                        )),
                  ),
              ],
            ),
            const SizedBox(height: 6),

            if (todayTransactions.isEmpty)
              const KGCard(
                padding:
                    EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.receipt_outlined,
                          size: 36, color: AppTheme.textDim),
                      SizedBox(height: 8),
                      Text(
                        'Belum ada transaksi',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              Column(
                children: todayTransactions.take(4).map((tx) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        _showTransactionDetailsModal(context, tx);
                      },
                      child: KGCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: tx.paymentMethod == 'QRIS'
                                    ? AppTheme.infoBg
                                    : AppTheme.successBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              tx.paymentMethod == 'QRIS'
                                  ? Icons.qr_code_2_rounded
                                  : Icons.attach_money_rounded,
                              color: tx.paymentMethod == 'QRIS'
                                  ? AppTheme.info
                                  : AppTheme.success,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tx.items
                                      .map((i) => '${i.qty}x ${i.name}')
                                      .join(', '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textMain,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Text(
                                      Formatters.time(tx.createdAt),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.textDim,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Text('•',
                                        style: TextStyle(
                                            color: AppTheme.textDim,
                                            fontSize: 10)),
                                    const SizedBox(width: 6),
                                    KGBadge(
                                      label: tx.paymentMethod,
                                      color: tx.paymentMethod == 'QRIS'
                                          ? AppTheme.info
                                          : AppTheme.success,
                                      bgColor: tx.paymentMethod == 'QRIS'
                                          ? AppTheme.infoBg
                                          : AppTheme.successBg,
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(Icons.receipt_outlined,
                                        size: 12, color: AppTheme.textDim),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Text(
                            Formatters.currency(tx.totalAmount),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textMain,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _showTransactionDetailsModal(
      BuildContext context, TransactionModel tx) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.8,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).padding.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Detail Transaksi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textMain,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded,
                          color: AppTheme.textMuted),
                    ),
                  ],
                ),
                const Divider(color: AppTheme.borderColor),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      Formatters.dateTime(tx.createdAt),
                      style: const TextStyle(
                          fontSize: 12, color: AppTheme.textMuted),
                    ),
                    KGBadge(
                      label: tx.paymentMethod,
                      color: tx.paymentMethod == 'QRIS'
                          ? AppTheme.info
                          : AppTheme.success,
                      bgColor: tx.paymentMethod == 'QRIS'
                          ? AppTheme.infoBg
                          : AppTheme.successBg,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...tx.items.map((i) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${i.qty}x ${i.name}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textMain,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            Formatters.currency(i.price * i.qty),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textMain,
                            ),
                          ),
                        ],
                      ),
                    )),
                const Divider(color: AppTheme.borderColor),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Pembayaran',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textMain,
                      ),
                    ),
                    Text(
                      Formatters.currency(tx.totalAmount),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textMain,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCartHeroCard(
      BuildContext context, dynamic cart, String sellerName) {
    final cartName = cart?.name ?? 'Belum Ada Gerobak';
    final location = cart?.location ?? 'Hubungi Admin untuk menugaskan gerobak';
    final isOnline = cart != null && (cart.isOnline as bool);

    return KGBrandHeroCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(Icons.shopping_cart_rounded,
                    color: AppTheme.textMain, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cartName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textMain,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 12, color: AppTheme.blackSoft),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.blackSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Tooltip(
                message: 'Status buka/tutup gerobak dikelola oleh Admin',
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: cart == null
                          ? AppTheme.warning.withValues(alpha: 0.45)
                          : (isOnline
                              ? AppTheme.success.withValues(alpha: 0.45)
                              : AppTheme.danger.withValues(alpha: 0.45)),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle,
                          size: 7,
                          color: cart == null
                              ? AppTheme.warning
                              : (isOnline
                                  ? AppTheme.success
                                  : AppTheme.danger)),
                      const SizedBox(width: 5),
                      Text(
                        cart == null
                            ? 'Belum Ada'
                            : (isOnline ? 'Buka' : 'Tutup'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: cart == null
                              ? AppTheme.warning
                              : (isOnline
                                  ? AppTheme.success
                                  : AppTheme.danger),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.person_outline_rounded,
                        size: 13, color: AppTheme.textMain),
                    const SizedBox(width: 5),
                    Text(
                      sellerName,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textMain,
                      ),
                    ),
                  ],
                ),
              ),
              SmoothPressScale(
                pressedScale: 0.94,
                onTap: () => _showChangeCartModal(context, cart?.id),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.borderColor),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.swap_horiz_rounded,
                          size: 14, color: AppTheme.textMain),
                      SizedBox(width: 4),
                      Text(
                        'Ganti Gerobak',
                        style: TextStyle(
                          fontSize: 11,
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
        ],
      ),
    );
  }

  void _showChangeCartModal(BuildContext context, String? currentCartId) {
    showChangeCartModal(context, currentCartId: currentCartId);
  }
}
