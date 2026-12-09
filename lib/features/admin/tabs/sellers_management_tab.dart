import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/models/user_model.dart';
import '../../../core/models/menu_item_model.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/seller_provider.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kg_widgets.dart';

class SellersManagementTab extends StatefulWidget {
  const SellersManagementTab({super.key});

  @override
  State<SellersManagementTab> createState() => _SellersManagementTabState();
}

class _SellersManagementTabState extends State<SellersManagementTab>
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
    final sellerProvider = context.watch<SellerProvider>();
    final cartProvider = context.watch<CartManagementProvider>();

    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      body: Column(
        children: [
          // Top Segment Tab Bar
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
              labelStyle:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              tabs: [
                Tab(text: 'Kelola Penjual (${sellerProvider.sellers.length})'),
                Tab(text: 'Kelola Gerobak (${cartProvider.carts.length})'),
              ],
            ),
          ),

          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              physics: const BouncingScrollPhysics(),
              children: [
                _buildSellersView(context, sellerProvider, cartProvider),
                _buildCartsView(context, cartProvider, sellerProvider),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── TAB 1: SELLERS / BARISTA VIEW ──────────────────────────────────────────
  Widget _buildSellersView(
    BuildContext context,
    SellerProvider sellerProvider,
    CartManagementProvider cartProvider,
  ) {
    final sellers = sellerProvider.sellers;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: KGSectionHeader(
              title: 'Kelola Penjual & Barista',
              subtitle: '${sellers.length} barista terdaftar dalam jaringan',
              trailing: SmoothPressScale(
                onTap: () => _showSellerDialog(context),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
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
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.person_add_rounded,
                          size: 16, color: AppTheme.textMain),
                      SizedBox(width: 5),
                      Text(
                        'Tambah Barista',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textMain,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (sellers.isEmpty)
          SliverToBoxAdapter(
            child: KGEmptyState(
              icon: Icons.people_outline_rounded,
              title: 'Belum Ada Penjual',
              message:
                  'Tambahkan data barista baru untuk mengelola operasional gerobak.',
              action: ElevatedButton.icon(
                onPressed: () => _showSellerDialog(context),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Tambah Barista Pertama'),
              ),
            ),
          )
        else
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (ctx, i) {
                final seller = sellers[i];
                final rawCart = (seller.cartId != null && seller.cartId!.isNotEmpty)
                    ? cartProvider.findById(seller.cartId!)
                    : null;
                // Double check if the cart is actually still linked to this seller (and not reassigned)
                final isCartAssignedToThisSeller = rawCart != null &&
                    (rawCart.sellerId.isEmpty || rawCart.sellerId == seller.uid);
                final effectiveCart = isCartAssignedToThisSeller ? rawCart : null;

                return Padding(
                  padding: EdgeInsets.fromLTRB(
                      20, 0, 20, i == sellers.length - 1 ? 100 : 10),
                  child: KGCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppTheme.bgCardElevated,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppTheme.borderColor),
                              ),
                              child: Center(
                                child: Text(
                                  () {
                                    final trimmed = seller.name.trim();
                                    if (trimmed.length >= 2) {
                                      return trimmed.substring(0, 2).toUpperCase();
                                    }
                                    return trimmed.isNotEmpty
                                        ? trimmed.toUpperCase()
                                        : 'PG';
                                  }(),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textMain,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    seller.name,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textMain,
                                    ),
                                  ),
                                  Text(
                                    seller.email,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      const Icon(Icons.star_rounded,
                                          size: 13, color: AppTheme.warning),
                                      const SizedBox(width: 3),
                                      Text(
                                        seller.rating.toStringAsFixed(1),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.warning,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: () async {
                                final newStatus = seller.status == 'Aktif'
                                    ? 'Nonaktif'
                                    : 'Aktif';
                                try {
                                  await sellerProvider.updateSeller(
                                      seller.copyWith(status: newStatus));
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            'Gagal mengubah status barista: $e'),
                                        backgroundColor: AppTheme.danger,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  }
                                }
                              },
                              child: seller.status == 'Aktif'
                                  ? KGBadge.success('Aktif')
                                  : KGBadge.danger('Nonaktif'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Divider(color: AppTheme.borderColor),
                        const SizedBox(height: 10),
                        // Cart assignment info
                        Row(
                          children: [
                            const Icon(Icons.shopping_cart_rounded,
                                size: 15, color: AppTheme.textMain),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                effectiveCart?.name ?? 'Belum Ditugaskan ke Gerobak',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: effectiveCart != null
                                      ? AppTheme.textMain
                                      : AppTheme.textDim,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (effectiveCart != null) ...[
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              const Icon(Icons.location_on_outlined,
                                  size: 13, color: AppTheme.textDim),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  effectiveCart.location,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textMuted,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (seller.phone != null &&
                            seller.phone!.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              const Icon(Icons.phone_outlined,
                                  size: 13, color: AppTheme.textDim),
                              const SizedBox(width: 6),
                              Text(
                                seller.phone!,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 10),
                        // Actions Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                side: const BorderSide(
                                    color: AppTheme.borderColor),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6)),
                              ),
                              onPressed: () =>
                                  _showSellerDialog(context, seller: seller),
                              icon: const Icon(Icons.edit_outlined,
                                  size: 13, color: AppTheme.textMuted),
                              label: const Text('Edit / Tugaskan',
                                  style: TextStyle(
                                      fontSize: 11, color: AppTheme.textMain)),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () async {
                                final ok =
                                    await _confirmDelete(context, seller.name);
                                if (ok == true) {
                                  try {
                                    // Automatically unassign any carts assigned to this seller
                                    for (final c in cartProvider.carts) {
                                      if (c.sellerId == seller.uid) {
                                        await cartProvider.updateCart(
                                            c.copyWith(sellerId: '', sellerName: '', clearSeller: true));
                                      }
                                    }
                                    await sellerProvider.deleteSeller(seller.uid);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Barista "${seller.name}" berhasil dihapus!'),
                                          backgroundColor: AppTheme.success,
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Gagal menghapus barista: $e'),
                                          backgroundColor: AppTheme.danger,
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  }
                                }
                              },
                              icon: const Icon(Icons.delete_outline_rounded,
                                  size: 16, color: AppTheme.danger),
                              tooltip: 'Hapus Penjual',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
              childCount: sellers.length,
            ),
          ),
      ],
    );
  }

  // ─── TAB 2: CARTS MANAGEMENT VIEW ──────────────────────────────────────────
  Widget _buildCartsView(
    BuildContext context,
    CartManagementProvider cartProvider,
    SellerProvider sellerProvider,
  ) {
    final carts = cartProvider.carts;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: KGSectionHeader(
              title: 'Kelola Gerobak Jualan',
              subtitle: '${carts.length} unit gerobak terdaftar dalam armada',
              trailing: SmoothPressScale(
                onTap: () => _showCartDialog(context),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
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
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_business_rounded,
                          size: 16, color: AppTheme.textMain),
                      SizedBox(width: 5),
                      Text(
                        'Tambah Gerobak',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textMain,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (carts.isEmpty)
          SliverToBoxAdapter(
            child: KGEmptyState(
              icon: Icons.shopping_cart_rounded,
              title: 'Belum Ada Gerobak',
              message: 'Daftarkan gerobak baru untuk operasional usaha.',
              action: ElevatedButton.icon(
                onPressed: () => _showCartDialog(context),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Tambah Gerobak Pertama'),
              ),
            ),
          )
        else
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (ctx, i) {
                final cart = carts[i];
                final assignedSeller = sellerProvider.findById(cart.sellerId);
                final sellerDisplayName = assignedSeller?.name ??
                    (cart.sellerName.isNotEmpty
                        ? cart.sellerName
                        : 'Belum Ada Barista');

                return Padding(
                  padding: EdgeInsets.fromLTRB(
                      20, 0, 20, i == carts.length - 1 ? 100 : 10),
                  child: KGCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: cart.isOnline
                                    ? AppTheme.successBg
                                    : AppTheme.dangerBg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: cart.isOnline
                                      ? AppTheme.success.withValues(alpha: 0.3)
                                      : AppTheme.danger.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Icon(
                                Icons.shopping_cart_rounded,
                                color: cart.isOnline
                                    ? AppTheme.success
                                    : AppTheme.danger,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cart.name,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textMain,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      const Icon(Icons.location_on_outlined,
                                          size: 13, color: AppTheme.textMuted),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          cart.location,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.textMuted,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            // Quick toggle status button
                            GestureDetector(
                              onTap: () async {
                                final newStatus =
                                    cart.isOnline ? 'Offline' : 'Online';
                                try {
                                  await cartProvider.updateCart(
                                      cart.copyWith(status: newStatus));
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            'Gagal mengubah status gerobak: $e'),
                                        backgroundColor: AppTheme.danger,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  }
                                }
                              },
                              child: cart.isOnline
                                  ? KGBadge.success('Online')
                                  : KGBadge.danger('Offline'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Divider(color: AppTheme.borderColor),
                        const SizedBox(height: 8),

                        // Shift & Barista info
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const Icon(Icons.person_outline_rounded,
                                      size: 14, color: AppTheme.textMain),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Barista: $sellerDisplayName',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: cart.sellerId.isNotEmpty
                                            ? AppTheme.textMain
                                            : AppTheme.textDim,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (cart.shift.isNotEmpty) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.bgCardElevated,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  cart.shift,
                                  style: const TextStyle(
                                      fontSize: 11, color: AppTheme.textMuted),
                                ),
                              ),
                            ],
                          ],
                        ),

                        const SizedBox(height: 10),
                        // Actions Row (Edit & Delete)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                side: const BorderSide(
                                    color: AppTheme.borderColor),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6)),
                              ),
                              onPressed: () =>
                                  _showCartDialog(context, cart: cart),
                              icon: const Icon(Icons.edit_outlined,
                                  size: 13, color: AppTheme.textMuted),
                              label: const Text('Edit Gerobak',
                                  style: TextStyle(
                                      fontSize: 11, color: AppTheme.textMain)),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () async {
                                final ok =
                                    await _confirmDeleteCart(context, cart.name);
                                if (ok == true) {
                                  try {
                                    // Automatically unassign any barista assigned to this deleted cart
                                    for (final s in sellerProvider.sellers) {
                                      if (s.cartId == cart.id) {
                                        await sellerProvider.updateSeller(
                                            s.copyWith(cartId: null, clearCartId: true));
                                      }
                                    }
                                    await cartProvider.deleteCart(cart.id);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Gerobak "${cart.name}" berhasil dihapus!'),
                                          backgroundColor: AppTheme.success,
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Gagal menghapus gerobak: $e'),
                                          backgroundColor: AppTheme.danger,
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  }
                                }
                              },
                              icon: const Icon(Icons.delete_outline_rounded,
                                  size: 16, color: AppTheme.danger),
                              tooltip: 'Hapus Gerobak',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
              childCount: carts.length,
            ),
          ),
      ],
    );
  }

  // ─── CART FORM DIALOG ───────────────────────────────────────────────────────
  void _showCartDialog(BuildContext context, {CartModel? cart}) {
    final isEdit = cart != null;
    final nameCtrl = TextEditingController(text: cart?.name ?? '');
    final locationCtrl = TextEditingController(text: cart?.location ?? '');
    final shiftCtrl = TextEditingController(
        text: cart?.shift ?? 'Pagi (06:00 - 14:00)');
    String selectedSellerId = cart?.sellerId ?? '';
    String status = cart?.status ?? 'Online';

    final cartProvider = context.read<CartManagementProvider>();
    final sellerProvider = context.read<SellerProvider>();
    final validSellerIds = sellerProvider.sellers.map((s) => s.uid).toSet();
    if (!validSellerIds.contains(selectedSellerId)) {
      selectedSellerId = '';
    }

    bool isSaving = false;
    String? dialogError;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return _DialogDisposeScope(
          onDispose: () {
            nameCtrl.dispose();
            locationCtrl.dispose();
            shiftCtrl.dispose();
          },
          child: StatefulBuilder(
            builder: (ctx, setDialogState) {
              return PopScope(
                canPop: !isSaving,
                child: AlertDialog(
                backgroundColor: AppTheme.bgCard,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                title: Text(
                  isEdit ? 'Edit Data Gerobak' : 'Tambah Gerobak Baru',
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textMain),
                ),
                content: SingleChildScrollView(
                  child: SizedBox(
                    width: double.maxFinite,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (dialogError != null) ...[
                          Container(
                            padding: const EdgeInsets.all(10),
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: AppTheme.danger.withAlpha(25),
                              borderRadius: BorderRadius.circular(8),
                              border:
                                  Border.all(color: AppTheme.danger.withAlpha(80)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline_rounded,
                                    size: 16, color: AppTheme.danger),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    dialogError!,
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.danger,
                                        fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        _buildFieldLabel('Nama Gerobak'),
                      TextField(
                        controller: nameCtrl,
                        style: const TextStyle(
                            fontSize: 13, color: AppTheme.textMain),
                        decoration: const InputDecoration(
                            hintText: 'Contoh: Gerobak 04 - Thamrin'),
                      ),
                      const SizedBox(height: 12),
                      _buildFieldLabel('Lokasi Operasional'),
                      TextField(
                        controller: locationCtrl,
                        style: const TextStyle(
                            fontSize: 13, color: AppTheme.textMain),
                        decoration: const InputDecoration(
                            hintText: 'Contoh: Depan Stasiun MRT Dukuh Atas'),
                      ),
                      const SizedBox(height: 12),
                      _buildFieldLabel('Jam Operasional / Shift'),
                      TextField(
                        controller: shiftCtrl,
                        style: const TextStyle(
                            fontSize: 13, color: AppTheme.textMain),
                        decoration: const InputDecoration(
                            hintText: 'Contoh: Pagi (06:00 - 14:00)'),
                      ),
                      const SizedBox(height: 12),
                      _buildFieldLabel('Tugaskan Barista'),
                      DropdownButtonFormField<String>(
                        initialValue: validSellerIds.contains(selectedSellerId) ? selectedSellerId : '',
                        dropdownColor: AppTheme.bgCardElevated,
                        isExpanded: true,
                        style: const TextStyle(
                            fontSize: 13, color: AppTheme.textMain),
                        decoration: const InputDecoration(),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Row(
                              children: [
                                Icon(Icons.remove_circle_outline_rounded,
                                    size: 14, color: AppTheme.textMuted),
                                SizedBox(width: 6),
                                Text('Belum Ditugaskan',
                                    style: TextStyle(
                                        fontSize: 12, color: AppTheme.textMuted)),
                              ],
                            ),
                          ),
                          ...sellerProvider.sellers.map((s) {
                            final isCurrentCartSeller = isEdit && cart.sellerId == s.uid;
                            final isAssignedToOther = s.cartId != null &&
                                s.cartId!.isNotEmpty &&
                                (!isEdit || s.cartId != cart.id);
                            final isInactive = s.status == 'Nonaktif';
                            final bool canSelect = !isInactive && !isAssignedToOther;

                            String statusNote = '';
                            Color noteColor = AppTheme.textMain;

                            if (isInactive) {
                              statusNote = ' • Nonaktif (Terkunci)';
                              noteColor = AppTheme.textDim;
                            } else if (isAssignedToOther) {
                              final otherCart = cartProvider.findById(s.cartId!);
                              final otherCartName = otherCart?.name ?? 'Gerobak lain';
                              statusNote = ' • Di $otherCartName';
                              noteColor = AppTheme.textDim;
                            } else if (isCurrentCartSeller) {
                              statusNote = ' • Barista Saat Ini';
                              noteColor = AppTheme.success;
                            } else {
                              statusNote = ' • Tersedia';
                              noteColor = AppTheme.success;
                            }

                            return DropdownMenuItem<String>(
                              value: s.uid,
                              enabled: canSelect || isCurrentCartSeller,
                              child: Row(
                                children: [
                                  Icon(
                                    !canSelect && !isCurrentCartSeller
                                        ? Icons.lock_outline_rounded
                                        : (isCurrentCartSeller
                                            ? Icons.check_circle_outline_rounded
                                            : Icons.person_outline_rounded),
                                    size: 14,
                                    color: !canSelect && !isCurrentCartSeller
                                        ? AppTheme.textDim
                                        : (isCurrentCartSeller
                                            ? AppTheme.success
                                            : AppTheme.textMuted),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: RichText(
                                      overflow: TextOverflow.ellipsis,
                                      text: TextSpan(
                                        text: s.name,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: !canSelect && !isCurrentCartSeller
                                              ? AppTheme.textDim
                                              : AppTheme.textMain,
                                        ),
                                        children: [
                                          TextSpan(
                                            text: statusNote,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.normal,
                                              color: noteColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                        onChanged: (val) {
                          setDialogState(() => selectedSellerId = val ?? '');
                        },
                      ),
                      const SizedBox(height: 12),
                      _buildFieldLabel('Status Operasional'),
                      Row(
                        children: [
                          InkWell(
                            onTap: () => setDialogState(() => status = 'Online'),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: status == 'Online' ? AppTheme.successBg : AppTheme.bgCardElevated,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: status == 'Online' ? AppTheme.success : AppTheme.borderColor,
                                  width: status == 'Online' ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: status == 'Online' ? AppTheme.success : AppTheme.textDim,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Online',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: status == 'Online' ? AppTheme.success : AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          InkWell(
                            onTap: () => setDialogState(() => status = 'Offline'),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: status == 'Offline' ? AppTheme.dangerBg : AppTheme.bgCardElevated,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: status == 'Offline' ? AppTheme.danger : AppTheme.borderColor,
                                  width: status == 'Offline' ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: status == 'Offline' ? AppTheme.danger : AppTheme.textDim,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Offline',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: status == 'Offline' ? AppTheme.danger : AppTheme.textMuted,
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
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: const Text('Batal',
                      style: TextStyle(color: AppTheme.textMuted)),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final cleanName = nameCtrl.text.trim();
                          if (cleanName.isEmpty) {
                            setDialogState(
                                () => dialogError = 'Nama gerobak wajib diisi.');
                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                            dialogError = null;
                          });

                          try {
                            final assignedSeller =
                                sellerProvider.findById(selectedSellerId);

                            if (isEdit) {
                              // 1. Unassign any previous barista who had this cart
                              for (final s in sellerProvider.sellers) {
                                if (s.uid != selectedSellerId &&
                                    s.cartId == cart.id) {
                                  await sellerProvider.updateSeller(
                                      s.copyWith(cartId: null, clearCartId: true));
                                }
                              }

                              // 2. If assigning to a barista:
                              if (selectedSellerId.isNotEmpty &&
                                  assignedSeller != null) {
                                // Unassign other carts assigned to this barista
                                for (final otherCart in cartProvider.carts) {
                                  if (otherCart.id != cart.id &&
                                      otherCart.sellerId == selectedSellerId) {
                                    await cartProvider.updateCart(
                                        otherCart.copyWith(
                                            sellerId: '',
                                            sellerName: '',
                                            clearSeller: true));
                                  }
                                }

                                // Link barista to this cart
                                await sellerProvider.updateSeller(
                                    assignedSeller.copyWith(cartId: cart.id));
                              }

                              final updated = cart.copyWith(
                                name: cleanName,
                                location: locationCtrl.text.trim(),
                                shift: shiftCtrl.text.trim(),
                                sellerId: selectedSellerId,
                                sellerName: assignedSeller?.name ?? '',
                                clearSeller: selectedSellerId.isEmpty,
                                status: status,
                              );
                              await cartProvider.updateCart(updated);
                            } else {
                              // Creating new cart (!isEdit)
                              if (selectedSellerId.isNotEmpty &&
                                  assignedSeller != null) {
                                for (final otherCart in cartProvider.carts) {
                                  if (otherCart.sellerId == selectedSellerId) {
                                    await cartProvider.updateCart(
                                        otherCart.copyWith(
                                            sellerId: '',
                                            sellerName: '',
                                            clearSeller: true));
                                  }
                                }
                              }

                              final newCart = CartModel(
                                id: '',
                                name: cleanName,
                                location: locationCtrl.text.trim(),
                                shift: shiftCtrl.text.trim(),
                                sellerId: selectedSellerId,
                                sellerName: assignedSeller?.name ?? '',
                                status: status,
                              );
                              final newCartId =
                                  await cartProvider.addCart(newCart);

                              if (selectedSellerId.isNotEmpty &&
                                  assignedSeller != null &&
                                  newCartId.isNotEmpty) {
                                await sellerProvider.updateSeller(
                                    assignedSeller.copyWith(cartId: newCartId));
                              }
                            }

                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                            }
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(isEdit
                                      ? 'Gerobak "$cleanName" berhasil diperbarui!'
                                      : 'Gerobak "$cleanName" berhasil ditambahkan!'),
                                  backgroundColor: AppTheme.success,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          } catch (e) {
                            debugPrint('Error saving cart: $e');
                            if (ctx.mounted) {
                              setDialogState(() {
                                isSaving = false;
                                dialogError = 'Gagal menyimpan gerobak: $e';
                              });
                            }
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.textMain,
                          ),
                        )
                      : Text(isEdit ? 'Simpan' : 'Tambahkan'),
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

  // ─── SELLER FORM DIALOG ─────────────────────────────────────────────────────
  void _showSellerDialog(BuildContext context, {UserModel? seller}) {
    final cartProvider = context.read<CartManagementProvider>();
    final sellerProvider = context.read<SellerProvider>();
    final authProvider = context.read<AuthProvider>();

    final isEdit = seller != null;
    final nameCtrl = TextEditingController(text: seller?.name ?? '');
    final emailCtrl = TextEditingController(text: seller?.email ?? '');
    final phoneCtrl = TextEditingController(text: seller?.phone ?? '');
    final passwordCtrl = TextEditingController();
    String selectedCartId = '';
    if (seller?.cartId != null && seller!.cartId!.trim().isNotEmpty) {
      final curCart = cartProvider.findById(seller.cartId!.trim());
      if (curCart != null && (curCart.sellerId.isEmpty || curCart.sellerId == seller.uid)) {
        selectedCartId = curCart.id;
      }
    }
    final validCartIds = cartProvider.carts.map((c) => c.id).toSet();
    if (!validCartIds.contains(selectedCartId)) {
      selectedCartId = '';
    }
    String status = seller?.status ?? 'Aktif';
    bool obscurePassword = true;
    bool isSaving = false;
    String? dialogError;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return _DialogDisposeScope(
          onDispose: () {
            nameCtrl.dispose();
            emailCtrl.dispose();
            phoneCtrl.dispose();
            passwordCtrl.dispose();
          },
          child: StatefulBuilder(
            builder: (ctx, setDialogState) {
              return PopScope(
                canPop: !isSaving,
                child: AlertDialog(
              backgroundColor: AppTheme.bgCard,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: Text(
                isEdit ? 'Edit Data Barista' : 'Tambah Barista Baru',
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMain),
              ),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: double.maxFinite,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (dialogError != null) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: AppTheme.danger.withAlpha(25),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppTheme.danger.withAlpha(80)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline_rounded,
                                  size: 16, color: AppTheme.danger),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  dialogError!,
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.danger,
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      _buildFieldLabel('Nama Lengkap *'),
                      TextField(
                        controller: nameCtrl,
                        style: const TextStyle(
                            fontSize: 13, color: AppTheme.textMain),
                        decoration: const InputDecoration(
                            hintText: 'Contoh: Ahlan Riyadi'),
                      ),
                      const SizedBox(height: 12),

                      _buildFieldLabel('Email Akun (Digunakan untuk Login) *'),
                      TextField(
                        controller: emailCtrl,
                        readOnly: isEdit,
                        keyboardType: TextInputType.emailAddress,
                        style: TextStyle(
                            fontSize: 13,
                            color: isEdit
                                ? AppTheme.textMuted
                                : AppTheme.textMain),
                        decoration: InputDecoration(
                          hintText: 'barista@gmail.com',
                          helperText: isEdit
                              ? 'Email login tidak dapat diubah langsung.'
                              : null,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Password field (hanya saat tambah akun baru; untuk edit gunakan Link Reset Password)
                      if (!isEdit) ...[
                        _buildFieldLabel('Password Login Barista *'),
                        TextField(
                          controller: passwordCtrl,
                          obscureText: obscurePassword,
                          style: const TextStyle(
                              fontSize: 13, color: AppTheme.textMain),
                          decoration: InputDecoration(
                            hintText: 'Minimal 6 karakter untuk login',
                            suffixIcon: IconButton(
                              icon: Icon(
                                obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 18,
                                color: AppTheme.textMuted,
                              ),
                              onPressed: () {
                                setDialogState(() {
                                  obscurePassword = !obscurePassword;
                                });
                              },
                            ),
                          ),
                        ),
                      ],
                      if (isEdit && seller.email.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              visualDensity: VisualDensity.compact,
                            ),
                            icon: const Icon(Icons.mark_email_read_rounded, size: 14, color: AppTheme.primaryDark),
                            label: const Text(
                              'Kirim Link Reset Password ke Email',
                              style: TextStyle(fontSize: 11, color: AppTheme.primaryDark, fontWeight: FontWeight.w700),
                            ),
                            onPressed: () async {
                              final targetEmail = emailCtrl.text.trim();
                              if (targetEmail.isEmpty || !targetEmail.contains('@')) {
                                if (ctx.mounted) {
                                  setDialogState(() => dialogError = 'Masukkan alamat email yang valid terlebih dahulu.');
                                }
                                return;
                              }
                              if (ctx.mounted) {
                                setDialogState(() => dialogError = null);
                              }
                              try {
                                await authProvider.sendPasswordReset(targetEmail);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Link reset kata sandi dikirim ke $targetEmail. Jika tidak ada di Kotak Masuk, cek folder Spam dan klik "Bukan Spam".'),
                                      backgroundColor: AppTheme.success,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (ctx.mounted) {
                                  setDialogState(() => dialogError = '$e');
                                }
                              }
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),

                      _buildFieldLabel('Nomor WhatsApp / HP'),
                      TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        style: const TextStyle(
                            fontSize: 13, color: AppTheme.textMain),
                        decoration:
                            const InputDecoration(hintText: '081234567890'),
                      ),
                      const SizedBox(height: 12),

                      _buildFieldLabel('Tugaskan ke Gerobak'),
                      DropdownButtonFormField<String>(
                        initialValue: validCartIds.contains(selectedCartId) ? selectedCartId : '',
                        dropdownColor: AppTheme.bgCardElevated,
                        isExpanded: true,
                        style: const TextStyle(
                            fontSize: 13, color: AppTheme.textMain),
                        decoration: const InputDecoration(),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Row(
                              children: [
                                Icon(Icons.remove_circle_outline_rounded,
                                    size: 14, color: AppTheme.textMuted),
                                SizedBox(width: 6),
                                Text('Belum Ditugaskan',
                                    style: TextStyle(
                                        fontSize: 12, color: AppTheme.textMuted)),
                              ],
                            ),
                          ),
                          ...cartProvider.carts.map((c) {
                            final isCurrentSellerCart = isEdit && seller.cartId == c.id;
                            final isOccupiedByOther = c.sellerId.isNotEmpty &&
                                (!isEdit || c.sellerId != seller.uid);
                            final isOffline = !c.isOnline;

                            // Selectable only if online and not occupied by another barista
                            final bool canSelect = !isOffline && !isOccupiedByOther;

                            String statusNote = '';
                            Color noteColor = AppTheme.textMain;

                            if (isOffline) {
                              statusNote = ' • Nonaktif (Terkunci)';
                              noteColor = AppTheme.textDim;
                            } else if (isOccupiedByOther) {
                              statusNote = ' • Diisi: ${c.sellerName}';
                              noteColor = AppTheme.textDim;
                            } else if (isCurrentSellerCart) {
                              statusNote = ' • Gerobak Saat Ini';
                              noteColor = AppTheme.success;
                            } else {
                              statusNote = ' • Tersedia';
                              noteColor = AppTheme.success;
                            }

                            return DropdownMenuItem<String>(
                              value: c.id,
                              enabled: canSelect || isCurrentSellerCart,
                              child: Row(
                                children: [
                                  Icon(
                                    !canSelect && !isCurrentSellerCart
                                        ? Icons.lock_outline_rounded
                                        : (isCurrentSellerCart
                                            ? Icons.check_circle_outline_rounded
                                            : Icons.shopping_cart_rounded),
                                    size: 14,
                                    color: !canSelect && !isCurrentSellerCart
                                        ? AppTheme.textDim
                                        : (isCurrentSellerCart
                                            ? AppTheme.success
                                            : AppTheme.textMuted),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: RichText(
                                      overflow: TextOverflow.ellipsis,
                                      text: TextSpan(
                                        text: c.name,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: !canSelect && !isCurrentSellerCart
                                              ? AppTheme.textDim
                                              : AppTheme.textMain,
                                        ),
                                        children: [
                                          TextSpan(
                                            text: statusNote,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.normal,
                                              color: noteColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                        onChanged: (val) {
                          setDialogState(() => selectedCartId = val ?? '');
                        },
                      ),
                      const SizedBox(height: 12),

                      _buildFieldLabel('Status Akun'),
                      Row(
                        children: [
                          InkWell(
                            onTap: () => setDialogState(() => status = 'Aktif'),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: status == 'Aktif' ? AppTheme.successBg : AppTheme.bgCardElevated,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: status == 'Aktif' ? AppTheme.success : AppTheme.borderColor,
                                  width: status == 'Aktif' ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: status == 'Aktif' ? AppTheme.success : AppTheme.textDim,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Aktif',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: status == 'Aktif' ? AppTheme.success : AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          InkWell(
                            onTap: () => setDialogState(() => status = 'Nonaktif'),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: status == 'Nonaktif' ? AppTheme.dangerBg : AppTheme.bgCardElevated,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: status == 'Nonaktif' ? AppTheme.danger : AppTheme.borderColor,
                                  width: status == 'Nonaktif' ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: status == 'Nonaktif' ? AppTheme.danger : AppTheme.textDim,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Nonaktif',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: status == 'Nonaktif' ? AppTheme.danger : AppTheme.textMuted,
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
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: const Text('Batal',
                      style: TextStyle(color: AppTheme.textMuted)),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final cleanName = nameCtrl.text.trim();
                          final cleanEmail = emailCtrl.text.trim().toLowerCase();
                          final cleanPassword = passwordCtrl.text.trim();

                          if (cleanName.isEmpty) {
                            setDialogState(() => dialogError = 'Nama barista wajib diisi.');
                            return;
                          }
                          if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
                            setDialogState(() => dialogError = 'Format email tidak valid.');
                            return;
                          }

                          if (!isEdit && cleanPassword.length < 6) {
                            setDialogState(() => dialogError = 'Password wajib minimal 6 karakter.');
                            return;
                          }

                          if (isEdit && cleanPassword.isNotEmpty && cleanPassword.length < 6) {
                            setDialogState(() => dialogError = 'Password baru minimal 6 karakter.');
                            return;
                          }

                          if (selectedCartId.isNotEmpty && (!isEdit || selectedCartId != seller.cartId)) {
                            final targetCart = cartProvider.findById(selectedCartId);
                            if (targetCart != null) {
                              if (!targetCart.isOnline) {
                                setDialogState(() => dialogError = 'Gerobak "${targetCart.name}" berstatus Nonaktif dan tidak dapat dipilih.');
                                return;
                              }
                              if (targetCart.sellerId.isNotEmpty && (!isEdit || targetCart.sellerId != seller.uid)) {
                                setDialogState(() => dialogError = 'Gerobak "${targetCart.name}" sudah ditugaskan ke barista lain (${targetCart.sellerName}).');
                                return;
                              }
                            }
                          }

                          setDialogState(() {
                            isSaving = true;
                            dialogError = null;
                          });

                          try {
                            if (isEdit) {
                              final isUnassigning = selectedCartId.isEmpty;
                              String effectiveSellerUid = seller.uid;

                              // 1. Update seller in Firestore
                              UserModel updated = seller.copyWith(
                                name: cleanName,
                                email: seller.email.isNotEmpty
                                    ? seller.email
                                    : cleanEmail,
                                phone: phoneCtrl.text.trim(),
                                cartId: isUnassigning ? null : selectedCartId,
                                clearCartId: isUnassigning,
                                status: status,
                              );
                              await sellerProvider.updateSeller(updated);
                              authProvider.syncUserModel(updated);

                              // 2. Unlink ANY carts previously pointing to this barista
                              for (final c in cartProvider.carts) {
                                if (c.id != selectedCartId &&
                                    c.sellerId == effectiveSellerUid) {
                                  await cartProvider.updateCart(c.copyWith(
                                      sellerId: '',
                                      sellerName: '',
                                      clearSeller: true));
                                }
                              }

                              // 3. Link new cart if selected
                              if (selectedCartId.isNotEmpty) {
                                final targetCart =
                                    cartProvider.findById(selectedCartId);
                                if (targetCart != null) {
                                  // Unassign other baristas from this cart
                                  for (final s in sellerProvider.sellers) {
                                    if (s.uid != effectiveSellerUid &&
                                        s.cartId == selectedCartId) {
                                      await sellerProvider.updateSeller(
                                          s.copyWith(
                                              cartId: null, clearCartId: true));
                                    }
                                  }

                                  await cartProvider.updateCart(
                                      targetCart.copyWith(
                                    sellerId: effectiveSellerUid,
                                    sellerName: cleanName,
                                  ));
                                }
                              }

                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                              }
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        'Data barista "$cleanName" berhasil disimpan!'),
                                    backgroundColor: AppTheme.success,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            } else {
                              // Create barista with real Firebase Auth account
                              final newUid =
                                  await authProvider.registerBaristaByAdmin(
                                email: cleanEmail,
                                password: cleanPassword,
                                name: cleanName,
                                phone: phoneCtrl.text.trim(),
                                cartId: selectedCartId.isEmpty
                                    ? null
                                    : selectedCartId,
                                status: status,
                              );

                              // Link cart if selected
                              if (selectedCartId.isNotEmpty && newUid != null) {
                                final targetCart =
                                    cartProvider.findById(selectedCartId);
                                if (targetCart != null) {
                                  for (final s in sellerProvider.sellers) {
                                    if (s.uid != newUid &&
                                        s.cartId == selectedCartId) {
                                      await sellerProvider.updateSeller(
                                          s.copyWith(
                                              cartId: null, clearCartId: true));
                                    }
                                  }

                                  await cartProvider.updateCart(
                                      targetCart.copyWith(
                                    sellerId: newUid,
                                    sellerName: cleanName,
                                  ));
                                }
                              }

                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                              }
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        'Akun Barista "$cleanName" berhasil dibuat dan aktif!'),
                                    backgroundColor: AppTheme.success,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              setDialogState(() {
                                isSaving = false;
                                dialogError = authProvider.errorMessage ??
                                    'Gagal menyimpan: ${e.toString().replaceAll("Exception: ", "")}';
                              });
                            }
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.textMain,
                          ),
                        )
                      : Text(isEdit ? 'Simpan' : 'Tambahkan'),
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

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppTheme.textMuted,
        ),
      ),
    );
  }

  Future<bool?> _confirmDelete(BuildContext context, String name) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        title: const Text('Hapus Akun Barista?',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        content:
            Text('Akun "$name" akan dihapus dari sistem pengawasan admin.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal',
                  style: TextStyle(color: AppTheme.textMuted))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  Future<bool?> _confirmDeleteCart(BuildContext context, String name) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        title: const Text('Hapus Unit Gerobak?',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        content: Text(
            'Gerobak "$name" akan dihapus dari sistem. Pastikan seluruh transaksi dan operasional telah selesai.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal',
                  style: TextStyle(color: AppTheme.textMuted))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus Gerobak'),
          ),
        ],
      ),
    );
  }
}

class _DialogDisposeScope extends StatefulWidget {
  final VoidCallback onDispose;
  final Widget child;

  const _DialogDisposeScope({
    required this.onDispose,
    required this.child,
  });

  @override
  State<_DialogDisposeScope> createState() => _DialogDisposeScopeState();
}

class _DialogDisposeScopeState extends State<_DialogDisposeScope> {
  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
