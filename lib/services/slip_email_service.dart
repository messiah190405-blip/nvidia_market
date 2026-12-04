import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/market_models.dart';

class SlipEmailDispatchResult {
  const SlipEmailDispatchResult({
    required this.status,
    required this.channel,
    required this.recipientEmail,
    required this.subject,
    required this.htmlBody,
    required this.textBody,
    required this.dispatchedAt,
    this.providerMessageId = '',
    this.note = '',
  });

  final EmailDeliveryStatus status;
  final String channel;
  final String recipientEmail;
  final String subject;
  final String htmlBody;
  final String textBody;
  final DateTime dispatchedAt;
  final String providerMessageId;
  final String note;
}

class SlipEmailService {
  static final _currency = NumberFormat.currency(symbol: '\$');
  static final _dateFmt = DateFormat('MMM dd, yyyy • HH:mm');

  static String buildSubject(TransactionSlip slip) =>
      'Nvidia Market Official Slip ${slip.slipNumber} • ${_currency.format(slip.totalAmount)}';

  static String buildEmailText(TransactionSlip slip) {
    final itemsBlock = slip.items
        .map(
          (i) =>
              '  • ${i.name} [${i.sku}] × ${i.quantity}  —  ${_currency.format(i.lineTotal)}',
        )
        .join('\n');

    return '''
NVIDIA MARKET — AUTHORIZED SILICON EXCHANGE
Official Customer Receipt & Transaction Slip
============================================================
Slip Number       : ${slip.slipNumber}
Transaction Ref   : ${slip.transactionRef}
Issued Timestamp  : ${_dateFmt.format(slip.issuedAt.toLocal())}
Status            : ${slip.status.toUpperCase()}

CUSTOMER / BUYER
  ${slip.clientName}${slip.clientCompany.isNotEmpty ? ' (${slip.clientCompany})' : ''}
  Email: ${slip.effectiveRecipientEmail}

NVIDIA SALESPERSON
  ${slip.salespersonName}${slip.salespersonBadge.isNotEmpty ? ' • Badge ${slip.salespersonBadge}' : ''}
  Payment Method: ${slip.paymentMethod.label}
${slip.buildName != null ? '\nCUSTOM RIG CONFIGURATION\n  ${slip.buildName} (${slip.buildCode ?? ''})\n' : ''}
ITEMIZED HARDWARE
$itemsBlock

SETTLEMENT SUMMARY
  Subtotal        : ${_currency.format(slip.subtotal)}
  ${slip.discountAmount > 0 ? 'Discount        : -${_currency.format(slip.discountAmount)}\n  ' : ''}Tax (${(slip.taxRate * 100).toStringAsFixed(2)}%)   : ${_currency.format(slip.taxAmount)}
  GRAND TOTAL     : ${_currency.format(slip.totalAmount)}

ACCOUNTABILITY & VERIFICATION
  Verification SHA: ${slip.verificationHash}
  In-App Vault Copy: Archived in Nvidia Market Slips Ledger
============================================================
''';
  }

  static String _esc(String raw) => const HtmlEscape().convert(raw);

  static String buildEmailHtml(TransactionSlip slip) {
    final rows = slip.items
        .map(
          (item) => '''
<tr>
  <td style="padding:10px 8px;border-bottom:1px solid #E3E7DF;">
    <div style="font-weight:700;color:#111611;font-size:13px;">${_esc(item.name)}</div>
    <div style="font-family:monospace;font-size:11px;color:#6E776B;">${_esc(item.sku)} • ${_esc(item.category)}</div>
  </td>
  <td style="padding:10px 8px;border-bottom:1px solid #E3E7DF;text-align:center;font-weight:600;font-size:13px;">${item.quantity}</td>
  <td style="padding:10px 8px;border-bottom:1px solid #E3E7DF;text-align:right;font-size:13px;">${_currency.format(item.unitPrice)}</td>
  <td style="padding:10px 8px;border-bottom:1px solid #E3E7DF;text-align:right;font-weight:700;font-size:13px;">${_currency.format(item.lineTotal)}</td>
</tr>''',
        )
        .join('');

    return '''
<!DOCTYPE html>
<html>
<body style="margin:0;padding:24px;background:#F3F5F0;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,sans-serif;color:#111611;">
  <div style="max-width:640px;margin:0 auto;background:#FFFFFF;border:1px solid #D5DBD0;border-radius:6px;overflow:hidden;">
    <div style="background:#111611;padding:18px 24px;border-bottom:3px solid #76B900;">
      <div style="font-size:11px;letter-spacing:1.4px;font-weight:800;color:#8CE000;">NVIDIA MARKET • AUTHORIZED SILICON EXCHANGE</div>
      <div style="font-size:20px;font-weight:800;color:#FFFFFF;margin-top:4px;">Official Customer Transaction Slip</div>
    </div>
    <div style="padding:20px 24px;">
      <table style="width:100%;border-collapse:collapse;margin-bottom:16px;">
        <tr>
          <td style="vertical-align:top;">
            <div style="font-size:11px;color:#747D71;font-weight:700;">SLIP NUMBER</div>
            <div style="font-size:18px;font-weight:800;font-family:monospace;">${_esc(slip.slipNumber)}</div>
            <div style="font-size:12px;color:#475045;">Ref ${_esc(slip.transactionRef)} • ${_dateFmt.format(slip.issuedAt.toLocal())}</div>
          </td>
          <td style="vertical-align:top;text-align:right;">
            <span style="display:inline-block;padding:4px 10px;background:#E4F2CE;color:#284D00;font-weight:800;font-size:11px;border-radius:3px;">${_esc(slip.status.toUpperCase())}</span>
          </td>
        </tr>
      </table>

      <table style="width:100%;border-collapse:collapse;margin-bottom:16px;background:#F3F5F0;border:1px solid #D5DBD0;">
        <tr>
          <td style="padding:12px;width:50%;vertical-align:top;">
            <div style="font-size:10px;font-weight:800;color:#747D71;letter-spacing:0.6px;">BILLED TO CLIENT</div>
            <div style="font-weight:700;font-size:14px;margin-top:3px;">${_esc(slip.clientName)}</div>
            <div style="font-size:12px;color:#475045;">${_esc(slip.clientCompany)}</div>
            <div style="font-size:12px;color:#475045;">${_esc(slip.effectiveRecipientEmail)}</div>
          </td>
          <td style="padding:12px;width:50%;vertical-align:top;border-left:1px solid #D5DBD0;">
            <div style="font-size:10px;font-weight:800;color:#747D71;letter-spacing:0.6px;">NVIDIA SALESPERSON</div>
            <div style="font-weight:700;font-size:14px;margin-top:3px;">${_esc(slip.salespersonName)}</div>
            <div style="font-size:12px;color:#475045;">Badge: ${_esc(slip.salespersonBadge)}</div>
            <div style="font-size:12px;color:#475045;">Method: ${_esc(slip.paymentMethod.label)}</div>
          </td>
        </tr>
      </table>

      ${slip.buildName != null ? '<div style="padding:10px 12px;background:#E4F2CE;border-left:3px solid #76B900;margin-bottom:14px;font-size:12.5px;font-weight:700;color:#284D00;">Custom Nvidia Rig Build: ${_esc(slip.buildName!)} (${_esc(slip.buildCode ?? '')})</div>' : ''}

      <table style="width:100%;border-collapse:collapse;margin-bottom:16px;">
        <thead>
          <tr style="background:#111611;color:#FFFFFF;font-size:11px;text-transform:uppercase;letter-spacing:0.6px;">
            <th style="padding:8px;text-align:left;">Hardware / SKU</th>
            <th style="padding:8px;text-align:center;">Qty</th>
            <th style="padding:8px;text-align:right;">Unit</th>
            <th style="padding:8px;text-align:right;">Line Total</th>
          </tr>
        </thead>
        <tbody>$rows</tbody>
      </table>

      <table style="width:260px;margin-left:auto;border-collapse:collapse;font-size:13px;">
        <tr><td style="padding:4px 0;color:#475045;">Subtotal</td><td style="text-align:right;font-weight:600;">${_currency.format(slip.subtotal)}</td></tr>
        ${slip.discountAmount > 0 ? '<tr><td style="padding:4px 0;color:#284D00;">Discount</td><td style="text-align:right;font-weight:600;color:#284D00;">-${_currency.format(slip.discountAmount)}</td></tr>' : ''}
        <tr><td style="padding:4px 0;color:#475045;">Tax (${(slip.taxRate * 100).toStringAsFixed(2)}%)</td><td style="text-align:right;font-weight:600;">${_currency.format(slip.taxAmount)}</td></tr>
        <tr><td colspan="2" style="border-top:2px solid #111611;padding-top:8px;"></td></tr>
        <tr><td style="font-weight:800;font-size:14px;">TOTAL PAID</td><td style="text-align:right;font-weight:800;font-size:18px;color:#284D00;">${_currency.format(slip.totalAmount)}</td></tr>
      </table>

      <div style="margin-top:20px;padding-top:14px;border-top:1px dashed #D5DBD0;font-size:11px;color:#747D71;">
        <div><strong>Verification Hash:</strong> <span style="font-family:monospace;">${_esc(slip.verificationHash)}</span></div>
        <div style="margin-top:4px;">An identical verified copy is archived in Nvidia Market's immutable transaction ledger for full accountability and transparency.</div>
      </div>
    </div>
  </div>
</body>
</html>
''';
  }

  /// Attempts live server-side delivery via Supabase Edge Function `send-slip-email`.
  /// Always generates the formatted customer email payload & falls back gracefully
  /// to `archived` (ready for native Mail/PDF share) if Edge Function SMTP isn't configured yet.
  static Future<SlipEmailDispatchResult> attemptAutoDispatch(
    TransactionSlip slip, {
    SupabaseClient? supabaseClient,
    String? overrideEmail,
  }) async {
    final targetEmail = (overrideEmail != null && overrideEmail.trim().isNotEmpty)
        ? overrideEmail.trim()
        : slip.effectiveRecipientEmail;
    final subject = buildSubject(slip);
    final html = buildEmailHtml(slip);
    final text = buildEmailText(slip);
    final now = DateTime.now();

    if (targetEmail.isEmpty || !targetEmail.contains('@')) {
      return SlipEmailDispatchResult(
        status: EmailDeliveryStatus.failed,
        channel: 'in_app_archive',
        recipientEmail: targetEmail,
        subject: subject,
        htmlBody: html,
        textBody: text,
        dispatchedAt: now,
        note: 'Missing valid customer email address.',
      );
    }

    if (supabaseClient != null) {
      try {
        final response = await supabaseClient.functions
            .invoke(
              'send-slip-email',
              body: {
                'slip_id': slip.slipId,
                'transaction_id': slip.transactionId,
                'slip_number': slip.slipNumber,
                'recipient_email': targetEmail,
                'recipient_name': slip.clientName,
                'subject': subject,
                'html': html,
                'text': text,
              },
            )
            .timeout(const Duration(seconds: 6));

        final data = response.data is Map
            ? Map<String, dynamic>.from(response.data as Map)
            : const <String, dynamic>{};
        final delivered = data['delivered'] == true;
        final msgId = data['provider_message_id']?.toString() ?? '';
        final message = data['message']?.toString() ?? '';

        return SlipEmailDispatchResult(
          status: delivered
              ? EmailDeliveryStatus.sent
              : EmailDeliveryStatus.archived,
          channel: delivered ? 'edge_smtp' : 'in_app_archive',
          recipientEmail: targetEmail,
          subject: subject,
          htmlBody: html,
          textBody: text,
          dispatchedAt: now,
          providerMessageId: msgId,
          note: message,
        );
      } catch (e) {
        return SlipEmailDispatchResult(
          status: EmailDeliveryStatus.archived,
          channel: 'in_app_archive',
          recipientEmail: targetEmail,
          subject: subject,
          htmlBody: html,
          textBody: text,
          dispatchedAt: now,
          note: 'In-app email copy archived (ready for Mail/PDF dispatch).',
        );
      }
    }

    return SlipEmailDispatchResult(
      status: EmailDeliveryStatus.archived,
      channel: 'in_app_archive',
      recipientEmail: targetEmail,
      subject: subject,
      htmlBody: html,
      textBody: text,
      dispatchedAt: now,
      note: 'Customer email version generated & archived for dispatch.',
    );
  }
}
