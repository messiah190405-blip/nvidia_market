import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/market_models.dart';
import '../state/market_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/nvidia_svgs.dart';
import '../widgets/slip_viewer_sheet.dart';

final _currency = NumberFormat.currency(symbol: '\$');

class RigBuilderScreen extends StatefulWidget {
  const RigBuilderScreen({super.key, required this.controller});

  final MarketController controller;

  @override
  State<RigBuilderScreen> createState() => _RigBuilderScreenState();
}

class _RigBuilderScreenState extends State<RigBuilderScreen> {
  late final TextEditingController _nameCtrl;

  static const _useCases = [
    'AI & LLM Training',
    '3D Simulation & VFX',
    'Edge Robotics',
    '4K Path-Traced Gaming',
  ];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.controller.buildName);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _syncNameFromController() {
    if (_nameCtrl.text != widget.controller.buildName) {
      _nameCtrl.text = widget.controller.buildName;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final p = context.palette;

    final hasGpu =
        c.buildSlots.containsKey('Primary GPU') ||
        c.buildSlots.containsKey('Secondary GPU / Edge');
    final hasBoard =
        c.buildSlots.containsKey('Workstation Board') ||
        c.buildSlots.containsKey('Processor');
    final hasMemStorage =
        c.buildSlots.containsKey('Memory') ||
        c.buildSlots.containsKey('NVMe Storage');
    final hasPowerThermal =
        c.buildSlots.containsKey('Power Supply') ||
        c.buildSlots.containsKey('Chassis & Cooling');

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 1040;

        final studioMain = ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
          children: [
            _BuilderHeader(
              controller: c,
              hasGpu: hasGpu,
              hasBoard: hasBoard,
              hasMemStorage: hasMemStorage,
              hasPowerThermal: hasPowerThermal,
            ),
            const SizedBox(height: 14),
            _PresetStrip(
              controller: c,
              onSelectPreset: (preset) {
                c.applyRigPreset(preset);
                _syncNameFromController();
              },
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.surfaceCard,
                borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
                border: Border.all(color: p.borderHairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Workstation Blueprint',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, box) {
                      final stack = box.maxWidth < 600;
                      final nameField = TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Custom Build Name',
                          hintText: 'e.g., Blackwell Neural Studio',
                        ),
                        onChanged: (v) => c.setBuildDetails(name: v),
                      );
                      final useCaseField = DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _useCases.contains(c.buildUseCase)
                            ? c.buildUseCase
                            : _useCases.first,
                        decoration: const InputDecoration(
                          labelText: 'Primary Workload',
                        ),
                        items: _useCases
                            .map(
                              (u) => DropdownMenuItem(
                                value: u,
                                child: Text(u, overflow: TextOverflow.ellipsis),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) c.setBuildDetails(useCase: v);
                        },
                      );

                      if (stack) {
                        return Column(
                          children: [
                            nameField,
                            const SizedBox(height: 10),
                            useCaseField,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(flex: 3, child: nameField),
                          const SizedBox(width: 12),
                          Expanded(flex: 2, child: useCaseField),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  _CompatibilityBanner(controller: c),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: c.buildDiagnostics.map((d) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: d.passed
                              ? p.surfaceHighlight
                              : p.surfaceElevated,
                          borderRadius: BorderRadius.circular(
                            NvidiaPalette.radiusTag,
                          ),
                          border: Border.all(
                            color: d.passed
                                ? p.signalGreen.withValues(alpha: 0.4)
                                : p.borderHairline,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              d.passed
                                  ? Icons.check_box_rounded
                                  : Icons.check_box_outline_blank_rounded,
                              size: 14,
                              color: d.passed ? p.signalGreenDeep : p.inkMuted,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              d.label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: d.passed
                                    ? p.signalGreenDeep
                                    : p.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  'Architecture Slots',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                if (c.buildSlots.isNotEmpty)
                  TextButton.icon(
                    onPressed: c.clearBuildSlots,
                    icon: const Icon(Icons.restart_alt_rounded, size: 17),
                    label: const Text('Clear Slots'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            ...MarketController.builderSlots.map(
              (slot) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _BuildSlotCard(
                  slotRole: slot,
                  selection: c.buildSlots[slot],
                  onPick: () => _openSlotPicker(context, c, slot),
                  onRemove: () => c.removeBuildSlot(slot),
                  onQuantityChanged: (sel, qty) {
                    if (qty <= 0) {
                      c.removeBuildSlot(slot);
                    } else {
                      c.assignBuildSlot(slot, sel.product, quantity: qty);
                    }
                  },
                ),
              ),
            ),
            if (!isWide) ...[
              const SizedBox(height: 12),
              _BuildSummaryCard(controller: c),
            ],
          ],
        );

        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: studioMain),
              Container(
                width: 350,
                height: double.infinity,
                decoration: BoxDecoration(
                  color: p.surfaceCard,
                  border: Border(left: BorderSide(color: p.borderHairline)),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(18),
                  child: _BuildSummaryCard(controller: c),
                ),
              ),
            ],
          );
        }

        return studioMain;
      },
    );
  }
}

class _BuilderHeader extends StatelessWidget {
  const _BuilderHeader({
    required this.controller,
    required this.hasGpu,
    required this.hasBoard,
    required this.hasMemStorage,
    required this.hasPowerThermal,
  });

  final MarketController controller;
  final bool hasGpu;
  final bool hasBoard;
  final bool hasMemStorage;
  final bool hasPowerThermal;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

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
                final narrow = box.maxWidth < 720;
                final copy = Column(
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
                        'INTERACTIVE SILICON ARCHITECT',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: p.signalGreenDeep,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Nvidia Rig Builder Studio',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Assemble your custom Nvidia workstation or AI node with live PSU headroom telemetry and automatic dual-copy slip generation.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                );

                final topology = RigTopologySvg(
                  hasGpu: hasGpu,
                  hasCpuBoard: hasBoard,
                  hasMemoryStorage: hasMemStorage,
                  hasPowerThermal: hasPowerThermal,
                );

                if (narrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      copy,
                      const SizedBox(height: 14),
                      Center(child: topology),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: copy),
                    const SizedBox(width: 20),
                    topology,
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

class _PresetStrip extends StatelessWidget {
  const _PresetStrip({
    required this.controller,
    required this.onSelectPreset,
  });

  final MarketController controller;
  final void Function(RigPreset preset) onSelectPreset;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: MarketController.presets.map((preset) {
          final isActive = controller.buildName == preset.name;
          return Padding(
            padding: const EdgeInsets.only(right: 9),
            child: InkWell(
              onTap: () => onSelectPreset(preset),
              borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
              child: Container(
                width: 248,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isActive ? p.surfaceHighlight : p.surfaceCard,
                  borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
                  border: Border.all(
                    color: isActive ? p.signalGreen : p.borderHairline,
                    width: isActive ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 14,
                          color: isActive ? p.signalGreenDeep : p.inkMuted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            preset.useCase.toUpperCase(),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                              color: isActive ? p.signalGreenDeep : p.inkMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      preset.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      preset.tagline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: p.inkSecondary),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _CompatibilityBanner extends StatelessWidget {
  const _CompatibilityBanner({required this.controller});

  final MarketController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final warn = controller.buildHasPowerWarning;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: warn ? p.amberSurface : p.surfaceHighlight,
        borderRadius: BorderRadius.circular(NvidiaPalette.radiusInner),
        border: Border(
          left: BorderSide(
            color: warn ? p.amberWarn : p.signalGreen,
            width: 3,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            warn ? Icons.bolt_rounded : Icons.verified_outlined,
            size: 17,
            color: warn ? p.amberWarn : p.signalGreenDeep,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              controller.buildCompatibilitySummary,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: warn ? p.amberWarn : p.signalGreenDeep,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BuildSlotCard extends StatelessWidget {
  const _BuildSlotCard({
    required this.slotRole,
    required this.selection,
    required this.onPick,
    required this.onRemove,
    required this.onQuantityChanged,
  });

  final String slotRole;
  final BuildSlotSelection? selection;
  final VoidCallback onPick;
  final VoidCallback onRemove;
  final void Function(BuildSlotSelection selection, int nextQty)
  onQuantityChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final sel = selection;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: p.surfaceCard,
        borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
        border: Border.all(
          color: sel != null
              ? p.signalGreen.withValues(alpha: 0.55)
              : p.borderHairline,
        ),
      ),
      child: sel == null
          ? Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: p.surfaceElevated,
                    borderRadius: BorderRadius.circular(
                      NvidiaPalette.radiusInner,
                    ),
                    border: Border.all(color: p.borderHairline),
                  ),
                  child: Icon(
                    Icons.add_circle_outline_rounded,
                    color: p.inkMuted,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        slotRole,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        'Empty slot — select a compatible Nvidia module',
                        style: TextStyle(fontSize: 11.5, color: p.inkMuted),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(onPressed: onPick, child: const Text('Select')),
              ],
            )
          : Row(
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
                    assetKey: sel.product.svgAssetKey,
                    width: 56,
                    height: 40,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        slotRole.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: p.signalGreenDeep,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sel.product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_currency.format(sel.product.unitPrice)} • ${sel.product.stockQuantity} in stock',
                        style: TextStyle(fontSize: 11.5, color: p.inkSecondary),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Decrease quantity',
                      onPressed: () => onQuantityChanged(sel, sel.quantity - 1),
                      icon: const Icon(
                        Icons.remove_circle_outline_rounded,
                        size: 18,
                      ),
                    ),
                    Text(
                      '${sel.quantity}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    IconButton(
                      tooltip: 'Increase quantity',
                      onPressed: sel.quantity >= sel.product.stockQuantity
                          ? null
                          : () => onQuantityChanged(sel, sel.quantity + 1),
                      icon: const Icon(
                        Icons.add_circle_outline_rounded,
                        size: 18,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Swap module',
                      onPressed: onPick,
                      icon: const Icon(Icons.swap_horiz_rounded, size: 19),
                    ),
                    IconButton(
                      tooltip: 'Remove slot',
                      onPressed: onRemove,
                      icon: Icon(Icons.close_rounded, size: 17, color: p.inkMuted),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _BuildSummaryCard extends StatelessWidget {
  const _BuildSummaryCard({required this.controller});

  final MarketController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = controller;
    final selections = c.buildSelectionList;
    final totalQty = selections.fold<int>(0, (sum, s) => sum + s.quantity);
    final tax = c.buildTotalPrice * 0.0825;
    final grand = c.buildTotalPrice + tax;
    final util = c.buildPowerUtilization;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
        border: Border.all(color: p.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Build Telemetry & Checkout',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          MetricTile(
            label: 'Total VRAM Pool',
            value: '${c.buildTotalVramGb} GB',
            icon: Icons.memory_rounded,
          ),
          const SizedBox(height: 8),
          MetricTile(
            label: 'Estimated Load',
            value: c.buildPsuCapacityW > 0
                ? '${c.buildTotalWattage}W / ${c.buildPsuCapacityW}W'
                : '${c.buildTotalWattage}W TDP',
            icon: Icons.bolt_rounded,
            accent: c.buildHasPowerWarning ? p.amberWarn : p.signalGreenDeep,
          ),
          if (c.buildPsuCapacityW > 0) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'PSU Utilization',
                  style: TextStyle(fontSize: 11, color: p.inkSecondary),
                ),
                Text(
                  '${(util * 100).round()}%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: c.buildHasPowerWarning
                        ? p.amberWarn
                        : p.signalGreenDeep,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                minHeight: 6,
                value: util.clamp(0.0, 1.0),
                backgroundColor: p.surfaceCard,
                color: c.buildHasPowerWarning ? p.amberWarn : p.signalGreen,
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (selections.isNotEmpty) ...[
            Text(
              '${selections.length} slot(s) • $totalQty unit(s)',
              style: TextStyle(fontSize: 12, color: p.inkSecondary),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Build Subtotal',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.inkSecondary),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _currency.format(c.buildTotalPrice),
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
              Text(_currency.format(tax)),
            ],
          ),
          const Divider(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Est. Total',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _currency.format(grand),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: p.signalGreenDeep,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: selections.isEmpty || c.isBusy
                  ? null
                  : () async {
                      final slip = await showTransactionCheckoutDialog(
                        context: context,
                        controller: c,
                        title: 'Build & Purchase Custom Rig',
                        subtotal: c.buildTotalPrice,
                        itemCount: totalQty,
                        onConfirm: ({
                          required paymentMethod,
                          required clientId,
                          required salespersonId,
                          required discountAmount,
                          required notes,
                          required sendEmail,
                          required recipientEmail,
                        }) {
                          return c.purchaseCustomBuild(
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
                    },
              icon: const Icon(Icons.build_circle_rounded, size: 18),
              label: const Text('Submit Build & Issue Slip'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: selections.isEmpty || c.isBusy
                  ? null
                  : () async {
                      final saved = await c.saveCurrentBuildDraft();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Saved blueprint ${saved.buildCode} (${saved.buildName}).',
                            ),
                          ),
                        );
                      }
                    },
              icon: const Icon(Icons.bookmark_add_outlined, size: 17),
              label: const Text('Save Blueprint Draft'),
            ),
          ),
        ],
      ),
    );
  }
}

void _openSlotPicker(
  BuildContext context,
  MarketController controller,
  String slotRole,
) {
  final p = context.palette;
  final candidates = controller.productsForSlot(slotRole);

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      height: 520,
      decoration: BoxDecoration(
        color: p.canvas,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(NvidiaPalette.radiusModal),
        ),
        border: Border.all(color: p.borderHairline),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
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
          const SizedBox(height: 14),
          Text(
            'Select $slotRole',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            'Only verified stock can be allocated to a custom Nvidia build.',
            style: TextStyle(fontSize: 12.5, color: p.inkSecondary),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView.separated(
              itemCount: candidates.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, idx) {
                final item = candidates[idx];
                final out = item.stockQuantity <= 0;
                return InkWell(
                  onTap: out
                      ? null
                      : () {
                          controller.assignBuildSlot(slotRole, item);
                          Navigator.of(ctx).pop();
                        },
                  borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.surfaceCard,
                      borderRadius: BorderRadius.circular(
                        NvidiaPalette.radiusCard,
                      ),
                      border: Border.all(color: p.borderHairline),
                    ),
                    child: Row(
                      children: [
                        ProductHardwareSvg(
                          assetKey: item.svgAssetKey,
                          width: 62,
                          height: 44,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                item.shortTagline,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: p.inkSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              StockStatusBadge(
                                status: item.stockStatus,
                                quantity: item.stockQuantity,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _currency.format(item.unitPrice),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: out ? p.inkMuted : p.signalGreenDeep,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
