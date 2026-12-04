import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import '../models/market_models.dart';
import '../services/slip_email_service.dart';
import '../services/slip_pdf_service.dart';
import '../state/market_controller.dart';
import '../theme/app_theme.dart';
import 'nvidia_svgs.dart';

final _currencyFmt = NumberFormat.currency(symbol: '\$');
final _dateFmt = DateFormat('MMM dd, yyyy • HH:mm');

Future<void> showTransactionSlipSheet(
  BuildContext context,
  TransactionSlip slip, {
  MarketController? controller,
  Future<void> Function(String transactionId)? onVoid,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _SlipModalContent(
      slip: slip,
      controller: controller,
      onVoid: onVoid,
    ),
  );
}

class _SlipModalContent extends StatefulWidget {
  const _SlipModalContent({
    required this.slip,
    this.controller,
    this.onVoid,
  });

  final TransactionSlip slip;
  final MarketController? controller;
  final Future<void> Function(String transactionId)? onVoid;

  @override
  State<_SlipModalContent> createState() => _SlipModalContentState();
}

class _SlipModalContentState extends State<_SlipModalContent> {
  late TransactionSlip _slip;
  int _viewMode = 0; // 0 = Official In-App Slip, 1 = Customer Email Copy
  bool _isPrinting = false;
  bool _isSendingEmail = false;
  bool _isVoiding = false;

  @override
  void initState() {
    super.initState();
    _slip = widget.slip;
  }

  Future<void> _printOrSavePdf() async {
    setState(() => _isPrinting = true);
    try {
      final bytes = await SlipPdfService.buildSlipPdf(_slip);
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: '${_slip.slipNumber}.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF export unavailable: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPrinting = false);
    }
  }

  Future<void> _sendEmailWithPdf({String? customEmail}) async {
    final targetEmail = (customEmail ?? _slip.effectiveRecipientEmail).trim();
    if (targetEmail.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No customer email address on file for this slip.'),
        ),
      );
      return;
    }

    setState(() => _isSendingEmail = true);
    try {
      // 1. Attempt server-side dispatch if connected
      if (widget.controller != null) {
        _slip = await widget.controller!.resendSlipEmail(
          _slip,
          overrideEmail: targetEmail,
        );
      }

      // 2. Also allow direct native mail/PDF attachment share if not already sent via SMTP
      if (_slip.emailStatus != EmailDeliveryStatus.sent) {
        final pdfBytes = await SlipPdfService.buildSlipPdf(_slip);
        final shared = await Printing.sharePdf(
          bytes: pdfBytes,
          filename: '${_slip.slipNumber}.pdf',
          subject: SlipEmailService.buildSubject(_slip),
          body: SlipEmailService.buildEmailText(_slip),
          emails: [targetEmail],
        );
        if (shared && widget.controller != null) {
          _slip = await widget.controller!.markSlipSentViaMailClient(
            _slip,
            targetEmail,
          );
        }
      }

      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _slip.emailStatus == EmailDeliveryStatus.sent
                  ? 'Official slip emailed to $targetEmail.'
                  : 'Prepared official PDF slip for $targetEmail.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not dispatch slip email: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSendingEmail = false);
    }
  }

  Future<void> _copySummary() async {
    await Clipboard.setData(
      ClipboardData(text: SlipEmailService.buildEmailText(_slip)),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Official slip copied to clipboard.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = _slip;

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.55,
      maxChildSize: 0.97,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: p.canvas,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(NvidiaPalette.radiusModal),
            ),
            border: Border.all(color: p.borderHairline),
          ),
          child: Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 38,
                height: 3,
                decoration: BoxDecoration(
                  color: p.borderHairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 10, 8),
                child: Row(
                  children: [
                    const NvidiaMarketLogoSvg(size: 30),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Official Transaction Slip • ${s.slipNumber}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            'Dual-copy accountability: In-App Ledger + Customer Email',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.5, color: p.inkMuted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(
                        value: 0,
                        icon: Icon(Icons.receipt_long_rounded, size: 16),
                        label: Text('In-App Vault Slip'),
                      ),
                      ButtonSegment(
                        value: 1,
                        icon: Icon(Icons.mark_email_read_outlined, size: 16),
                        label: Text('Customer Email Copy'),
                      ),
                    ],
                    selected: {_viewMode},
                    onSelectionChanged: (sel) =>
                        setState(() => _viewMode = sel.first),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                  children: [
                    if (_viewMode == 0)
                      _OfficialVaultSlipCard(slip: s)
                    else
                      _CustomerEmailCopyCard(
                        slip: s,
                        isSending: _isSendingEmail,
                        onSendEmail: () => _sendEmailWithPdf(),
                      ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _copySummary,
                            icon: const Icon(Icons.copy_rounded, size: 17),
                            label: const Text('Copy Text'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isSendingEmail
                                ? null
                                : () => _sendEmailWithPdf(),
                            icon: _isSendingEmail
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.forward_to_inbox_rounded, size: 17),
                            label: Text(
                              _isSendingEmail ? 'Sending...' : 'Email PDF',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _isPrinting ? null : _printOrSavePdf,
                            icon: _isPrinting
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.print_rounded, size: 17),
                            label: Text(_isPrinting ? 'PDF...' : 'Print / PDF'),
                          ),
                        ),
                      ],
                    ),
                    if (widget.onVoid != null && !s.isVoided) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton.icon(
                          onPressed: _isVoiding
                              ? null
                              : () async {
                                  setState(() => _isVoiding = true);
                                  await widget.onVoid!(s.transactionId);
                                  if (context.mounted) {
                                    Navigator.of(context).pop();
                                  }
                                },
                          icon: Icon(
                            Icons.undo_rounded,
                            size: 18,
                            color: p.crimsonAlert,
                          ),
                          label: Text(
                            _isVoiding
                                ? 'Voiding & Restoring Inventory...'
                                : 'Void Transaction (Auto-Restores Stock)',
                            style: TextStyle(color: p.crimsonAlert),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OfficialVaultSlipCard extends StatelessWidget {
  const _OfficialVaultSlipCard({required this.slip});

  final TransactionSlip slip;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = slip;

    return Container(
      decoration: BoxDecoration(
        color: p.slipPaper,
        borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
        border: Border.all(color: p.borderHairline, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Security Strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: p.isDark ? const Color(0xFF0A0D0A) : const Color(0xFF111611),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(NvidiaPalette.radiusCard - 1),
              ),
              border: Border(
                bottom: BorderSide(color: p.signalGreen, width: 2.5),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const NvidiaMarketLogoSvg(size: 36),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NVIDIA MARKET • OFFICIAL RECEIPT',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                          color: p.signalGreen,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.slipNumber,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'monospace',
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        '${s.transactionRef} • ${_dateFmt.format(s.issuedAt.toLocal())}',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    SlipAuthenticitySealSvg(size: 40, isVoided: s.isVoided),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: s.isVoided ? p.crimsonAlert : p.signalGreen,
                        borderRadius: BorderRadius.circular(
                          NvidiaPalette.radiusTag,
                        ),
                      ),
                      child: Text(
                        s.isVoided ? 'VOIDED' : 'PAID • VERIFIED',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: s.isVoided
                              ? Colors.white
                              : const Color(0xFF0C0F0C),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Email + In-app vault accountability strip
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: p.surfaceElevated,
                    borderRadius: BorderRadius.circular(
                      NvidiaPalette.radiusInner,
                    ),
                    border: Border.all(color: p.borderHairline),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        s.isEmailed
                            ? Icons.mark_email_read_rounded
                            : Icons.verified_user_outlined,
                        size: 16,
                        color: p.signalGreenDeep,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.effectiveRecipientEmail.isNotEmpty
                              ? '${s.emailStatus.label} (${s.effectiveRecipientEmail}) • Vaulted in App'
                              : 'Archived in In-App Accountability Ledger',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: p.inkPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Parties
                LayoutBuilder(
                  builder: (context, constraints) {
                    final narrow = constraints.maxWidth < 460;
                    final clientBox = _PartyBox(
                      label: 'BILLED TO CLIENT',
                      name: s.clientName,
                      subtitle: s.clientCompany.isNotEmpty
                          ? s.clientCompany
                          : s.effectiveRecipientEmail,
                      tertiary: s.clientCompany.isNotEmpty
                          ? s.effectiveRecipientEmail
                          : '',
                    );
                    final salesBox = _PartyBox(
                      label: 'NVIDIA SALESPERSON',
                      name: s.salespersonName,
                      subtitle: s.salespersonBadge.isNotEmpty
                          ? 'Badge ${s.salespersonBadge}'
                          : 'Authorized Sales Rep',
                      tertiary: 'Method: ${s.paymentMethod.label}',
                    );

                    if (narrow) {
                      return Column(
                        children: [
                          clientBox,
                          const SizedBox(height: 8),
                          salesBox,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: clientBox),
                        const SizedBox(width: 10),
                        Expanded(child: salesBox),
                      ],
                    );
                  },
                ),

                if (s.buildName != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: p.surfaceHighlight,
                      borderRadius: BorderRadius.circular(
                        NvidiaPalette.radiusInner,
                      ),
                      border: Border(
                        left: BorderSide(color: p.signalGreen, width: 3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.memory_rounded,
                          size: 16,
                          color: p.signalGreenDeep,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Custom Rig Build: ${s.buildName} (${s.buildCode ?? ''})',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              color: p.signalGreenDeep,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                // Commercial Invoice Table Header
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: p.surfaceElevated,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(NvidiaPalette.radiusInner),
                    ),
                    border: Border.all(color: p.borderHairline),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: Text(
                          'HARDWARE / SKU',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            color: p.inkMuted,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 34,
                        child: Text(
                          'QTY',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            color: p.inkMuted,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          'AMOUNT',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            color: p.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Container(
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(color: p.borderHairline),
                      right: BorderSide(color: p.borderHairline),
                      bottom: BorderSide(color: p.borderHairline),
                    ),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(NvidiaPalette.radiusInner),
                    ),
                  ),
                  child: Column(
                    children: s.items.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final item = entry.value;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          border: idx == s.items.length - 1
                              ? null
                              : Border(
                                  bottom: BorderSide(
                                    color: p.borderHairline.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 5,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: p.slipInk,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${item.sku} • ${_currencyFmt.format(item.unitPrice)} ea',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontFamily: 'monospace',
                                      color: p.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(
                              width: 34,
                              child: Text(
                                '${item.quantity}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: p.slipInk,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                _currencyFmt.format(item.lineTotal),
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: p.slipInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 14),
                _SlipTotalRow(
                  label: 'Subtotal',
                  value: _currencyFmt.format(s.subtotal),
                ),
                if (s.discountAmount > 0)
                  _SlipTotalRow(
                    label: 'Partner / Client Discount',
                    value: '-${_currencyFmt.format(s.discountAmount)}',
                    valueColor: p.signalGreenDeep,
                  ),
                _SlipTotalRow(
                  label: 'Tax (${(s.taxRate * 100).toStringAsFixed(2)}%)',
                  value: _currencyFmt.format(s.taxAmount),
                ),
                const SizedBox(height: 8),
                Divider(color: p.inkPrimary.withValues(alpha: 0.45), thickness: 1.4),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'TOTAL SETTLEMENT',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        letterSpacing: 0.4,
                        color: p.slipInk,
                      ),
                    ),
                    Text(
                      _currencyFmt.format(s.totalAmount),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 21,
                        color: s.isVoided ? p.crimsonAlert : p.signalGreenDeep,
                        decoration:
                            s.isVoided ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ],
                ),

                if (s.notes.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Transaction Note: ${s.notes}',
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: p.inkSecondary,
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                // Perforated tear strip
                Row(
                  children: List.generate(
                    38,
                    (i) => Expanded(
                      child: Container(
                        height: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        color: i.isEven ? p.borderHairline : Colors.transparent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    SlipVerificationMatrixSvg(
                      seed: '${s.slipNumber}|${s.verificationHash}',
                      size: 54,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SlipBarcodeSvg(
                            code: s.slipNumber,
                            width: 190,
                            height: 28,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'SHA ${s.verificationHash} • ${s.slipNumber}',
                            style: TextStyle(
                              fontSize: 10,
                              letterSpacing: 0.8,
                              fontFamily: 'monospace',
                              color: p.inkMuted,
                            ),
                          ),
                        ],
                      ),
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
}

class _CustomerEmailCopyCard extends StatelessWidget {
  const _CustomerEmailCopyCard({
    required this.slip,
    required this.isSending,
    required this.onSendEmail,
  });

  final TransactionSlip slip;
  final bool isSending;
  final VoidCallback onSendEmail;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final recipient = slip.effectiveRecipientEmail;
    final subject = SlipEmailService.buildSubject(slip);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surfaceCard,
        borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
        border: Border.all(color: p.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: p.surfaceHighlight,
                  borderRadius: BorderRadius.circular(NvidiaPalette.radiusInner),
                ),
                child: Icon(
                  Icons.alternate_email_rounded,
                  size: 18,
                  color: p.signalGreenDeep,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Customer Email Receipt Copy',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      slip.emailStatus.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: slip.isEmailed
                            ? p.signalGreenDeep
                            : p.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: isSending ? null : onSendEmail,
                icon: const Icon(Icons.send_rounded, size: 15),
                label: Text(slip.isEmailed ? 'Resend' : 'Send Email'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(NvidiaPalette.radiusInner),
              border: Border.all(color: p.borderHairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TO: ${recipient.isEmpty ? 'No customer email' : recipient}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: p.inkPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'SUBJECT: $subject',
                  style: TextStyle(fontSize: 12, color: p.inkSecondary),
                ),
                if (slip.emailedAt != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    'DISPATCHED: ${_dateFmt.format(slip.emailedAt!.toLocal())} (${slip.emailChannel})',
                    style: TextStyle(fontSize: 11, color: p.inkMuted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.slipPaper,
              borderRadius: BorderRadius.circular(NvidiaPalette.radiusInner),
              border: Border.all(color: p.borderHairline),
            ),
            child: SelectableText(
              SlipEmailService.buildEmailText(slip),
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 11.5,
                height: 1.45,
                color: p.slipInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PartyBox extends StatelessWidget {
  const _PartyBox({
    required this.label,
    required this.name,
    required this.subtitle,
    required this.tertiary,
  });

  final String label;
  final String name;
  final String subtitle;
  final String tertiary;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: p.surfaceElevated.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(NvidiaPalette.radiusInner),
        border: Border.all(color: p.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: p.inkMuted,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            name,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
              color: p.inkPrimary,
            ),
          ),
          if (subtitle.isNotEmpty)
            Text(
              subtitle,
              style: TextStyle(fontSize: 11.5, color: p.inkSecondary),
            ),
          if (tertiary.isNotEmpty)
            Text(tertiary, style: TextStyle(fontSize: 11, color: p.inkMuted)),
        ],
      ),
    );
  }
}

class _SlipTotalRow extends StatelessWidget {
  const _SlipTotalRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12.5, color: p.inkSecondary)),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: valueColor ?? p.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
