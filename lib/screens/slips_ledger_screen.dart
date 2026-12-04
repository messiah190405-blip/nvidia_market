import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/market_models.dart';
import '../state/market_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/slip_viewer_sheet.dart';

final _currency = NumberFormat.currency(symbol: '\$');
final _dateFmt = DateFormat('MMM dd, yyyy • HH:mm');

class SlipsLedgerScreen extends StatefulWidget {
  const SlipsLedgerScreen({super.key, required this.controller});

  final MarketController controller;

  @override
  State<SlipsLedgerScreen> createState() => _SlipsLedgerScreenState();
}

class _SlipsLedgerScreenState extends State<SlipsLedgerScreen> {
  String _query = '';
  String _filter = 'all'; // all, direct, build, emailed, voided

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final p = context.palette;

    final slips = c.slips.where((s) {
      if (_filter == 'direct' && (s.isCustomBuild || s.isVoided)) return false;
      if (_filter == 'build' && (!s.isCustomBuild || s.isVoided)) return false;
      if (_filter == 'emailed' && !s.isEmailed) return false;
      if (_filter == 'voided' && !s.isVoided) return false;
      final q = _query.trim().toLowerCase();
      if (q.isEmpty) return true;
      return s.slipNumber.toLowerCase().contains(q) ||
          s.transactionRef.toLowerCase().contains(q) ||
          s.clientName.toLowerCase().contains(q) ||
          s.clientEmail.toLowerCase().contains(q) ||
          s.salespersonName.toLowerCase().contains(q) ||
          (s.buildName?.toLowerCase().contains(q) ?? false);
    }).toList();

    final customBuildCount =
        c.slips.where((s) => s.isCustomBuild && !s.isVoided).length;
    final activeSlips = c.slips.where((s) => !s.isVoided).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
      children: [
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Official Transaction Slips',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Every transaction between Nvidia Market and a client archives an immutable in-app slip and prepares a customer email copy for full accountability and transparency.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 14),
                    LayoutBuilder(
                      builder: (context, box) {
                        final cols = box.maxWidth >= 760 ? 3 : 1;
                        return GridView.count(
                          crossAxisCount: cols,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: cols == 1 ? 4.2 : 2.8,
                          children: [
                            MetricTile(
                              label: 'Verified Settlement',
                              value: _currency.format(c.totalRevenue),
                              icon: Icons.verified_rounded,
                            ),
                            MetricTile(
                              label: 'Active In-App Slips',
                              value: '$activeSlips',
                              icon: Icons.receipt_long_rounded,
                              accent: p.cobaltInfo,
                            ),
                            MetricTile(
                              label: 'Custom Rigs • Emailed',
                              value: '$customBuildCount • ${c.emailedSlipCount}',
                              icon: Icons.mark_email_read_outlined,
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText:
                'Search by slip #, client name, email, salesperson, or rig name...',
            prefixIcon: Icon(Icons.search_rounded, color: p.inkMuted),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChip(
                label: 'All Slips (${c.slips.length})',
                selected: _filter == 'all',
                onTap: () => setState(() => _filter = 'all'),
              ),
              const SizedBox(width: 7),
              _FilterChip(
                label: 'Direct Sales',
                selected: _filter == 'direct',
                onTap: () => setState(() => _filter = 'direct'),
              ),
              const SizedBox(width: 7),
              _FilterChip(
                label: 'Custom Rig Builds',
                selected: _filter == 'build',
                onTap: () => setState(() => _filter = 'build'),
              ),
              const SizedBox(width: 7),
              _FilterChip(
                label: 'Emailed',
                selected: _filter == 'emailed',
                onTap: () => setState(() => _filter = 'emailed'),
              ),
              const SizedBox(width: 7),
              _FilterChip(
                label: 'Voided',
                selected: _filter == 'voided',
                onTap: () => setState(() => _filter = 'voided'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (slips.isEmpty)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: p.surfaceCard,
              borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
              border: Border.all(color: p.borderHairline),
            ),
            child: const Center(
              child: Text('No transaction slips match the selected filter.'),
            ),
          )
        else
          ...slips.map(
            (slip) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _SlipLedgerCard(
                slip: slip,
                onTap: () => showTransactionSlipSheet(
                  context,
                  slip,
                  controller: c,
                  onVoid: c.voidTransaction,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: p.surfaceHighlight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(NvidiaPalette.radiusInner),
      ),
      side: BorderSide(color: selected ? p.signalGreen : p.borderHairline),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: selected ? p.signalGreenDeep : p.inkSecondary,
      ),
    );
  }
}

class _SlipLedgerCard extends StatelessWidget {
  const _SlipLedgerCard({required this.slip, required this.onTap});

  final TransactionSlip slip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final unitCount = slip.items.fold<int>(0, (sum, i) => sum + i.quantity);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.surfaceCard,
          borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
          border: Border.all(color: p.borderHairline),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: slip.isVoided ? p.crimsonSurface : p.surfaceHighlight,
                borderRadius: BorderRadius.circular(NvidiaPalette.radiusInner),
                border: Border.all(
                  color: slip.isVoided
                      ? p.crimsonAlert.withValues(alpha: 0.3)
                      : p.signalGreen.withValues(alpha: 0.3),
                ),
              ),
              child: Icon(
                slip.isCustomBuild
                    ? Icons.memory_rounded
                    : Icons.receipt_long_rounded,
                size: 20,
                color: slip.isVoided ? p.crimsonAlert : p.signalGreenDeep,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        slip.slipNumber,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontFamily: 'monospace',
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: slip.isVoided
                              ? p.crimsonSurface
                              : slip.isCustomBuild
                                  ? p.cobaltSurface
                                  : p.surfaceHighlight,
                          borderRadius: BorderRadius.circular(
                            NvidiaPalette.radiusTag,
                          ),
                        ),
                        child: Text(
                          slip.isVoided
                              ? 'VOIDED'
                              : slip.isCustomBuild
                                  ? 'CUSTOM BUILD'
                                  : 'VERIFIED SALE',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: slip.isVoided
                                ? p.crimsonAlert
                                : slip.isCustomBuild
                                    ? p.cobaltInfo
                                    : p.signalGreenDeep,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: p.surfaceElevated,
                          borderRadius: BorderRadius.circular(
                            NvidiaPalette.radiusTag,
                          ),
                          border: Border.all(color: p.borderHairline),
                        ),
                        child: Text(
                          slip.isEmailed ? 'EMAIL SENT' : 'IN-APP + EMAIL',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: slip.isEmailed
                                ? p.signalGreenDeep
                                : p.inkSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Client: ${slip.clientName} (${slip.effectiveRecipientEmail}) • Sales: ${slip.salespersonName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: p.inkSecondary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_dateFmt.format(slip.issuedAt.toLocal())} • $unitCount unit(s) • ${slip.paymentMethod.label}${slip.buildName != null ? ' • ${slip.buildName}' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: p.inkMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _currency.format(slip.totalAmount),
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    decoration: slip.isVoided
                        ? TextDecoration.lineThrough
                        : null,
                    color: slip.isVoided ? p.inkMuted : p.inkPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'View Slip →',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: p.signalGreenDeep,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
