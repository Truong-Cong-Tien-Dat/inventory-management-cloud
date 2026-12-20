import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../l10n/app_strings.dart';
import '../models/product.dart';
import 'product_image.dart';
import 'stock_badge.dart';

class ProductTable extends StatelessWidget {
  const ProductTable({
    super.key,
    required this.products,
    required this.onOpen,
    this.onEdit,
    this.onDelete,
  });

  final List<Product> products;
  final ValueChanged<Product> onOpen;
  final ValueChanged<Product>? onEdit;
  final ValueChanged<Product>? onDelete;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final canMutate = onEdit != null || onDelete != null;
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              showCheckboxColumn: false,
              headingRowHeight: 50,
              dataRowMinHeight: 62,
              dataRowMaxHeight: 76,
              horizontalMargin: 20,
              columnSpacing: 28,
              headingRowColor: const WidgetStatePropertyAll(
                AppColors.surfaceMuted,
              ),
              border: const TableBorder(
                horizontalInside: BorderSide(color: AppColors.borderSubtle),
              ),
              columns: [
                DataColumn(label: Text(s.colSku)),
                DataColumn(label: Text(s.colProduct)),
                DataColumn(label: Text(s.colCategory)),
                DataColumn(label: Text(s.colUnitPrice)),
                DataColumn(label: Text(s.colStock)),
                DataColumn(label: Text(s.colStatus)),
                if (canMutate) DataColumn(label: Text(s.colActions)),
              ],
              rows: products.map((product) {
                return DataRow(
                  onSelectChanged: (_) => onOpen(product),
                  cells: [
                    DataCell(
                      Text(
                        product.sku,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    DataCell(
                      SizedBox(
                        width: 280,
                        child: Row(
                          children: [
                            ProductImage(
                              imageUrl: product.imageUrl,
                              width: 48,
                              height: 48,
                              targetWidth: 120,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  if (product.description != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      product.description!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        s.categoryDisplayName(product.categoryName),
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                    DataCell(
                      Text(
                        AppFormatters.currency(product.unitPrice),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    DataCell(
                      Text(
                        AppFormatters.number(product.quantity),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    DataCell(
                      StockBadge(status: product.stockStatus, compact: true),
                    ),
                    if (canMutate)
                      DataCell(
                        _ProductActions(
                          onEdit: onEdit,
                          onDelete: onDelete,
                          product: product,
                        ),
                      ),
                  ],
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }
}

class _ProductActions extends StatelessWidget {
  const _ProductActions({
    required this.product,
    this.onEdit,
    this.onDelete,
  });

  final Product product;
  final ValueChanged<Product>? onEdit;
  final ValueChanged<Product>? onDelete;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return PopupMenuButton<String>(
      tooltip: s.actions,
      icon: const Icon(Icons.more_horiz_rounded),
      onSelected: (value) {
        if (value == 'edit') {
          onEdit?.call(product);
        } else if (value == 'delete') {
          onDelete?.call(product);
        }
      },
      itemBuilder: (context) => [
        if (onEdit != null)
          PopupMenuItem(
            value: 'edit',
            child: Row(
              children: [
                const Icon(Icons.edit_outlined, size: 18),
                const SizedBox(width: 10),
                Text(s.edit),
              ],
            ),
          ),
        if (onDelete != null)
          PopupMenuItem(
            value: 'delete',
            child: Row(
              children: [
                const Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: AppColors.danger,
                ),
                const SizedBox(width: 10),
                Text(
                  s.deleteProduct,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
