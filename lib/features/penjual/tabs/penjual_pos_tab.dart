import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/models/menu_item_model.dart';
import '../../../core/models/transaction_model.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/providers/menu_provider.dart';
import '../../../core/providers/stock_provider.dart';
import '../../../core/providers/transaction_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/kg_widgets.dart';
import '../../../core/widgets/menu_image.dart';

class PenjualPosTab extends StatefulWidget {
  const PenjualPosTab({super.key});

  @override
  State<PenjualPosTab> createState() => _PenjualPosTabState();
}

class _PenjualPosTabState extends State<PenjualPosTab> {
  String _selectedCategory = 'Semua';
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  // Filter & sorting states
  String _sortBy = 'default';
  bool _filterAvailableOnly = false;
  String _priceRange = 'all';

  bool get _hasActiveFilters =>
      _sortBy != 'default' || _filterAvailableOnly || _priceRange != 'all';

  // Active cart order: { 'menuId-sugar-ice': TransactionItem }
  final Map<String, TransactionItem> _cartItems = {};
  bool _isProcessing = false;
  String? _lastCartId;

  final List<String> _categories = [
    'Semua',
    'Espresso Based',
    'Non-Coffee',
    'Snack',
  ];

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  int get _cartTotal =>
      _cartItems.values.fold(0, (sum, item) => sum + item.subtotal);

  int get _cartItemCount =>
      _cartItems.values.fold(0, (sum, item) => sum + item.qty);

  int _cartQtyForMenu(String menuId) => _cartItems.values
      .where((i) => i.menuId == menuId)
      .fold(0, (sum, item) => sum + item.qty);

  bool _validateCartBeforeCheckout(String cartId) {
    final cartMgr = context.read<CartManagementProvider>();
    final stockProvider = context.read<StockProvider>();
    final curCart = cartMgr.findById(cartId);

    if (curCart == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Belum ada gerobak aktif yang ditugaskan. Pilih gerobak terlebih dahulu.'),
          backgroundColor: AppTheme.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return false;
    }

    if (!curCart.isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Gerobak ini berstatus Nonaktif oleh Admin. Transaksi kasir tidak dapat diproses.'),
          backgroundColor: AppTheme.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return false;
    }

    if (_cartItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Keranjang pesanan masih kosong.'),
          backgroundColor: AppTheme.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return false;
    }

    final qtyByMenu = <String, int>{};
    final nameByMenu = <String, String>{};
    for (final cartItem in _cartItems.values) {
      qtyByMenu[cartItem.menuId] =
          (qtyByMenu[cartItem.menuId] ?? 0) + cartItem.qty;
      nameByMenu[cartItem.menuId] = cartItem.name;
    }

    for (final entry in qtyByMenu.entries) {
      final available = stockProvider.getCartStock(cartId, entry.key);
      if (entry.value > available) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Stok tidak cukup untuk ${nameByMenu[entry.key]}! (Tersedia: $available, Di keranjang: ${entry.value})'),
            backgroundColor: AppTheme.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return false;
      }
    }
    return true;
  }

  bool _addToCart(MenuItemModel menu,
      {String sugar = 'Normal (100%)', String ice = 'Normal Ice'}) {
    final auth = context.read<AuthProvider>();
    final cartMgr = context.read<CartManagementProvider>();
    final stockProvider = context.read<StockProvider>();
    final activeCart = cartMgr.resolveActiveCart(auth.currentUser);
    if (activeCart == null || !activeCart.isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(activeCart == null
              ? 'Belum ada gerobak aktif. Pilih gerobak terlebih dahulu.'
              : 'Gerobak ini berstatus Nonaktif oleh Admin.'),
          backgroundColor: AppTheme.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return false;
    }

    final available = stockProvider.getCartStock(activeCart.id, menu.id);
    final currentTotal = _cartQtyForMenu(menu.id);
    if (currentTotal + 1 > available) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Stok ${menu.name} hanya tersedia $available cup.'),
          backgroundColor: AppTheme.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return false;
    }

    HapticFeedback.lightImpact();
    final key = '${menu.id}-$sugar-$ice';
    setState(() {
      if (_cartItems.containsKey(key)) {
        final existing = _cartItems[key]!;
        _cartItems[key] = TransactionItem(
          menuId: menu.id,
          name: menu.name,
          price: menu.price,
          qty: existing.qty + 1,
          sugar: sugar,
          ice: ice,
        );
      } else {
        _cartItems[key] = TransactionItem(
          menuId: menu.id,
          name: menu.name,
          price: menu.price,
          qty: 1,
          sugar: sugar,
          ice: ice,
        );
      }
    });
    return true;
  }

  void _decreaseQty(String key) {
    HapticFeedback.lightImpact();
    setState(() {
      if (_cartItems.containsKey(key)) {
        if (_cartItems[key]!.qty > 1) {
          final item = _cartItems[key]!;
          _cartItems[key] = TransactionItem(
            menuId: item.menuId,
            name: item.name,
            price: item.price,
            qty: item.qty - 1,
            sugar: item.sugar,
            ice: item.ice,
          );
        } else {
          _cartItems.remove(key);
        }
      }
    });
  }

  void _removeItem(String key) {
    HapticFeedback.lightImpact();
    setState(() => _cartItems.remove(key));
  }

  void _clearCart() {
    HapticFeedback.mediumImpact();
    setState(() => _cartItems.clear());
  }

  @override
  Widget build(BuildContext context) {
    final menuProvider = context.watch<MenuProvider>();
    final stockProvider = context.watch<StockProvider>();
    final auth = context.watch<AuthProvider>();
    final cartMgr = context.watch<CartManagementProvider>();
    final user = auth.currentUser;

    // Active cart resolution strictly assigned to current user
    final activeCart = cartMgr.resolveActiveCart(user);
    final cartId = activeCart?.id ?? '';
    final cartName = activeCart?.name ?? 'Belum Ada Gerobak';

    // Clear stale cart items whenever active cart changes (including from Dashboard tab)
    if (_lastCartId != null && _lastCartId != cartId && _cartItems.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() => _cartItems.clear());
        }
      });
    }
    _lastCartId = cartId;

    // Filter & Sort menu items
    List<MenuItemModel> items = List.from(menuProvider.items);
    if (_selectedCategory != 'Semua') {
      items = items.where((i) => i.category == _selectedCategory).toList();
    }
    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.toLowerCase().trim();
      items = items.where((i) => i.name.toLowerCase().contains(q)).toList();
    }
    if (_filterAvailableOnly) {
      items = items.where((i) {
        final isAvail = stockProvider.isMenuAvailable(cartId, i.id) && i.available;
        final currentStock = stockProvider.getCartStock(cartId, i.id);
        return isAvail && currentStock > 0;
      }).toList();
    }
    if (_priceRange == 'under_15k') {
      items = items.where((i) => i.price < 15000).toList();
    } else if (_priceRange == '15k_25k') {
      items = items.where((i) => i.price >= 15000 && i.price <= 25000).toList();
    } else if (_priceRange == 'above_25k') {
      items = items.where((i) => i.price > 25000).toList();
    }
    if (_sortBy == 'price_asc') {
      items.sort((a, b) => a.price.compareTo(b.price));
    } else if (_sortBy == 'price_desc') {
      items.sort((a, b) => b.price.compareTo(a.price));
    } else if (_sortBy == 'name_asc') {
      items.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    } else if (_sortBy == 'name_desc') {
      items.sort((a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
    }

    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── Header Section (Barista POS Terminal) ─────────────────────────
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: const BoxDecoration(
              color: AppTheme.bgMain,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Location & Cart Count
                Row(
                  children: [
                    Flexible(
                      child: InkWell(
                        onTap: () =>
                            _showChangeCartModal(context, activeCart?.id),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.bgCard,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppTheme.borderColor),
                            boxShadow: AppTheme.cardShadow,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.location_on_rounded,
                                  size: 14, color: AppTheme.warmBrown),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  cartName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textMain,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.keyboard_arrow_down_rounded,
                                  size: 16, color: AppTheme.textMuted),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (_cartItems.isNotEmpty)
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _showCartDetailsModal(context, cartId),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppTheme.textMain,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: AppTheme.cardShadow,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.shopping_bag_outlined,
                                    size: 14, color: Colors.white),
                                const SizedBox(width: 5),
                                Text(
                                  '$_cartItemCount',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                // Barista POS Terminal Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Kasir',
                      style: GoogleFonts.outfit(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textMain,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Tooltip(
                      message: 'Status buka/tutup gerobak dikelola oleh Admin',
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: activeCart == null
                              ? AppTheme.warningBg
                              : (activeCart.isOnline
                                  ? AppTheme.successBg
                                  : AppTheme.dangerBg),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: activeCart == null
                                ? AppTheme.warning.withValues(alpha: 0.3)
                                : (activeCart.isOnline
                                    ? AppTheme.success.withValues(alpha: 0.35)
                                    : AppTheme.danger.withValues(alpha: 0.35)),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: activeCart == null
                                    ? AppTheme.warning
                                    : (activeCart.isOnline
                                        ? AppTheme.success
                                        : AppTheme.danger),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              activeCart == null
                                  ? 'Belum Ada Gerobak'
                                  : (activeCart.isOnline ? 'Gerobak Buka' : 'Gerobak Tutup'),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: activeCart == null
                                    ? AppTheme.warning
                                    : (activeCart.isOnline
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
                if (activeCart == null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.warningBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.warning.withValues(alpha: 0.35)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline_rounded, size: 16, color: AppTheme.warning),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Belum ada gerobak terdaftar/ditugaskan. Daftarkan gerobak di menu Admin untuk mulai transaksi.',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.textAccent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (!activeCart.isOnline) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.dangerBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.danger.withValues(alpha: 0.35)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.lock_clock_rounded, size: 16, color: AppTheme.danger),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Status gerobak Nonaktif oleh Admin. Transaksi kasir dikunci.',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.danger,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                // Pill Search Input with interactive Filter Button (Solid Soft Gray)
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.bgSearch,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _searchFocusNode.hasFocus
                          ? AppTheme.textMain
                          : (_hasActiveFilters
                              ? const Color(0xFF374151)
                              : AppTheme.borderSearch),
                      width: _searchFocusNode.hasFocus ? 1.5 : 1.2,
                    ),
                  ),
                  child: TextField(
                    focusNode: _searchFocusNode,
                    controller: _searchCtrl,
                    onChanged: (val) => setState(() => _searchQuery = val),
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: AppTheme.textMain,
                    ),
                    decoration: InputDecoration(
                      filled: false,
                      hintText: 'Cari kopi, latte, snack...',
                      hintStyle: GoogleFonts.outfit(
                        fontSize: 13,
                        color: AppTheme.textDim,
                      ),
                      prefixIcon: const Icon(Icons.search_rounded,
                          size: 20, color: AppTheme.textMuted),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_searchQuery.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.clear_rounded,
                                  size: 18, color: AppTheme.textMuted),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _searchQuery = '');
                              },
                            ),
                          SmoothPressScale(
                            pressedScale: 0.92,
                            onTap: () => _showFilterModal(context),
                            child: Container(
                              margin: const EdgeInsets.only(right: 8, top: 6, bottom: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: _hasActiveFilters
                                    ? const Color(0xFF374151)
                                    : AppTheme.bgCardElevated,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppTheme.borderColor),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.tune_rounded,
                                      size: 14,
                                      color: _hasActiveFilters
                                          ? Colors.white
                                          : AppTheme.textMain),
                                  if (_hasActiveFilters) ...[
                                    const SizedBox(width: 4),
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppTheme.success,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Category Chips (Morphing Spring Pill Bar)
                SmoothCategoryBar(
                  categories: _categories,
                  selectedCategory: _selectedCategory,
                  onSelected: (cat) => setState(() => _selectedCategory = cat),
                  outerPadding: const EdgeInsets.symmetric(horizontal: 16),
                  height: 42,
                  fontSize: 12,
                  chipPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                ),
              ],
            ),
          ),

          // Menu Grid (transisi lembut saat ganti kategori)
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
              child: items.isEmpty
                  ? const KGEmptyState(
                      key: ValueKey('pos-empty'),
                      icon: Icons.coffee_outlined,
                      title: 'Menu Tidak Ditemukan',
                      message:
                          'Ubah kata kunci pencarian atau kategori filter.',
                    )
                  : GridView.builder(
                      key: ValueKey('pos-grid-$_selectedCategory'),
                      physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics()),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        childAspectRatio: 0.74,
                      ),
                      itemCount: items.length,
                      itemBuilder: (ctx, idx) {
                        final item = items[idx];
                        final isAvailable =
                            stockProvider.isMenuAvailable(cartId, item.id) &&
                                item.available;
                        final currentStock =
                            stockProvider.getCartStock(cartId, item.id);

                        return _buildMenuCard(
                          context,
                          item,
                          isAvailable: isAvailable,
                          stock: currentStock,
                        );
                      },
                    ),
            ),
          ),
        ],
      ),

      // Bottom Cart Float Bar
      bottomSheet: _cartItems.isNotEmpty
          ? _buildCartBottomBar(context, cartId)
          : null,
    );
  }

  Widget _buildMenuCard(
    BuildContext context,
    MenuItemModel item, {
    required bool isAvailable,
    required int stock,
  }) {
    final isDrink = item.category != 'Snack';
    final auth = context.read<AuthProvider>();
    final cartMgr = context.read<CartManagementProvider>();
    final user = auth.currentUser;
    final activeCart = cartMgr.resolveActiveCart(user);
    final isCartOffline = activeCart == null || !activeCart.isOnline;

    return SmoothPressScale(
      pressedScale: 0.965,
      onTap: () {
        if (isCartOffline) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(activeCart == null
                  ? 'Belum ada gerobak aktif. Pilih gerobak terlebih dahulu.'
                  : 'Gerobak ini berstatus Nonaktif oleh Admin. Anda tidak dapat menambahkan pesanan.'),
              backgroundColor: AppTheme.danger,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }

        if (isAvailable && stock > 0) {
          if (isDrink) {
            _showCustomizationDialog(context, item);
          } else {
            _addToCart(item);
          }
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isAvailable && stock > 0
              ? AppTheme.bgCard
              : AppTheme.bgCard.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isAvailable && stock > 0
                ? AppTheme.borderColor.withValues(alpha: 0.6)
                : AppTheme.danger.withValues(alpha: 0.25),
          ),
          boxShadow: isAvailable && stock > 0 ? AppTheme.cardShadow : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Item Image with rating/status badge
            Expanded(
              flex: 5,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(20)),
                    child: MenuImage(
                      imageUrl: item.imageUrl,
                      fit: BoxFit.cover,
                      placeholder: Container(
                        color: AppTheme.bgCardElevated,
                        child: const Center(
                          child: Icon(Icons.coffee_rounded,
                              size: 36, color: AppTheme.primary),
                        ),
                      ),
                    ),
                  ),
                  // Stock Status Badge (Only when HABIS)
                  if (!isAvailable || stock <= 0)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.danger,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'HABIS',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Item Details
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isAvailable && stock > 0
                                ? AppTheme.textMain
                                : AppTheme.textDim,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.category,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          Formatters.currency(item.price),
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: isAvailable && stock > 0
                                ? AppTheme.textMain
                                : AppTheme.textDim,
                          ),
                        ),
                        if (isAvailable && stock > 0)
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.add_rounded,
                                size: 18, color: AppTheme.textMain),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Dialog for Sugar & Ice Level (Brewly Style)
  void _showCustomizationDialog(BuildContext context, MenuItemModel item) {
    String selectedSugar = 'Normal (100%)';
    String selectedIce = 'Normal Ice';

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: GoogleFonts.outfit(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textMain,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              Formatters.currency(item.price),
                              style: GoogleFonts.outfit(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.warmBrown,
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
                  const SizedBox(height: 14),
                  const Divider(color: AppTheme.borderColor),
                  const SizedBox(height: 12),

                  // Sugar Level
                  const Text('Level Gula',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textMain)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: ['Less Sugar (50%)', 'Normal (100%)', 'No Sugar (0%)']
                        .map((opt) {
                      final isSel = selectedSugar == opt;
                      return ChoiceChip(
                        label: Text(opt),
                        selected: isSel,
                        onSelected: (_) =>
                            setModalState(() => selectedSugar = opt),
                        selectedColor: AppTheme.primaryContainer,
                        backgroundColor: AppTheme.bgCardElevated,
                        labelStyle: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isSel ? AppTheme.textMain : AppTheme.textMuted,
                        ),
                        side: BorderSide(
                          color: isSel
                              ? AppTheme.primary.withValues(alpha: 0.45)
                              : AppTheme.borderColor,
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 14),

                  // Ice Level
                  const Text('Level Es Batu',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textMain)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: ['Normal Ice', 'Less Ice', 'Panas (Hot)']
                        .map((opt) {
                      final isSel = selectedIce == opt;
                      return ChoiceChip(
                        label: Text(opt),
                        selected: isSel,
                        onSelected: (_) => setModalState(() => selectedIce = opt),
                        selectedColor: AppTheme.primaryContainer,
                        backgroundColor: AppTheme.bgCardElevated,
                        labelStyle: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isSel ? AppTheme.textMain : AppTheme.textMuted,
                        ),
                        side: BorderSide(
                          color: isSel
                              ? AppTheme.primary.withValues(alpha: 0.45)
                              : AppTheme.borderColor,
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 20),

                  KGPrimaryButton(
                    text: 'Tambah ke Pesanan • ${Formatters.currency(item.price)}',
                    icon: Icons.add_shopping_cart_rounded,
                    onPressed: () {
                      _addToCart(item, sugar: selectedSugar, ice: selectedIce);
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // Floating Cart Bottom Bar (Brewly Style)
  Widget _buildCartBottomBar(BuildContext context, String cartId) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: const Border(top: BorderSide(color: AppTheme.borderColor)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Left area: Cart icon + Count + Price (TAP to view details & edit!)
            Expanded(
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: SmoothPressScale(
                  pressedScale: 0.96,
                  onTap: () => _showCartDetailsModal(context, cartId),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                    child: Row(
                      children: [
                        // Cart badge & count
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              const Icon(Icons.shopping_bag_outlined,
                                  color: AppTheme.textMain, size: 22),
                              Positioned(
                                top: -6,
                                right: -6,
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  transitionBuilder: (child, anim) =>
                                      ScaleTransition(
                                    scale: CurvedAnimation(
                                      parent: anim,
                                      curve: Curves.easeOutBack,
                                    ),
                                    child: child,
                                  ),
                                  child: Container(
                                    key: ValueKey<int>(_cartItemCount),
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: AppTheme.textMain,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '$_cartItemCount',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Total amount
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      '$_cartItemCount Item',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.textMuted,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  const Icon(Icons.keyboard_arrow_up_rounded,
                                      size: 14, color: AppTheme.primary),
                                ],
                              ),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                switchInCurve: Curves.easeOutCubic,
                                transitionBuilder: (child, anim) =>
                                    FadeTransition(
                                  opacity: anim,
                                  child: SlideTransition(
                                    position: Tween<Offset>(
                                      begin: const Offset(0, 0.2),
                                      end: Offset.zero,
                                    ).animate(anim),
                                    child: child,
                                  ),
                                ),
                                child: Align(
                                  key: ValueKey<int>(_cartTotal),
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    Formatters.currency(_cartTotal),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.textMain,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),

            // Quick Batal / Reset Cart Button
            Tooltip(
              message: 'Batalkan Pesanan',
              child: InkWell(
                onTap: () => _confirmClearCart(context),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.danger.withAlpha(20),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.danger.withAlpha(70)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.delete_outline_rounded, size: 16, color: AppTheme.danger),
                      SizedBox(width: 4),
                      Text(
                        'Batal',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.danger,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),

            // Checkout Button (Desain referensi seperti tombol Batal: warna hijau, teks hijau)
            Tooltip(
              message: 'Lanjut Pembayaran',
              child: InkWell(
                onTap: _isProcessing
                    ? null
                    : () {
                        if (!_validateCartBeforeCheckout(cartId)) return;
                        _showCheckoutModal(context, cartId);
                      },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.success.withAlpha(20),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.success.withAlpha(70)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Bayar',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.success,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward_rounded, size: 16, color: AppTheme.success),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── CART DETAILS & ORDER REVIEW MODAL ─────────────────────────
  void _showCartDetailsModal(BuildContext context, String cartId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.bgCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final menuProvider = context.read<MenuProvider>();
            final stockProvider = context.read<StockProvider>();

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.75,
              ),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle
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
                  const SizedBox(height: 14),

                  // Header with Batal / Kosongkan Button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            const Icon(Icons.shopping_bag_outlined,
                                size: 20, color: AppTheme.textMain),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Keranjang Pesanan ($_cartItemCount)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textMain,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.danger,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        ),
                        icon: const Icon(Icons.delete_sweep_rounded, size: 16),
                        label: const Text(
                          'Batalkan Semua',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _confirmClearCart(context);
                        },
                      ),
                    ],
                  ),
                  const Divider(color: AppTheme.borderColor),
                  const SizedBox(height: 6),

                  if (_cartItems.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 30),
                      child: Center(
                        child: Text(
                          'Keranjang belanja kosong',
                          style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _cartItems.length,
                        separatorBuilder: (_, __) =>
                            const Divider(color: AppTheme.borderColor, height: 16),
                        itemBuilder: (ctx, index) {
                          final key = _cartItems.keys.elementAt(index);
                          final item = _cartItems[key]!;
                          final menuItem = menuProvider.findById(item.menuId);

                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Image or coffee icon
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: MenuImage(
                                  imageUrl: menuItem?.imageUrl ?? '',
                                  width: 44,
                                  height: 44,
                                  fit: BoxFit.cover,
                                  placeholder: Container(
                                    width: 44,
                                    height: 44,
                                    color: AppTheme.bgCardElevated,
                                    child: const Icon(Icons.coffee_rounded,
                                        color: AppTheme.primary, size: 22),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),

                              // Item details
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textMain,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Gula: ${item.sugar} • Es: ${item.ice}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      Formatters.currency(item.price),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.warmBrown,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Stepper [-] qty [+] and delete
                              Row(
                                children: [
                                  // Decrease button
                                  InkWell(
                                    onTap: () {
                                      _decreaseQty(key);
                                      setSheetState(() {});
                                      if (_cartItems.isEmpty) Navigator.pop(ctx);
                                    },
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                        color: AppTheme.bgCardElevated,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: AppTheme.borderColor),
                                      ),
                                      child: const Icon(Icons.remove_rounded,
                                          size: 14, color: AppTheme.textMain),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                    child: Text(
                                      '${item.qty}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.textMain,
                                      ),
                                    ),
                                  ),
                                  // Increase button
                                  InkWell(
                                    onTap: () {
                                      final avail = stockProvider.getCartStock(cartId, item.menuId);
                                      final totalMenuQty = _cartQtyForMenu(item.menuId);
                                      if (totalMenuQty >= avail) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('Stok ${item.name} hanya tersedia $avail cup.'),
                                            backgroundColor: AppTheme.danger,
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                        return;
                                      }
                                      setState(() {
                                        _cartItems[key] = TransactionItem(
                                          menuId: item.menuId,
                                          name: item.name,
                                          price: item.price,
                                          qty: item.qty + 1,
                                          sugar: item.sugar,
                                          ice: item.ice,
                                        );
                                      });
                                      setSheetState(() {});
                                    },
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF1F5F9),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(Icons.add_rounded,
                                          size: 14, color: AppTheme.textMain),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Remove item button
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(Icons.close_rounded,
                                        size: 16, color: AppTheme.textDim),
                                    onPressed: () {
                                      _removeItem(key);
                                      setSheetState(() {});
                                      if (_cartItems.isEmpty) Navigator.pop(ctx);
                                    },
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),

                  const SizedBox(height: 14),
                  const Divider(color: AppTheme.borderColor),
                  const SizedBox(height: 10),

                  // Total & Actions
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Pembayaran',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      Text(
                        Formatters.currency(_cartTotal),
                        style: GoogleFonts.outfit(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textMain,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.danger,
                            side: BorderSide(color: AppTheme.danger.withAlpha(70)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.delete_outline_rounded, size: 16),
                          label: const Text(
                            'Batal',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _confirmClearCart(context);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.success,
                            backgroundColor: AppTheme.success.withAlpha(20),
                            side: BorderSide(color: AppTheme.success.withAlpha(70)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                          label: const Text(
                            'Lanjut ke Pembayaran',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppTheme.success,
                            ),
                          ),
                          onPressed: (_cartItems.isEmpty || _isProcessing)
                              ? null
                              : () {
                                  Navigator.pop(ctx);
                                  if (!_validateCartBeforeCheckout(cartId)) {
                                    return;
                                  }
                                  _showCheckoutModal(context, cartId);
                                },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _confirmClearCart(BuildContext context) {
    if (_cartItems.isEmpty) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Batalkan Pesanan?',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textMain)),
        content: const Text(
          'Semua item yang telah dipilih di kasir akan dihapus dari keranjang pesanan.',
          style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Kembali', style: TextStyle(color: AppTheme.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () {
              Navigator.pop(ctx);
              _clearCart();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Row(
                    children: [
                      Icon(Icons.delete_sweep_rounded,
                          color: Colors.white, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Pesanan berhasil dibatalkan dan keranjang telah dikosongkan.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  duration: const Duration(seconds: 3),
                  backgroundColor: AppTheme.danger,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              );
            },
            child: const Text('Ya, Batalkan Pesanan'),
          ),
        ],
      ),
    );
  }

  // Modal Checkout & Pembayaran
  void _showCheckoutModal(BuildContext context, String cartId) {
    String paymentMethod = 'QRIS';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setCheckoutState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Ringkasan & Pembayaran',
                          style: TextStyle(
                            fontSize: 18,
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
                    const SizedBox(height: 12),

                    // Order items list
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 180),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _cartItems.length,
                        separatorBuilder: (_, __) =>
                            const Divider(color: AppTheme.borderColor, height: 12),
                        itemBuilder: (ctx, i) {
                          final key = _cartItems.keys.elementAt(i);
                          final item = _cartItems[key]!;

                          return Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textMain,
                                      ),
                                    ),
                                    Text(
                                      '${item.sugar} • ${item.ice}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.textDim,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () {
                                      _decreaseQty(key);
                                      setCheckoutState(() {});
                                      if (_cartItems.isEmpty) Navigator.pop(ctx);
                                    },
                                    icon: const Icon(Icons.remove_circle_outline,
                                        size: 18, color: AppTheme.textMain),
                                  ),
                                  Text(
                                    '${item.qty}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () {
                                      final stockProvider =
                                          context.read<StockProvider>();
                                      final avail = stockProvider.getCartStock(
                                          cartId, item.menuId);
                                      if (_cartQtyForMenu(item.menuId) >=
                                          avail) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                                'Stok ${item.name} hanya tersedia $avail cup.'),
                                            backgroundColor: AppTheme.danger,
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                        return;
                                      }
                                      setState(() {
                                        _cartItems[key] = TransactionItem(
                                          menuId: item.menuId,
                                          name: item.name,
                                          price: item.price,
                                          qty: item.qty + 1,
                                          sugar: item.sugar,
                                          ice: item.ice,
                                        );
                                      });
                                      setCheckoutState(() {});
                                    },
                                    icon: const Icon(Icons.add_circle_outline,
                                        size: 18, color: AppTheme.textMain),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 8),
                              Text(
                                Formatters.currency(item.subtotal),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textMain,
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () {
                                  _removeItem(key);
                                  setCheckoutState(() {});
                                  if (_cartItems.isEmpty) Navigator.pop(ctx);
                                },
                                icon: const Icon(Icons.delete_outline_rounded,
                                    size: 16, color: AppTheme.textDim),
                              ),
                            ],
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 12),
                    const Divider(color: AppTheme.borderColor),
                    const SizedBox(height: 10),

                    // Total Pembayaran
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.bgCardElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderColor),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Pembayaran',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textMain,
                              )),
                          Text(
                            Formatters.currency(_cartTotal),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.textMain,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Payment Method selector (Default clean neutral styling)
                    const Text('Metode Pembayaran:',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMain)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                setCheckoutState(() => paymentMethod = 'QRIS'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: paymentMethod == 'QRIS'
                                    ? Colors.white
                                    : AppTheme.bgCardElevated,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: paymentMethod == 'QRIS'
                                      ? AppTheme.textMain
                                      : AppTheme.borderColor,
                                  width: paymentMethod == 'QRIS' ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.qr_code_2_rounded,
                                      size: 20,
                                      color: paymentMethod == 'QRIS'
                                          ? AppTheme.textMain
                                          : AppTheme.textMuted),
                                  const SizedBox(width: 8),
                                  Text(
                                    'QRIS',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: paymentMethod == 'QRIS'
                                          ? AppTheme.textMain
                                          : AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                setCheckoutState(() => paymentMethod = 'Tunai'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: paymentMethod == 'Tunai'
                                    ? Colors.white
                                    : AppTheme.bgCardElevated,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: paymentMethod == 'Tunai'
                                      ? AppTheme.textMain
                                      : AppTheme.borderColor,
                                  width: paymentMethod == 'Tunai' ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.payments_outlined,
                                      size: 20,
                                      color: paymentMethod == 'Tunai'
                                          ? AppTheme.textMain
                                          : AppTheme.textMuted),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Tunai',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: paymentMethod == 'Tunai'
                                          ? AppTheme.textMain
                                          : AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Submit Transaction Button (Desain referensi tombol batal: warna hijau, teks hijau)
                    InkWell(
                      onTap: _isProcessing
                          ? null
                          : () async {
                              if (!_validateCartBeforeCheckout(cartId)) return;
                              setCheckoutState(() {});
                              final saved = await _processSaveTransaction(
                                cartId: cartId,
                                paymentMethod: paymentMethod,
                                cashGiven: _cartTotal,
                                change: 0,
                                discountAmount: 0,
                                customerName: '',
                                note: '',
                              );
                              if (saved != null) {
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (mounted && context.mounted) {
                                  _showReceiptSuccessDialog(
                                    context,
                                    saved,
                                    customerName: '',
                                    note: '',
                                    discountAmount: 0,
                                  );
                                }
                              } else if (ctx.mounted) {
                                setCheckoutState(() {});
                              }
                            },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: AppTheme.success.withAlpha(20),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppTheme.success.withAlpha(70),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_isProcessing) ...[
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppTheme.success,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Memproses...',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.success,
                                ),
                              ),
                            ] else ...[
                              const Icon(Icons.check_circle_rounded,
                                  size: 18, color: AppTheme.success),
                              const SizedBox(width: 8),
                              Text(
                                'Bayar ${Formatters.currency(_cartTotal)}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.success,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showFilterModal(BuildContext context) {
    String tempSort = _sortBy;
    bool tempAvailableOnly = _filterAvailableOnly;
    String tempPriceRange = _priceRange;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.bgCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.85,
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  MediaQuery.of(ctx).padding.bottom + 24,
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
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.tune_rounded, size: 18, color: AppTheme.textMain),
                          SizedBox(width: 8),
                          Text(
                            'Filter & Urutkan Menu',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textMain,
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            tempSort = 'default';
                            tempAvailableOnly = false;
                            tempPriceRange = 'all';
                          });
                        },
                        child: const Text(
                          'Reset',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.warmBrown,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(color: AppTheme.borderColor),
                  const SizedBox(height: 10),

                  const Text('Ketersediaan Menu',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMain)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Semua Menu'),
                        selected: !tempAvailableOnly,
                        onSelected: (_) => setSheetState(() => tempAvailableOnly = false),
                        selectedColor: const Color(0xFF374151),
                        checkmarkColor: Colors.white,
                        backgroundColor: AppTheme.bgCardElevated,
                        labelStyle: TextStyle(
                          color: !tempAvailableOnly ? Colors.white : AppTheme.textMain,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                        side: BorderSide(
                          color: !tempAvailableOnly
                              ? const Color(0xFF374151)
                              : AppTheme.borderColor,
                        ),
                      ),
                      ChoiceChip(
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle_outline_rounded,
                                size: 14,
                                color: tempAvailableOnly
                                    ? Colors.white
                                    : AppTheme.textMuted),
                            const SizedBox(width: 4),
                            Text(
                              'Hanya Menu Ready (Stok Tersedia)',
                              style: TextStyle(
                                color: tempAvailableOnly
                                    ? Colors.white
                                    : AppTheme.textMain,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        selected: tempAvailableOnly,
                        onSelected: (_) => setSheetState(() => tempAvailableOnly = true),
                        selectedColor: const Color(0xFF374151),
                        checkmarkColor: Colors.white,
                        backgroundColor: AppTheme.bgCardElevated,
                        side: BorderSide(
                          color: tempAvailableOnly
                              ? const Color(0xFF374151)
                              : AppTheme.borderColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  const Text('Urutkan Berdasarkan',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMain)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildSortChip('Default / Populer', tempSort == 'default', () => setSheetState(() => tempSort = 'default')),
                      _buildSortChip('Harga: Termurah (Rp ↑)', tempSort == 'price_asc', () => setSheetState(() => tempSort = 'price_asc')),
                      _buildSortChip('Harga: Tertinggi (Rp ↓)', tempSort == 'price_desc', () => setSheetState(() => tempSort = 'price_desc')),
                      _buildSortChip('Nama: A - Z', tempSort == 'name_asc', () => setSheetState(() => tempSort = 'name_asc')),
                      _buildSortChip('Nama: Z - A', tempSort == 'name_desc', () => setSheetState(() => tempSort = 'name_desc')),
                    ],
                  ),
                  const SizedBox(height: 16),

                  const Text('Rentang Harga',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMain)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildSortChip('Semua Harga', tempPriceRange == 'all', () => setSheetState(() => tempPriceRange = 'all')),
                      _buildSortChip('< Rp 15.000', tempPriceRange == 'under_15k', () => setSheetState(() => tempPriceRange = 'under_15k')),
                      _buildSortChip('Rp 15.000 - Rp 25.000', tempPriceRange == '15k_25k', () => setSheetState(() => tempPriceRange = '15k_25k')),
                      _buildSortChip('> Rp 25.000', tempPriceRange == 'above_25k', () => setSheetState(() => tempPriceRange = 'above_25k')),
                    ],
                  ),
                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: AppTheme.textMain,
                        elevation: 1,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        setState(() {
                          _sortBy = tempSort;
                          _filterAvailableOnly = tempAvailableOnly;
                          _priceRange = tempPriceRange;
                        });
                        Navigator.pop(ctx);
                      },
                      child: const Text(
                        'Terapkan Filter',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textMain,
                        ),
                      ),
                    ),
                  ),
                ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSortChip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: const Color(0xFF374151),
      checkmarkColor: Colors.white,
      backgroundColor: AppTheme.bgCardElevated,
      labelStyle: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : AppTheme.textMain,
      ),
      side: BorderSide(
        color: selected
            ? const Color(0xFF374151)
            : AppTheme.borderColor,
      ),
    );
  }

  void _showChangeCartModal(BuildContext context, String? currentCartId) {
    final cartMgr = context.read<CartManagementProvider>();
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;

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
            maxHeight: MediaQuery.of(ctx).size.height * 0.78,
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).padding.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Pilih Gerobak Jualan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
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
                const SizedBox(height: 10),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ...cartMgr.carts.map((c) {
                final isSelected = c.id == currentCartId;
                final isOffline = !c.isOnline;
                final isOccupiedByOther =
                    c.sellerId.isNotEmpty && c.sellerId != user?.uid;
                final canSelect = !isOffline && !isOccupiedByOther;

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white
                        : (canSelect
                            ? AppTheme.bgCard
                            : AppTheme.bgCardElevated.withValues(alpha: 0.6)),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.textMain
                          : (canSelect
                              ? AppTheme.borderColor
                              : AppTheme.borderColor.withValues(alpha: 0.5)),
                      width: isSelected ? 1.5 : 1.0,
                    ),
                    boxShadow: isSelected ? AppTheme.cardShadow : null,
                  ),
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.primary
                            : (canSelect
                                ? AppTheme.bgCardElevated
                                : AppTheme.bgCardElevated.withValues(alpha: 0.6)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.shopping_cart_rounded,
                        color: isSelected
                            ? Colors.black
                            : (canSelect ? AppTheme.textMain : AppTheme.textDim),
                        size: 20,
                      ),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            c.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight:
                                  isSelected ? FontWeight.w700 : FontWeight.w600,
                              color: canSelect
                                  ? AppTheme.textMain
                                  : AppTheme.textDim,
                            ),
                          ),
                        ),
                        if (isOffline)
                          const KGBadge(
                            label: 'Nonaktif / Tutup',
                            color: AppTheme.danger,
                            bgColor: Color(0x22DC2626),
                          )
                        else if (isOccupiedByOther)
                          KGBadge(
                            label: 'Diisi: ${c.sellerName}',
                            color: AppTheme.warning,
                            bgColor: const Color(0x22F59E0B),
                          )
                        else if (isSelected)
                          KGBadge.success('Aktif'),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        isOffline
                            ? '${c.location} • Dinonaktifkan oleh Admin'
                            : (isOccupiedByOther
                                ? '${c.location} • Sedang digunakan oleh ${c.sellerName}'
                                : '${c.location}${c.shift.isNotEmpty ? ' • ${c.shift}' : ''}'),
                        style: TextStyle(
                          fontSize: 11,
                          color:
                              canSelect ? AppTheme.textMuted : AppTheme.textDim,
                        ),
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(Icons.check_circle_rounded,
                            color: AppTheme.success, size: 22)
                        : null,
                    onTap: () async {
                      if (isOffline) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                'Gerobak "${c.name}" dinonaktifkan oleh Admin dan tidak dapat dipilih.'),
                            backgroundColor: AppTheme.danger,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        return;
                      }
                      if (isOccupiedByOther) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                'Gerobak "${c.name}" sedang digunakan oleh barista ${c.sellerName}.'),
                            backgroundColor: AppTheme.warning,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        return;
                      }

                      Navigator.pop(ctx);

                      try {
                        // Clear assignment from old cart if needed
                        if (currentCartId != null && currentCartId != c.id) {
                          final oldCart = cartMgr.findById(currentCartId);
                          if (oldCart != null &&
                              oldCart.sellerId == user?.uid) {
                            await cartMgr.updateCart(oldCart.copyWith(
                                sellerId: '',
                                sellerName: '',
                                clearSeller: true));
                          }
                        }

                        await auth.updateCartAssignment(c.id);
                        if (user != null) {
                          await cartMgr.updateCart(c.copyWith(
                              sellerId: user.uid, sellerName: user.name));
                        }

                        if (mounted) {
                          setState(() => _cartItems.clear());
                        }

                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Berhasil beralih ke "${c.name}"'),
                              backgroundColor: AppTheme.success,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Gagal beralih gerobak: $e'),
                              backgroundColor: AppTheme.danger,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      }
                    },
                  ),
                );
              }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Process & save transaction to Firestore, deduct stock, return saved transaction
  Future<TransactionModel?> _processSaveTransaction({
    required String cartId,
    required String paymentMethod,
    required int cashGiven,
    required int change,
    int discountAmount = 0,
    String? customerName,
    String? note,
  }) async {
    if (_isProcessing) return null;
    if (!_validateCartBeforeCheckout(cartId)) return null;

    final auth = context.read<AuthProvider>();
    final cartMgr = context.read<CartManagementProvider>();
    final txProvider = context.read<TransactionProvider>();

    final user = auth.currentUser;
    final userCart = cartMgr.findById(cartId) ?? cartMgr.resolveActiveCart(user);
    if (userCart == null || !userCart.isOnline) {
      return null;
    }

    setState(() => _isProcessing = true);

    // Build TransactionModel
    final itemsList = _cartItems.values.toList();
    final newTx = TransactionModel(
      id: '',
      cartId: userCart.id,
      cartName: userCart.name,
      sellerId: user?.uid ?? '',
      sellerName: user?.name ?? 'Penjual',
      items: itemsList,
      totalAmount: (_cartTotal - discountAmount).clamp(0, 999999999),
      paymentMethod: paymentMethod,
      cashAmount: cashGiven,
      changeAmount: change,
      status: 'Selesai',
      createdAt: DateTime.now(),
    );

    // 1. Prepare deduction map
    final deductMap = <String, int>{};
    for (final item in itemsList) {
      deductMap[item.menuId] = (deductMap[item.menuId] ?? 0) + item.qty;
    }

    try {
      // 2. Atomic: deduct stock + save transaction
      final savedTx = await txProvider.addTransactionWithStockDeduction(
        tx: newTx,
        deductMap: deductMap,
      );

      // 3. Clear shopping cart safely only if still mounted
      if (!mounted) return savedTx;
      _clearCart();
      return savedTx;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Transaksi gagal: ${e.toString().replaceAll("Exception: ", "")}'),
            backgroundColor: AppTheme.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return null;
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showReceiptSuccessDialog(
    BuildContext context,
    TransactionModel tx, {
    String? customerName,
    String? note,
    int discountAmount = 0,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppTheme.bgCard,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          contentPadding: const EdgeInsets.all(20),
          content: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.78,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: const BoxDecoration(
                      color: AppTheme.successBg,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check_rounded,
                        color: AppTheme.success, size: 36),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Transaksi Berhasil!',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textMain,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Stok gerobak otomatis diperbarui',
                    style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 16),

                  // Receipt Box
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.bgCardElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Text(
                            tx.cartName.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textMain,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Center(
                          child: Text(
                            Formatters.dateTime(tx.createdAt),
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppTheme.textDim,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Divider(color: AppTheme.borderColor),
                        const SizedBox(height: 6),
                        ...tx.items.map((item) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${item.qty}x ${item.name}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textMain,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    Formatters.currency(item.subtotal),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            )),
                        const SizedBox(height: 6),
                        const Divider(color: AppTheme.borderColor),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total:',
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textMain)),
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Metode (${tx.paymentMethod}):',
                                style: const TextStyle(
                                    fontSize: 11, color: AppTheme.textMuted)),
                            Text(
                              Formatters.currency(tx.cashAmount),
                              style: const TextStyle(
                                  fontSize: 11, color: AppTheme.textMuted),
                            ),
                          ],
                        ),
                        if (tx.paymentMethod == 'Tunai')
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Kembalian:',
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.success)),
                              Text(
                                Formatters.currency(tx.changeAmount),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.success,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  KGPrimaryButton(
                    text: 'Selesai & Pesanan Baru',
                    icon: Icons.check_rounded,
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
