import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/market_models.dart';
import '../services/market_repository.dart';
import '../services/slip_email_service.dart';

enum AppWorkspaceTab { market, builder, salesDesk, slips }

enum PersonaMode { client, salesperson }

enum ShowroomSortOption { featured, priceAsc, priceDesc, vramDesc, stockDesc }

extension ShowroomSortOptionX on ShowroomSortOption {
  String get label {
    switch (this) {
      case ShowroomSortOption.featured:
        return 'Featured';
      case ShowroomSortOption.priceAsc:
        return 'Price: Low → High';
      case ShowroomSortOption.priceDesc:
        return 'Price: High → Low';
      case ShowroomSortOption.vramDesc:
        return 'Highest VRAM';
      case ShowroomSortOption.stockDesc:
        return 'Most In Stock';
    }
  }
}

class RigPreset {
  const RigPreset({
    required this.name,
    required this.useCase,
    required this.tagline,
    required this.slotSkus,
  });

  final String name;
  final String useCase;
  final String tagline;
  final Map<String, String> slotSkus;
}

class MarketController extends ChangeNotifier {
  MarketController({MarketRepository? initialRepository})
    : _repo = initialRepository ?? LocalTriggerEngineRepository(),
      _injectedRepo = initialRepository != null;

  MarketRepository _repo;
  final bool _injectedRepo;

  bool _isLoading = true;
  bool _isBusy = false;
  bool _isDarkMode = false;
  String? _errorMessage;

  AppWorkspaceTab _activeTab = AppWorkspaceTab.market;
  PersonaMode _personaMode = PersonaMode.client;

  List<MarketCategory> _categories = const [];
  List<NvidiaProduct> _products = const [];
  List<MarketProfile> _profiles = const [];
  List<TransactionSlip> _slips = const [];
  List<InventoryMovement> _movements = const [];
  List<CustomBuildRecord> _builds = const [];

  String? _selectedCategorySlug;
  String _marketSearch = '';
  ShowroomSortOption _sortOption = ShowroomSortOption.featured;
  bool _inStockOnly = false;

  String? _activeClientId;
  String? _activeSalespersonId;

  // Cart (Market / POS)
  final List<CartLineItem> _cart = [];

  // Custom Rig Builder state
  String _buildName = 'Blackwell Neural Studio';
  String _buildUseCase = 'AI & LLM Training';
  final Map<String, BuildSlotSelection> _buildSlots = {};

  static const List<String> builderSlots = [
    'Primary GPU',
    'Secondary GPU / Edge',
    'Workstation Board',
    'Processor',
    'Memory',
    'NVMe Storage',
    'Power Supply',
    'Chassis & Cooling',
  ];

  static const List<RigPreset> presets = [
    RigPreset(
      name: 'Blackwell Neural Studio',
      useCase: 'AI & LLM Training',
      tagline: 'RTX 5090 + 256GB ECC + 1600W Titanium',
      slotSkus: {
        'Primary GPU': 'NV-RTX5090-FE',
        'Workstation Board': 'NV-WRX90-PRO-WS',
        'Processor': 'NV-TR-PRO-7975WX',
        'Memory': 'NV-DDR5-256ECC',
        'NVMe Storage': 'NV-GEN5-NVME-8TB',
        'Power Supply': 'NV-PSU-1600TI',
        'Chassis & Cooling': 'NV-CHASSIS-AIRFLOW',
      },
    ),
    RigPreset(
      name: 'Ada Enterprise Raytracer',
      useCase: '3D Simulation & VFX',
      tagline: 'RTX 6000 Ada 48GB + Threadripper PRO',
      slotSkus: {
        'Primary GPU': 'NV-RTX6000-ADA',
        'Workstation Board': 'NV-WRX90-PRO-WS',
        'Processor': 'NV-TR-PRO-7975WX',
        'Memory': 'NV-DDR5-256ECC',
        'NVMe Storage': 'NV-GEN5-NVME-8TB',
        'Power Supply': 'NV-PSU-1600TI',
      },
    ),
    RigPreset(
      name: 'Autonomous Edge Pod',
      useCase: 'Edge Robotics',
      tagline: 'DGX Spark + Jetson AGX Orin 64GB',
      slotSkus: {
        'Primary GPU': 'NV-DGX-SPARK',
        'Secondary GPU / Edge': 'NV-JETSON-ORIN64',
        'NVMe Storage': 'NV-GEN5-NVME-8TB',
      },
    ),
  ];

  // Getters
  bool get isLoading => _isLoading;
  bool get isBusy => _isBusy;
  bool get isDarkMode => _isDarkMode;
  String? get errorMessage => _errorMessage;
  bool get isLiveSupabase => _repo.isLiveSupabase;
  String get engineLabel => _repo.engineLabel;

  AppWorkspaceTab get activeTab => _activeTab;
  PersonaMode get personaMode => _personaMode;

  List<MarketCategory> get categories => _categories;
  List<NvidiaProduct> get products => _products;
  List<MarketProfile> get profiles => _profiles;
  List<MarketProfile> get clients =>
      _profiles.where((p) => p.role == ProfileRole.client).toList();
  List<MarketProfile> get salespeople =>
      _profiles.where((p) => p.isSalesperson).toList();
  List<TransactionSlip> get slips => _slips;
  List<InventoryMovement> get movements => _movements;
  List<CustomBuildRecord> get builds => _builds;

  String? get selectedCategorySlug => _selectedCategorySlug;
  String get marketSearch => _marketSearch;
  ShowroomSortOption get sortOption => _sortOption;
  bool get inStockOnly => _inStockOnly;

  MarketProfile? get activeClient {
    final list = clients;
    if (list.isEmpty) return null;
    return list.firstWhere(
      (c) => c.id == _activeClientId,
      orElse: () => list.first,
    );
  }

  MarketProfile? get activeSalesperson {
    final list = salespeople;
    if (list.isEmpty) return null;
    return list.firstWhere(
      (s) => s.id == _activeSalespersonId,
      orElse: () => list.first,
    );
  }

  List<NvidiaProduct> get filteredProducts {
    final query = _marketSearch.trim().toLowerCase();
    final list = _products.where((p) {
      if (_inStockOnly && p.stockQuantity <= 0) return false;
      if (_selectedCategorySlug != null &&
          p.categorySlug != _selectedCategorySlug) {
        return false;
      }
      if (query.isEmpty) return true;
      return p.name.toLowerCase().contains(query) ||
          p.sku.toLowerCase().contains(query) ||
          p.architecture.toLowerCase().contains(query) ||
          p.shortTagline.toLowerCase().contains(query) ||
          p.categoryName.toLowerCase().contains(query);
    }).toList();

    switch (_sortOption) {
      case ShowroomSortOption.priceAsc:
        list.sort((a, b) => a.unitPrice.compareTo(b.unitPrice));
      case ShowroomSortOption.priceDesc:
        list.sort((a, b) => b.unitPrice.compareTo(a.unitPrice));
      case ShowroomSortOption.vramDesc:
        list.sort((a, b) => b.vramGb.compareTo(a.vramGb));
      case ShowroomSortOption.stockDesc:
        list.sort((a, b) => b.stockQuantity.compareTo(a.stockQuantity));
      case ShowroomSortOption.featured:
        break;
    }
    return list;
  }

  List<CartLineItem> get cart => List.unmodifiable(_cart);
  int get cartItemCount => _cart.fold<int>(0, (sum, e) => sum + e.quantity);
  double get cartSubtotal =>
      _cart.fold<double>(0.0, (sum, e) => sum + e.lineTotal);

  String get buildName => _buildName;
  String get buildUseCase => _buildUseCase;
  Map<String, BuildSlotSelection> get buildSlots =>
      Map.unmodifiable(_buildSlots);

  List<BuildSlotSelection> get buildSelectionList =>
      _buildSlots.values.toList();

  double get buildTotalPrice => _buildSlots.values.fold<double>(
    0.0,
    (sum, s) => sum + (s.product.unitPrice * s.quantity),
  );

  int get buildTotalWattage => _buildSlots.values.fold<int>(
    0,
    (sum, s) =>
        s.product.categorySlug == 'power-cooling'
            ? sum
            : sum + (s.product.wattageTdp * s.quantity),
  );

  int get buildPsuCapacityW {
    var maxW = 0;
    for (final s in _buildSlots.values) {
      if (s.product.psuCapacityW > maxW) {
        maxW = s.product.psuCapacityW;
      }
    }
    return maxW;
  }

  int get buildTotalVramGb => _buildSlots.values.fold<int>(
    0,
    (sum, s) => sum + (s.product.vramGb * s.quantity),
  );

  bool get buildHasPowerWarning {
    final psu = buildPsuCapacityW;
    if (psu == 0) return false;
    return buildTotalWattage > (psu * 0.85);
  }

  double get buildPowerUtilization {
    final psu = buildPsuCapacityW;
    if (psu <= 0) return 0;
    return (buildTotalWattage / psu).clamp(0.0, 1.25);
  }

  List<({String label, bool passed})> get buildDiagnostics {
    final hasGpu =
        _buildSlots.containsKey('Primary GPU') ||
        _buildSlots.containsKey('Secondary GPU / Edge');
    final hasCore =
        _buildSlots.containsKey('Workstation Board') ||
        _buildSlots.containsKey('Processor');
    final hasMemStorage =
        _buildSlots.containsKey('Memory') ||
        _buildSlots.containsKey('NVMe Storage');
    final hasPowerOk =
        !buildHasPowerWarning &&
        (buildPsuCapacityW > 0 || buildTotalWattage <= 350);

    return [
      (label: 'Primary Silicon / GPU', passed: hasGpu),
      (label: 'Workstation Bus & CPU', passed: hasCore),
      (label: 'Memory / Gen5 Storage', passed: hasMemStorage),
      (label: 'Power Headroom (<85% PSU)', passed: hasPowerOk),
    ];
  }

  String get buildCompatibilitySummary {
    if (_buildSlots.isEmpty) {
      return 'Pick a preset or assign Nvidia GPUs and workstation parts below.';
    }
    final hasGpu =
        _buildSlots.containsKey('Primary GPU') ||
        _buildSlots.containsKey('Secondary GPU / Edge');
    if (!hasGpu) {
      return 'Add a GeForce RTX or Tensor Compute GPU to anchor your Nvidia build.';
    }
    if (buildHasPowerWarning) {
      return 'Power headroom alert: ${buildTotalWattage}W draw exceeds 85% of ${buildPsuCapacityW}W PSU.';
    }
    if (buildPsuCapacityW == 0 && buildTotalWattage > 350) {
      return 'Tip: Add the 1600W Titanium PSU slot for clean ${buildTotalWattage}W power delivery.';
    }
    return 'All ${_buildSlots.length} selected subsystems are balanced and verified for slip issuance.';
  }

  double get totalRevenue => _slips
      .where((s) => !s.isVoided)
      .fold<double>(0.0, (sum, s) => sum + s.totalAmount);

  int get totalUnitsInStock =>
      _products.fold<int>(0, (sum, p) => sum + p.stockQuantity);

  int get lowStockCount =>
      _products.where((p) => p.stockStatus != StockStatus.inStock).length;

  int get emailedSlipCount =>
      _slips.where((s) => s.isEmailed).length;

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    if (!_injectedRepo && SupabaseConfig.hasCredentials) {
      try {
        final client = SupabaseClient(
          SupabaseConfig.url,
          SupabaseConfig.anonKey,
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        );
        final remoteRepo = SupabaseMarketRepository(client);
        final remoteSnap = await remoteRepo.fetchSnapshot();
        // If remote Supabase is reachable AND seeded with categories/products, use it live.
        // If remote tables are empty (e.g., seed.sql not applied yet) or unreachable,
        // keep LocalTriggerEngineRepository active so the studio stays fully operational.
        if (remoteSnap.categories.isNotEmpty || remoteSnap.products.isNotEmpty) {
          _repo = remoteRepo;
        } else {
          _repo = LocalTriggerEngineRepository();
        }
      } catch (_) {
        _repo = LocalTriggerEngineRepository();
      }
    }

    await refresh();
    if (_buildSlots.isEmpty && _products.isNotEmpty) {
      applyRigPreset(presets.first, notify: false);
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    try {
      final snap = await _repo.fetchSnapshot();
      _categories = snap.categories;
      _products = snap.products;
      _profiles = snap.profiles;
      _slips = snap.slips;
      _movements = snap.movements;
      _builds = snap.builds;

      _activeClientId ??= clients.isNotEmpty ? clients.first.id : null;
      _activeSalespersonId ??=
          salespeople.isNotEmpty ? salespeople.first.id : null;

      // Sync cart product references with latest stock levels
      for (var i = 0; i < _cart.length; i++) {
        final match = _products.where((p) => p.id == _cart[i].product.id);
        if (match.isNotEmpty) {
          _cart[i] = _cart[i].copyWith(product: match.first);
        }
      }
      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  void toggleDarkMode() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }

  void setTab(AppWorkspaceTab tab) {
    _activeTab = tab;
    notifyListeners();
  }

  void setPersonaMode(PersonaMode mode) {
    _personaMode = mode;
    if (mode == PersonaMode.salesperson &&
        _activeTab == AppWorkspaceTab.builder) {
      _activeTab = AppWorkspaceTab.salesDesk;
    } else if (mode == PersonaMode.client &&
        _activeTab == AppWorkspaceTab.salesDesk) {
      _activeTab = AppWorkspaceTab.market;
    }
    notifyListeners();
  }

  void setSelectedCategory(String? slug) {
    _selectedCategorySlug = slug;
    notifyListeners();
  }

  void setMarketSearch(String query) {
    _marketSearch = query;
    notifyListeners();
  }

  void setSortOption(ShowroomSortOption option) {
    _sortOption = option;
    notifyListeners();
  }

  void toggleInStockOnly() {
    _inStockOnly = !_inStockOnly;
    notifyListeners();
  }

  void setActiveClient(String clientId) {
    _activeClientId = clientId;
    notifyListeners();
  }

  void setActiveSalesperson(String salespersonId) {
    _activeSalespersonId = salespersonId;
    notifyListeners();
  }

  void addToCart(NvidiaProduct product, {int quantity = 1}) {
    if (product.stockQuantity <= 0) return;
    final idx = _cart.indexWhere((e) => e.product.id == product.id);
    if (idx != -1) {
      final nextQty = (_cart[idx].quantity + quantity).clamp(
        1,
        product.stockQuantity,
      );
      _cart[idx] = _cart[idx].copyWith(product: product, quantity: nextQty);
    } else {
      _cart.add(
        CartLineItem(
          product: product,
          quantity: quantity.clamp(1, product.stockQuantity),
        ),
      );
    }
    notifyListeners();
  }

  void updateCartQuantity(String productId, int quantity) {
    final idx = _cart.indexWhere((e) => e.product.id == productId);
    if (idx == -1) return;
    if (quantity <= 0) {
      _cart.removeAt(idx);
    } else {
      final maxStock = _cart[idx].product.stockQuantity;
      _cart[idx] = _cart[idx].copyWith(
        quantity: quantity.clamp(1, maxStock > 0 ? maxStock : 1),
      );
    }
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  // Rig Builder actions
  void setBuildDetails({String? name, String? useCase}) {
    if (name != null) _buildName = name;
    if (useCase != null) _buildUseCase = useCase;
    notifyListeners();
  }

  void assignBuildSlot(
    String slotRole,
    NvidiaProduct product, {
    int quantity = 1,
  }) {
    _buildSlots[slotRole] = BuildSlotSelection(
      slotRole: slotRole,
      product: product,
      quantity: quantity,
    );
    notifyListeners();
  }

  void removeBuildSlot(String slotRole) {
    _buildSlots.remove(slotRole);
    notifyListeners();
  }

  void clearBuildSlots() {
    _buildSlots.clear();
    notifyListeners();
  }

  void sendProductToBuilder(NvidiaProduct product) {
    final slot = switch (product.categorySlug) {
      'geforce-rtx' || 'ai-compute' => 'Primary GPU',
      'edge-robotics' => 'Secondary GPU / Edge',
      'workstation-core' =>
        product.name.toLowerCase().contains('threadripper') ||
                product.name.toLowerCase().contains('cpu')
            ? 'Processor'
            : 'Workstation Board',
      'memory-storage' =>
        product.name.toLowerCase().contains('nvme') ||
                product.name.toLowerCase().contains('ssd')
            ? 'NVMe Storage'
            : 'Memory',
      'power-cooling' =>
        product.psuCapacityW > 0 ? 'Power Supply' : 'Chassis & Cooling',
      _ => 'Primary GPU',
    };
    assignBuildSlot(slot, product);
    _activeTab = AppWorkspaceTab.builder;
    notifyListeners();
  }

  void applyRigPreset(RigPreset preset, {bool notify = true}) {
    _buildName = preset.name;
    _buildUseCase = preset.useCase;
    _buildSlots.clear();
    for (final entry in preset.slotSkus.entries) {
      final match = _products.where((p) => p.sku == entry.value);
      if (match.isNotEmpty) {
        _buildSlots[entry.key] = BuildSlotSelection(
          slotRole: entry.key,
          product: match.first,
        );
      }
    }
    if (notify) notifyListeners();
  }

  Future<CustomBuildRecord> saveCurrentBuildDraft({String notes = ''}) async {
    if (_buildSlots.isEmpty) {
      throw StateError('Select at least one Nvidia component before saving.');
    }
    final clientId = activeClient?.id;
    if (clientId == null) {
      throw StateError('Please select a Client profile first.');
    }
    _isBusy = true;
    notifyListeners();
    try {
      final saved = await _repo.saveCustomBuild(
        clientId: clientId,
        buildName: _buildName.trim().isEmpty
            ? 'Custom Nvidia Rig'
            : _buildName.trim(),
        useCase: _buildUseCase,
        selections: _buildSlots.values.toList(),
        status: 'draft',
        notes: notes,
      );
      await refresh();
      return saved;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  void loadSavedBuild(CustomBuildRecord record) {
    _buildName = record.buildName;
    _buildUseCase = record.useCase;
    _buildSlots.clear();
    for (final sel in record.selections) {
      final latest = _products.where((p) => p.id == sel.product.id);
      _buildSlots[sel.slotRole] = BuildSlotSelection(
        slotRole: sel.slotRole,
        product: latest.isNotEmpty ? latest.first : sel.product,
        quantity: sel.quantity,
      );
    }
    notifyListeners();
  }

  List<NvidiaProduct> productsForSlot(String slotRole) {
    return switch (slotRole) {
      'Primary GPU' => _products
          .where(
            (p) =>
                p.categorySlug == 'geforce-rtx' ||
                p.categorySlug == 'ai-compute',
          )
          .toList(),
      'Secondary GPU / Edge' => _products
          .where(
            (p) =>
                p.categorySlug == 'edge-robotics' ||
                p.categorySlug == 'geforce-rtx' ||
                p.categorySlug == 'ai-compute',
          )
          .toList(),
      'Workstation Board' || 'Processor' => _products
          .where((p) => p.categorySlug == 'workstation-core')
          .toList(),
      'Memory' || 'NVMe Storage' => _products
          .where((p) => p.categorySlug == 'memory-storage')
          .toList(),
      'Power Supply' || 'Chassis & Cooling' => _products
          .where((p) => p.categorySlug == 'power-cooling')
          .toList(),
      _ => _products,
    };
  }

  Future<TransactionSlip> _dispatchEmailAndSync(
    TransactionSlip slip, {
    required bool autoSendEmail,
    String? overrideEmail,
  }) async {
    if (!autoSendEmail) {
      return slip;
    }
    final result = await SlipEmailService.attemptAutoDispatch(
      slip,
      supabaseClient: _repo.rawClient,
      overrideEmail: overrideEmail,
    );
    await _repo.recordEmailDispatch(slip, result);
    await refresh();
    final updated = _slips.where((s) => s.slipId == slip.slipId);
    return updated.isNotEmpty
        ? updated.first
        : slip.copyWith(
            emailStatus: result.status,
            emailChannel: result.channel,
            emailedTo: result.recipientEmail,
            emailedAt: result.dispatchedAt,
            emailMessageId: result.providerMessageId,
          );
  }

  Future<TransactionSlip> resendSlipEmail(
    TransactionSlip slip, {
    String? overrideEmail,
  }) async {
    _isBusy = true;
    notifyListeners();
    try {
      return await _dispatchEmailAndSync(
        slip,
        autoSendEmail: true,
        overrideEmail: overrideEmail,
      );
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<TransactionSlip> markSlipSentViaMailClient(
    TransactionSlip slip,
    String recipientEmail,
  ) async {
    final now = DateTime.now();
    final result = SlipEmailDispatchResult(
      status: EmailDeliveryStatus.openedMailClient,
      channel: 'client_mail_share',
      recipientEmail: recipientEmail,
      subject: SlipEmailService.buildSubject(slip),
      htmlBody: SlipEmailService.buildEmailHtml(slip),
      textBody: SlipEmailService.buildEmailText(slip),
      dispatchedAt: now,
      note: 'Dispatched via customer PDF mail share.',
    );
    await _repo.recordEmailDispatch(slip, result);
    await refresh();
    final updated = _slips.where((s) => s.slipId == slip.slipId);
    return updated.isNotEmpty
        ? updated.first
        : slip.copyWith(
            emailStatus: result.status,
            emailChannel: result.channel,
            emailedTo: result.recipientEmail,
            emailedAt: now,
          );
  }

  Future<TransactionSlip> checkoutCart({
    required PaymentMethod paymentMethod,
    String? clientId,
    String? salespersonId,
    double discountAmount = 0,
    String notes = '',
    bool sendEmail = true,
    String? recipientEmailOverride,
  }) async {
    if (_cart.isEmpty) {
      throw StateError('Your basket is empty.');
    }
    final resolvedClient = clientId ?? activeClient?.id;
    final resolvedSalesperson = salespersonId ?? activeSalesperson?.id;
    if (resolvedClient == null || resolvedSalesperson == null) {
      throw StateError('Please select a Client and Nvidia Salesperson.');
    }

    _isBusy = true;
    notifyListeners();
    try {
      final slip = await _repo.executeSaleTransaction(
        clientId: resolvedClient,
        salespersonId: resolvedSalesperson,
        items: _cart
            .map(
              (e) =>
                  SaleLineRequest(productId: e.product.id, quantity: e.quantity),
            )
            .toList(),
        paymentMethod: paymentMethod,
        discountAmount: discountAmount,
        transactionType: 'direct_sale',
        notes: notes,
      );
      _cart.clear();
      await refresh();
      return await _dispatchEmailAndSync(
        slip,
        autoSendEmail: sendEmail,
        overrideEmail: recipientEmailOverride,
      );
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<TransactionSlip> purchaseCustomBuild({
    required PaymentMethod paymentMethod,
    String? clientId,
    String? salespersonId,
    double discountAmount = 0,
    String notes = '',
    bool sendEmail = true,
    String? recipientEmailOverride,
  }) async {
    if (_buildSlots.isEmpty) {
      throw StateError('Add at least one Nvidia component to your build.');
    }
    final resolvedClient = clientId ?? activeClient?.id;
    final resolvedSalesperson = salespersonId ?? activeSalesperson?.id;
    if (resolvedClient == null || resolvedSalesperson == null) {
      throw StateError('Client and Salesperson profiles are required.');
    }

    _isBusy = true;
    notifyListeners();
    try {
      final build = await _repo.saveCustomBuild(
        clientId: resolvedClient,
        buildName: _buildName.trim().isEmpty
            ? 'Custom Nvidia Rig'
            : _buildName.trim(),
        useCase: _buildUseCase,
        selections: _buildSlots.values.toList(),
        status: 'submitted',
        notes: notes,
      );

      final slip = await _repo.executeSaleTransaction(
        clientId: resolvedClient,
        salespersonId: resolvedSalesperson,
        items: _buildSlots.values
            .map(
              (s) => SaleLineRequest(
                productId: s.product.id,
                quantity: s.quantity,
              ),
            )
            .toList(),
        paymentMethod: paymentMethod,
        discountAmount: discountAmount,
        customBuildId: build.id,
        transactionType: 'custom_build_sale',
        notes: notes.isEmpty
            ? 'Custom Rig Build: ${build.buildName} (${build.buildCode})'
            : notes,
      );
      await refresh();
      return await _dispatchEmailAndSync(
        slip,
        autoSendEmail: sendEmail,
        overrideEmail: recipientEmailOverride,
      );
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<NvidiaProduct> restockExistingProduct({
    required String productId,
    required int quantityAdded,
    required String note,
  }) async {
    final salespersonId = activeSalesperson?.id;
    if (salespersonId == null) {
      throw StateError('No active Nvidia Salesperson profile selected.');
    }
    _isBusy = true;
    notifyListeners();
    try {
      final updated = await _repo.restockProduct(
        productId: productId,
        quantityAdded: quantityAdded,
        salespersonId: salespersonId,
        note: note,
      );
      await refresh();
      return updated;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<NvidiaProduct> addNewProduct(NewProductRequest request) async {
    final salespersonId = activeSalesperson?.id;
    if (salespersonId == null) {
      throw StateError('No active Nvidia Salesperson profile selected.');
    }
    _isBusy = true;
    notifyListeners();
    try {
      final created = await _repo.createProduct(
        request: request,
        salespersonId: salespersonId,
      );
      await refresh();
      return created;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> voidTransaction(String transactionId) async {
    _isBusy = true;
    notifyListeners();
    try {
      await _repo.voidTransaction(transactionId);
      await refresh();
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<MarketProfile> addClientProfile({
    required String fullName,
    required String email,
    required String company,
    String phone = '',
  }) async {
    _isBusy = true;
    notifyListeners();
    try {
      final created = await _repo.createClientProfile(
        fullName: fullName,
        email: email,
        company: company,
        phone: phone,
      );
      _activeClientId = created.id;
      await refresh();
      return created;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
