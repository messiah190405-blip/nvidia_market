import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/market_models.dart';
import '../state/market_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/connection_sheet.dart';
import '../widgets/nvidia_svgs.dart';
import '../widgets/slip_viewer_sheet.dart';

final _currency = NumberFormat.currency(symbol: '\$');

class ShowroomScreen extends StatelessWidget {
  const ShowroomScreen({super.key, required this.controller});

  final MarketController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final products = controller.filteredProducts;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 1060;
        final gridCrossAxis = constraints.maxWidth >= 1380
            ? 3
            : constraints.maxWidth >= 720
                ? 2
                : 1;

        final catalogPane = CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ShowroomHeroBanner(controller: controller),
                    const SizedBox(height: 14),
                    _SearchAndCategoriesBar(controller: controller),
                  ],
                ),
              ),
            ),
            if (products.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 40,
                          color: p.inkMuted,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No Nvidia hardware matches that filter.',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: () {
                            controller.setSelectedCategory(null);
                            controller.setMarketSearch('');
                            if (controller.inStockOnly) {
                              controller.toggleInStockOnly();
                            }
                          },
                          child: const Text('Reset Filters'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 96),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: gridCrossAxis,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: 342,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _ProductCard(
                      product: products[index],
                      controller: controller,
                    ),
                    childCount: products.length,
                  ),
                ),
              ),
          ],
        );

        if (isWide) {
          return Row(
            children: [
              Expanded(child: catalogPane),
              Container(
                width: 340,
                decoration: BoxDecoration(
                  color: p.surfaceCard,
                  border: Border(left: BorderSide(color: p.borderHairline)),
                ),
                child: _MarketBasketPanel(controller: controller),
              ),
            ],
          );
        }

        return Stack(
          children: [
            catalogPane,
            if (controller.cart.isNotEmpty)
              Positioned(
                left: 14,
                right: 14,
                bottom: 12,
                child: _MobileBasketBar(controller: controller),
              ),
          ],
        );
      },
    );
  }
}

class _ShowroomHeroBanner extends StatelessWidget {
  const _ShowroomHeroBanner({required this.controller});

  final MarketController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final client = controller.activeClient;

    return Container(
      decoration: BoxDecoration(
        color: p.surfaceCard,
        borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
        border: Border.all(color: p.borderHairline),
      ),
      child: Column(
        children: [
          Container(
            height: 3,
            decoration: BoxDecoration(
              color: p.signalGreen,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(NvidiaPalette.radiusCard),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: LayoutBuilder(
              builder: (context, box) {
                final isWide = box.maxWidth >= 680;
                final brandRow = Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const NvidiaMarketLogoSvg(size: 46),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: p.surfaceHighlight,
                                  borderRadius: BorderRadius.circular(
                                    NvidiaPalette.radiusTag,
                                  ),
                                ),
                                child: Text(
                                  'AUTHORIZED SILICON EXCHANGE',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: p.signalGreenDeep,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              if (client != null)
                                InkWell(
                                  onTap: () => showConnectionAndRoleSheet(
                                    context,
                                    controller,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    NvidiaPalette.radiusTag,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 2,
                                    ),
                                    child: Text(
                                      'Client: ${client.fullName} ▾',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: p.inkSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Nvidia Silicon Showroom',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Acquire Blackwell RTX GPUs, DGX Spark nodes, or route components straight to Rig Builder with dual in-app & email slips.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                );

                final actions = Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () =>
                          controller.setTab(AppWorkspaceTab.builder),
                      icon: const Icon(Icons.memory_rounded, size: 17),
                      label: const Text('Rig Builder'),
                    ),
                    FilledButton.icon(
                      onPressed: () =>
                          controller.setTab(AppWorkspaceTab.slips),
                      icon: const Icon(Icons.receipt_long_rounded, size: 17),
                      label: Text('Slips (${controller.slips.length})'),
                    ),
                  ],
                );

                if (isWide) {
                  return Row(
                    children: [
                      Expanded(child: brandRow),
                      const SizedBox(width: 16),
                      actions,
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    brandRow,
                    const SizedBox(height: 12),
                    actions,
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchAndCategoriesBar extends StatelessWidget {
  const _SearchAndCategoriesBar({required this.controller});

  final MarketController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final narrow = box.maxWidth < 620;
            final searchField = TextField(
              onChanged: controller.setMarketSearch,
              decoration: InputDecoration(
                hintText:
                    'Search GPUs, Blackwell, Jetson, SKU, or architecture...',
                prefixIcon: Icon(Icons.search_rounded, color: p.inkMuted),
                suffixIcon: controller.marketSearch.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () => controller.setMarketSearch(''),
                      )
                    : null,
              ),
            );

            final sortControl = Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: p.surfaceCard,
                borderRadius: BorderRadius.circular(NvidiaPalette.radiusControl),
                border: Border.all(color: p.borderHairline),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<ShowroomSortOption>(
                  isExpanded: narrow,
                  value: controller.sortOption,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.inkPrimary,
                  ),
                  dropdownColor: p.surfaceCard,
                  items: ShowroomSortOption.values
                      .map(
                        (opt) => DropdownMenuItem(
                          value: opt,
                          child: Text(
                            opt.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) controller.setSortOption(v);
                  },
                ),
              ),
            );

            final stockChip = FilterChip(
              selected: controller.inStockOnly,
              label: const Text('In Stock'),
              onSelected: (_) => controller.toggleInStockOnly(),
            );

            if (narrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  searchField,
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: sortControl),
                      const SizedBox(width: 8),
                      stockChip,
                    ],
                  ),
                ],
              );
            }

            return Row(
              children: [
                Expanded(child: searchField),
                const SizedBox(width: 10),
                sortControl,
                const SizedBox(width: 8),
                stockChip,
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _CategoryTab(
                label: 'All Hardware',
                selected: controller.selectedCategorySlug == null,
                onTap: () => controller.setSelectedCategory(null),
              ),
              ...controller.categories.map(
                (cat) => Padding(
                  padding: const EdgeInsets.only(left: 7),
                  child: _CategoryTab(
                    label: cat.name,
                    selected: controller.selectedCategorySlug == cat.slug,
                    onTap: () => controller.setSelectedCategory(cat.slug),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryTab extends StatelessWidget {
  const _CategoryTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(NvidiaPalette.radiusInner),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? p.signalGreen : p.surfaceCard,
          borderRadius: BorderRadius.circular(NvidiaPalette.radiusInner),
          border: Border.all(
            color: selected ? p.signalGreen : p.borderHairline,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected
                ? (p.isDark ? const Color(0xFF0C0F0C) : Colors.white)
                : p.inkSecondary,
          ),
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.controller});

  final NvidiaProduct product;
  final MarketController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final inCart = controller.cart
        .where((e) => e.product.id == product.id)
        .fold<int>(0, (sum, e) => sum + e.quantity);
    final outOfStock = product.stockQuantity <= 0;

    return InkWell(
      onTap: () => _showProductDetailSheet(context, product, controller),
      borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.surfaceCard,
          borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
          border: Border.all(
            color: inCart > 0 ? p.signalGreen : p.borderHairline,
            width: inCart > 0 ? 1.4 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 92,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: p.surfaceElevated,
                borderRadius: BorderRadius.circular(NvidiaPalette.radiusInner),
                border: Border.all(color: p.borderHairline),
              ),
              child: Row(
                children: [
                  ProductHardwareSvg(
                    assetKey: product.svgAssetKey,
                    width: 90,
                    height: 62,
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      StockStatusBadge(
                        status: product.stockStatus,
                        quantity: product.stockQuantity,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: p.surfaceCard,
                          borderRadius: BorderRadius.circular(
                            NvidiaPalette.radiusTag,
                          ),
                          border: Border.all(color: p.borderHairline),
                        ),
                        child: Text(
                          product.architecture,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: p.inkSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 11),
            Text(
              '${product.series} • ${product.sku}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
                color: p.inkMuted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              product.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 3),
            Text(
              product.shortTagline,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: p.inkSecondary),
            ),
            const Spacer(),
            Wrap(
              spacing: 5,
              runSpacing: 4,
              children: [
                if (product.vramGb > 0) _SpecChip('${product.vramGb} GB VRAM'),
                if (product.wattageTdp > 0)
                  _SpecChip('${product.wattageTdp}W TDP'),
                if (product.interfaceSlot.isNotEmpty)
                  _SpecChip(product.interfaceSlot),
              ],
            ),
            const SizedBox(height: 11),
            Divider(color: p.borderHairline),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _currency.format(product.unitPrice),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: p.inkPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.outlined(
                  tooltip: 'Load into Rig Builder',
                  style: IconButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        NvidiaPalette.radiusControl,
                      ),
                    ),
                  ),
                  onPressed: outOfStock
                      ? null
                      : () {
                          controller.sendProductToBuilder(product);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${product.name} loaded into Rig Builder.',
                              ),
                            ),
                          );
                        },
                  icon: const Icon(Icons.tune_rounded, size: 17),
                ),
                const SizedBox(width: 6),
                FilledButton.icon(
                  onPressed: outOfStock
                      ? null
                      : () => controller.addToCart(product),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(Icons.add_shopping_cart_rounded, size: 15),
                  label: Text(inCart > 0 ? 'Bag ($inCart)' : 'Acquire'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SpecChip extends StatelessWidget {
  const _SpecChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(NvidiaPalette.radiusTag),
        border: Border.all(color: p.borderHairline),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: p.inkSecondary,
        ),
      ),
    );
  }
}

class _MarketBasketPanel extends StatelessWidget {
  const _MarketBasketPanel({required this.controller});

  final MarketController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final items = controller.cart;
    final tax = controller.cartSubtotal * 0.0825;
    final total = controller.cartSubtotal + tax;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 12, 12),
          child: Row(
            children: [
              Icon(Icons.shopping_bag_outlined, color: p.signalGreenDeep),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Acquisition Basket',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (items.isNotEmpty)
                TextButton(
                  onPressed: controller.clearCart,
                  child: const Text('Clear'),
                ),
            ],
          ),
        ),
        Divider(color: p.borderHairline),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 36,
                          color: p.inkMuted,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Basket is empty',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Add Nvidia GPUs or components to check out with automatic slip & customer email generation.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: p.inkMuted),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final line = items[idx];
                    return Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: p.surfaceElevated,
                        borderRadius: BorderRadius.circular(
                          NvidiaPalette.radiusCard,
                        ),
                        border: Border.all(color: p.borderHairline),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  line.product.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: p.inkPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                _currency.format(line.lineTotal),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: p.signalGreenDeep,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text(
                                '${_currency.format(line.product.unitPrice)} ea',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: p.inkSecondary,
                                ),
                              ),
                              const Spacer(),
                              _QtyButton(
                                icon: Icons.remove_rounded,
                                onTap: () => controller.updateCartQuantity(
                                  line.product.id,
                                  line.quantity - 1,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                child: Text(
                                  '${line.quantity}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              _QtyButton(
                                icon: Icons.add_rounded,
                                onTap: line.quantity >= line.product.stockQuantity
                                    ? null
                                    : () => controller.updateCartQuantity(
                                        line.product.id,
                                        line.quantity + 1,
                                      ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.surfaceCard,
            border: Border(top: BorderSide(color: p.borderHairline)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Subtotal',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.inkSecondary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _currency.format(controller.cartSubtotal),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Est. Tax (8.25%)',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.inkMuted),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _currency.format(tax),
                    style: TextStyle(color: p.inkSecondary),
                  ),
                ],
              ),
              const Divider(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Total',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _currency.format(total),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: p.signalGreenDeep,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: items.isEmpty || controller.isBusy
                      ? null
                      : () => _openCheckout(context, controller),
                  icon: const Icon(Icons.receipt_rounded, size: 17),
                  label: const Text('Checkout & Issue Slip'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MobileBasketBar extends StatelessWidget {
  const _MobileBasketBar({required this.controller});

  final MarketController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
      color: p.inkPrimary,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.shopping_bag_rounded, color: p.signalGreen),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${controller.cartItemCount} item(s) in basket',
                    style: TextStyle(
                      color: p.canvas,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    'Subtotal ${_currency.format(controller.cartSubtotal)}',
                    style: TextStyle(
                      color: p.canvas.withValues(alpha: 0.78),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () {
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => SizedBox(
                    height: 480,
                    child: _MarketBasketPanel(controller: controller),
                  ),
                );
              },
              child: Text('Review', style: TextStyle(color: p.signalGreen)),
            ),
            const SizedBox(width: 6),
            FilledButton(
              onPressed: () => _openCheckout(context, controller),
              child: const Text('Checkout'),
            ),
          ],
        ),
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(NvidiaPalette.radiusInner),
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: p.surfaceCard,
          borderRadius: BorderRadius.circular(NvidiaPalette.radiusInner),
          border: Border.all(color: p.borderHairline),
        ),
        child: Icon(
          icon,
          size: 15,
          color: onTap == null ? p.inkMuted : p.inkPrimary,
        ),
      ),
    );
  }
}

Future<void> _openCheckout(
  BuildContext context,
  MarketController controller,
) async {
  final slip = await showTransactionCheckoutDialog(
    context: context,
    controller: controller,
    title: 'Complete Nvidia Market Sale',
    subtotal: controller.cartSubtotal,
    itemCount: controller.cartItemCount,
    onConfirm: ({
      required paymentMethod,
      required clientId,
      required salespersonId,
      required discountAmount,
      required notes,
      required sendEmail,
      required recipientEmail,
    }) {
      return controller.checkoutCart(
        paymentMethod: paymentMethod,
        clientId: clientId,
        salespersonId: salespersonId,
        discountAmount: discountAmount,
        notes: notes,
        sendEmail: sendEmail,
        recipientEmailOverride: recipientEmail,
      );
    },
  );
  if (slip != null && context.mounted) {
    await showTransactionSlipSheet(
      context,
      slip,
      controller: controller,
      onVoid: controller.voidTransaction,
    );
  }
}

void _showProductDetailSheet(
  BuildContext context,
  NvidiaProduct product,
  MarketController controller,
) {
  final p = context.palette;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      decoration: BoxDecoration(
        color: p.canvas,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(NvidiaPalette.radiusModal),
        ),
        border: Border.all(color: p.borderHairline),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 3,
                decoration: BoxDecoration(
                  color: p.borderHairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.surfaceElevated,
                    borderRadius: BorderRadius.circular(
                      NvidiaPalette.radiusCard,
                    ),
                    border: Border.all(color: p.borderHairline),
                  ),
                  child: ProductHardwareSvg(
                    assetKey: product.svgAssetKey,
                    width: 96,
                    height: 68,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StockStatusBadge(
                        status: product.stockStatus,
                        quantity: product.stockQuantity,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        product.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        '${product.sku} • ${product.architecture} • ${product.categoryName}',
                        style: TextStyle(fontSize: 12, color: p.inkSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(product.description),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.surfaceCard,
                borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
                border: Border.all(color: p.borderHairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Technical Specifications',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _SpecChip('Price: ${_currency.format(product.unitPrice)}'),
                      _SpecChip('Total Sold: ${product.totalSold}'),
                      if (product.vramGb > 0)
                        _SpecChip('Memory: ${product.vramGb} GB'),
                      if (product.wattageTdp > 0)
                        _SpecChip('TDP: ${product.wattageTdp} W'),
                      if (product.formFactor.isNotEmpty)
                        _SpecChip('Form: ${product.formFactor}'),
                      ...product.specs.entries.map(
                        (e) => _SpecChip('${e.key}: ${e.value}'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: product.stockQuantity <= 0
                        ? null
                        : () {
                            Navigator.of(ctx).pop();
                            controller.sendProductToBuilder(product);
                          },
                    icon: const Icon(Icons.memory_rounded),
                    label: const Text('Send to Rig Builder'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: product.stockQuantity <= 0
                        ? null
                        : () {
                            controller.addToCart(product);
                            Navigator.of(ctx).pop();
                          },
                    icon: const Icon(Icons.add_shopping_cart_rounded),
                    label: const Text('Add to Basket'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
