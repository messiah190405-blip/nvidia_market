import 'package:flutter/material.dart';
import 'screens/rig_builder_screen.dart';
import 'screens/sales_desk_screen.dart';
import 'screens/showroom_screen.dart';
import 'screens/slips_ledger_screen.dart';
import 'state/market_controller.dart';
import 'theme/app_theme.dart';
import 'widgets/connection_sheet.dart';
import 'widgets/nvidia_svgs.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NvidiaMarketApp());
}

class NvidiaMarketApp extends StatefulWidget {
  const NvidiaMarketApp({super.key, this.controller});

  final MarketController? controller;

  @override
  State<NvidiaMarketApp> createState() => _NvidiaMarketAppState();
}

class _NvidiaMarketAppState extends State<NvidiaMarketApp> {
  late final MarketController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? MarketController();
    if (_ownsController) {
      _controller.initialize();
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'Nvidia Market',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(isDark: _controller.isDarkMode),
          home: _NvidiaMarketShell(controller: _controller),
        );
      },
    );
  }
}

class _NvidiaMarketShell extends StatelessWidget {
  const _NvidiaMarketShell({required this.controller});

  final MarketController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    if (controller.isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const NvidiaMarketLogoSvg(size: 62),
              const SizedBox(height: 16),
              const NvidiaMarketBrandLockup(
                logoSize: 0,
                subtitle: 'AUTHORIZED SILICON EXCHANGE',
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: 190,
                child: LinearProgressIndicator(
                  color: p.signalGreen,
                  backgroundColor: p.surfaceElevated,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final workspace = switch (controller.activeTab) {
      AppWorkspaceTab.market => ShowroomScreen(controller: controller),
      AppWorkspaceTab.builder => RigBuilderScreen(controller: controller),
      AppWorkspaceTab.salesDesk => SalesDeskScreen(controller: controller),
      AppWorkspaceTab.slips => SlipsLedgerScreen(controller: controller),
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 880;

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                _DesktopStudioRail(controller: controller),
                VerticalDivider(width: 1, color: p.borderHairline),
                Expanded(child: SafeArea(child: workspace)),
              ],
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 14,
            title: const NvidiaMarketBrandLockup(
              logoSize: 30,
              compact: true,
            ),
            actions: [
              IconButton(
                tooltip: controller.personaMode == PersonaMode.client
                    ? 'Switch to Nvidia Sales'
                    : 'Switch to Client Mode',
                onPressed: () => controller.setPersonaMode(
                  controller.personaMode == PersonaMode.client
                      ? PersonaMode.salesperson
                      : PersonaMode.client,
                ),
                icon: Icon(
                  controller.personaMode == PersonaMode.client
                      ? Icons.person_outline_rounded
                      : Icons.badge_outlined,
                ),
              ),
              IconButton(
                tooltip: controller.isDarkMode
                    ? 'Studio Alabaster Light'
                    : 'Precision Obsidian Dark',
                onPressed: controller.toggleDarkMode,
                icon: Icon(
                  controller.isDarkMode
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
              ),
              IconButton(
                tooltip: 'Client & Sales Profiles',
                onPressed: () =>
                    showConnectionAndRoleSheet(context, controller),
                icon: const Icon(Icons.manage_accounts_outlined),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: workspace,
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: p.borderHairline)),
            ),
            child: NavigationBar(
              selectedIndex: controller.activeTab.index,
              onDestinationSelected: (idx) =>
                  controller.setTab(AppWorkspaceTab.values[idx]),
              destinations: [
                NavigationDestination(
                  icon: Badge.count(
                    count: controller.cartItemCount,
                    isLabelVisible: controller.cartItemCount > 0,
                    child: const Icon(Icons.storefront_outlined),
                  ),
                  selectedIcon: const Icon(Icons.storefront_rounded),
                  label: 'Market',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.memory_outlined),
                  selectedIcon: Icon(Icons.memory_rounded),
                  label: 'Rig Builder',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.point_of_sale_outlined),
                  selectedIcon: Icon(Icons.point_of_sale_rounded),
                  label: 'Sales Desk',
                ),
                NavigationDestination(
                  icon: Badge.count(
                    count: controller.slips.length,
                    isLabelVisible: controller.slips.isNotEmpty,
                    child: const Icon(Icons.receipt_long_outlined),
                  ),
                  selectedIcon: const Icon(Icons.receipt_long_rounded),
                  label: 'Slips',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DesktopStudioRail extends StatelessWidget {
  const _DesktopStudioRail({required this.controller});

  final MarketController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Container(
      width: 244,
      color: p.surfaceCard,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const NvidiaMarketBrandLockup(
                logoSize: 38,
                subtitle: 'SILICON EXCHANGE',
              ),
              const SizedBox(height: 18),

              // Persona Switcher
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  borderRadius: BorderRadius.circular(
                    NvidiaPalette.radiusControl,
                  ),
                  border: Border.all(color: p.borderHairline),
                ),
                child: Row(
                  children: [
                    _PersonaChip(
                      label: 'Client',
                      active: controller.personaMode == PersonaMode.client,
                      onTap: () =>
                          controller.setPersonaMode(PersonaMode.client),
                    ),
                    _PersonaChip(
                      label: 'Nvidia Sales',
                      active:
                          controller.personaMode == PersonaMode.salesperson,
                      onTap: () =>
                          controller.setPersonaMode(PersonaMode.salesperson),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              _RailItem(
                icon: Icons.storefront_rounded,
                label: 'Showroom',
                badge: controller.cartItemCount > 0
                    ? '${controller.cartItemCount}'
                    : null,
                selected: controller.activeTab == AppWorkspaceTab.market,
                onTap: () => controller.setTab(AppWorkspaceTab.market),
              ),
              const SizedBox(height: 5),
              _RailItem(
                icon: Icons.memory_rounded,
                label: 'Rig Builder',
                badge: controller.buildSlots.isNotEmpty
                    ? '${controller.buildSlots.length}'
                    : null,
                selected: controller.activeTab == AppWorkspaceTab.builder,
                onTap: () => controller.setTab(AppWorkspaceTab.builder),
              ),
              const SizedBox(height: 5),
              _RailItem(
                icon: Icons.point_of_sale_rounded,
                label: 'Sales Desk',
                badge: controller.lowStockCount > 0
                    ? '${controller.lowStockCount}'
                    : null,
                selected: controller.activeTab == AppWorkspaceTab.salesDesk,
                onTap: () => controller.setTab(AppWorkspaceTab.salesDesk),
              ),
              const SizedBox(height: 5),
              _RailItem(
                icon: Icons.receipt_long_rounded,
                label: 'Slips & Audit',
                badge: controller.slips.isNotEmpty
                    ? '${controller.slips.length}'
                    : null,
                selected: controller.activeTab == AppWorkspaceTab.slips,
                onTap: () => controller.setTab(AppWorkspaceTab.slips),
              ),

              const Spacer(),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
                  border: Border.all(color: p.borderHairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      controller.personaMode == PersonaMode.client
                          ? 'ACTIVE CLIENT'
                          : 'ACTIVE SALESPERSON',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: p.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      controller.personaMode == PersonaMode.client
                          ? (controller.activeClient?.fullName ?? 'Client')
                          : (controller.activeSalesperson?.fullName ??
                              'Nvidia Sales'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: p.inkPrimary,
                      ),
                    ),
                    Text(
                      controller.personaMode == PersonaMode.client
                          ? (controller.activeClient?.company ?? 'Partner')
                          : (controller.activeSalesperson?.badgeCode ??
                              'NV-SALES'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: p.inkSecondary),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => showConnectionAndRoleSheet(
                              context,
                              controller,
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                            ),
                            child: const Text(
                              'Profiles',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton.outlined(
                          tooltip: controller.isDarkMode
                              ? 'Light Studio'
                              : 'Obsidian Dark',
                          onPressed: controller.toggleDarkMode,
                          style: IconButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                NvidiaPalette.radiusControl,
                              ),
                            ),
                          ),
                          icon: Icon(
                            controller.isDarkMode
                                ? Icons.light_mode_outlined
                                : Icons.dark_mode_outlined,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PersonaChip extends StatelessWidget {
  const _PersonaChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(NvidiaPalette.radiusInner),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.surfaceCard : Colors.transparent,
            borderRadius: BorderRadius.circular(NvidiaPalette.radiusInner),
            border: active ? Border.all(color: p.borderHairline) : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? p.inkPrimary : p.inkSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(NvidiaPalette.radiusControl),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? p.surfaceHighlight : Colors.transparent,
          borderRadius: BorderRadius.circular(NvidiaPalette.radiusControl),
          border: Border(
            left: BorderSide(
              color: selected ? p.signalGreen : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? p.signalGreenDeep : p.inkSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? p.signalGreenDeep : p.inkPrimary,
                ),
              ),
            ),
            if (badge != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: selected ? p.signalGreen : p.surfaceElevated,
                  borderRadius: BorderRadius.circular(NvidiaPalette.radiusTag),
                ),
                child: Text(
                  badge!,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: selected
                        ? (p.isDark ? const Color(0xFF0C0F0C) : Colors.white)
                        : p.inkSecondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
