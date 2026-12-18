import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/models/transaction_model.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/providers/transaction_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/kg_widgets.dart';

class PenjualHistoryTab extends StatefulWidget {
  const PenjualHistoryTab({super.key});

  @override
  State<PenjualHistoryTab> createState() => _PenjualHistoryTabState();
}

class _PenjualHistoryTabState extends State<PenjualHistoryTab> {
  String _selectedPaymentMethod = 'Semua';

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cartMgr = context.watch<CartManagementProvider>();
    final txProvider = context.watch<TransactionProvider>();

    final user = auth.currentUser;
    final cart = cartMgr.resolveActiveCart(user);
    final cartId = cart?.id ?? '';

    // Transactions today for this cart
    List<TransactionModel> txList = txProvider.forCart(cartId);

    if (_selectedPaymentMethod != 'Semua') {
      txList = txList
          .where((t) => t.paymentMethod == _selectedPaymentMethod)
          .toList();
    }

    final totalOmzet = txProvider.omzetForCart(cartId);
    final count = txProvider.forCart(cartId).length;

    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      body: Column(
        children: [
          // KPI Summary Cards
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: AppTheme.bgMain,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: AppTheme.heroYellowCreamGradient,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppTheme.heroYellowBorder,
                            width: 1.1,
                          ),
                          boxShadow: AppTheme.heroShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Omzet Hari Ini',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.blackSoft,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              Formatters.currency(totalOmzet),
                              style: GoogleFonts.outfit(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.textMain,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.bgCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.borderColor),
                          boxShadow: AppTheme.cardShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Pesanan Terlayani',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.textMuted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$count Transaksi',
                              style: GoogleFonts.outfit(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.warmBrown,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Filter Buttons (Full-Width Symmetrical Spring Segmented Control)
                SmoothSegmentedControl<String>(
                  height: 40,
                  borderRadius: 14,
                  fontSize: 12,
                  backgroundColor: Colors.white,
                  selectedValue: _selectedPaymentMethod,
                  onChanged: (method) =>
                      setState(() => _selectedPaymentMethod = method),
                  options: const [
                    SmoothSegmentOption(value: 'Semua', label: 'Semua'),
                    SmoothSegmentOption(
                      value: 'QRIS',
                      label: 'QRIS',
                      icon: Icons.qr_code_2_rounded,
                    ),
                    SmoothSegmentOption(
                      value: 'Tunai',
                      label: 'Tunai',
                      icon: Icons.payments_outlined,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Transactions List (transisi lembut saat ganti metode bayar)
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.025),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              ),
              child: txList.isEmpty
                  ? const KGEmptyState(
                      key: ValueKey('hist-empty'),
                      icon: Icons.receipt_long_outlined,
                      title: 'Belum Ada Transaksi',
                      message: 'Transaksi kasir hari ini akan muncul di sini.',
                    )
                  : ListView.separated(
                      key: ValueKey('hist-list-$_selectedPaymentMethod'),
                      physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics()),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount: txList.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (ctx, idx) {
                        final tx = txList[idx];
                        return _buildTransactionCard(context, tx);
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionCard(BuildContext context, TransactionModel tx) {
    return KGCard(
      onTap: () => _showDetailReceiptModal(context, tx),
      padding: const EdgeInsets.all(14),
      child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: tx.paymentMethod == 'QRIS'
                    ? AppTheme.infoBg
                    : AppTheme.successBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                tx.paymentMethod == 'QRIS'
                    ? Icons.qr_code_2_rounded
                    : Icons.attach_money_rounded,
                color:
                    tx.paymentMethod == 'QRIS' ? AppTheme.info : AppTheme.success,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx.items.map((i) => '${i.qty}x ${i.name}').join(', '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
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
                      const SizedBox(width: 8),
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
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Formatters.currency(tx.totalAmount),
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textMain,
                  ),
                ),
                const SizedBox(height: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppTheme.textDim,
                ),
              ],
            ),
          ],
        ),
      );
  }

  void _showDetailReceiptModal(BuildContext context, TransactionModel tx) {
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
}
