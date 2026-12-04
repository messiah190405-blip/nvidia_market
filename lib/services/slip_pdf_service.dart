import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/market_models.dart';

class SlipPdfService {
  static final _currency = NumberFormat.currency(symbol: '\$');
  static final _dateFmt = DateFormat('MMM dd, yyyy • HH:mm');

  static Future<Uint8List> buildSlipPdf(TransactionSlip slip) async {
    final doc = pw.Document();
    final nvidiaGreen = PdfColor.fromHex('#76B900');
    final greenDeep = PdfColor.fromHex('#284D00');
    final inkDark = PdfColor.fromHex('#111611');
    final slate = PdfColor.fromHex('#475045');
    final hairline = PdfColor.fromHex('#D5DBD0');
    final softBg = PdfColor.fromHex('#F3F5F0');
    final crimson = PdfColor.fromHex('#C0392B');

    const emblemSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 72 72">
  <polygon points="14,4 58,4 68,14 68,58 58,68 14,68 4,58 4,14" fill="#111611" stroke="#252E24" stroke-width="2"/>
  <path d="M15 36 L25 22 L43 22 L36 30 L26 30 L21 36 L27 44 L43 44 L51 34 L57 36 L46 50 L24 50 Z" fill="#76B900"/>
  <path d="M23 36 L30 27 L48 27 L57 36 L49 46 L35 46 L40 40 L47 40 L50 36 L44 31 L32 31 L27 36 Z" fill="#9CE01B"/>
  <polygon points="36,30 42,36 36,42 30,36" fill="#111611" stroke="#9CE01B" stroke-width="1.5"/>
</svg>
''';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Architectural Top Banner
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: inkDark,
                  borderRadius: pw.BorderRadius.circular(4),
                  border: pw.Border(
                    bottom: pw.BorderSide(color: nvidiaGreen, width: 3),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Row(
                      children: [
                        pw.SvgImage(svg: emblemSvg, width: 38, height: 38),
                        pw.SizedBox(width: 12),
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'NVIDIA MARKET • AUTHORIZED SILICON EXCHANGE',
                              style: pw.TextStyle(
                                fontSize: 8.5,
                                fontWeight: pw.FontWeight.bold,
                                color: nvidiaGreen,
                                letterSpacing: 1.1,
                              ),
                            ),
                            pw.SizedBox(height: 3),
                            pw.Text(
                              'OFFICIAL TRANSACTION SLIP',
                              style: pw.TextStyle(
                                fontSize: 16,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.white,
                              ),
                            ),
                            pw.Text(
                              'Issued ${_dateFmt.format(slip.issuedAt.toLocal())}',
                              style: pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey300,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          slip.slipNumber,
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.white,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'Ref: ${slip.transactionRef}',
                          style: pw.TextStyle(
                            fontSize: 8.5,
                            color: PdfColors.grey300,
                          ),
                        ),
                        pw.SizedBox(height: 5),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: pw.BoxDecoration(
                            color: slip.isVoided ? crimson : nvidiaGreen,
                            borderRadius: pw.BorderRadius.circular(2),
                          ),
                          child: pw.Text(
                            slip.isVoided ? 'VOIDED' : 'PAID & VERIFIED',
                            style: pw.TextStyle(
                              fontSize: 8.5,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 16),

              // Parties
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(11),
                      decoration: pw.BoxDecoration(
                        color: softBg,
                        border: pw.Border.all(color: hairline),
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'BILLED TO CLIENT',
                            style: pw.TextStyle(
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                              color: slate,
                              letterSpacing: 0.7,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            slip.clientName,
                            style: pw.TextStyle(
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                              color: inkDark,
                            ),
                          ),
                          if (slip.clientCompany.isNotEmpty)
                            pw.Text(
                              slip.clientCompany,
                              style: pw.TextStyle(fontSize: 9.5, color: slate),
                            ),
                          if (slip.effectiveRecipientEmail.isNotEmpty)
                            pw.Text(
                              slip.effectiveRecipientEmail,
                              style: pw.TextStyle(fontSize: 9.5, color: slate),
                            ),
                        ],
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(11),
                      decoration: pw.BoxDecoration(
                        color: softBg,
                        border: pw.Border.all(color: hairline),
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'NVIDIA SALESPERSON & SETTLEMENT',
                            style: pw.TextStyle(
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                              color: slate,
                              letterSpacing: 0.7,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            slip.salespersonName,
                            style: pw.TextStyle(
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                              color: inkDark,
                            ),
                          ),
                          if (slip.salespersonBadge.isNotEmpty)
                            pw.Text(
                              'Authorized Badge: ${slip.salespersonBadge}',
                              style: pw.TextStyle(fontSize: 9.5, color: slate),
                            ),
                          pw.Text(
                            'Method: ${slip.paymentMethod.label}',
                            style: pw.TextStyle(fontSize: 9.5, color: slate),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              if (slip.buildName != null) ...[
                pw.SizedBox(height: 10),
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(9),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromHex('#E4F2CE'),
                    border: pw.Border(
                      left: pw.BorderSide(color: nvidiaGreen, width: 3),
                    ),
                  ),
                  child: pw.Text(
                    'CUSTOM WORKSTATION BUILD: ${slip.buildName} (${slip.buildCode ?? ''})',
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: greenDeep,
                    ),
                  ),
                ),
              ],

              pw.SizedBox(height: 16),

              // Itemized Table
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 9,
                  color: PdfColors.white,
                ),
                headerDecoration: pw.BoxDecoration(color: inkDark),
                cellStyle: pw.TextStyle(fontSize: 9.5, color: inkDark),
                cellPadding: const pw.EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 7,
                ),
                border: pw.TableBorder.all(color: hairline, width: 0.6),
                headers: const ['SKU', 'Hardware Description', 'Qty', 'Unit Price', 'Line Total'],
                data: slip.items
                    .map(
                      (item) => [
                        item.sku,
                        item.name,
                        '${item.quantity}',
                        _currency.format(item.unitPrice),
                        _currency.format(item.lineTotal),
                      ],
                    )
                    .toList(),
              ),

              pw.SizedBox(height: 16),

              // Totals + Email Audit Box
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Container(
                      margin: const pw.EdgeInsets.only(right: 16),
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        color: softBg,
                        border: pw.Border.all(color: hairline),
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'DUAL-COPY ACCOUNTABILITY RECORD',
                            style: pw.TextStyle(
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                              color: greenDeep,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            'In-App Ledger Copy: Archived & Trigger-Verified',
                            style: pw.TextStyle(fontSize: 8.5, color: slate),
                          ),
                          pw.Text(
                            'Customer Email Copy: ${slip.effectiveRecipientEmail} (${slip.emailStatus.label})',
                            style: pw.TextStyle(fontSize: 8.5, color: slate),
                          ),
                          if (slip.notes.isNotEmpty) ...[
                            pw.SizedBox(height: 4),
                            pw.Text(
                              'Note: ${slip.notes}',
                              style: pw.TextStyle(
                                fontSize: 8.5,
                                fontStyle: pw.FontStyle.italic,
                                color: slate,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  pw.Container(
                    width: 215,
                    child: pw.Column(
                      children: [
                        _totalRow('Subtotal', _currency.format(slip.subtotal)),
                        if (slip.discountAmount > 0)
                          _totalRow(
                            'Partner Discount',
                            '-${_currency.format(slip.discountAmount)}',
                          ),
                        _totalRow(
                          'Tax (${(slip.taxRate * 100).toStringAsFixed(2)}%)',
                          _currency.format(slip.taxAmount),
                        ),
                        pw.Divider(color: inkDark, thickness: 1.2),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              'GRAND TOTAL',
                              style: pw.TextStyle(
                                fontSize: 11.5,
                                fontWeight: pw.FontWeight.bold,
                                color: inkDark,
                              ),
                            ),
                            pw.Text(
                              _currency.format(slip.totalAmount),
                              style: pw.TextStyle(
                                fontSize: 14,
                                fontWeight: pw.FontWeight.bold,
                                color: slip.isVoided ? crimson : greenDeep,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              pw.Spacer(),
              pw.Divider(color: hairline),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'SHA-256 Verification: ${slip.verificationHash}',
                    style: pw.TextStyle(fontSize: 8, color: slate),
                  ),
                  pw.Text(
                    'Nvidia Market • Official Commercial Slip',
                    style: pw.TextStyle(fontSize: 8, color: slate),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  static pw.Widget _totalRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 9.5)),
          pw.Text(
            value,
            style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
