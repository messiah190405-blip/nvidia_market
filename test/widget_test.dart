import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nvidia_market/main.dart';
import 'package:nvidia_market/models/market_models.dart';
import 'package:nvidia_market/services/market_repository.dart';
import 'package:nvidia_market/state/market_controller.dart';

void main() {
  group('MarketController & LocalTriggerEngineRepository', () {
    test('initializes catalog, profiles, and starter rig preset', () async {
      final controller = MarketController();
      await controller.initialize();

      expect(controller.isLoading, isFalse);
      expect(controller.categories, isNotEmpty);
      expect(controller.products, isNotEmpty);
      expect(controller.clients, isNotEmpty);
      expect(controller.salespeople, isNotEmpty);
      expect(controller.slips, isNotEmpty);
      expect(controller.buildSlots, isNotEmpty);

      controller.setSortOption(ShowroomSortOption.priceDesc);
      final sorted = controller.filteredProducts;
      expect(sorted.first.unitPrice, greaterThanOrEqualTo(sorted.last.unitPrice));

      final draft = await controller.saveCurrentBuildDraft(notes: 'Q1 cluster');
      expect(draft.buildCode, startsWith('RIG-'));
      expect(draft.status, 'draft');
    });

    test('direct sale auto-generates slip, deducts stock, and logs movement', () async {
      final controller = MarketController();
      await controller.initialize();

      final target = controller.products.firstWhere((p) => p.stockQuantity >= 2);
      final initialStock = target.stockQuantity;
      final initialSlips = controller.slips.length;
      final initialMovements = controller.movements.length;

      controller.addToCart(target, quantity: 2);
      final slip = await controller.checkoutCart(
        paymentMethod: PaymentMethod.card,
        discountAmount: 100,
        notes: 'Priority test delivery',
      );

      expect(slip.slipNumber, startsWith('NVD-'));
      expect(slip.items.length, 1);
      expect(slip.items.first.quantity, 2);
      expect(slip.discountAmount, 100);
      expect(slip.verificationHash, isNotEmpty);
      expect(slip.effectiveRecipientEmail, isNotEmpty);
      expect(controller.slips.length, initialSlips + 1);
      expect(controller.movements.length, greaterThan(initialMovements));

      final emailed = await controller.markSlipSentViaMailClient(
        slip,
        'client-override@lab.ai',
      );
      expect(emailed.isEmailed, isTrue);
      expect(emailed.effectiveRecipientEmail, 'client-override@lab.ai');

      final updated = controller.products.firstWhere((p) => p.id == target.id);
      expect(updated.stockQuantity, initialStock - 2);
      expect(controller.cart, isEmpty);
    });

    test('custom rig build creates build record, slip, and deducts slot stock', () async {
      final controller = MarketController();
      await controller.initialize();

      controller.applyRigPreset(MarketController.presets.first);
      final primaryGpu = controller.buildSlots['Primary GPU']!.product;
      final initialGpuStock = primaryGpu.stockQuantity;

      final slip = await controller.purchaseCustomBuild(
        paymentMethod: PaymentMethod.corporatePo,
        notes: 'Lab cluster node',
      );

      expect(slip.isCustomBuild, isTrue);
      expect(slip.buildName, MarketController.presets.first.name);
      expect(slip.items.length, controller.buildSlots.length);

      final updatedGpu = controller.products.firstWhere((p) => p.id == primaryGpu.id);
      expect(updatedGpu.stockQuantity, initialGpuStock - 1);
    });

    test('salesperson can restock existing item and create new item', () async {
      final controller = MarketController();
      await controller.initialize();

      final gpu = controller.products.first;
      final stockBefore = gpu.stockQuantity;

      final restocked = await controller.restockExistingProduct(
        productId: gpu.id,
        quantityAdded: 7,
        note: 'Quarterly shipment',
      );
      expect(restocked.stockQuantity, stockBefore + 7);
      expect(controller.movements.first.movementType, 'restock');

      final created = await controller.addNewProduct(
        NewProductRequest(
          sku: 'NV-TEST-5070TI',
          categoryId: controller.categories.first.id,
          name: 'Nvidia GeForce RTX 5070 Ti Studio',
          series: 'Blackwell RTX',
          architecture: 'Blackwell',
          shortTagline: '16GB GDDR7 • Studio Ready',
          description: 'Test product created from Sales Desk.',
          unitPrice: 899,
          initialStock: 15,
          wattageTdp: 285,
          vramGb: 16,
          interfaceSlot: 'PCIe 5.0 x16',
          formFactor: 'Dual-Slot',
          svgAssetKey: 'gpu_rtx',
        ),
      );

      expect(created.sku, 'NV-TEST-5070TI');
      expect(created.stockQuantity, 15);
      expect(
        controller.products.any((p) => p.sku == 'NV-TEST-5070TI'),
        isTrue,
      );
    });

    test('voiding a transaction reverses stock and marks slip voided', () async {
      final controller = MarketController();
      await controller.initialize();

      final target = controller.products.firstWhere((p) => p.stockQuantity >= 1);
      final stockBefore = target.stockQuantity;

      controller.addToCart(target, quantity: 1);
      final slip = await controller.checkoutCart(
        paymentMethod: PaymentMethod.wireTransfer,
      );

      expect(
        controller.products.firstWhere((p) => p.id == target.id).stockQuantity,
        stockBefore - 1,
      );

      await controller.voidTransaction(slip.transactionId);

      final voidedSlip = controller.slips.firstWhere(
        (s) => s.transactionId == slip.transactionId,
      );
      expect(voidedSlip.isVoided, isTrue);
      expect(
        controller.products.firstWhere((p) => p.id == target.id).stockQuantity,
        stockBefore,
      );
    });
  });

  group('NvidiaMarketApp UI', () {
    testWidgets('renders Showroom, navigates workspaces, opens Profiles without DB fields, and toggles theme', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final controller = MarketController();
      await controller.initialize();

      await tester.pumpWidget(NvidiaMarketApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('Nvidia Silicon Showroom'), findsOneWidget);

      // Verify Profiles modal has no Supabase URL/Key inputs
      await tester.tap(find.text('Profiles'));
      await tester.pumpAndSettle();
      expect(find.text('Supabase Project URL'), findsNothing);
      expect(find.text('Supabase Anon Key'), findsNothing);
      expect(find.text('Active Client / Buyer'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Switch to Rig Builder
      await tester.tap(find.text('Rig Builder').first);
      await tester.pumpAndSettle();
      expect(find.text('Nvidia Rig Builder Studio'), findsOneWidget);

      // Switch to Sales Desk
      await tester.tap(find.text('Sales Desk'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Welcome,'), findsOneWidget);

      // Switch to Slips & Audit and open Slip Viewer
      await tester.tap(find.text('Slips & Audit'));
      await tester.pumpAndSettle();
      expect(find.text('Official Transaction Slips'), findsOneWidget);

      await tester.tap(find.text('View Slip →').first);
      await tester.pumpAndSettle();
      expect(find.text('In-App Vault Slip'), findsOneWidget);
      expect(find.text('Customer Email Copy'), findsOneWidget);
      await tester.tap(find.text('Customer Email Copy'));
      await tester.pumpAndSettle();
      expect(find.text('Customer Email Receipt Copy'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // Toggle dark mode
      controller.toggleDarkMode();
      await tester.pumpAndSettle();
      expect(controller.isDarkMode, isTrue);
    });

    testWidgets('renders mobile viewport without overflow', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final controller = MarketController();
      await controller.initialize();

      await tester.pumpWidget(NvidiaMarketApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('NVIDIA'), findsOneWidget);
      expect(find.text('MARKET'), findsOneWidget);
      expect(find.text('Nvidia Silicon Showroom'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Rig Builder'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nvidia Rig Builder Studio'), findsOneWidget);

      await tester.tap(find.text('Sales Desk'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Welcome,'), findsOneWidget);

      await tester.tap(find.text('Slips'));
      await tester.pumpAndSettle();
      expect(find.text('Official Transaction Slips'), findsOneWidget);
    });
  });
}
