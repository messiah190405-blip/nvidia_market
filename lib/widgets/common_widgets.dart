import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/market_models.dart';
import '../state/market_controller.dart';
import '../theme/app_theme.dart';

final _fmt = NumberFormat.currency(symbol: '\$');

class StockStatusBadge extends StatelessWidget {
  const StockStatusBadge({
    super.key,
    required this.status,
    required this.quantity,
  });

  final StockStatus status;
  final int quantity;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (bg, fg, label) = switch (status) {
      StockStatus.inStock => (
        p.surfaceHighlight,
        p.signalGreenDeep,
        '$quantity IN STOCK',
      ),
      StockStatus.lowStock => (
        p.amberSurface,
        p.amberWarn,
        'LOW • $quantity LEFT',
      ),
      StockStatus.outOfStock => (
        p.crimsonSurface,
        p.crimsonAlert,
        'OUT OF STOCK',
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(NvidiaPalette.radiusTag),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.caption,
    this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? caption;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = accent ?? p.signalGreenDeep;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: p.surfaceCard,
        borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
        border: Border.all(color: p.borderHairline),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(NvidiaPalette.radiusInner),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: p.inkMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: p.inkPrimary,
                  ),
                ),
                if (caption != null)
                  Text(
                    caption!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: p.inkSecondary),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Unified Checkout Dialog for Market Basket and Custom Rig Builder.
Future<TransactionSlip?> showTransactionCheckoutDialog({
  required BuildContext context,
  required MarketController controller,
  required String title,
  required double subtotal,
  required int itemCount,
  required Future<TransactionSlip> Function({
    required PaymentMethod paymentMethod,
    required String clientId,
    required String salespersonId,
    required double discountAmount,
    required String notes,
    required bool sendEmail,
    required String recipientEmail,
  })
  onConfirm,
}) {
  return showDialog<TransactionSlip>(
    context: context,
    builder: (ctx) => _CheckoutDialog(
      controller: controller,
      title: title,
      subtotal: subtotal,
      itemCount: itemCount,
      onConfirm: onConfirm,
    ),
  );
}

class _CheckoutDialog extends StatefulWidget {
  const _CheckoutDialog({
    required this.controller,
    required this.title,
    required this.subtotal,
    required this.itemCount,
    required this.onConfirm,
  });

  final MarketController controller;
  final String title;
  final double subtotal;
  final int itemCount;
  final Future<TransactionSlip> Function({
    required PaymentMethod paymentMethod,
    required String clientId,
    required String salespersonId,
    required double discountAmount,
    required String notes,
    required bool sendEmail,
    required String recipientEmail,
  })
  onConfirm;

  @override
  State<_CheckoutDialog> createState() => _CheckoutDialogState();
}

class _CheckoutDialogState extends State<_CheckoutDialog> {
  late String _clientId;
  late String _salespersonId;
  PaymentMethod _method = PaymentMethod.card;
  final _emailCtrl = TextEditingController();
  final _discountCtrl = TextEditingController(text: '0');
  final _notesCtrl = TextEditingController();
  bool _sendEmail = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final clients = widget.controller.clients;
    final salespeople = widget.controller.salespeople;
    _clientId = widget.controller.activeClient?.id ??
        (clients.isNotEmpty ? clients.first.id : '');
    _salespersonId = widget.controller.activeSalesperson?.id ??
        (salespeople.isNotEmpty ? salespeople.first.id : '');

    final clientMatch = clients.where((c) => c.id == _clientId);
    if (clientMatch.isNotEmpty) {
      _emailCtrl.text = clientMatch.first.email;
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _discountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _discount =>
      (double.tryParse(_discountCtrl.text.trim()) ?? 0.0).clamp(
        0.0,
        widget.subtotal,
      );

  double get _tax =>
      ((widget.subtotal - _discount).clamp(0.0, double.infinity)) * 0.0825;

  double get _grandTotal =>
      (widget.subtotal - _discount).clamp(0.0, double.infinity) + _tax;

  Future<void> _submit() async {
    if (_clientId.isEmpty || _salespersonId.isEmpty) {
      setState(() => _error = 'Client and Nvidia Salesperson profiles are required.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final slip = await widget.onConfirm(
        paymentMethod: _method,
        clientId: _clientId,
        salespersonId: _salespersonId,
        discountAmount: _discount,
        notes: _notesCtrl.text.trim(),
        sendEmail: _sendEmail,
        recipientEmail: _emailCtrl.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(slip);
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = widget.controller;

    return AlertDialog(
      backgroundColor: p.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(NvidiaPalette.radiusModal),
        side: BorderSide(color: p.borderHairline),
      ),
      title: Text(widget.title),
      content: SizedBox(
        width: 450,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.itemCount} unit(s) • Generates an official in-app slip and dispatches a copy to the customer email.',
                style: TextStyle(fontSize: 12.5, color: p.inkSecondary),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _clientId.isEmpty ? null : _clientId,
                decoration: const InputDecoration(labelText: 'Client / Buyer'),
                items: c.clients
                    .map(
                      (cli) => DropdownMenuItem(
                        value: cli.id,
                        child: Text(
                          '${cli.fullName}${cli.company.isNotEmpty ? ' (${cli.company})' : ''}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  final match = c.clients.where((cli) => cli.id == v);
                  setState(() {
                    _clientId = v;
                    if (match.isNotEmpty) {
                      _emailCtrl.text = match.first.email;
                    }
                  });
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Customer Email for Slip Copy',
                  prefixIcon: Icon(Icons.alternate_email_rounded, size: 18),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _salespersonId.isEmpty ? null : _salespersonId,
                decoration: const InputDecoration(
                  labelText: 'Nvidia Salesperson',
                ),
                items: c.salespeople
                    .map(
                      (sls) => DropdownMenuItem(
                        value: sls.id,
                        child: Text(
                          '${sls.fullName} • ${sls.badgeCode}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _salespersonId = v);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<PaymentMethod>(
                isExpanded: true,
                initialValue: _method,
                decoration: const InputDecoration(labelText: 'Payment Method'),
                items: PaymentMethod.values
                    .map(
                      (m) => DropdownMenuItem(value: m, child: Text(m.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _method = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _discountCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Partner / Client Discount (\$)',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Transaction Note (optional)',
                  hintText: 'e.g., Priority lab delivery or custom BIOS config',
                ),
              ),
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _sendEmail,
                activeTrackColor: p.signalGreen,
                title: const Text(
                  'Email receipt copy to customer',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Archives slip in-app and dispatches customer email copy',
                  style: TextStyle(fontSize: 11.5, color: p.inkMuted),
                ),
                onChanged: (v) => setState(() => _sendEmail = v),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  borderRadius: BorderRadius.circular(NvidiaPalette.radiusInner),
                  border: Border.all(color: p.borderHairline),
                ),
                child: Column(
                  children: [
                    _Row('Subtotal', _fmt.format(widget.subtotal)),
                    if (_discount > 0)
                      _Row('Discount', '-${_fmt.format(_discount)}'),
                    _Row('Estimated Tax (8.25%)', _fmt.format(_tax)),
                    const Divider(height: 14),
                    _Row(
                      'Total Settlement',
                      _fmt.format(_grandTotal),
                      bold: true,
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: TextStyle(fontSize: 12.5, color: p.crimsonAlert),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _submitting ? null : _submit,
          icon: _submitting
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.verified_rounded, size: 17),
          label: Text(_submitting ? 'Processing...' : 'Complete & Issue Slip'),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.left, this.right, {this.bold = false});

  final String left;
  final String right;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            left,
            style: TextStyle(
              fontSize: bold ? 13 : 12,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: bold ? p.inkPrimary : p.inkSecondary,
            ),
          ),
          Text(
            right,
            style: TextStyle(
              fontSize: bold ? 15 : 12.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: bold ? p.signalGreenDeep : p.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
