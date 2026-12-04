import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../state/market_controller.dart';
import '../theme/app_theme.dart';
import 'nvidia_svgs.dart';

final _currency = NumberFormat.currency(symbol: '\$');

Future<void> showConnectionAndRoleSheet(
  BuildContext context,
  MarketController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ProfilesAndAccountsSheet(controller: controller),
  );
}

class _ProfilesAndAccountsSheet extends StatefulWidget {
  const _ProfilesAndAccountsSheet({required this.controller});

  final MarketController controller;

  @override
  State<_ProfilesAndAccountsSheet> createState() =>
      _ProfilesAndAccountsSheetState();
}

class _ProfilesAndAccountsSheetState extends State<_ProfilesAndAccountsSheet> {
  final _newNameCtrl = TextEditingController();
  final _newEmailCtrl = TextEditingController();
  final _newCompanyCtrl = TextEditingController();
  final _newPhoneCtrl = TextEditingController();
  bool _showNewClientForm = false;

  @override
  void dispose() {
    _newNameCtrl.dispose();
    _newEmailCtrl.dispose();
    _newCompanyCtrl.dispose();
    _newPhoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = widget.controller;

    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final activeClient = c.activeClient;
        final activeSales = c.activeSalesperson;

        return Container(
          decoration: BoxDecoration(
            color: p.canvas,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(NvidiaPalette.radiusModal),
            ),
            border: Border.all(color: p.borderHairline),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            24 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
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
                const NvidiaMarketBrandLockup(
                  logoSize: 32,
                  subtitle: 'CLIENT & SALES DESK PROFILES',
                ),
                const SizedBox(height: 16),

                // Active Client Selection
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: activeClient?.id,
                  decoration: const InputDecoration(
                    labelText: 'Active Client / Buyer',
                  ),
                  items: c.clients
                      .map(
                        (cli) => DropdownMenuItem(
                          value: cli.id,
                          child: Text(
                            '${cli.fullName}${cli.company.isNotEmpty ? ' • ${cli.company}' : ''}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) c.setActiveClient(v);
                  },
                ),
                if (activeClient != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: p.surfaceCard,
                      borderRadius: BorderRadius.circular(
                        NvidiaPalette.radiusInner,
                      ),
                      border: Border.all(color: p.borderHairline),
                    ),
                    child: Wrap(
                      spacing: 14,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Email: ${activeClient.email}',
                          style: TextStyle(fontSize: 12, color: p.inkSecondary),
                        ),
                        Text(
                          'Orders: ${activeClient.transactionCount}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.inkPrimary,
                          ),
                        ),
                        Text(
                          'Lifetime Spend: ${_currency.format(activeClient.lifetimeSpend)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.signalGreenDeep,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () =>
                        setState(() => _showNewClientForm = !_showNewClientForm),
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
                    label: Text(
                      _showNewClientForm
                          ? 'Hide Client Registration'
                          : 'Register New Client',
                    ),
                  ),
                ),
                if (_showNewClientForm) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.surfaceCard,
                      borderRadius: BorderRadius.circular(
                        NvidiaPalette.radiusCard,
                      ),
                      border: Border.all(color: p.borderHairline),
                    ),
                    child: Column(
                      children: [
                        TextField(
                          controller: _newNameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Client Full Name',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _newEmailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Customer Email (for Slip Delivery)',
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _newCompanyCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Studio / Company',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _newPhoneCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Phone (optional)',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: c.isBusy
                                ? null
                                : () async {
                                    if (_newNameCtrl.text.trim().isEmpty ||
                                        _newEmailCtrl.text.trim().isEmpty) {
                                      return;
                                    }
                                    await c.addClientProfile(
                                      fullName: _newNameCtrl.text.trim(),
                                      email: _newEmailCtrl.text.trim(),
                                      company: _newCompanyCtrl.text.trim(),
                                      phone: _newPhoneCtrl.text.trim(),
                                    );
                                    _newNameCtrl.clear();
                                    _newEmailCtrl.clear();
                                    _newCompanyCtrl.clear();
                                    _newPhoneCtrl.clear();
                                    setState(() => _showNewClientForm = false);
                                  },
                            child: const Text('Save Client Profile'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: activeSales?.id,
                  decoration: const InputDecoration(
                    labelText: 'Active Nvidia Salesperson',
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
                    if (v != null) c.setActiveSalesperson(v);
                  },
                ),
                if (activeSales != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: p.surfaceCard,
                      borderRadius: BorderRadius.circular(
                        NvidiaPalette.radiusInner,
                      ),
                      border: Border.all(color: p.borderHairline),
                    ),
                    child: Wrap(
                      spacing: 14,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Badge: ${activeSales.badgeCode}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.inkPrimary,
                          ),
                        ),
                        Text(
                          'Authorized Sales: ${_currency.format(activeSales.salesTotal)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.signalGreenDeep,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
