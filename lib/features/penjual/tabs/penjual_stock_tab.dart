import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/models/menu_item_model.dart';
import '../../../core/models/transaction_model.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/providers/menu_provider.dart';
import '../../../core/providers/stock_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/kg_widgets.dart';
import '../../../core/widgets/menu_image.dart';

class PenjualStockTab extends StatefulWidget {
  const PenjualStockTab({super.key});

  @override
  State<PenjualStockTab> createState() => _PenjualStockTabState();
}

class _PenjualStockTabState extends State<PenjualStockTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cartMgr = context.watch<CartManagementProvider>();
    final menuProvider = context.watch<MenuProvider>();
    final stockProvider = context.watch<StockProvider>();

    final user = auth.currentUser;
    final cart = cartMgr.resolveActiveCart(user);
    final cartId = cart?.id ?? '';

    final cartStocks = stockProvider.getCartStockMap(cartId);
    final myRequests = cartId.isEmpty
        ? <RefillRequestModel>[]
        : stockProvider.refillRequests
            .where((r) => r.cartId == cartId)
            .toList();

    // Stats
    int lowStockCount = 0;
    for (final menu in menuProvider.items) {
      final s = cartStocks[menu.id] ?? 0;
      if (s < 20) lowStockCount++;
    }

    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(112),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              bottom: BorderSide(color: AppTheme.borderColor),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Padding(
                padding:
                    const EdgeInsets.fromLTRB(16, 6, 16, 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Inventaris Stok Gerobak',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textMain,
                            ),
                          ),
                          if (cart?.name != null &&
                              cart!.name.isNotEmpty &&
                              !cart.name.toLowerCase().contains('stok aktif'))
                            Text(
                              cart.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Request refill button
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: AppTheme.textMain,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: const BorderSide(color: Color(0x22000000)),
                        ),
                      ),
                      onPressed: cartId.isEmpty
                          ? null
                          : () => _showRequestRefillModal(
                              context, cartId, cart?.name ?? 'Gerobak'),
                      icon: const Icon(Icons.add_shopping_cart_rounded,
                          size: 16),
                      label: const Text(
                        'Minta Stok',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              TabBar(
                controller: _tabController,
                indicatorColor: AppTheme.textMain,
                indicatorWeight: 3,
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: AppTheme.textMain,
                labelStyle: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 13),
                unselectedLabelColor: AppTheme.textMuted,
                unselectedLabelStyle: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 13),
                  tabs: [
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Flexible(
                            child: Text(
                              'Stok Saat Ini',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (lowStockCount > 0) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: AppTheme.danger,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '$lowStockCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Flexible(
                            child: Text(
                              'Riwayat Permintaan',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (myRequests.any((r) => r.status == 'Menunggu')) ...[
                            const SizedBox(width: 6),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppTheme.warning,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Current Stock List
          _buildCurrentStockList(context, menuProvider.items, cartStocks),

          // Tab 2: My Refill Requests
          _buildMyRequestsList(context, myRequests),
        ],
      ),
    );
  }

  Widget _buildCurrentStockList(
    BuildContext context,
    List<MenuItemModel> items,
    Map<String, int> cartStocks,
  ) {
    if (items.isEmpty) {
      return const KGEmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'Tidak Ada Item Menu',
        message: 'Menu gerobak belum tersedia.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (ctx, idx) {
        final item = items[idx];
        final stock = cartStocks[item.id] ?? 0;

        Color statusColor;
        Color statusBg;
        String statusLabel;

        if (stock == 0) {
          statusColor = AppTheme.danger;
          statusBg = AppTheme.dangerBg;
          statusLabel = 'Habis';
        } else if (stock < 20) {
          statusColor = AppTheme.warning;
          statusBg = AppTheme.warningBg;
          statusLabel = 'Menipis';
        } else {
          statusColor = AppTheme.success;
          statusBg = AppTheme.successBg;
          statusLabel = 'Aman';
        }

        return KGCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: MenuImage(
                  imageUrl: item.imageUrl,
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                  placeholder: Container(
                    width: 50,
                    height: 50,
                    color: AppTheme.bgCardElevated,
                    child: const Icon(Icons.coffee_rounded,
                        color: AppTheme.primary, size: 24),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textMain,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.category,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textDim,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Text(
                        '$stock',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: statusColor,
                        ),
                      ),
                      const Text(
                        ' cup',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: statusColor.withValues(alpha: 0.25)),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMyRequestsList(
      BuildContext context, List<RefillRequestModel> requests) {
    if (requests.isEmpty) {
      return const KGEmptyState(
        icon: Icons.history_rounded,
        title: 'Belum Ada Permintaan',
        message: 'Riwayat permintaan stok akan muncul di sini.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: requests.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (ctx, idx) {
        final req = requests[idx];

        Color badgeColor;
        Color badgeBg;
        IconData badgeIcon;

        if (req.status == 'Disetujui') {
          badgeColor = AppTheme.success;
          badgeBg = AppTheme.successBg;
          badgeIcon = Icons.check_circle_rounded;
        } else if (req.status == 'Ditolak') {
          badgeColor = AppTheme.danger;
          badgeBg = AppTheme.dangerBg;
          badgeIcon = Icons.cancel_rounded;
        } else {
          badgeColor = AppTheme.warning;
          badgeBg = AppTheme.warningBg;
          badgeIcon = Icons.schedule_rounded;
        }

        return KGCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(badgeIcon, color: badgeColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      req.menuName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textMain,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      Formatters.dateTime(req.createdAt),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textDim,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '+${req.qtyRequested} cup',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textMain,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      req.status,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: badgeColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showRequestRefillModal(
      BuildContext context, String cartId, String cartName) {
    final menuProvider = context.read<MenuProvider>();
    final auth = context.read<AuthProvider>();
    final stockProvider = context.read<StockProvider>();

    if (cartId.trim().isEmpty || menuProvider.items.isEmpty) return;

    final menuSnapshot = List<MenuItemModel>.from(menuProvider.items);
    String selectedMenuId = menuSnapshot.first.id;
    int qty = 50;
    bool isSubmitting = false;
    final qtyCtrl = TextEditingController(text: '50');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return _SheetDisposeScope(
          onDispose: qtyCtrl.dispose,
          child: StatefulBuilder(
            builder: (ctx, setModalState) {
            final selectedMenu = menuSnapshot.firstWhere(
              (m) => m.id == selectedMenuId,
              orElse: () => menuSnapshot.first,
            );
            selectedMenuId = selectedMenu.id;

            return SingleChildScrollView(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Permintaan Stok Tambahan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textMain,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded,
                            color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                  const Text(
                    'Permintaan akan dikirimkan ke gudang / admin pusat.',
                    style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 16),

                  // Menu selector dropdown
                  const Text('Pilih Menu Kopi / Item:',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textMain)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppTheme.bgCardElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderColor),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedMenuId,
                        isExpanded: true,
                        dropdownColor: AppTheme.bgCardElevated,
                        items: menuSnapshot.map((m) {
                          return DropdownMenuItem(
                            value: m.id,
                            child: Text(
                              '${m.name} (${m.category})',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppTheme.textMain, fontSize: 13),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => selectedMenuId = val);
                          }
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Quantity Selector
                  const Text('Jumlah Cup / Porsi Tambahan:',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textMain)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.bgCardElevated,
                          side: const BorderSide(color: AppTheme.borderColor),
                        ),
                        onPressed: () {
                          if (qty > 10) {
                            setModalState(() {
                              qty -= 10;
                              qtyCtrl.text = qty.toString();
                            });
                          }
                        },
                        icon: const Icon(Icons.remove, color: AppTheme.textMain),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: qtyCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          textAlign: TextAlign.center,
                          onChanged: (val) {
                            final parsed = int.tryParse(val.trim()) ?? 0;
                            setModalState(() => qty = parsed);
                          },
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 12),
                            errorText: qty <= 0 ? 'Minimal 1 cup' : null,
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
                      const SizedBox(width: 10),
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.bgCardElevated,
                          side: const BorderSide(color: AppTheme.borderColor),
                        ),
                        onPressed: () {
                          setModalState(() {
                            qty += 10;
                            qtyCtrl.text = qty.toString();
                          });
                        },
                        icon: const Icon(Icons.add, color: AppTheme.textMain),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),
                  // Quick Qty Pills
                  Wrap(
                    spacing: 8,
                    children: [20, 50, 100].map((q) {
                      final isSelected = qty == q;
                      return GestureDetector(
                        onTap: () {
                          setModalState(() {
                            qty = q;
                            qtyCtrl.text = q.toString();
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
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

                  const SizedBox(height: 24),

                  // Submit button
                  KGPrimaryButton(
                    text: 'Kirim Permintaan Refill ($qty Cup)',
                    icon: Icons.send_rounded,
                    isLoading: isSubmitting,
                    onPressed: (qty <= 0 || isSubmitting)
                        ? null
                        : () async {
                            setModalState(() => isSubmitting = true);
                            final user = auth.currentUser;
                            final req = RefillRequestModel(
                              id: '',
                              cartId: cartId,
                              cartName: cartName,
                              sellerId: user?.uid ?? '',
                              sellerName: user?.name ?? 'Penjual',
                              menuId: selectedMenu.id,
                              menuName: selectedMenu.name,
                              qtyRequested: qty,
                              status: 'Menunggu',
                              createdAt: DateTime.now(),
                            );

                            try {
                              await stockProvider.addRefillRequest(req);
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (mounted && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Permintaan refill $qty cup ${selectedMenu.name} berhasil dikirim ke Admin Gudang.',
                                    ),
                                    backgroundColor: AppTheme.success,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                                _tabController.animateTo(1);
                              }
                            } catch (e) {
                              if (ctx.mounted) {
                                setModalState(() => isSubmitting = false);
                              }
                              if (mounted && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        'Gagal mengirim permintaan refill: ${e.toString().replaceAll("Exception: ", "")}'),
                                    backgroundColor: AppTheme.danger,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            }
                          },
                  ),
                ],
              ),
            );
          },
        ),
        );
      },
    );
  }
}

class _SheetDisposeScope extends StatefulWidget {
  final VoidCallback onDispose;
  final Widget child;

  const _SheetDisposeScope({
    required this.onDispose,
    required this.child,
  });

  @override
  State<_SheetDisposeScope> createState() => _SheetDisposeScopeState();
}

class _SheetDisposeScopeState extends State<_SheetDisposeScope> {
  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
