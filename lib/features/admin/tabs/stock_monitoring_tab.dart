import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/stock_provider.dart';
import '../../../core/providers/menu_provider.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kg_widgets.dart';
import '../../../core/widgets/menu_image.dart';

class StockMonitoringTab extends StatefulWidget {
  const StockMonitoringTab({super.key});

  @override
  State<StockMonitoringTab> createState() => _StockMonitoringTabState();
}

class _StockMonitoringTabState extends State<StockMonitoringTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      body: Column(
        children: [
          // Tab bar
          Container(
            margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppTheme.bgCard,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: TabBar(
              controller: _tabCtrl,
              onTap: (_) => HapticFeedback.selectionClick(),
              splashBorderRadius: BorderRadius.circular(8),
              indicator: BoxDecoration(
                gradient: AppTheme.yellowButtonGradient,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withValues(alpha: 0.28),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: AppTheme.textMain,
              unselectedLabelColor: AppTheme.textMuted,
              labelStyle: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w800),
              tabs: const [
                Tab(text: 'Monitoring Stok'),
                Tab(text: 'Distribusi Stok ke Gerobak'),
              ],
            ),
          ),

          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              physics: const BouncingScrollPhysics(),
              children: const [
                _WarehouseStockView(),
                _DistributionView(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Warehouse Stock View ─────────────────────────────────────────────────────
class _WarehouseStockView extends StatefulWidget {
  const _WarehouseStockView();

  @override
  State<_WarehouseStockView> createState() => _WarehouseStockViewState();
}

class _WarehouseStockViewState extends State<_WarehouseStockView> {
  final Set<String> _processingReqIds = {};

  @override
  Widget build(BuildContext context) {
    final stockProvider = context.watch<StockProvider>();
    final menuProvider = context.watch<MenuProvider>();
    final warehouseStock = stockProvider.warehouseStock;
    final pendingRequests = stockProvider.pendingRefillRequests;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      children: [
        // Pending Refill Requests Alert at the top of warehouse (Warm Amber Card)
        if (pendingRequests.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppTheme.warning.withValues(alpha: 0.45),
                width: 1.2,
              ),
              boxShadow: AppTheme.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.notifications_active_outlined,
                        size: 16, color: AppTheme.warning),
                    const SizedBox(width: 8),
                    Text(
                      '${pendingRequests.length} Permintaan Refill Tertunda',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textMain,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...pendingRequests.map((req) {
                  return Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.bgCardElevated,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              req.cartName,
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textMain),
                            ),
                            KGBadge.warning('Menunggu'),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${req.sellerName} meminta +${req.qtyRequested} cup ${req.menuName}',
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.textMuted),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                             Expanded(
                               child: ElevatedButton.icon(
                                 style: ElevatedButton.styleFrom(
                                   backgroundColor: AppTheme.success,
                                   foregroundColor: Colors.white,
                                   padding: const EdgeInsets.symmetric(
                                       vertical: 8),
                                   shape: RoundedRectangleBorder(
                                       borderRadius: BorderRadius.circular(8)),
                                 ),
                                 onPressed: _processingReqIds.contains(req.id)
                                     ? null
                                     : () async {
                                         setState(() =>
                                             _processingReqIds.add(req.id));
                                         try {
                                           await stockProvider
                                               .approveRefillRequest(req.id);
                                           if (mounted && context.mounted) {
                                             ScaffoldMessenger.of(context)
                                                 .showSnackBar(
                                               const SnackBar(
                                                 content: Text(
                                                     'Request refill disetujui & stok berhasil dikirim!'),
                                                 backgroundColor:
                                                     AppTheme.success,
                                                 behavior:
                                                     SnackBarBehavior.floating,
                                               ),
                                             );
                                           }
                                         } catch (e) {
                                           if (mounted && context.mounted) {
                                             ScaffoldMessenger.of(context)
                                                 .showSnackBar(
                                               SnackBar(
                                                 content: Text(
                                                     'Gagal: ${e.toString().replaceAll("Exception: ", "")}'),
                                                 backgroundColor:
                                                     AppTheme.danger,
                                                 behavior:
                                                     SnackBarBehavior.floating,
                                               ),
                                             );
                                           }
                                         } finally {
                                           if (mounted) {
                                             setState(() => _processingReqIds
                                                 .remove(req.id));
                                           }
                                         }
                                       },
                                icon: const Icon(Icons.check_rounded,
                                    size: 15),
                                label: const Text('Setujui & Kirim',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.danger,
                                side: const BorderSide(color: AppTheme.danger),
                                padding: const EdgeInsets.symmetric(
                                    vertical: 8, horizontal: 12),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: _processingReqIds.contains(req.id)
                                  ? null
                                  : () async {
                                      setState(
                                          () => _processingReqIds.add(req.id));
                                      try {
                                        await stockProvider
                                            .rejectRefillRequest(req.id);
                                        if (mounted && context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                  'Request refill ditolak.'),
                                              backgroundColor: AppTheme.warning,
                                              behavior:
                                                  SnackBarBehavior.floating,
                                            ),
                                          );
                                        }
                                      } catch (e) {
                                        if (mounted && context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                  'Gagal menolak request: ${e.toString().replaceAll("Exception: ", "")}'),
                                              backgroundColor: AppTheme.danger,
                                              behavior:
                                                  SnackBarBehavior.floating,
                                            ),
                                          );
                                        }
                                      } finally {
                                        if (mounted) {
                                          setState(() => _processingReqIds
                                              .remove(req.id));
                                        }
                                      }
                                    },
                              icon: const Icon(Icons.close_rounded,
                                  size: 15),
                              label: const Text('Tolak',
                                  style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        const KGSectionHeader(
          title: 'Daftar Stok Bahan & Cup',
        ),
        const SizedBox(height: 12),

        ...menuProvider.items.map((menu) {
          final qty = warehouseStock[menu.id] ?? 0;
          final isLow = qty < 20;
          final isOut = qty == 0;

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: KGCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  menu.imageUrl.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: MenuImage(
                            imageUrl: menu.imageUrl,
                            width: 38,
                            height: 38,
                            fit: BoxFit.cover,
                            placeholder: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: isLow
                                    ? AppTheme.dangerBg
                                    : AppTheme.primaryLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.inventory_2_outlined,
                                color:
                                    isLow ? AppTheme.danger : AppTheme.textMain,
                                size: 18,
                              ),
                            ),
                          ),
                        )
                      : Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: isLow ? AppTheme.dangerBg : AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.inventory_2_outlined,
                            color: isLow ? AppTheme.danger : AppTheme.textMain,
                            size: 18,
                          ),
                        ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          menu.name,
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textMain),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          menu.category,
                          style: const TextStyle(
                              fontSize: 11, color: AppTheme.textDim),
                        ),
                        const SizedBox(height: 7),
                        KGStockLevelBar(
                          qty: qty,
                          maxReference: 100,
                          lowThreshold: 20,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$qty cup',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: isLow ? AppTheme.danger : AppTheme.textMain,
                        ),
                      ),
                      if (isOut)
                        KGBadge.danger('Habis')
                      else if (isLow)
                        KGBadge.warning('Menipis')
                      else
                        KGBadge.success('Aman'),
                    ],
                  ),
                  const SizedBox(width: 10),
                  // Restock button
                  GestureDetector(
                    onTap: () =>
                        _showRestockDialog(context, menu.id, menu.name),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.add_rounded,
                          color: AppTheme.textMain, size: 18),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  void _showRestockDialog(
      BuildContext context, String menuId, String menuName) {
    final stockProvider = context.read<StockProvider>();
    final messenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RestockDialog(
        menuId: menuId,
        menuName: menuName,
        stockProvider: stockProvider,
        messenger: messenger,
      ),
    );
  }
}

class _RestockDialog extends StatefulWidget {
  final String menuId;
  final String menuName;
  final StockProvider stockProvider;
  final ScaffoldMessengerState messenger;

  const _RestockDialog({
    required this.menuId,
    required this.menuName,
    required this.stockProvider,
    required this.messenger,
  });

  @override
  State<_RestockDialog> createState() => _RestockDialogState();
}

class _RestockDialogState extends State<_RestockDialog> {
  late final TextEditingController _ctrl;
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: '100');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final qty = int.tryParse(_ctrl.text.trim()) ?? 0;
    if (qty <= 0) {
      setState(() => _errorText = 'Masukkan jumlah cup lebih dari 0');
      return;
    }
    setState(() {
      _isSaving = true;
      _errorText = null;
    });
    try {
      await widget.stockProvider.addWarehouseStock(widget.menuId, qty);
      if (mounted) {
        Navigator.pop(context);
      }
      widget.messenger.showSnackBar(
        SnackBar(
          content:
              Text('Stok gudang "${widget.menuName}" ditambah +$qty cup.'),
          backgroundColor: AppTheme.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorText = 'Gagal menyimpan stok: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        backgroundColor: AppTheme.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Tambah Stok: ${widget.menuName}',
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.textMain)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Jumlah cup yang akan ditambahkan ke gudang pusat:',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
            const SizedBox(height: 12),
            TextField(
              controller: _ctrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              autofocus: true,
              style: const TextStyle(
                  color: AppTheme.textMain,
                  fontSize: 16,
                  fontWeight: FontWeight.w700),
              decoration: InputDecoration(
                suffix: const Text('cup'),
                errorText: _errorText,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : () => Navigator.pop(context),
            child: const Text('Batal',
                style: TextStyle(color: AppTheme.textMuted)),
          ),
          ElevatedButton(
            onPressed: _isSaving ? null : _submit,
            child: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.textMain,
                    ),
                  )
                : const Text('Simpan Stok'),
          ),
        ],
      ),
    );
  }
}

// ─── Distribution View ────────────────────────────────────────────────────────
class _DistributionView extends StatefulWidget {
  const _DistributionView();

  @override
  State<_DistributionView> createState() => _DistributionViewState();
}

class _DistributionViewState extends State<_DistributionView> {
  String? _selectedCartId;
  String? _selectedMenuId;
  int _qty = 30;
  bool _isLoading = false;
  late final TextEditingController _qtyCtrl;

  @override
  void initState() {
    super.initState();
    _qtyCtrl = TextEditingController(text: '$_qty');
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stockProvider = context.watch<StockProvider>();
    final cartProvider = context.watch<CartManagementProvider>();
    final menuProvider = context.watch<MenuProvider>();

    final validCartIds = cartProvider.carts.map((c) => c.id).toSet();
    if (!validCartIds.contains(_selectedCartId)) {
      _selectedCartId =
          cartProvider.carts.isNotEmpty ? cartProvider.carts.first.id : null;
    }
    final validMenuIds = menuProvider.items.map((m) => m.id).toSet();
    if (!validMenuIds.contains(_selectedMenuId)) {
      _selectedMenuId =
          menuProvider.items.isNotEmpty ? menuProvider.items.first.id : null;
    }

    final currentTargetStock = (_selectedCartId != null && _selectedMenuId != null)
        ? stockProvider.getCartStock(_selectedCartId!, _selectedMenuId!)
        : 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      children: [
        // Transfer Form
        KGCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.bgCardElevated,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.borderColor),
                    ),
                    child: const Icon(Icons.local_shipping_outlined,
                        color: AppTheme.textMain, size: 18),
                  ),
                  const SizedBox(width: 8),
                  const Text('Kirim Stok ke Gerobak',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textMain)),
                ],
              ),
              const SizedBox(height: 14),
              const Text('Gerobak Tujuan',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMuted)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String?>(
                initialValue: _selectedCartId,
                onChanged: (v) => setState(() => _selectedCartId = v),
                dropdownColor: AppTheme.bgCardElevated,
                isExpanded: true,
                decoration: const InputDecoration(),
                items: cartProvider.carts.isEmpty
                    ? const [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Belum ada data gerobak',
                              style: TextStyle(fontSize: 12)),
                        ),
                      ]
                    : cartProvider.carts
                        .map((c) => DropdownMenuItem<String?>(
                              value: c.id,
                              child: Text(c.name,
                                  style: const TextStyle(fontSize: 12),
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
              ),
              const SizedBox(height: 12),
              const Text('Pilih Produk / Menu',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMuted)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String?>(
                initialValue: _selectedMenuId,
                onChanged: (v) => setState(() => _selectedMenuId = v),
                dropdownColor: AppTheme.bgCardElevated,
                isExpanded: true,
                decoration: const InputDecoration(),
                items: menuProvider.items.isEmpty
                    ? const [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Belum ada data menu',
                              style: TextStyle(fontSize: 12)),
                        ),
                      ]
                    : menuProvider.items
                        .map((m) => DropdownMenuItem<String?>(
                              value: m.id,
                              child: Text(m.name,
                                  style: const TextStyle(fontSize: 12),
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
              ),
              const SizedBox(height: 10),
              Text(
                'Stok saat ini di gerobak: $currentTargetStock cup',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              const Text('Jumlah Cup yang Dikirim',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMuted)),
              const SizedBox(height: 8),
              Row(
                children: [
                  _QtyBtn(
                    icon: Icons.remove_rounded,
                    onTap: () {
                      if (_qty > 10) {
                        setState(() {
                          _qty -= 10;
                          _qtyCtrl.text = '$_qty';
                        });
                      }
                    },
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: TextField(
                        controller: _qtyCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textMain,
                        ),
                        onChanged: (val) {
                          final parsed = int.tryParse(val.trim()) ?? 0;
                          setState(() => _qty = parsed);
                        },
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              vertical: 11, horizontal: 8),
                          suffixText: 'cup',
                          suffixStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMuted,
                          ),
                          filled: true,
                          fillColor: AppTheme.bgCardElevated,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide:
                                const BorderSide(color: AppTheme.borderColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                                color: AppTheme.textMain, width: 1.5),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _QtyBtn(
                    icon: Icons.add_rounded,
                    onTap: () {
                      setState(() {
                        _qty += 10;
                        _qtyCtrl.text = '$_qty';
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [20, 50, 100].map((q) {
                  final isSelected = _qty == q;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _qty = q;
                        _qtyCtrl.text = '$_qty';
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.textMain
                            : AppTheme.bgCardElevated,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.textMain
                              : AppTheme.borderColor,
                        ),
                      ),
                      child: Text(
                        '+$q cup',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.white
                              : AppTheme.textMuted,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              KGPrimaryButton(
                text: 'Kirim Stok Sekarang',
                icon: Icons.send_rounded,
                isLoading: _isLoading,
                backgroundColor: AppTheme.primary,
                textColor: AppTheme.textMain,
                onPressed: () async {
                  if (_selectedCartId == null || _selectedMenuId == null) return;
                  final qtyToSend = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
                  if (qtyToSend <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Masukkan jumlah cup lebih dari 0.'),
                        backgroundColor: AppTheme.warning,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                    return;
                  }
                  setState(() => _isLoading = true);
                  try {
                    await stockProvider.transferToCart(_selectedCartId!, [
                      {'menuId': _selectedMenuId!, 'qty': qtyToSend}
                    ]);
                    if (mounted && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text(
                            'Stok berhasil dikirim ke gerobak!',
                            style: TextStyle(color: Colors.white),
                          ),
                          backgroundColor: AppTheme.success,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Gagal mengirim stok: ${e.toString().replaceAll("Exception: ", "")}'),
                          backgroundColor: AppTheme.danger,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => _isLoading = false);
                  }
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Per Cart Stock Breakdown
        const KGSectionHeader(
          title: 'Rekapitulasi Stok per Gerobak',
        ),
        const SizedBox(height: 12),

        ...cartProvider.carts.map((cart) {
          final cartStocks = stockProvider.getCartStockMap(cart.id);

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            child: KGCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          cart.name,
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textMain),
                        ),
                      ),
                      Text(
                        cart.sellerName,
                        style: const TextStyle(
                            fontSize: 11, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Divider(color: AppTheme.borderColor),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: menuProvider.items.map((menu) {
                      final s = cartStocks[menu.id] ?? 0;
                      final isLow = s < 20;
                      final isOut = s == 0;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isOut
                              ? AppTheme.dangerBg
                              : isLow
                                  ? AppTheme.warningBg
                                  : AppTheme.bgCardElevated,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isOut
                                ? AppTheme.danger.withValues(alpha: 0.3)
                                : isLow
                                    ? AppTheme.warning.withValues(alpha: 0.3)
                                    : AppTheme.borderColor,
                          ),
                        ),
                        child: Text(
                          '${menu.name}: $s',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isOut
                                ? AppTheme.danger
                                : isLow
                                    ? AppTheme.warning
                                    : AppTheme.textMain,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _QtyBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppTheme.bgCardElevated,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Icon(icon, color: AppTheme.textMain, size: 18),
      ),
    );
  }
}
