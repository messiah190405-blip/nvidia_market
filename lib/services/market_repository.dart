import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/market_models.dart';
import 'slip_email_service.dart';

class MarketSnapshot {
  const MarketSnapshot({
    required this.categories,
    required this.products,
    required this.profiles,
    required this.slips,
    required this.movements,
    required this.builds,
  });

  final List<MarketCategory> categories;
  final List<NvidiaProduct> products;
  final List<MarketProfile> profiles;
  final List<TransactionSlip> slips;
  final List<InventoryMovement> movements;
  final List<CustomBuildRecord> builds;
}

class SaleLineRequest {
  const SaleLineRequest({required this.productId, required this.quantity});

  final String productId;
  final int quantity;

  Map<String, dynamic> toJson() => {
    'product_id': productId,
    'quantity': quantity,
  };
}

class NewProductRequest {
  const NewProductRequest({
    required this.sku,
    required this.categoryId,
    required this.name,
    required this.series,
    required this.architecture,
    required this.shortTagline,
    required this.description,
    required this.unitPrice,
    required this.initialStock,
    required this.wattageTdp,
    required this.vramGb,
    required this.interfaceSlot,
    required this.formFactor,
    required this.svgAssetKey,
  });

  final String sku;
  final String categoryId;
  final String name;
  final String series;
  final String architecture;
  final String shortTagline;
  final String description;
  final double unitPrice;
  final int initialStock;
  final int wattageTdp;
  final int vramGb;
  final String interfaceSlot;
  final String formFactor;
  final String svgAssetKey;
}

abstract class MarketRepository {
  bool get isLiveSupabase;
  String get engineLabel;
  SupabaseClient? get rawClient;

  Future<MarketSnapshot> fetchSnapshot();

  Future<TransactionSlip> executeSaleTransaction({
    required String clientId,
    required String salespersonId,
    required List<SaleLineRequest> items,
    required PaymentMethod paymentMethod,
    double discountAmount = 0,
    String? customBuildId,
    String transactionType = 'direct_sale',
    String notes = '',
  });

  Future<NvidiaProduct> restockProduct({
    required String productId,
    required int quantityAdded,
    required String salespersonId,
    required String note,
  });

  Future<NvidiaProduct> createProduct({
    required NewProductRequest request,
    required String salespersonId,
  });

  Future<CustomBuildRecord> saveCustomBuild({
    required String clientId,
    required String buildName,
    required String useCase,
    required List<BuildSlotSelection> selections,
    String status = 'submitted',
    String notes = '',
  });

  Future<void> voidTransaction(String transactionId);

  Future<void> recordEmailDispatch(
    TransactionSlip slip,
    SlipEmailDispatchResult result,
  );

  Future<MarketProfile> createClientProfile({
    required String fullName,
    required String email,
    required String company,
    String phone = '',
  });
}

/// Live Supabase repository executing multi-table JOIN views and PL/pgSQL RPCs
/// backed by PostgreSQL triggers.
class SupabaseMarketRepository implements MarketRepository {
  SupabaseMarketRepository(this._client);

  final SupabaseClient _client;

  @override
  bool get isLiveSupabase => true;

  @override
  String get engineLabel => 'Nvidia Market Cloud Ledger';

  @override
  SupabaseClient? get rawClient => _client;

  @override
  Future<MarketSnapshot> fetchSnapshot() async {
    final results = await Future.wait([
      _client.from('categories').select().order('sort_order'),
      _client.from('v_market_catalog').select().order('name'),
      _client.from('profiles').select().order('full_name'),
      _client
          .from('v_transaction_slips_full')
          .select()
          .order('issued_at', ascending: false),
      _client
          .from('v_inventory_audit_log')
          .select()
          .order('created_at', ascending: false)
          .limit(60),
    ]);

    final categories = (results[0] as List)
        .map((e) => MarketCategory.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final products = (results[1] as List)
        .map((e) => NvidiaProduct.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final profiles = (results[2] as List)
        .map((e) => MarketProfile.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final slips = (results[3] as List)
        .map((e) => TransactionSlip.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final movements = (results[4] as List)
        .map((e) => InventoryMovement.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    return MarketSnapshot(
      categories: categories,
      products: products,
      profiles: profiles,
      slips: slips,
      movements: movements,
      builds: const [],
    );
  }

  @override
  Future<TransactionSlip> executeSaleTransaction({
    required String clientId,
    required String salespersonId,
    required List<SaleLineRequest> items,
    required PaymentMethod paymentMethod,
    double discountAmount = 0,
    String? customBuildId,
    String transactionType = 'direct_sale',
    String notes = '',
  }) async {
    final res = await _client.rpc(
      'create_sale_transaction',
      params: {
        'p_client_id': clientId,
        'p_salesperson_id': salespersonId,
        'p_items': items.map((e) => e.toJson()).toList(),
        'p_payment_method': paymentMethod.dbValue,
        'p_discount_amount': discountAmount,
        'p_custom_build_id': customBuildId,
        'p_transaction_type': transactionType,
        'p_notes': notes,
      },
    );
    return TransactionSlip.fromJson(Map<String, dynamic>.from(res as Map));
  }

  @override
  Future<NvidiaProduct> restockProduct({
    required String productId,
    required int quantityAdded,
    required String salespersonId,
    required String note,
  }) async {
    final res = await _client.rpc(
      'add_stock_to_product',
      params: {
        'p_product_id': productId,
        'p_quantity_added': quantityAdded,
        'p_salesperson_id': salespersonId,
        'p_note': note,
      },
    );
    return NvidiaProduct.fromJson(Map<String, dynamic>.from(res as Map));
  }

  @override
  Future<NvidiaProduct> createProduct({
    required NewProductRequest request,
    required String salespersonId,
  }) async {
    final res = await _client.rpc(
      'create_nvidia_product',
      params: {
        'p_sku': request.sku,
        'p_category_id': request.categoryId,
        'p_name': request.name,
        'p_series': request.series,
        'p_architecture': request.architecture,
        'p_short_tagline': request.shortTagline,
        'p_description': request.description,
        'p_unit_price': request.unitPrice,
        'p_initial_stock': request.initialStock,
        'p_wattage_tdp': request.wattageTdp,
        'p_vram_gb': request.vramGb,
        'p_interface_slot': request.interfaceSlot,
        'p_form_factor': request.formFactor,
        'p_svg_asset_key': request.svgAssetKey,
        'p_salesperson_id': salespersonId,
      },
    );
    return NvidiaProduct.fromJson(Map<String, dynamic>.from(res as Map));
  }

  @override
  Future<CustomBuildRecord> saveCustomBuild({
    required String clientId,
    required String buildName,
    required String useCase,
    required List<BuildSlotSelection> selections,
    String status = 'submitted',
    String notes = '',
  }) async {
    final res = await _client.rpc(
      'save_custom_build',
      params: {
        'p_client_id': clientId,
        'p_build_name': buildName,
        'p_use_case': useCase,
        'p_items': selections
            .map(
              (s) => {
                'product_id': s.product.id,
                'slot_role': s.slotRole,
                'quantity': s.quantity,
              },
            )
            .toList(),
        'p_status': status,
        'p_notes': notes,
      },
    );
    final buildMap = Map<String, dynamic>.from((res as Map)['build'] as Map);
    return CustomBuildRecord(
      id: buildMap['id'] as String,
      buildCode: buildMap['build_code'] as String? ?? '',
      clientId: clientId,
      buildName: buildName,
      useCase: useCase,
      status: buildMap['status'] as String? ?? status,
      totalPrice: (buildMap['total_price'] as num?)?.toDouble() ?? 0.0,
      totalWattage: (buildMap['total_wattage'] as num?)?.toInt() ?? 0,
      totalVramGb: (buildMap['total_vram_gb'] as num?)?.toInt() ?? 0,
      componentCount: (buildMap['component_count'] as num?)?.toInt() ?? 0,
      compatibilityNotes: buildMap['compatibility_notes'] as String? ?? '',
      selections: selections,
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<void> voidTransaction(String transactionId) async {
    try {
      await _client.rpc(
        'void_sale_transaction',
        params: {'p_transaction_id': transactionId},
      );
    } catch (_) {
      await _client
          .from('transactions')
          .update({'status': 'voided'})
          .eq('id', transactionId);
    }
  }

  @override
  Future<void> recordEmailDispatch(
    TransactionSlip slip,
    SlipEmailDispatchResult result,
  ) async {
    try {
      await _client.rpc(
        'record_slip_email_dispatch',
        params: {
          'p_slip_id': slip.slipId,
          'p_transaction_id': slip.transactionId,
          'p_recipient_email': result.recipientEmail,
          'p_recipient_name': slip.clientName,
          'p_subject': result.subject,
          'p_channel': result.channel,
          'p_status': result.status.dbValue,
          'p_provider_message_id': result.providerMessageId,
          'p_email_html': result.htmlBody,
          'p_email_text': result.textBody,
          'p_error_message': result.note,
        },
      );
    } catch (_) {
      // Migration 002 optional on live DB; email state still updated in memory.
    }
  }

  @override
  Future<MarketProfile> createClientProfile({
    required String fullName,
    required String email,
    required String company,
    String phone = '',
  }) async {
    final res = await _client
        .from('profiles')
        .insert({
          'full_name': fullName,
          'email': email,
          'company': company,
          'phone': phone,
          'role': 'client',
        })
        .select()
        .single();
    return MarketProfile.fromJson(Map<String, dynamic>.from(res));
  }
}

/// Local Studio Simulation Engine that faithfully executes the exact same
/// trigger logic (stock validation, atomic stock deduction, inventory audit logs,
/// client/salesperson metric aggregation, custom build recalculation, and
/// sequential official slip generation) before live Supabase credentials are set.
class LocalTriggerEngineRepository implements MarketRepository {
  LocalTriggerEngineRepository() {
    _seed();
  }

  int _slipSeq = 1001;
  int _txSeq = 2001;
  int _buildSeq = 501;
  int _idCounter = 1;

  late List<MarketCategory> _categories;
  late List<NvidiaProduct> _products;
  late List<MarketProfile> _profiles;
  late List<TransactionSlip> _slips;
  late List<InventoryMovement> _movements;
  late List<CustomBuildRecord> _builds;

  @override
  bool get isLiveSupabase => false;

  @override
  String get engineLabel => 'Nvidia Market Precision Studio';

  @override
  SupabaseClient? get rawClient => null;

  String _nextId(String prefix) =>
      '$prefix-${(_idCounter++).toString().padLeft(4, '0')}';

  String _computeHash(String seed) {
    var h1 = 0x811c9dc5;
    var h2 = 0x01000193;
    for (var i = 0; i < seed.length; i++) {
      final c = seed.codeUnitAt(i);
      h1 = ((h1 ^ c) * 0x01000193) & 0xffffffff;
      h2 = ((h2 + c * 31) ^ (h1 >> 3)) & 0xffffffff;
    }
    return (h1.toRadixString(16).padLeft(8, '0') +
            h2.toRadixString(16).padLeft(8, '0'))
        .toUpperCase();
  }

  void _seed() {
    final now = DateTime.now();
    _categories = const [
      MarketCategory(
        id: 'cat-rtx',
        slug: 'geforce-rtx',
        name: 'GeForce RTX GPUs',
        description:
            'Blackwell & Ada Lovelace flagship graphics cards for creators & gaming.',
        svgKey: 'gpu_rtx',
        sortOrder: 1,
      ),
      MarketCategory(
        id: 'cat-ai',
        slug: 'ai-compute',
        name: 'AI & Tensor Compute',
        description:
            'Data-center and workstation GPUs, DGX Spark & Tensor Core accelerators.',
        svgKey: 'ai_compute',
        sortOrder: 2,
      ),
      MarketCategory(
        id: 'cat-edge',
        slug: 'edge-robotics',
        name: 'Jetson & Edge AI',
        description:
            'Embedded AI supercomputers for autonomous machines & robotics.',
        svgKey: 'jetson_edge',
        sortOrder: 3,
      ),
      MarketCategory(
        id: 'cat-core',
        slug: 'workstation-core',
        name: 'CPUs & Motherboards',
        description:
            'Workstation processors & PCIe 5.0 multi-GPU motherboard platforms.',
        svgKey: 'motherboard',
        sortOrder: 4,
      ),
      MarketCategory(
        id: 'cat-mem',
        slug: 'memory-storage',
        name: 'Memory & NVMe',
        description:
            'ECC DDR5 memory kits & Gen5 NVMe arrays for zero-bottleneck pipelines.',
        svgKey: 'memory_nvme',
        sortOrder: 5,
      ),
      MarketCategory(
        id: 'cat-pwr',
        slug: 'power-cooling',
        name: 'Power & Thermal',
        description:
            '1600W Titanium ATX 3.1 PSUs, vapor-chamber & liquid cooling.',
        svgKey: 'power_thermal',
        sortOrder: 6,
      ),
    ];

    _profiles = [
      const MarketProfile(
        id: 'prof-sls-1',
        fullName: 'Elena Vance',
        email: 'elena.vance@nvidia-market.io',
        phone: '+1-408-555-0142',
        company: 'Nvidia Market Flagship Desk',
        role: ProfileRole.salesperson,
        badgeCode: 'NV-SLS-009',
        lifetimeSpend: 0,
        transactionCount: 0,
        salesTotal: 0,
      ),
      const MarketProfile(
        id: 'prof-sls-2',
        fullName: 'Marcus Chen',
        email: 'marcus.chen@nvidia-market.io',
        phone: '+1-408-555-0198',
        company: 'Nvidia Enterprise Solutions',
        role: ProfileRole.salesperson,
        badgeCode: 'NV-SLS-024',
        lifetimeSpend: 0,
        transactionCount: 0,
        salesTotal: 0,
      ),
      const MarketProfile(
        id: 'prof-cli-1',
        fullName: 'Aria Solis',
        email: 'aria@solis-robotics.ai',
        phone: '+1-415-555-0177',
        company: 'Solis Robotics Lab',
        role: ProfileRole.client,
        badgeCode: '',
        lifetimeSpend: 0,
        transactionCount: 0,
        salesTotal: 0,
      ),
      const MarketProfile(
        id: 'prof-cli-2',
        fullName: 'Devon Brooks',
        email: 'devon@atelier-render.studio',
        phone: '+1-212-555-0115',
        company: 'Atelier 3D Studio',
        role: ProfileRole.client,
        badgeCode: '',
        lifetimeSpend: 0,
        transactionCount: 0,
        salesTotal: 0,
      ),
      const MarketProfile(
        id: 'prof-cli-3',
        fullName: 'Kira Takahashi',
        email: 'kira@vertex-ml.org',
        phone: '+1-650-555-0163',
        company: 'Vertex Foundation Models',
        role: ProfileRole.client,
        badgeCode: '',
        lifetimeSpend: 0,
        transactionCount: 0,
        salesTotal: 0,
      ),
    ];

    _products = [
      NvidiaProduct(
        id: 'prod-5090',
        sku: 'NV-RTX5090-FE',
        categoryId: 'cat-rtx',
        categorySlug: 'geforce-rtx',
        categoryName: 'GeForce RTX GPUs',
        name: 'GeForce RTX 5090 Founders Edition',
        series: 'GeForce RTX 50 Series',
        architecture: 'Blackwell',
        shortTagline: '32GB GDDR7 • 3,352 AI TOPS • Dual-Flow Through',
        description:
            'Flagship consumer & creator GPU powered by Nvidia Blackwell architecture, featuring 21,760 CUDA cores, 5th-gen Tensor Cores, and DLSS 4 Multi Frame Generation.',
        unitPrice: 1999.00,
        stockQuantity: 15,
        reorderThreshold: 4,
        totalSold: 0,
        wattageTdp: 575,
        vramGb: 32,
        interfaceSlot: 'PCIe 5.0 x16',
        formFactor: '2-Slot SFF-Ready',
        specs: const {
          'cuda_cores': 21760,
          'memory_type': 'GDDR7',
          'ai_tops': 3352,
        },
        svgAssetKey: 'gpu_rtx',
        lastRestockedAt: now,
      ),
      NvidiaProduct(
        id: 'prod-5080',
        sku: 'NV-RTX5080-FE',
        categoryId: 'cat-rtx',
        categorySlug: 'geforce-rtx',
        categoryName: 'GeForce RTX GPUs',
        name: 'GeForce RTX 5080 Founders Edition',
        series: 'GeForce RTX 50 Series',
        architecture: 'Blackwell',
        shortTagline: '16GB GDDR7 • 1,801 AI TOPS • Whisper-Quiet Shroud',
        description:
            'Engineered for high-refresh 4K rendering, real-time path tracing, and local diffusion workflows with ultra-high bandwidth GDDR7.',
        unitPrice: 999.00,
        stockQuantity: 22,
        reorderThreshold: 6,
        totalSold: 0,
        wattageTdp: 360,
        vramGb: 16,
        interfaceSlot: 'PCIe 5.0 x16',
        formFactor: '2-Slot',
        specs: const {
          'cuda_cores': 10752,
          'memory_type': 'GDDR7',
          'ai_tops': 1801,
        },
        svgAssetKey: 'gpu_rtx',
        lastRestockedAt: now,
      ),
      NvidiaProduct(
        id: 'prod-6000ada',
        sku: 'NV-RTX6000-ADA',
        categoryId: 'cat-ai',
        categorySlug: 'ai-compute',
        categoryName: 'AI & Tensor Compute',
        name: 'NVIDIA RTX 6000 Ada Generation',
        series: 'RTX Workstation',
        architecture: 'Ada Lovelace',
        shortTagline: '48GB ECC GDDR6 • Blower Workstation Reference',
        description:
            'Built for multi-GPU enterprise workstations, massive LLM fine-tuning, CAD simulation, and virtual production stages.',
        unitPrice: 6800.00,
        stockQuantity: 6,
        reorderThreshold: 3,
        totalSold: 0,
        wattageTdp: 300,
        vramGb: 48,
        interfaceSlot: 'PCIe 4.0 x16',
        formFactor: 'Dual-Slot Blower',
        specs: const {
          'cuda_cores': 18176,
          'memory_type': 'GDDR6 ECC',
          'ai_tops': 1457,
        },
        svgAssetKey: 'ai_compute',
        lastRestockedAt: now,
      ),
      NvidiaProduct(
        id: 'prod-dgx-spark',
        sku: 'NV-DGX-SPARK',
        categoryId: 'cat-ai',
        categorySlug: 'ai-compute',
        categoryName: 'AI & Tensor Compute',
        name: 'NVIDIA DGX Spark Personal AI Supercomputer',
        series: 'DGX Desktop',
        architecture: 'Grace Blackwell GB10',
        shortTagline: '128GB Unified Memory • 1 PFLOP FP4 AI',
        description:
            'Compact desktop AI supercomputer enabling researchers to prototype, fine-tune, and run 200B-parameter models right at their desk.',
        unitPrice: 3999.00,
        stockQuantity: 5,
        reorderThreshold: 3,
        totalSold: 0,
        wattageTdp: 240,
        vramGb: 128,
        interfaceSlot: 'Unified NVLink-C2C',
        formFactor: 'Compact Desktop',
        specs: const {'ai_pflops': 1.0, 'memory_type': 'Unified LPDDR5x'},
        svgAssetKey: 'ai_compute',
        lastRestockedAt: now,
      ),
      NvidiaProduct(
        id: 'prod-jetson-orin',
        sku: 'NV-JETSON-ORIN64',
        categoryId: 'cat-edge',
        categorySlug: 'edge-robotics',
        categoryName: 'Jetson & Edge AI',
        name: 'NVIDIA Jetson AGX Orin 64GB Developer Kit',
        series: 'Jetson Orin',
        architecture: 'Ampere + Arm Cortex-A78AE',
        shortTagline: '275 TOPS INT8 • 64GB 256-bit LPDDR5',
        description:
            'Complete edge AI development system for autonomous mobile robots, vision transformers, and industrial inspection pipelines.',
        unitPrice: 1999.00,
        stockQuantity: 11,
        reorderThreshold: 4,
        totalSold: 0,
        wattageTdp: 60,
        vramGb: 64,
        interfaceSlot: 'Embedded Carrier',
        formFactor: 'Mini Edge Box',
        specs: const {'ai_tops': 275, 'cpu_cores': 12},
        svgAssetKey: 'jetson_edge',
        lastRestockedAt: now,
      ),
      NvidiaProduct(
        id: 'prod-wrx90',
        sku: 'NV-WRX90-PRO-WS',
        categoryId: 'cat-core',
        categorySlug: 'workstation-core',
        categoryName: 'CPUs & Motherboards',
        name: 'Studio Pro WRX90E Multi-GPU Workstation Board',
        series: 'Workstation Core',
        architecture: 'sTR5 PCIe 5.0',
        shortTagline: '7x PCIe 5.0 x16 • Dual 10G LAN • IPMI',
        description:
            'Validated multi-GPU workstation motherboard engineered for up to four dual-slot Nvidia GPUs with enterprise BMC management.',
        unitPrice: 1299.00,
        stockQuantity: 9,
        reorderThreshold: 3,
        totalSold: 0,
        wattageTdp: 75,
        vramGb: 0,
        interfaceSlot: 'sTR5 Workstation',
        formFactor: 'EEB',
        specs: const {'pcie_slots': 7, 'max_memory_gb': 2048},
        svgAssetKey: 'motherboard',
        lastRestockedAt: now,
      ),
      NvidiaProduct(
        id: 'prod-tr-7975',
        sku: 'NV-TR-PRO-7975WX',
        categoryId: 'cat-core',
        categorySlug: 'workstation-core',
        categoryName: 'CPUs & Motherboards',
        name: 'Ryzen Threadripper PRO 7975WX (32-Core)',
        series: 'Workstation Core',
        architecture: 'Zen 4 • 128 PCIe 5.0 Lanes',
        shortTagline: '32 Cores / 64 Threads • 8-Channel DDR5',
        description:
            'Unlocks full PCIe 5.0 x16 bandwidth across multiple Nvidia RTX GPUs without lane starvation during heavy data loading.',
        unitPrice: 3899.00,
        stockQuantity: 7,
        reorderThreshold: 2,
        totalSold: 0,
        wattageTdp: 350,
        vramGb: 0,
        interfaceSlot: 'sTR5',
        formFactor: 'Workstation CPU',
        specs: const {'cores': 32, 'pcie_lanes': 128},
        svgAssetKey: 'motherboard',
        lastRestockedAt: now,
      ),
      NvidiaProduct(
        id: 'prod-ddr5-256',
        sku: 'NV-DDR5-256ECC',
        categoryId: 'cat-mem',
        categorySlug: 'memory-storage',
        categoryName: 'Memory & NVMe',
        name: '256GB (4x64GB) DDR5-5600 ECC RDIMM Kit',
        series: 'Studio Memory',
        architecture: 'DDR5 ECC Registered',
        shortTagline: 'Error-Correcting 8-Channel Ready • 5600 MT/s',
        description:
            'High-capacity registered ECC memory kit tailored for dataset caching and multi-GPU workstation stability.',
        unitPrice: 1149.00,
        stockQuantity: 18,
        reorderThreshold: 5,
        totalSold: 0,
        wattageTdp: 25,
        vramGb: 0,
        interfaceSlot: 'DIMM RDIMM',
        formFactor: 'DDR5 Kit',
        specs: const {'capacity_gb': 256, 'speed_mts': 5600},
        svgAssetKey: 'memory_nvme',
        lastRestockedAt: now,
      ),
      NvidiaProduct(
        id: 'prod-nvme-8tb',
        sku: 'NV-GEN5-NVME-8TB',
        categoryId: 'cat-mem',
        categorySlug: 'memory-storage',
        categoryName: 'Memory & NVMe',
        name: '8TB Enterprise PCIe 5.0 NVMe SSD',
        series: 'Studio Storage',
        architecture: 'PCIe Gen5 x4',
        shortTagline: '14,200 MB/s Read • DirectStorage Ready',
        description:
            'Ultra-fast NVMe storage tuned for Nvidia Magnum IO GPUDirect Storage and rapid model checkpoint streaming.',
        unitPrice: 899.00,
        stockQuantity: 20,
        reorderThreshold: 5,
        totalSold: 0,
        wattageTdp: 12,
        vramGb: 0,
        interfaceSlot: 'M.2 2280 Gen5',
        formFactor: 'NVMe M.2',
        specs: const {'capacity_tb': 8, 'read_mbps': 14200},
        svgAssetKey: 'memory_nvme',
        lastRestockedAt: now,
      ),
      NvidiaProduct(
        id: 'prod-psu-1600',
        sku: 'NV-PSU-1600TI',
        categoryId: 'cat-pwr',
        categorySlug: 'power-cooling',
        categoryName: 'Power & Thermal',
        name: '1600W 80+ Titanium ATX 3.1 Dual-12V-2x6 PSU',
        series: 'Precision Power',
        architecture: 'ATX 3.1 / PCIe 5.1',
        shortTagline: 'Dual Native 12V-2x6 • 94% Efficiency',
        description:
            'Industrial-grade titanium power supply featuring dual native 600W 12V-2x6 cables for dual-GPU Blackwell rigs.',
        unitPrice: 489.00,
        stockQuantity: 16,
        reorderThreshold: 4,
        totalSold: 0,
        wattageTdp: 0,
        vramGb: 0,
        interfaceSlot: 'ATX 3.1',
        formFactor: 'ATX Power',
        specs: const {'psu_capacity_w': 1600, 'native_12v_2x6': 2},
        svgAssetKey: 'power_thermal',
        lastRestockedAt: now,
      ),
      NvidiaProduct(
        id: 'prod-chassis-aio',
        sku: 'NV-CHASSIS-AIRFLOW',
        categoryId: 'cat-pwr',
        categorySlug: 'power-cooling',
        categoryName: 'Power & Thermal',
        name: 'Nvidia Studio Anodized Chassis + 360mm AIO',
        series: 'Precision Thermal',
        architecture: 'High-Static Airflow',
        shortTagline: 'Machined Aluminum • 360mm Copper Loop',
        description:
            'Clean architectural workstation enclosure engineered for laminar GPU intake and quiet sustained thermal headroom.',
        unitPrice: 429.00,
        stockQuantity: 3,
        reorderThreshold: 4,
        totalSold: 0,
        wattageTdp: 30,
        vramGb: 0,
        interfaceSlot: 'EEB / ATX',
        formFactor: 'Full Tower',
        specs: const {'radiator_mm': 360, 'max_gpu_mm': 420},
        svgAssetKey: 'power_thermal',
        lastRestockedAt: now,
      ),
    ];

    _slips = [];
    _movements = [];
    _builds = [];

    // Seed an initial real transaction through the local trigger engine so Slip #1 exists on boot.
    _executeSaleSync(
      clientId: 'prof-cli-1',
      salespersonId: 'prof-sls-1',
      items: const [
        SaleLineRequest(productId: 'prod-5090', quantity: 1),
        SaleLineRequest(productId: 'prod-psu-1600', quantity: 1),
      ],
      paymentMethod: PaymentMethod.corporatePo,
      notes: 'Initial lab GPU workstation upgrade',
    );
  }

  TransactionSlip _executeSaleSync({
    required String clientId,
    required String salespersonId,
    required List<SaleLineRequest> items,
    required PaymentMethod paymentMethod,
    double discountAmount = 0,
    String? customBuildId,
    String transactionType = 'direct_sale',
    String notes = '',
  }) {
    if (items.isEmpty) {
      throw StateError('Cannot create a transaction with no items.');
    }

    final client = _profiles.firstWhere((p) => p.id == clientId);
    final salesperson = _profiles.firstWhere((p) => p.id == salespersonId);

    // 1. Trigger BEFORE INSERT validation: verify stock across all line items atomically
    final resolvedLines = <SlipLineItem>[];
    for (final req in items) {
      final idx = _products.indexWhere((p) => p.id == req.productId);
      if (idx == -1) {
        throw StateError('Product ${req.productId} not found.');
      }
      final prod = _products[idx];
      if (req.quantity <= 0) {
        throw StateError('Quantity must be greater than zero.');
      }
      if (prod.stockQuantity < req.quantity) {
        throw StateError(
          'Insufficient stock for "${prod.name}": available ${prod.stockQuantity}, requested ${req.quantity}.',
        );
      }
      final lineTotal = double.parse(
        (prod.unitPrice * req.quantity).toStringAsFixed(2),
      );
      resolvedLines.add(
        SlipLineItem(
          productId: prod.id,
          sku: prod.sku,
          name: prod.name,
          category: prod.categoryName,
          quantity: req.quantity,
          unitPrice: prod.unitPrice,
          lineTotal: lineTotal,
        ),
      );
    }

    final now = DateTime.now();
    final txId = _nextId('tx');
    final txRef =
        'TX-${now.year}-${(_txSeq++).toString().padLeft(5, '0')}';
    final slipNo =
        'NVD-${now.year}-${(_slipSeq++).toString().padLeft(6, '0')}';

    // 2. Trigger AFTER INSERT: deduct stock, increment total_sold, log inventory_movements
    for (final line in resolvedLines) {
      final idx = _products.indexWhere((p) => p.id == line.productId);
      final prod = _products[idx];
      final before = prod.stockQuantity;
      final after = before - line.quantity;

      _products[idx] = prod.copyWith(
        stockQuantity: after,
        totalSold: prod.totalSold + line.quantity,
      );

      _movements.insert(
        0,
        InventoryMovement(
          id: _nextId('mov'),
          productId: prod.id,
          sku: prod.sku,
          productName: prod.name,
          categoryName: prod.categoryName,
          movementType: 'sale',
          quantityDelta: -line.quantity,
          stockBefore: before,
          stockAfter: after,
          referenceNote: 'Sold via $txRef',
          performedByName: salesperson.fullName,
          performedByBadge: salesperson.badgeCode,
          transactionRef: txRef,
          createdAt: now,
        ),
      );
    }

    // 3. Recalculate authoritative subtotal, tax, total
    final subtotal = resolvedLines.fold<double>(
      0.0,
      (sum, item) => sum + item.lineTotal,
    );
    const taxRate = 0.0825;
    final taxable = (subtotal - discountAmount).clamp(0.0, double.infinity);
    final taxAmount = double.parse((taxable * taxRate).toStringAsFixed(2));
    final totalAmount = double.parse((taxable + taxAmount).toStringAsFixed(2));

    // 4. Update Client lifetime spend & Salesperson sales total
    final cliIdx = _profiles.indexWhere((p) => p.id == clientId);
    if (cliIdx != -1) {
      final c = _profiles[cliIdx];
      _profiles[cliIdx] = c.copyWith(
        lifetimeSpend: c.lifetimeSpend + totalAmount,
        transactionCount: c.transactionCount + 1,
      );
    }
    final slsIdx = _profiles.indexWhere((p) => p.id == salespersonId);
    if (slsIdx != -1) {
      final s = _profiles[slsIdx];
      _profiles[slsIdx] = s.copyWith(salesTotal: s.salesTotal + totalAmount);
    }

    CustomBuildRecord? linkedBuild;
    if (customBuildId != null) {
      final bIdx = _builds.indexWhere((b) => b.id == customBuildId);
      if (bIdx != -1) {
        final b = _builds[bIdx];
        linkedBuild = CustomBuildRecord(
          id: b.id,
          buildCode: b.buildCode,
          clientId: b.clientId,
          buildName: b.buildName,
          useCase: b.useCase,
          status: 'purchased',
          totalPrice: b.totalPrice,
          totalWattage: b.totalWattage,
          totalVramGb: b.totalVramGb,
          componentCount: b.componentCount,
          compatibilityNotes: b.compatibilityNotes,
          selections: b.selections,
          createdAt: b.createdAt,
        );
        _builds[bIdx] = linkedBuild;
      }
    }

    // 5. Auto-generate Official Transaction Slip
    final slip = TransactionSlip(
      slipId: _nextId('slip'),
      slipNumber: slipNo,
      verificationHash: _computeHash('$txId|$slipNo|$totalAmount'),
      issuedAt: now,
      transactionId: txId,
      transactionRef: txRef,
      transactionType: transactionType,
      status: 'completed',
      paymentMethod: paymentMethod,
      subtotal: subtotal,
      discountAmount: discountAmount,
      taxRate: taxRate,
      taxAmount: taxAmount,
      totalAmount: totalAmount,
      notes: notes,
      clientId: client.id,
      clientName: client.fullName,
      clientEmail: client.email,
      clientCompany: client.company,
      salespersonId: salesperson.id,
      salespersonName: salesperson.fullName,
      salespersonBadge: salesperson.badgeCode,
      items: resolvedLines,
      buildCode: linkedBuild?.buildCode,
      buildName: linkedBuild?.buildName,
    );

    _slips.insert(0, slip);
    return slip;
  }

  @override
  Future<MarketSnapshot> fetchSnapshot() async {
    return MarketSnapshot(
      categories: List.unmodifiable(_categories),
      products: List.unmodifiable(_products),
      profiles: List.unmodifiable(_profiles),
      slips: List.unmodifiable(_slips),
      movements: List.unmodifiable(_movements),
      builds: List.unmodifiable(_builds),
    );
  }

  @override
  Future<TransactionSlip> executeSaleTransaction({
    required String clientId,
    required String salespersonId,
    required List<SaleLineRequest> items,
    required PaymentMethod paymentMethod,
    double discountAmount = 0,
    String? customBuildId,
    String transactionType = 'direct_sale',
    String notes = '',
  }) async {
    return _executeSaleSync(
      clientId: clientId,
      salespersonId: salespersonId,
      items: items,
      paymentMethod: paymentMethod,
      discountAmount: discountAmount,
      customBuildId: customBuildId,
      transactionType: transactionType,
      notes: notes,
    );
  }

  @override
  Future<NvidiaProduct> restockProduct({
    required String productId,
    required int quantityAdded,
    required String salespersonId,
    required String note,
  }) async {
    if (quantityAdded <= 0) {
      throw StateError('Restock quantity must be greater than zero.');
    }
    final idx = _products.indexWhere((p) => p.id == productId);
    if (idx == -1) {
      throw StateError('Product not found.');
    }
    final salesperson = _profiles.firstWhere((p) => p.id == salespersonId);
    final prod = _products[idx];
    final before = prod.stockQuantity;
    final after = before + quantityAdded;
    final now = DateTime.now();

    final updated = prod.copyWith(
      stockQuantity: after,
      lastRestockedAt: now,
    );
    _products[idx] = updated;

    _movements.insert(
      0,
      InventoryMovement(
        id: _nextId('mov'),
        productId: prod.id,
        sku: prod.sku,
        productName: prod.name,
        categoryName: prod.categoryName,
        movementType: 'restock',
        quantityDelta: quantityAdded,
        stockBefore: before,
        stockAfter: after,
        referenceNote: note.isEmpty ? 'Warehouse replenishment' : note,
        performedByName: salesperson.fullName,
        performedByBadge: salesperson.badgeCode,
        transactionRef: null,
        createdAt: now,
      ),
    );

    return updated;
  }

  @override
  Future<NvidiaProduct> createProduct({
    required NewProductRequest request,
    required String salespersonId,
  }) async {
    if (_products.any(
      (p) => p.sku.toLowerCase() == request.sku.toLowerCase(),
    )) {
      throw StateError('SKU "${request.sku}" already exists in catalog.');
    }
    final cat = _categories.firstWhere((c) => c.id == request.categoryId);
    final salesperson = _profiles.firstWhere((p) => p.id == salespersonId);
    final now = DateTime.now();
    final newId = _nextId('prod');

    final product = NvidiaProduct(
      id: newId,
      sku: request.sku.toUpperCase(),
      categoryId: cat.id,
      categorySlug: cat.slug,
      categoryName: cat.name,
      name: request.name,
      series: request.series,
      architecture: request.architecture,
      shortTagline: request.shortTagline,
      description: request.description,
      unitPrice: request.unitPrice,
      stockQuantity: request.initialStock,
      reorderThreshold: 4,
      totalSold: 0,
      wattageTdp: request.wattageTdp,
      vramGb: request.vramGb,
      interfaceSlot: request.interfaceSlot,
      formFactor: request.formFactor,
      specs: const {},
      svgAssetKey: request.svgAssetKey,
      lastRestockedAt: now,
    );

    _products.insert(0, product);

    if (request.initialStock > 0) {
      _movements.insert(
        0,
        InventoryMovement(
          id: _nextId('mov'),
          productId: product.id,
          sku: product.sku,
          productName: product.name,
          categoryName: product.categoryName,
          movementType: 'initial',
          quantityDelta: request.initialStock,
          stockBefore: 0,
          stockAfter: request.initialStock,
          referenceNote: 'Initial product onboarding',
          performedByName: salesperson.fullName,
          performedByBadge: salesperson.badgeCode,
          transactionRef: null,
          createdAt: now,
        ),
      );
    }

    return product;
  }

  @override
  Future<CustomBuildRecord> saveCustomBuild({
    required String clientId,
    required String buildName,
    required String useCase,
    required List<BuildSlotSelection> selections,
    String status = 'submitted',
    String notes = '',
  }) async {
    final now = DateTime.now();
    final buildId = _nextId('build');
    final buildCode =
        'RIG-${now.year}-${(_buildSeq++).toString().padLeft(4, '0')}';

    double totalPrice = 0;
    int drawWatts = 0;
    int totalVram = 0;
    int count = 0;
    int psuWatts = 0;

    for (final s in selections) {
      totalPrice += s.product.unitPrice * s.quantity;
      if (s.product.categorySlug != 'power-cooling') {
        drawWatts += s.product.wattageTdp * s.quantity;
      }
      totalVram += s.product.vramGb * s.quantity;
      count += s.quantity;
      if (s.product.psuCapacityW > psuWatts) {
        psuWatts = s.product.psuCapacityW;
      }
    }

    var compat =
        'All selected Nvidia components verified for thermal and power balance.';
    if (psuWatts > 0 && drawWatts > (psuWatts * 0.85)) {
      compat =
          'Power warning: Estimated load ${drawWatts}W exceeds 85% of ${psuWatts}W PSU headroom.';
    } else if (count == 0) {
      compat = 'Empty build — select a flagship Nvidia GPU to begin.';
    }

    final record = CustomBuildRecord(
      id: buildId,
      buildCode: buildCode,
      clientId: clientId,
      buildName: buildName,
      useCase: useCase,
      status: status,
      totalPrice: totalPrice,
      totalWattage: drawWatts,
      totalVramGb: totalVram,
      componentCount: count,
      compatibilityNotes: compat,
      selections: List.unmodifiable(selections),
      createdAt: now,
    );
    _builds.insert(0, record);
    return record;
  }

  @override
  Future<void> voidTransaction(String transactionId) async {
    final idx = _slips.indexWhere((s) => s.transactionId == transactionId);
    if (idx == -1) return;
    final slip = _slips[idx];
    if (slip.isVoided) return;

    final now = DateTime.now();
    // Restore stock for each line item (mirrors fn_on_transaction_update trigger)
    for (final item in slip.items) {
      final pIdx = _products.indexWhere((p) => p.id == item.productId);
      if (pIdx != -1) {
        final prod = _products[pIdx];
        final before = prod.stockQuantity;
        final after = before + item.quantity;
        _products[pIdx] = prod.copyWith(
          stockQuantity: after,
          totalSold: (prod.totalSold - item.quantity).clamp(0, 999999),
        );
        _movements.insert(
          0,
          InventoryMovement(
            id: _nextId('mov'),
            productId: prod.id,
            sku: prod.sku,
            productName: prod.name,
            categoryName: prod.categoryName,
            movementType: 'return',
            quantityDelta: item.quantity,
            stockBefore: before,
            stockAfter: after,
            referenceNote: 'Voided transaction ${slip.transactionRef}',
            performedByName: slip.salespersonName,
            performedByBadge: slip.salespersonBadge,
            transactionRef: slip.transactionRef,
            createdAt: now,
          ),
        );
      }
    }

    _slips[idx] = slip.copyWith(status: 'voided');
  }

  @override
  Future<void> recordEmailDispatch(
    TransactionSlip slip,
    SlipEmailDispatchResult result,
  ) async {
    final idx = _slips.indexWhere((s) => s.slipId == slip.slipId);
    if (idx == -1) return;
    _slips[idx] = _slips[idx].copyWith(
      emailStatus: result.status,
      emailChannel: result.channel,
      emailedTo: result.recipientEmail,
      emailedAt: result.dispatchedAt,
      emailMessageId: result.providerMessageId,
    );
  }

  @override
  Future<MarketProfile> createClientProfile({
    required String fullName,
    required String email,
    required String company,
    String phone = '',
  }) async {
    final profile = MarketProfile(
      id: _nextId('prof-cli'),
      fullName: fullName,
      email: email,
      phone: phone,
      company: company,
      role: ProfileRole.client,
      badgeCode: '',
      lifetimeSpend: 0,
      transactionCount: 0,
      salesTotal: 0,
    );
    _profiles.add(profile);
    return profile;
  }
}
