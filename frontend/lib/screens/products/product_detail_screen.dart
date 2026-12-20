import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../l10n/app_strings.dart';
import '../../models/product.dart';
import '../../models/transaction_type.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/product_detail_provider.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/global_refresh_mixin.dart';
import '../../widgets/loading_state.dart';
import '../../widgets/page_header.dart';
import '../../widgets/product_image.dart';
import '../../widgets/section_card.dart';
import '../../widgets/stock_badge.dart';
import '../../widgets/stock_movement_dialog.dart';
import '../../widgets/transaction_table.dart';
import 'product_form_dialog.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.productId});

  final int productId;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen>
    with GlobalRefreshMixin<ProductDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ProductDetailProvider>().load(widget.productId);
      }
    });
  }

  @override
  Future<void> onGlobalRefresh() {
    return context.read<ProductDetailProvider>().refresh();
  }

  Future<void> _openEdit(Product product) async {
    final s = AppStrings.read(context);
    final result = await showProductFormDialog(context, product: product);
    if (!mounted || result?.saved != true) return;
    showAppSnackBar(
      context,
      result!.localizedMessage(s, created: false),
      isSuccess: !result.hasImageFailure,
      isError: result.hasImageFailure,
    );
    await context.read<ProductDetailProvider>().refresh();
    if (mounted) context.read<DashboardProvider>().refresh();
  }

  Future<void> _openStockMovement(Product product, TransactionType type) async {
    final s = AppStrings.read(context);
    final result = await showStockMovementDialog(
      context,
      product: product,
      initialType: type,
    );
    if (!mounted || result == null) return;

    final isIn = result.transaction.type.isStockIn;
    showAppSnackBar(
      context,
      s.stockMovedSuccess(
        isIn,
        AppFormatters.number(result.transaction.quantity),
        product.name,
      ),
      isSuccess: true,
    );
    await context.read<ProductDetailProvider>().refresh();
    if (mounted) context.read<DashboardProvider>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductDetailProvider>();
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    final s = AppStrings.of(context);
    final product = provider.product;
    final compact = MediaQuery.sizeOf(context).width < 700;

    if (provider.loading && product == null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: LoadingState(message: s.loadingProductDetail),
      );
    }

    if (provider.notFound) {
      return SingleChildScrollView(
        padding: EdgeInsets.all(compact ? 16 : 28),
        child: SectionCard(
          child: EmptyState(
            icon: Icons.search_off_rounded,
            title: s.productNotFoundTitle,
            message: s.productNotFoundMessage,
            actionLabel: s.backToList,
            onAction: () => context.go('/products'),
          ),
        ),
      );
    }

    if (provider.error != null && product == null) {
      return SingleChildScrollView(
        padding: EdgeInsets.all(compact ? 16 : 28),
        child: SectionCard(
          child: ErrorState(
            message: provider.error!,
            onRetry: () =>
                context.read<ProductDetailProvider>().load(widget.productId),
          ),
        ),
      );
    }

    if (product == null) {
      return const SizedBox.shrink();
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(compact ? 16 : 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: product.name,
                subtitle:
                    '${product.sku} • ${s.categoryDisplayName(product.categoryName)}',
                actions: [
                  OutlinedButton.icon(
                    onPressed: () => context.go('/products'),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: Text(s.back),
                  ),
                  if (isAdmin)
                    OutlinedButton.icon(
                      onPressed: () => _openEdit(product),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: Text(s.edit),
                    ),
                  FilledButton.icon(
                    onPressed: () =>
                        _openStockMovement(product, TransactionType.stockIn),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(s.stockIn),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (provider.loading)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              if (provider.error != null) ...[
                _InlineErrorBanner(
                  message: provider.error!,
                  onRetry: () => context.read<ProductDetailProvider>().load(
                    widget.productId,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              SectionCard(
                title: s.productImageTitle,
                subtitle: product.hasImage
                    ? s.productImagePresent
                    : s.productImageMissing,
                child: Center(
                  child: ProductImage(
                    imageUrl: product.imageUrl,
                    width: compact ? 220 : 300,
                    height: compact ? 220 : 300,
                    borderRadius: 14,
                    targetWidth: 960,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  final infoCard = SectionCard(
                    title: s.productInfoTitle,
                    subtitle: s.productInfoSubtitle,
                    child: Column(
                      children: [
                        _InfoRow(label: s.skuCodeLabel, value: product.sku),
                        _InfoRow(
                          label: s.productNameLabel,
                          value: product.name,
                        ),
                        _InfoRow(
                          label: s.categoryLabel,
                          value: s.categoryDisplayName(product.categoryName),
                        ),
                        _InfoRow(
                          label: s.colUnitPrice,
                          value: AppFormatters.currency(product.unitPrice),
                        ),
                        _InfoRow(
                          label: s.reorderLevelLabel,
                          value: s.unitsCount(
                            AppFormatters.number(product.reorderLevel),
                          ),
                        ),
                        _InfoRow(
                          label: s.createdAtLabel,
                          value: AppFormatters.dateTime(product.createdAt),
                          isLast: true,
                        ),
                      ],
                    ),
                  );

                  final stockCard = SectionCard(
                    title: s.stockStatusTitle,
                    subtitle: s.stockStatusSubtitle,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.currentAvailable,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    AppFormatters.number(product.quantity),
                                    style: const TextStyle(
                                      fontSize: 34,
                                      fontWeight: FontWeight.w700,
                                      height: 1.1,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      s.unitsLabel,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              StockBadge(status: product.stockStatus),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.success,
                          ),
                          onPressed: () => _openStockMovement(
                            product,
                            TransactionType.stockIn,
                          ),
                          icon: const Icon(Icons.south_west_rounded, size: 18),
                          label: Text(s.stockIn),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () => _openStockMovement(
                            product,
                            TransactionType.stockOut,
                          ),
                          icon: const Icon(Icons.north_east_rounded, size: 18),
                          label: Text(s.stockOut),
                        ),
                      ],
                    ),
                  );

                  if (!wide) {
                    return Column(
                      children: [
                        infoCard,
                        const SizedBox(height: 16),
                        stockCard,
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 2, child: infoCard),
                      const SizedBox(width: 16),
                      Expanded(child: stockCard),
                    ],
                  );
                },
              ),
              if (product.description != null) ...[
                const SizedBox(height: 16),
                SectionCard(
                  title: s.productDescriptionTitle,
                  child: Text(
                    product.description!,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SectionCard(
                title: s.productHistoryTitle,
                subtitle: s.productHistorySubtitle,
                trailing: TextButton.icon(
                  onPressed: () =>
                      context.go('/inventory?productId=${product.id}'),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: Text(s.viewAll),
                ),
                flush: true,
                child: provider.transactions.isEmpty
                    ? EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: s.noProductTransactionsTitle,
                        message: s.noProductTransactionsMessage,
                      )
                    : TransactionTable(
                        transactions: provider.transactions,
                        showProduct: false,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 150,
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!isLast) const Divider(height: 1),
      ],
    );
  }
}

class _InlineErrorBanner extends StatelessWidget {
  const _InlineErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.danger,
            size: 19,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.danger, fontSize: 12),
            ),
          ),
          TextButton(onPressed: onRetry, child: Text(s.retry)),
        ],
      ),
    );
  }
}
