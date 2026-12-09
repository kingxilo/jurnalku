import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/models/transaction_model.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/providers/transaction_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/kg_widgets.dart';
import '../widgets/sales_report_charts.dart';

class SalesReportTab extends StatefulWidget {
  const SalesReportTab({super.key});

  @override
  State<SalesReportTab> createState() => _SalesReportTabState();
}

class _SalesReportTabState extends State<SalesReportTab> {
  String _selectedPeriod = 'Hari Ini'; // 'Hari Ini', '7 Hari', 'Bulan Ini', 'Semua'
  String _selectedCartId = 'Semua';
  String _selectedPayment = 'Semua';

  @override
  Widget build(BuildContext context) {
    final txProvider = context.watch<TransactionProvider>();
    final cartProvider = context.watch<CartManagementProvider>();

    // Determine base transactions pool based on period
    List<TransactionModel> baseList;
    if (_selectedPeriod == '7 Hari') {
      baseList = txProvider.weeklyTransactions;
    } else if (_selectedPeriod == 'Bulan Ini') {
      baseList = txProvider.monthlyTransactions;
    } else if (_selectedPeriod == 'Semua') {
      baseList = txProvider.transactions;
    } else {
      baseList = txProvider.todaysTransactions;
    }

    final validCartIds = {'Semua', ...cartProvider.carts.map((c) => c.id)};
    final activeCartId =
        validCartIds.contains(_selectedCartId) ? _selectedCartId : 'Semua';

    // Filter transactions by Cart and Payment Method
    final filtered = baseList.where((t) {
      final matchCart = activeCartId == 'Semua' || t.cartId == activeCartId;
      final matchPay =
          _selectedPayment == 'Semua' || t.paymentMethod == _selectedPayment;
      return matchCart && matchPay;
    }).toList();

    final totalOmzet = filtered.fold(0, (s, t) => s + t.totalAmount);
    final totalCups = filtered.fold(0, (s, t) => s + t.totalQty);
    final qrisCount = filtered.where((t) => t.paymentMethod == 'QRIS').length;
    final tunaiCount = filtered.where((t) => t.paymentMethod == 'Tunai').length;
    final qrisOmzet = filtered
        .where((t) => t.paymentMethod == 'QRIS')
        .fold(0, (s, t) => s + t.totalAmount);
    final tunaiOmzet = filtered
        .where((t) => t.paymentMethod == 'Tunai')
        .fold(0, (s, t) => s + t.totalAmount);

    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      body: CustomScrollView(
        slivers: [
          // Header
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: KGSectionHeader(
                title: 'Laporan Penjualan',
              ),
            ),
          ),

          // Period Selector Toggle (Solid, Non-transparent)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppTheme.bgCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: Row(
                  children: ['Hari Ini', '7 Hari', 'Bulan Ini', 'Semua'].map((period) {
                    final isSelected = _selectedPeriod == period;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedPeriod = period);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            gradient: isSelected ? AppTheme.yellowButtonGradient : null,
                            color: isSelected ? null : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            border: isSelected
                                ? Border.all(color: AppTheme.primary)
                                : null,
                          ),
                          child: Text(
                            period,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                              color: isSelected ? AppTheme.textMain : AppTheme.textMuted,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),

          // Solid KPI Summary Cards (2x2 Grid)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.38,
                children: [
                  KGStatCard(
                    label: 'Total Omzet',
                    value: Formatters.rupiahCompact(totalOmzet),
                    subtitle: totalCups > 0 ? '$totalCups cup terjual' : null,
                    icon: Icons.payments_rounded,
                    iconColor: AppTheme.success,
                    iconBg: AppTheme.successBg,
                  ),
                  KGStatCard(
                    label: 'Produk Terjual',
                    value: '$totalCups Cup',
                    subtitle: filtered.isNotEmpty ? '${filtered.length} pesanan' : null,
                    customIcon: const Center(
                      child: CoffeeCupLogo(
                        size: 22,
                        color: Color(0xFF6366F1),
                        sleeveColor: Colors.white,
                      ),
                    ),
                    iconBg: const Color(0xFFEEF2FF),
                  ),
                  KGStatCard(
                    label: 'QRIS',
                    value: Formatters.rupiahCompact(qrisOmzet),
                    subtitle: '$qrisCount pesanan',
                    icon: Icons.qr_code_rounded,
                    iconColor: AppTheme.info,
                    iconBg: AppTheme.infoBg,
                  ),
                  KGStatCard(
                    label: 'Tunai',
                    value: Formatters.rupiahCompact(tunaiOmzet),
                    subtitle: '$tunaiCount pesanan',
                    icon: Icons.payments_outlined,
                    iconColor: AppTheme.warning,
                    iconBg: AppTheme.warningBg,
                  ),
                ],
              ),
            ),
          ),

          // Filters: Gerobak & Metode Bayar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: activeCartId,
                      onChanged: (v) => setState(() => _selectedCartId = v ?? 'Semua'),
                      dropdownColor: AppTheme.bgCardElevated,
                      isExpanded: true,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMain,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        filled: true,
                        fillColor: AppTheme.bgCard,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppTheme.borderColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppTheme.borderColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppTheme.textMain, width: 1.3),
                        ),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: 'Semua',
                          child: Text('Semua Gerobak',
                              style: TextStyle(fontSize: 12),
                              overflow: TextOverflow.ellipsis),
                        ),
                        ...cartProvider.carts.map((c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.name.split('-').first.trim(),
                                  style: const TextStyle(fontSize: 12),
                                  overflow: TextOverflow.ellipsis),
                            )),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedPayment,
                      onChanged: (v) => setState(() => _selectedPayment = v ?? 'Semua'),
                      dropdownColor: AppTheme.bgCardElevated,
                      isExpanded: true,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMain,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        filled: true,
                        fillColor: AppTheme.bgCard,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppTheme.borderColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppTheme.borderColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppTheme.textMain, width: 1.3),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Semua',
                          child: Text('Semua Metode',
                              style: TextStyle(fontSize: 12),
                              overflow: TextOverflow.ellipsis),
                        ),
                        DropdownMenuItem(
                          value: 'QRIS',
                          child: Text('QRIS', style: TextStyle(fontSize: 12)),
                        ),
                        DropdownMenuItem(
                          value: 'Tunai',
                          child: Text('Tunai', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Grafik Penjualan Interaktif (Tren Omzet & Komposisi Pembayaran)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: SalesReportChartsCard(
                transactions: filtered,
                period: _selectedPeriod,
                showCartBreakdown: activeCartId == 'Semua',
              ),
            ),
          ),

          // Section Title
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Daftar Transaksi',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textMain,
                    ),
                  ),
                  Text(
                    '${filtered.length} data',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Transactions List
          if (filtered.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 20, 20, 100),
                child: KGEmptyState(
                  icon: Icons.receipt_long_rounded,
                  title: 'Tidak Ada Transaksi',
                  message: 'Tidak ada transaksi pada periode atau filter yang dipilih.',
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) {
                  final tx = filtered[i];
                  return Padding(
                    padding: EdgeInsets.fromLTRB(
                        20, 0, 20, i == filtered.length - 1 ? 100 : 10),
                    child: KGCard(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        _showTransactionDetailModal(context, tx);
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tx.id.isNotEmpty
                                          ? '#${tx.id.substring(0, tx.id.length > 8 ? 8 : tx.id.length).toUpperCase()}'
                                          : 'TRX-${tx.createdAt.millisecondsSinceEpoch}',
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.textMain),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${Formatters.dateTime(tx.createdAt)} • ${tx.cartName}',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.textMuted),
                                    ),
                                    if (tx.sellerName.isNotEmpty) ...[
                                      const SizedBox(height: 1),
                                      Text(
                                        'Barista: ${tx.sellerName}',
                                        style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            color: AppTheme.textDim),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Text(
                                Formatters.rupiah(tx.totalAmount),
                                style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textMain),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Divider(height: 1, color: AppTheme.borderColor),
                          const SizedBox(height: 10),
                          // Items summary preview
                          ...tx.items.take(3).map((item) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${item.qty}× ${item.name}',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textMain),
                                      ),
                                    ),
                                    Text(
                                      Formatters.rupiah(item.subtotal),
                                      style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.textMuted),
                                    ),
                                  ],
                                ),
                              )),
                          if (tx.items.length > 3)
                            Text(
                              '+ ${tx.items.length - 3} item lainnya...',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textMuted,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              tx.paymentMethod == 'QRIS'
                                  ? KGBadge.info('QRIS', icon: Icons.qr_code_rounded)
                                  : KGBadge.warning('Tunai', icon: Icons.payments_rounded),
                              const Spacer(),
                              const Icon(Icons.chevron_right_rounded,
                                  size: 16, color: AppTheme.textDim),
                              const SizedBox(width: 2),
                              const Text('Detail',
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textMuted)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
                childCount: filtered.length,
              ),
            ),
        ],
      ),
    );
  }

  void _showTransactionDetailModal(BuildContext context, TransactionModel tx) {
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
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 16,
              bottom: MediaQuery.of(ctx).padding.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.borderColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Detail Transaksi',
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textMain,
                    ),
                  ),
                  tx.paymentMethod == 'QRIS'
                      ? KGBadge.info('QRIS', icon: Icons.qr_code_rounded)
                      : KGBadge.warning('Tunai', icon: Icons.payments_rounded),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${Formatters.dateTime(tx.createdAt)} • ${tx.cartName}',
                style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
              if (tx.sellerName.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  'Barista: ${tx.sellerName}',
                  style: const TextStyle(fontSize: 12, color: AppTheme.textDim),
                ),
              ],
              const SizedBox(height: 14),
              const Divider(color: AppTheme.borderColor),
              const SizedBox(height: 10),
              // Items list
              ...tx.items.map((item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item.qty}× ${item.name}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textMain,
                                ),
                              ),
                              if (item.sugar != 'Normal' || item.ice != 'Normal')
                                Text(
                                  'Gula: ${item.sugar} • Es: ${item.ice}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                            ],
                          ),
                        ),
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
                  )),
              const SizedBox(height: 12),
              const Divider(color: AppTheme.borderColor),
              const SizedBox(height: 10),
              // Totals
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Pembayaran',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.textMain)),
                  Text(
                    Formatters.rupiah(tx.totalAmount),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.textMain),
                  ),
                ],
              ),
              if (tx.paymentMethod == 'Tunai' && tx.cashAmount > 0) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Uang Diterima',
                        style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                    Text(Formatters.rupiah(tx.cashAmount),
                        style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Kembalian',
                        style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                    Text(Formatters.rupiah(tx.changeAmount),
                        style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              KGPrimaryButton(
                text: 'Tutup',
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
            ),
          ),
        );
      },
    );
  }
}
