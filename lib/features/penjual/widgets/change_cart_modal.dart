import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kg_widgets.dart';

/// Modal bersama untuk memilih / berpindah gerobak aktif Penjual
/// (dipakai oleh PenjualDashboardTab dan PenjualPosTab).
void showChangeCartModal(
  BuildContext context, {
  String? currentCartId,
  VoidCallback? onCartSwitched,
}) {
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
                                    : AppTheme.bgCardElevated
                                        .withValues(alpha: 0.6)),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.textMain
                                  : (canSelect
                                      ? AppTheme.borderColor
                                      : AppTheme.borderColor
                                          .withValues(alpha: 0.5)),
                              width: isSelected ? 1.5 : 1.0,
                            ),
                            boxShadow: isSelected ? AppTheme.cardShadow : null,
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 2),
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppTheme.primary
                                    : (canSelect
                                        ? AppTheme.bgCardElevated
                                        : AppTheme.bgCardElevated
                                            .withValues(alpha: 0.6)),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.shopping_cart_rounded,
                                color: isSelected
                                    ? Colors.black
                                    : (canSelect
                                        ? AppTheme.textMain
                                        : AppTheme.textDim),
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
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w600,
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
                                  color: canSelect
                                      ? AppTheme.textMuted
                                      : AppTheme.textDim,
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
                                if (currentCartId != null &&
                                    currentCartId != c.id) {
                                  final oldCart =
                                      cartMgr.findById(currentCartId);
                                  if (oldCart != null &&
                                      oldCart.sellerId == user?.uid) {
                                    await cartMgr.updateCart(oldCart.copyWith(
                                      sellerId: '',
                                      sellerName: '',
                                      clearSeller: true,
                                    ));
                                  }
                                }

                                await auth.updateCartAssignment(c.id);
                                if (user != null) {
                                  await cartMgr.updateCart(c.copyWith(
                                    sellerId: user.uid,
                                    sellerName: user.name,
                                  ));
                                }

                                onCartSwitched?.call();

                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Berhasil beralih ke "${c.name}"',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      backgroundColor: AppTheme.success,
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content:
                                          Text('Gagal beralih gerobak: $e'),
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
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    },
  );
}
