import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/market_models.dart';
import '../services/market_repository.dart';
import '../state/market_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/nvidia_svgs.dart';
import '../widgets/slip_viewer_sheet.dart';

final _currency = NumberFormat.currency(symbol: '\$');
final _timeFmt = DateFormat('MMM dd • HH:mm');

class SalesDeskScreen extends StatefulWidget {
  const SalesDeskScreen({super.key, required this.controller});

  final MarketController controller;

  @override
  State<SalesDeskScreen> createState() => _SalesDeskScreenState();
}

class _SalesDeskScreenState extends State<SalesDeskScreen> {
  int _deskSection = 0; // 0 = Inventory & Restock, 1 = Add New Item, 2 = Audit Log
  String _inventoryFilter = '';

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final p = context.palette;
    final activeSalesperson = c.activeSalesperson;

    final filteredInventory = c.products.where((prod) {
      final q = _inventoryFilter.trim().toLowerCase();
      if (q.isEmpty) return true;
      return prod.name.toLowerCase().contains(q) ||
          prod.sku.toLowerCase().contains(q) ||
          prod.categoryName.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
      children: [
        // Header + Salesperson badge
        Container(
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
                child: Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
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
                            activeSalesperson != null
                                ? 'NVIDIA SALES DESK • ${activeSalesperson.badgeCode}'
                                : 'NVIDIA SALES DESK',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: p.signalGreenDeep,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          activeSalesperson != null
                              ? 'Welcome, ${activeSalesperson.fullName}'
                              : 'Nvidia Counter & Inventory Console',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Restock existing silicon, onboard new Nvidia SKUs, sell directly to clients, and monitor trigger-verified ledger movements.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                    FilledButton.icon(
                      onPressed: c.cart.isEmpty
                          ? () => c.setTab(AppWorkspaceTab.market)
                          : () => _sellBasketFromDesk(context, c),
                      icon: const Icon(Icons.point_of_sale_rounded, size: 17),
                      label: Text(
                        c.cart.isEmpty
                            ? 'Pick Items to Sell'
                            : 'Complete Desk Sale (${c.cartItemCount})',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // KPI row
        LayoutBuilder(
          builder: (context, box) {
            final cols = box.maxWidth >= 900
                ? 4
                : box.maxWidth >= 560
                    ? 2
                    : 1;
            final tiles = [
              MetricTile(
                label: 'Active Gross Revenue',
                value: _currency.format(c.totalRevenue),
                icon: Icons.payments_outlined,
                caption:
                    '${c.slips.where((s) => !s.isVoided).length} verified slips',
              ),
              MetricTile(
                label: 'Catalog SKUs',
                value: '${c.products.length}',
                icon: Icons.developer_board_rounded,
                caption: '${c.totalUnitsInStock} units on hand',
              ),
              MetricTile(
                label: 'Low / Empty Stock',
                value: '${c.lowStockCount}',
                icon: Icons.warning_amber_rounded,
                accent: c.lowStockCount > 0 ? p.amberWarn : p.signalGreenDeep,
                caption: 'Threshold monitored',
              ),
              MetricTile(
                label: 'Audit Movements',
                value: '${c.movements.length}',
                icon: Icons.history_edu_rounded,
                accent: p.cobaltInfo,
                caption: 'Trigger ledger entries',
              ),
            ];
            return GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: cols == 1 ? 4.2 : 2.55,
              children: tiles,
            );
          },
        ),
        const SizedBox(height: 16),

        // Section Switcher
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(
              value: 0,
              icon: Icon(Icons.inventory_rounded, size: 17),
              label: Text('Stock & Quick Sell'),
            ),
            ButtonSegment(
              value: 1,
              icon: Icon(Icons.add_box_rounded, size: 17),
              label: Text('Add New Product'),
            ),
            ButtonSegment(
              value: 2,
              icon: Icon(Icons.receipt_long_rounded, size: 17),
              label: Text('Trigger Audit Log'),
            ),
          ],
          selected: {_deskSection},
          onSelectionChanged: (sel) => setState(() => _deskSection = sel.first),
        ),
        const SizedBox(height: 14),

        if (_deskSection == 0) ...[
          TextField(
            onChanged: (v) => setState(() => _inventoryFilter = v),
            decoration: InputDecoration(
              hintText: 'Filter inventory by SKU, name, or category...',
              prefixIcon: Icon(Icons.search_rounded, color: p.inkMuted),
            ),
          ),
          const SizedBox(height: 10),
          ...filteredInventory.map(
            (prod) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _InventoryRowCard(
                product: prod,
                controller: c,
                onRestock: () => _openRestockDialog(context, c, prod),
                onQuickSell: () => _openDirectQuickSell(context, c, prod),
              ),
            ),
          ),
        ] else if (_deskSection == 1) ...[
          _NewProductFormCard(
            controller: c,
            onCreated: () => setState(() => _deskSection = 0),
          ),
        ] else ...[
          _AuditMovementsList(movements: c.movements),
        ],
      ],
    );
  }

  Future<void> _sellBasketFromDesk(
    BuildContext context,
    MarketController c,
  ) async {
    final slip = await showTransactionCheckoutDialog(
      context: context,
      controller: c,
      title: 'Nvidia Counter Sale',
      subtotal: c.cartSubtotal,
      itemCount: c.cartItemCount,
      onConfirm: ({
        required paymentMethod,
        required clientId,
        required salespersonId,
        required discountAmount,
        required notes,
        required sendEmail,
        required recipientEmail,
      }) {
        return c.checkoutCart(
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
        controller: c,
        onVoid: c.voidTransaction,
      );
    }
  }
}

class _InventoryRowCard extends StatelessWidget {
  const _InventoryRowCard({
    required this.product,
    required this.controller,
    required this.onRestock,
    required this.onQuickSell,
  });

  final NvidiaProduct product;
  final MarketController controller;
  final VoidCallback onRestock;
  final VoidCallback onQuickSell;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: p.surfaceCard,
        borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
        border: Border.all(color: p.borderHairline),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  borderRadius: BorderRadius.circular(
                    NvidiaPalette.radiusInner,
                  ),
                  border: Border.all(color: p.borderHairline),
                ),
                child: ProductHardwareSvg(
                  assetKey: product.svgAssetKey,
                  width: 60,
                  height: 42,
                ),
              ),
              const SizedBox(width: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StockStatusBadge(
                          status: product.stockStatus,
                          quantity: product.stockQuantity,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${product.sku} • ${_currency.format(product.unitPrice)} • Sold: ${product.totalSold}',
                      style: TextStyle(fontSize: 12, color: p.inkSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              OutlinedButton.icon(
                onPressed: controller.isBusy ? null : onRestock,
                icon: const Icon(Icons.add_circle_outline_rounded, size: 16),
                label: const Text('Add Stock'),
              ),
              OutlinedButton.icon(
                onPressed: product.stockQuantity <= 0 || controller.isBusy
                    ? null
                    : () => controller.addToCart(product),
                icon: const Icon(Icons.add_shopping_cart_rounded, size: 16),
                label: const Text('+ Basket'),
              ),
              FilledButton.icon(
                onPressed: product.stockQuantity <= 0 || controller.isBusy
                    ? null
                    : onQuickSell,
                icon: const Icon(Icons.sell_rounded, size: 16),
                label: const Text('Sell Now'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> _openRestockDialog(
  BuildContext context,
  MarketController controller,
  NvidiaProduct product,
) async {
  final qtyCtrl = TextEditingController(text: '10');
  final noteCtrl = TextEditingController(
    text: 'Nvidia warehouse replenishment',
  );
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Restock ${product.name}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Current stock: ${product.stockQuantity} unit(s). Adding units updates the catalog and writes an immutable inventory_movements audit record.',
          ),
          const SizedBox(height: 14),
          TextField(
            controller: qtyCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Quantity to Add'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: noteCtrl,
            decoration: const InputDecoration(labelText: 'Restock Audit Note'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Confirm Restock'),
        ),
      ],
    ),
  );

  if (result == true) {
    final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
    if (qty > 0) {
      await controller.restockExistingProduct(
        productId: product.id,
        quantityAdded: qty,
        note: noteCtrl.text.trim(),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Added $qty unit(s) to ${product.name}.'),
          ),
        );
      }
    }
  }
  qtyCtrl.dispose();
  noteCtrl.dispose();
}

Future<void> _openDirectQuickSell(
  BuildContext context,
  MarketController controller,
  NvidiaProduct product,
) async {
  controller.clearCart();
  controller.addToCart(product, quantity: 1);
  final slip = await showTransactionCheckoutDialog(
    context: context,
    controller: controller,
    title: 'Direct Sale: ${product.name}',
    subtotal: product.unitPrice,
    itemCount: 1,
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

class _NewProductFormCard extends StatefulWidget {
  const _NewProductFormCard({
    required this.controller,
    required this.onCreated,
  });

  final MarketController controller;
  final VoidCallback onCreated;

  @override
  State<_NewProductFormCard> createState() => _NewProductFormCardState();
}

class _NewProductFormCardState extends State<_NewProductFormCard> {
  final _formKey = GlobalKey<FormState>();
  final _skuCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _seriesCtrl = TextEditingController(text: 'Blackwell RTX');
  final _archCtrl = TextEditingController(text: 'Blackwell');
  final _taglineCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController(text: '1499');
  final _stockCtrl = TextEditingController(text: '12');
  final _tdpCtrl = TextEditingController(text: '350');
  final _vramCtrl = TextEditingController(text: '24');
  final _slotCtrl = TextEditingController(text: 'PCIe 5.0 x16');
  final _formCtrl = TextEditingController(text: 'Triple-Slot');

  String? _categoryId;
  String _svgKey = 'gpu_rtx';

  @override
  void initState() {
    super.initState();
    if (widget.controller.categories.isNotEmpty) {
      _categoryId = widget.controller.categories.first.id;
      _svgKey = widget.controller.categories.first.svgKey;
    }
  }

  @override
  void dispose() {
    _skuCtrl.dispose();
    _nameCtrl.dispose();
    _seriesCtrl.dispose();
    _archCtrl.dispose();
    _taglineCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _tdpCtrl.dispose();
    _vramCtrl.dispose();
    _slotCtrl.dispose();
    _formCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (widget.controller.categories.isEmpty && _categoryId == null) return;
    final catId = _categoryId ?? widget.controller.categories.first.id;

    final created = await widget.controller.addNewProduct(
      NewProductRequest(
        sku: _skuCtrl.text.trim().toUpperCase(),
        categoryId: catId,
        name: _nameCtrl.text.trim(),
        series: _seriesCtrl.text.trim(),
        architecture: _archCtrl.text.trim(),
        shortTagline: _taglineCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        unitPrice: double.tryParse(_priceCtrl.text.trim()) ?? 999.0,
        initialStock: int.tryParse(_stockCtrl.text.trim()) ?? 1,
        wattageTdp: int.tryParse(_tdpCtrl.text.trim()) ?? 0,
        vramGb: int.tryParse(_vramCtrl.text.trim()) ?? 0,
        interfaceSlot: _slotCtrl.text.trim(),
        formFactor: _formCtrl.text.trim(),
        svgAssetKey: _svgKey,
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Added ${created.name} (${created.sku}) with ${created.stockQuantity} units.',
          ),
        ),
      );
      widget.onCreated();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final cats = widget.controller.categories;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.surfaceCard,
        borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
        border: Border.all(color: p.borderHairline),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Register New Nvidia Item',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Adds a new product to the Nvidia catalog and automatically logs an initial_stock audit movement.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _categoryId,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: cats
                        .map(
                          (cat) => DropdownMenuItem(
                            value: cat.id,
                            child: Text(cat.name, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      final match = cats.firstWhere((c) => c.id == v);
                      setState(() {
                        _categoryId = v;
                        _svgKey = match.svgKey;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _svgKey,
                    decoration: const InputDecoration(
                      labelText: 'SVG Hardware Art',
                    ),
                    items: const [
                      DropdownMenuItem(value: 'gpu_rtx', child: Text('RTX GPU')),
                      DropdownMenuItem(
                        value: 'ai_compute',
                        child: Text('AI Tensor Compute'),
                      ),
                      DropdownMenuItem(
                        value: 'jetson_edge',
                        child: Text('Jetson Edge'),
                      ),
                      DropdownMenuItem(
                        value: 'motherboard',
                        child: Text('Workstation Core'),
                      ),
                      DropdownMenuItem(
                        value: 'memory_nvme',
                        child: Text('Memory & NVMe'),
                      ),
                      DropdownMenuItem(
                        value: 'power_thermal',
                        child: Text('Power & Thermal'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _svgKey = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _skuCtrl,
                    decoration: const InputDecoration(
                      labelText: 'SKU',
                      hintText: 'NV-RTX5080-FE',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Product Name',
                      hintText: 'Nvidia GeForce RTX 5080 Founders Edition',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _seriesCtrl,
                    decoration: const InputDecoration(labelText: 'Series'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _archCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Architecture',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _taglineCtrl,
              decoration: const InputDecoration(
                labelText: 'Short Tagline',
                hintText: '16GB GDDR7 • DLSS 4 Frame Generation',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Unit Price (\$)',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _stockCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Initial Stock',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _vramCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'VRAM (GB)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _tdpCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'TDP (W)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _slotCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Interface Slot',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _formCtrl,
                    decoration: const InputDecoration(labelText: 'Form Factor'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: widget.controller.isBusy ? null : _submit,
                icon: const Icon(Icons.add_business_rounded, size: 17),
                label: const Text('Publish Product to Nvidia Market'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuditMovementsList extends StatelessWidget {
  const _AuditMovementsList({required this.movements});

  final List<InventoryMovement> movements;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    if (movements.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: p.surfaceCard,
          borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
          border: Border.all(color: p.borderHairline),
        ),
        child: const Center(child: Text('No inventory movements recorded yet.')),
      );
    }

    return Column(
      children: movements.map((m) {
        final isPositive = m.quantityDelta >= 0;
        final badgeColor = isPositive ? p.surfaceHighlight : p.amberSurface;
        final badgeInk = isPositive ? p.signalGreenDeep : p.amberWarn;

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: p.surfaceCard,
            borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
            border: Border.all(color: p.borderHairline),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(NvidiaPalette.radiusTag),
                ),
                child: Text(
                  isPositive ? '+${m.quantityDelta}' : '${m.quantityDelta}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontFamily: 'monospace',
                    color: badgeInk,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${m.productName} (${m.sku})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${m.movementType.toUpperCase()} • Stock ${m.stockBefore} → ${m.stockAfter} • ${m.referenceNote}',
                      style: TextStyle(fontSize: 12, color: p.inkSecondary),
                    ),
                    Text(
                      'By ${m.performedByName}${m.transactionRef != null ? ' • ${m.transactionRef}' : ''} • ${_timeFmt.format(m.createdAt.toLocal())}',
                      style: TextStyle(fontSize: 11, color: p.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
