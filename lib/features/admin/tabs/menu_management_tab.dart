import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/menu_provider.dart';
import '../../../core/models/menu_item_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kg_widgets.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/menu_asset_catalog.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/widgets/menu_image.dart';

class MenuManagementTab extends StatefulWidget {
  const MenuManagementTab({super.key});

  @override
  State<MenuManagementTab> createState() => _MenuManagementTabState();
}

class _MenuManagementTabState extends State<MenuManagementTab> {
  String _selectedCategory = 'Semua';
  final List<String> _categories = ['Semua', 'Espresso Based', 'Non-Coffee', 'Snack'];
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _searchQuery = '';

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
    var filtered = menuProvider.byCategory(_selectedCategory);

    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.toLowerCase().trim();
      filtered = filtered
          .where((m) =>
              m.name.toLowerCase().contains(q) ||
              m.category.toLowerCase().contains(q) ||
              m.price.toString().contains(q))
          .toList();
    }

    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: KGSectionHeader(
                title: 'Kelola Menu & Harga',
                trailing: _AddMenuFAB(
                  onSaved: () => setState(() {}),
                ),
              ),
            ),
          ),

          // Search Bar (Solid Soft Gray)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Container(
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
            ),
          ),

          // Category Filter (Morphing Spring Pill Bar)
          SliverToBoxAdapter(
            child: SmoothCategoryBar(
              categories: _categories,
              selectedCategory: _selectedCategory,
              onSelected: (cat) => setState(() => _selectedCategory = cat),
              outerPadding: const EdgeInsets.symmetric(horizontal: 20),
              height: 44,
              fontSize: 12,
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 16)),

          // Menu items list
          if (filtered.isEmpty)
            const SliverToBoxAdapter(
              child: KGEmptyState(
                icon: Icons.coffee_rounded,
                title: 'Belum Ada Menu',
                message: 'Tambahkan menu baru dengan tombol + di atas',
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) {
                  final item = filtered[i];
                  return Padding(
                    padding: EdgeInsets.fromLTRB(
                        20, 0, 20, i == filtered.length - 1 ? 100 : 12),
                    child: _MenuCard(item: item),
                  );
                },
                childCount: filtered.length,
              ),
            ),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final MenuItemModel item;
  const _MenuCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final marginPct = item.marginPercent.toStringAsFixed(0);
    final menuProvider = context.read<MenuProvider>();

    return KGCard(
      child: Row(
        children: [
          // Image
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: MenuImage(
              imageUrl: item.imageUrl,
              menuName: item.name,
              category: item.category,
              width: 80,
              height: 80,
              fit: BoxFit.cover,
              placeholder: Container(
                width: 80,
                height: 80,
                color: AppTheme.bgCardElevated,
                child: const Icon(Icons.coffee_rounded,
                    color: AppTheme.textDim, size: 32),
              ),
            ),
          ),
          const SizedBox(width: 14),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textMain,
                        ),
                      ),
                    ),
                    KGBadge.category(item.category),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  Formatters.rupiah(item.price),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textMain,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Modal: ${Formatters.rupiah(item.cost)} • Margin $marginPct%',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textDim,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () async {
                        final nextAvailable = !item.available;
                        try {
                          await menuProvider.updateItem(
                              item.copyWith(available: nextAvailable));
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Gagal mengubah status menu: $e'),
                                backgroundColor: AppTheme.danger,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        }
                      },
                      child: item.available
                          ? KGBadge.success('Tersedia')
                          : KGBadge.danger('Nonaktif'),
                    ),
                    const Spacer(),
                    // Edit
                    _IconAction(
                      icon: Icons.edit_rounded,
                      color: AppTheme.info,
                      onTap: () => _showMenuFormSheet(context, item: item),
                    ),
                    const SizedBox(width: 8),
                    // Delete
                    _IconAction(
                      icon: Icons.delete_rounded,
                      color: AppTheme.danger,
                      onTap: () async {
                        final ok = await _confirmDelete(context, item.name);
                        if (ok == true) {
                          try {
                            await menuProvider.deleteItem(item.id);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Menu "${item.name}" berhasil dihapus!'),
                                  backgroundColor: AppTheme.success,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Gagal menghapus menu: $e'),
                                  backgroundColor: AppTheme.danger,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          }
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<bool?> _confirmDelete(BuildContext context, String name) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        title: const Text('Hapus Menu?',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: Text('Menu "$name" akan dihapus permanen dari sistem.'),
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
}

// ─── Add/Edit Menu Bottom Sheet ────────────────────────────────────────────────
void _showMenuFormSheet(BuildContext context, {MenuItemModel? item}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _MenuFormSheet(item: item),
  );
}

class _MenuFormSheet extends StatefulWidget {
  final MenuItemModel? item;
  const _MenuFormSheet({this.item});

  @override
  State<_MenuFormSheet> createState() => _MenuFormSheetState();
}

class _MenuFormSheetState extends State<_MenuFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _costCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _imageCtrl;
  String _category = 'Espresso Based';
  bool _available = true;
  bool _isLoading = false;
  bool _isUploadingImage = false;

  final _storageService = StorageService();
  XFile? _selectedImageFile;
  Uint8List? _selectedImageBytes;
  String _existingImageUrl = '';

  bool get isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final m = widget.item;
    _nameCtrl = TextEditingController(text: m?.name ?? '');
    _priceCtrl = TextEditingController(text: m?.price.toString() ?? '');
    _costCtrl = TextEditingController(text: m?.cost.toString() ?? '');
    _descCtrl = TextEditingController(text: m?.description ?? '');
    _existingImageUrl = m?.imageUrl ?? '';
    _imageCtrl = TextEditingController(
      text: _existingImageUrl.startsWith('data:image') ? '' : _existingImageUrl,
    );
    _category = m?.category ?? 'Espresso Based';
    _available = m?.available ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _costCtrl.dispose();
    _descCtrl.dispose();
    _imageCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final file = await _storageService.pickImage(source: source);
    if (file != null) {
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selectedImageFile = file;
        _selectedImageBytes = bytes;
      });
    }
  }

  Future<void> _save() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      String finalImageUrl = _imageCtrl.text.trim().isNotEmpty
          ? _imageCtrl.text.trim()
          : _existingImageUrl;
      if (_selectedImageFile != null) {
        setState(() => _isUploadingImage = true);
        try {
          finalImageUrl = await _storageService.uploadMenuImage(
            _selectedImageFile!,
            preloadedBytes: _selectedImageBytes,
            customMenuId: widget.item?.id,
          );
        } finally {
          if (mounted) setState(() => _isUploadingImage = false);
        }
      }

      if (!mounted) return;
      final parsedPrice = int.tryParse(_priceCtrl.text.trim());
      if (parsedPrice == null || parsedPrice <= 0) {
        throw Exception('Harga jual harus berupa angka lebih dari 0.');
      }
      final rawCost = _costCtrl.text.trim();
      final parsedCost = rawCost.isEmpty ? 0 : int.tryParse(rawCost);
      if (parsedCost == null || parsedCost < 0) {
        throw Exception('Modal HPP harus berupa angka valid.');
      }

      final resolvedFallback = MenuAssetCatalog.matchAssetForMenu(
        menuName: _nameCtrl.text.trim(),
        category: _category,
      );
      final menuProvider = context.read<MenuProvider>();
      final newItem = MenuItemModel(
        id: widget.item?.id ?? '',
        name: _nameCtrl.text.trim(),
        category: _category,
        price: parsedPrice,
        cost: parsedCost,
        description: _descCtrl.text.trim(),
        imageUrl: finalImageUrl.isNotEmpty
            ? finalImageUrl
            : (resolvedFallback ?? ''),
        available: _available,
      );

      if (isEditing) {
        await menuProvider.updateItem(newItem);
      } else {
        await menuProvider.addItem(newItem);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEditing
                ? 'Menu "${newItem.name}" berhasil diperbarui!'
                : 'Menu "${newItem.name}" berhasil disimpan!'),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Gagal menyimpan menu: ${e.toString().replaceAll("Exception: ", "")}'),
            backgroundColor: AppTheme.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (ctx, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.textDim,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text(
                    isEditing ? 'Edit Menu' : 'Tambah Menu Baru',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppTheme.borderColor),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.all(20),
                  children: [
                    _FormField(
                      label: 'Nama Menu',
                      controller: _nameCtrl,
                      hint: 'Kopi Susu Gula Aren',
                      onChanged: (_) => setState(() {}),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
                    ),
                    const SizedBox(height: 16),
                    // Category selector
                    const Text('Kategori',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textMuted)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: ['Espresso Based', 'Non-Coffee', 'Snack']
                          .map(
                            (cat) => GestureDetector(
                              onTap: () => setState(() => _category = cat),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: _category == cat
                                      ? AppTheme.primary
                                      : AppTheme.bgCardElevated,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _category == cat
                                        ? AppTheme.primary
                                        : AppTheme.borderColor,
                                  ),
                                ),
                                child: Text(
                                  cat,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _category == cat
                                        ? AppTheme.textMain
                                        : AppTheme.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _FormField(
                            label: 'Harga Jual (Rp)',
                            controller: _priceCtrl,
                            hint: '15000',
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Harga wajib diisi';
                              }
                              final parsed = int.tryParse(v.trim());
                              if (parsed == null || parsed <= 0) {
                                return 'Masukkan angka > 0';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _FormField(
                            label: 'Modal HPP (Rp)',
                            controller: _costCtrl,
                            hint: '7000',
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return null;
                              final parsed = int.tryParse(v.trim());
                              if (parsed == null || parsed < 0) {
                                return 'Angka tidak valid';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _FormField(
                      label: 'Deskripsi Produk',
                      controller: _descCtrl,
                      hint: 'Penjelasan singkat rasa & bahan...',
                      maxLines: 2,
                    ),
                    const SizedBox(height: 16),
                    const Text('Foto Menu / Produk',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textMuted)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.bgCardElevated,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.borderColor),
                      ),
                      child: Column(
                        children: [
                          // Preview Area
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              height: 140,
                              width: double.infinity,
                              color: AppTheme.bgMain,
                              child: _selectedImageBytes != null
                                  ? Image.memory(
                                      _selectedImageBytes!,
                                      fit: BoxFit.cover,
                                    )
                                  : (_imageCtrl.text.trim().isNotEmpty ||
                                          _existingImageUrl.isNotEmpty ||
                                          MenuAssetCatalog.matchAssetForMenu(
                                                menuName: _nameCtrl.text,
                                                category: _category,
                                              ) !=
                                              null)
                                      ? MenuImage(
                                          imageUrl:
                                              _imageCtrl.text.trim().isNotEmpty
                                                  ? _imageCtrl.text.trim()
                                                  : _existingImageUrl,
                                          menuName: _nameCtrl.text,
                                          category: _category,
                                          fit: BoxFit.cover,
                                          placeholder: const Center(
                                            child: Icon(
                                                Icons.broken_image_rounded,
                                                color: AppTheme.textDim,
                                                size: 36),
                                          ),
                                        )
                                      : const Center(
                                          child: Column(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(Icons.add_a_photo_outlined,
                                                  color: AppTheme.textDim, size: 36),
                                              SizedBox(height: 6),
                                              Text('Belum ada foto',
                                                  style: TextStyle(
                                                      color: AppTheme.textDim,
                                                      fontSize: 12)),
                                            ],
                                          ),
                                        ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Picker Action Buttons
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: const Color(0xFFF8FAFC),
                                    foregroundColor: AppTheme.textMain,
                                    side: const BorderSide(
                                        color: Color(0xFFE2E8F0), width: 1.2),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 11),
                                  ),
                                  onPressed: () =>
                                      _pickImage(ImageSource.gallery),
                                  icon: const Icon(Icons.photo_library_outlined,
                                      size: 16, color: AppTheme.textMain),
                                  label: const Text(
                                    'Dari Galeri',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textMain),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: const Color(0xFFF8FAFC),
                                    foregroundColor: AppTheme.textMain,
                                    side: const BorderSide(
                                        color: Color(0xFFE2E8F0), width: 1.2),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 11),
                                  ),
                                  onPressed: () =>
                                      _pickImage(ImageSource.camera),
                                  icon: const Icon(Icons.camera_alt_outlined,
                                      size: 16, color: AppTheme.textMain),
                                  label: const Text(
                                    'Ambil Foto',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textMain),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_selectedImageBytes != null) ...[
                            const SizedBox(height: 6),
                            TextButton.icon(
                              onPressed: () {
                                setState(() {
                                  _selectedImageFile = null;
                                  _selectedImageBytes = null;
                                });
                              },
                              icon: const Icon(Icons.close_rounded, size: 14, color: AppTheme.danger),
                              label: const Text('Batalkan Foto Baru',
                                  style: TextStyle(fontSize: 11, color: AppTheme.danger)),
                            ),
                          ],
                          const SizedBox(height: 12),
                          // Katalog Cup Resmi Jurnalku
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Katalog Cup Jurnalku',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textMain,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 86,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: MenuAssetCatalog.presets.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (ctx, i) {
                                final preset = MenuAssetCatalog.presets[i];
                                final currentResolved =
                                    MenuAssetCatalog.resolveImageSource(
                                  imageUrl: _imageCtrl.text.trim().isNotEmpty
                                      ? _imageCtrl.text.trim()
                                      : _existingImageUrl,
                                  menuName: _nameCtrl.text,
                                  category: _category,
                                );
                                final isPicked = _selectedImageBytes == null &&
                                    currentResolved == preset.assetPath;
                                return SmoothPressScale(
                                  pressedScale: 0.94,
                                  onTap: () {
                                    setState(() {
                                      _selectedImageFile = null;
                                      _selectedImageBytes = null;
                                      _existingImageUrl = preset.assetPath;
                                      _imageCtrl.text = preset.assetPath;
                                    });
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    width: 78,
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: AppTheme.bgCard,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isPicked
                                            ? AppTheme.yellowDark
                                            : AppTheme.borderColor,
                                        width: isPicked ? 2.0 : 1.0,
                                      ),
                                      boxShadow: isPicked
                                          ? [
                                              BoxShadow(
                                                color: AppTheme.primary
                                                    .withValues(alpha: 0.35),
                                                blurRadius: 6,
                                                offset: const Offset(0, 2),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: Column(
                                      children: [
                                        Expanded(
                                          child: Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                child: Image.asset(
                                                  preset.assetPath,
                                                  fit: BoxFit.cover,
                                                  cacheWidth: 160,
                                                ),
                                              ),
                                              if (isPicked)
                                                Positioned(
                                                  top: 3,
                                                  right: 3,
                                                  child: Container(
                                                    width: 16,
                                                    height: 16,
                                                    decoration: const BoxDecoration(
                                                      color: AppTheme.primary,
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: const Icon(
                                                      Icons.check_rounded,
                                                      size: 11,
                                                      color: AppTheme.textMain,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          preset.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textMain,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 10),
                          // Optional manual URL fallback
                          _FormField(
                            label: 'Atau Masukkan URL / Path Gambar Manual',
                            controller: _imageCtrl,
                            hint: 'assets/images/menus/... atau https://...',
                            keyboardType: TextInputType.url,
                            onChanged: (_) => setState(() {}),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Availability toggle
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.bgCardElevated,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.borderColor),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.toggle_on_rounded,
                              color: AppTheme.textMuted, size: 20),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text('Status Tersedia di Semua Gerobak',
                                style: TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w600)),
                          ),
                          Switch(
                            value: _available,
                            onChanged: (v) => setState(() => _available = v),
                            activeThumbColor: AppTheme.success,
                            activeTrackColor: AppTheme.successBg,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    KGPrimaryButton(
                      text: _isUploadingImage
                          ? 'Mengupload Foto...'
                          : (isEditing ? 'Simpan Perubahan' : 'Tambah Menu'),
                      icon: isEditing ? Icons.save_rounded : Icons.add_rounded,
                      onPressed: _save,
                      isLoading: _isLoading,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final int maxLines;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  const _FormField({
    required this.label,
    required this.controller,
    this.hint,
    this.keyboardType,
    this.validator,
    this.maxLines = 1,
    this.inputFormatters,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
              fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textMuted),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          maxLines: maxLines,
          style: const TextStyle(
              color: AppTheme.textMain, fontSize: 14, fontWeight: FontWeight.w500),
          decoration: InputDecoration(hintText: hint),
          validator: validator,
        ),
      ],
    );
  }
}

class _AddMenuFAB extends StatelessWidget {
  final VoidCallback onSaved;
  const _AddMenuFAB({required this.onSaved});

  @override
  Widget build(BuildContext context) {
    return SmoothPressScale(
      onTap: () => _showMenuFormSheet(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.primary,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, size: 16, color: AppTheme.textMain),
            SizedBox(width: 5),
            Text(
              'Tambah Menu',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textMain),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _IconAction(
      {required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SmoothPressScale(
      pressedScale: 0.90,
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: color, size: 16),
      ),
    );
  }
}
