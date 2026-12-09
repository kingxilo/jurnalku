import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/models/menu_item_model.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/providers/menu_provider.dart';
import '../../../core/providers/stock_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/kg_widgets.dart';
import '../../../core/widgets/menu_image.dart';

class PenjualMenuTab extends StatefulWidget {
  const PenjualMenuTab({super.key});

  @override
  State<PenjualMenuTab> createState() => _PenjualMenuTabState();
}

class _PenjualMenuTabState extends State<PenjualMenuTab> {
  String _selectedCategory = 'Semua';
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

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

  @override
  Widget build(BuildContext context) {
    final menuProvider = context.watch<MenuProvider>();
    final stockProvider = context.watch<StockProvider>();
    final cartMgr = context.watch<CartManagementProvider>();
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;
    final activeCart = cartMgr.resolveActiveCart(user);
    final cartId = activeCart?.id ?? '';

    List<MenuItemModel> items = menuProvider.items;
    if (_selectedCategory != 'Semua') {
      items = items.where((i) => i.category == _selectedCategory).toList();
    }
    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.toLowerCase().trim();
      items = items
          .where((i) =>
              i.name.toLowerCase().contains(q) ||
              i.category.toLowerCase().contains(q) ||
              i.price.toString().contains(q))
          .toList();
    }

    final totalItems = menuProvider.items.length;
    final availableCount = menuProvider.items.where((i) {
      return stockProvider.isMenuAvailable(cartId, i.id) && i.available;
    }).length;

    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      body: Column(
        children: [
          // Header Summary Card
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            decoration: const BoxDecoration(
              color: AppTheme.bgMain,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Katalog Menu',
                      style: GoogleFonts.outfit(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textMain,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryLight,
                        borderRadius: BorderRadius.circular(12),
                        border:
                            Border.all(color: AppTheme.primary.withValues(alpha: 0.25)),
                      ),
                      child: Text(
                        '$availableCount / $totalItems Tersedia',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textMain,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Pill Search Bar (Solid Soft Gray)
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.bgSearch,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _searchFocusNode.hasFocus
                          ? AppTheme.textMain
                          : AppTheme.borderSearch,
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
                      hintText: 'Cari menu atau harga...',
                      hintStyle: GoogleFonts.outfit(
                        fontSize: 13,
                        color: AppTheme.textDim,
                      ),
                      prefixIcon: const Icon(Icons.search_rounded,
                          size: 20, color: AppTheme.textMuted),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded,
                                  size: 18, color: AppTheme.textMuted),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Category chips (Brewly Style)
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics()),
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (ctx, idx) {
                      final cat = _categories[idx];
                      final isSelected = cat == _selectedCategory;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedCategory = cat),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? AppTheme.yellowButtonGradient
                                : null,
                            color: isSelected ? null : AppTheme.bgCard,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.primary
                                  : AppTheme.borderColor,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppTheme.primary
                                          .withValues(alpha: 0.25),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    )
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: Text(
                              cat,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: isSelected
                                    ? AppTheme.textMain
                                    : AppTheme.textMuted,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // Menu List
          Expanded(
            child: items.isEmpty
                ? const KGEmptyState(
                    icon: Icons.coffee_outlined,
                    title: 'Menu Tidak Ditemukan',
                    message: 'Tidak ada item yang sesuai pencarian.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (ctx, idx) {
                      final item = items[idx];
                      final isAvailable =
                          stockProvider.isMenuAvailable(cartId, item.id) &&
                              item.available;
                      final cartStock =
                          stockProvider.getCartStock(cartId, item.id);

                      return _buildMenuRowCard(
                        context,
                        item,
                        cartId: cartId,
                        isAvailable: isAvailable,
                        cartStock: cartStock,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuRowCard(
    BuildContext context,
    MenuItemModel item, {
    required String cartId,
    required bool isAvailable,
    required int cartStock,
  }) {
    final stockProvider = context.read<StockProvider>();

    return KGCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Image thumbnail
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: MenuImage(
              imageUrl: item.imageUrl,
              width: 64,
              height: 64,
              fit: BoxFit.cover,
              placeholder: Container(
                width: 64,
                height: 64,
                color: AppTheme.bgCardElevated,
                child: const Icon(Icons.coffee_rounded,
                    color: AppTheme.primary, size: 28),
              ),
            ),
          ),
          const SizedBox(width: 14),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      Formatters.currency(item.price),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textMain,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: cartStock == 0
                            ? AppTheme.dangerBg
                            : cartStock < 20
                                ? AppTheme.warningBg
                                : AppTheme.successBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Sisa: $cartStock',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: cartStock == 0
                              ? AppTheme.danger
                              : cartStock < 20
                                  ? AppTheme.warning
                                  : AppTheme.success,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Switch Available / Habis
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                !item.available
                    ? 'Nonaktif Admin'
                    : (isAvailable ? 'Tersedia' : 'Habis'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: !item.available
                      ? AppTheme.textDim
                      : (isAvailable ? AppTheme.success : AppTheme.danger),
                ),
              ),
              Switch(
                value: isAvailable,
                activeThumbColor: AppTheme.success,
                activeTrackColor: AppTheme.successBg,
                inactiveThumbColor: AppTheme.textDim,
                inactiveTrackColor: AppTheme.bgCardElevated,
                onChanged: (!item.available || cartId.isEmpty)
                    ? null
                    : (val) async {
                        final sm = ScaffoldMessenger.of(context);
                        try {
                          await stockProvider.toggleMenuAvailability(
                              cartId, item.id);
                          if (!mounted) return;
                          sm.showSnackBar(
                            SnackBar(
                              content: Text(
                                val
                                    ? '${item.name} sekarang Tersedia'
                                    : '${item.name} ditandai Habis',
                              ),
                              backgroundColor:
                                  val ? AppTheme.success : AppTheme.warning,
                              duration: const Duration(seconds: 1),
                            ),
                          );
                        } catch (e) {
                          if (!mounted) return;
                          sm.showSnackBar(
                            SnackBar(
                              content: Text('Gagal mengubah status menu: $e'),
                              backgroundColor: AppTheme.danger,
                            ),
                          );
                        }
                      },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
