import 'package:flutter/foundation.dart';

enum StockStatus { inStock, lowStock, outOfStock }

enum ProfileRole { client, salesperson, admin }

enum PaymentMethod { card, wireTransfer, corporatePo, cash, nvidiaCredit }

enum EmailDeliveryStatus { archived, queued, sent, openedMailClient, failed }

extension EmailDeliveryStatusX on EmailDeliveryStatus {
  String get dbValue {
    switch (this) {
      case EmailDeliveryStatus.archived:
        return 'archived';
      case EmailDeliveryStatus.queued:
        return 'queued';
      case EmailDeliveryStatus.sent:
        return 'sent';
      case EmailDeliveryStatus.openedMailClient:
        return 'opened_mail_client';
      case EmailDeliveryStatus.failed:
        return 'failed';
    }
  }

  String get label {
    switch (this) {
      case EmailDeliveryStatus.sent:
        return 'Emailed to Client';
      case EmailDeliveryStatus.openedMailClient:
        return 'Sent via Mail App';
      case EmailDeliveryStatus.queued:
        return 'Email Queued';
      case EmailDeliveryStatus.failed:
        return 'Email Retry Needed';
      case EmailDeliveryStatus.archived:
        return 'In-App Vault + Email Ready';
    }
  }

  static EmailDeliveryStatus fromDb(String? value) {
    switch (value) {
      case 'sent':
        return EmailDeliveryStatus.sent;
      case 'opened_mail_client':
        return EmailDeliveryStatus.openedMailClient;
      case 'queued':
        return EmailDeliveryStatus.queued;
      case 'failed':
        return EmailDeliveryStatus.failed;
      case 'archived':
      default:
        return EmailDeliveryStatus.archived;
    }
  }
}

extension PaymentMethodX on PaymentMethod {
  String get dbValue {
    switch (this) {
      case PaymentMethod.card:
        return 'card';
      case PaymentMethod.wireTransfer:
        return 'wire_transfer';
      case PaymentMethod.corporatePo:
        return 'corporate_po';
      case PaymentMethod.cash:
        return 'cash';
      case PaymentMethod.nvidiaCredit:
        return 'nvidia_credit';
    }
  }

  String get label {
    switch (this) {
      case PaymentMethod.card:
        return 'Credit / Debit Card';
      case PaymentMethod.wireTransfer:
        return 'Wire Transfer';
      case PaymentMethod.corporatePo:
        return 'Corporate PO';
      case PaymentMethod.cash:
        return 'Counter Cash';
      case PaymentMethod.nvidiaCredit:
        return 'Nvidia Partner Credit';
    }
  }

  static PaymentMethod fromDb(String? value) {
    switch (value) {
      case 'wire_transfer':
        return PaymentMethod.wireTransfer;
      case 'corporate_po':
        return PaymentMethod.corporatePo;
      case 'cash':
        return PaymentMethod.cash;
      case 'nvidia_credit':
        return PaymentMethod.nvidiaCredit;
      case 'card':
      default:
        return PaymentMethod.card;
    }
  }
}

@immutable
class MarketCategory {
  const MarketCategory({
    required this.id,
    required this.slug,
    required this.name,
    required this.description,
    required this.svgKey,
    required this.sortOrder,
  });

  final String id;
  final String slug;
  final String name;
  final String description;
  final String svgKey;
  final int sortOrder;

  factory MarketCategory.fromJson(Map<String, dynamic> json) {
    return MarketCategory(
      id: json['id'] as String,
      slug: json['slug'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      svgKey: json['svg_key'] as String? ?? 'gpu_rtx',
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

@immutable
class MarketProfile {
  const MarketProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.company,
    required this.role,
    required this.badgeCode,
    required this.lifetimeSpend,
    required this.transactionCount,
    required this.salesTotal,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String company;
  final ProfileRole role;
  final String badgeCode;
  final double lifetimeSpend;
  final int transactionCount;
  final double salesTotal;

  bool get isSalesperson =>
      role == ProfileRole.salesperson || role == ProfileRole.admin;

  MarketProfile copyWith({
    double? lifetimeSpend,
    int? transactionCount,
    double? salesTotal,
  }) {
    return MarketProfile(
      id: id,
      fullName: fullName,
      email: email,
      phone: phone,
      company: company,
      role: role,
      badgeCode: badgeCode,
      lifetimeSpend: lifetimeSpend ?? this.lifetimeSpend,
      transactionCount: transactionCount ?? this.transactionCount,
      salesTotal: salesTotal ?? this.salesTotal,
    );
  }

  factory MarketProfile.fromJson(Map<String, dynamic> json) {
    final roleStr = json['role'] as String? ?? 'client';
    final role = switch (roleStr) {
      'salesperson' => ProfileRole.salesperson,
      'admin' => ProfileRole.admin,
      _ => ProfileRole.client,
    };
    return MarketProfile(
      id: json['id'] as String,
      fullName: json['full_name'] as String? ?? 'Unknown',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      company: json['company'] as String? ?? '',
      role: role,
      badgeCode: json['badge_code'] as String? ?? '',
      lifetimeSpend: (json['lifetime_spend'] as num?)?.toDouble() ?? 0.0,
      transactionCount: (json['transaction_count'] as num?)?.toInt() ?? 0,
      salesTotal: (json['sales_total'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

@immutable
class NvidiaProduct {
  const NvidiaProduct({
    required this.id,
    required this.sku,
    required this.categoryId,
    required this.categorySlug,
    required this.categoryName,
    required this.name,
    required this.series,
    required this.architecture,
    required this.shortTagline,
    required this.description,
    required this.unitPrice,
    required this.stockQuantity,
    required this.reorderThreshold,
    required this.totalSold,
    required this.wattageTdp,
    required this.vramGb,
    required this.interfaceSlot,
    required this.formFactor,
    required this.specs,
    required this.svgAssetKey,
    this.lastRestockedAt,
  });

  final String id;
  final String sku;
  final String categoryId;
  final String categorySlug;
  final String categoryName;
  final String name;
  final String series;
  final String architecture;
  final String shortTagline;
  final String description;
  final double unitPrice;
  final int stockQuantity;
  final int reorderThreshold;
  final int totalSold;
  final int wattageTdp;
  final int vramGb;
  final String interfaceSlot;
  final String formFactor;
  final Map<String, dynamic> specs;
  final String svgAssetKey;
  final DateTime? lastRestockedAt;

  StockStatus get stockStatus {
    if (stockQuantity <= 0) return StockStatus.outOfStock;
    if (stockQuantity <= reorderThreshold) return StockStatus.lowStock;
    return StockStatus.inStock;
  }

  int get psuCapacityW => (specs['psu_capacity_w'] as num?)?.toInt() ?? 0;

  NvidiaProduct copyWith({
    int? stockQuantity,
    int? totalSold,
    double? unitPrice,
    DateTime? lastRestockedAt,
  }) {
    return NvidiaProduct(
      id: id,
      sku: sku,
      categoryId: categoryId,
      categorySlug: categorySlug,
      categoryName: categoryName,
      name: name,
      series: series,
      architecture: architecture,
      shortTagline: shortTagline,
      description: description,
      unitPrice: unitPrice ?? this.unitPrice,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      reorderThreshold: reorderThreshold,
      totalSold: totalSold ?? this.totalSold,
      wattageTdp: wattageTdp,
      vramGb: vramGb,
      interfaceSlot: interfaceSlot,
      formFactor: formFactor,
      specs: specs,
      svgAssetKey: svgAssetKey,
      lastRestockedAt: lastRestockedAt ?? this.lastRestockedAt,
    );
  }

  factory NvidiaProduct.fromJson(Map<String, dynamic> json) {
    return NvidiaProduct(
      id: json['id'] as String,
      sku: json['sku'] as String? ?? '',
      categoryId: json['category_id'] as String? ?? '',
      categorySlug: json['category_slug'] as String? ?? '',
      categoryName: json['category_name'] as String? ?? '',
      name: json['name'] as String? ?? '',
      series: json['series'] as String? ?? '',
      architecture: json['architecture'] as String? ?? '',
      shortTagline: json['short_tagline'] as String? ?? '',
      description: json['description'] as String? ?? '',
      unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0.0,
      stockQuantity: (json['stock_quantity'] as num?)?.toInt() ?? 0,
      reorderThreshold: (json['reorder_threshold'] as num?)?.toInt() ?? 5,
      totalSold: (json['total_sold'] as num?)?.toInt() ?? 0,
      wattageTdp: (json['wattage_tdp'] as num?)?.toInt() ?? 0,
      vramGb: (json['vram_gb'] as num?)?.toInt() ?? 0,
      interfaceSlot: json['interface_slot'] as String? ?? '',
      formFactor: json['form_factor'] as String? ?? '',
      specs: (json['specs'] as Map?)?.cast<String, dynamic>() ?? const {},
      svgAssetKey: json['svg_asset_key'] as String? ?? 'gpu_rtx',
      lastRestockedAt: json['last_restocked_at'] != null
          ? DateTime.tryParse(json['last_restocked_at'].toString())
          : null,
    );
  }
}

@immutable
class CartLineItem {
  const CartLineItem({required this.product, required this.quantity});

  final NvidiaProduct product;
  final int quantity;

  double get lineTotal => product.unitPrice * quantity;

  CartLineItem copyWith({NvidiaProduct? product, int? quantity}) {
    return CartLineItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
    );
  }
}

@immutable
class BuildSlotSelection {
  const BuildSlotSelection({
    required this.slotRole,
    required this.product,
    this.quantity = 1,
  });

  final String slotRole;
  final NvidiaProduct product;
  final int quantity;
}

@immutable
class CustomBuildRecord {
  const CustomBuildRecord({
    required this.id,
    required this.buildCode,
    required this.clientId,
    required this.buildName,
    required this.useCase,
    required this.status,
    required this.totalPrice,
    required this.totalWattage,
    required this.totalVramGb,
    required this.componentCount,
    required this.compatibilityNotes,
    required this.selections,
    required this.createdAt,
  });

  final String id;
  final String buildCode;
  final String clientId;
  final String buildName;
  final String useCase;
  final String status;
  final double totalPrice;
  final int totalWattage;
  final int totalVramGb;
  final int componentCount;
  final String compatibilityNotes;
  final List<BuildSlotSelection> selections;
  final DateTime createdAt;
}

@immutable
class InventoryMovement {
  const InventoryMovement({
    required this.id,
    required this.productId,
    required this.sku,
    required this.productName,
    required this.categoryName,
    required this.movementType,
    required this.quantityDelta,
    required this.stockBefore,
    required this.stockAfter,
    required this.referenceNote,
    required this.performedByName,
    required this.performedByBadge,
    required this.transactionRef,
    required this.createdAt,
  });

  final String id;
  final String productId;
  final String sku;
  final String productName;
  final String categoryName;
  final String movementType;
  final int quantityDelta;
  final int stockBefore;
  final int stockAfter;
  final String referenceNote;
  final String performedByName;
  final String performedByBadge;
  final String? transactionRef;
  final DateTime createdAt;

  factory InventoryMovement.fromJson(Map<String, dynamic> json) {
    return InventoryMovement(
      id: json['id'] as String,
      productId: json['product_id'] as String? ?? '',
      sku: json['sku'] as String? ?? '',
      productName: json['product_name'] as String? ?? '',
      categoryName: json['category_name'] as String? ?? '',
      movementType: json['movement_type'] as String? ?? 'restock',
      quantityDelta: (json['quantity_delta'] as num?)?.toInt() ?? 0,
      stockBefore: (json['stock_before'] as num?)?.toInt() ?? 0,
      stockAfter: (json['stock_after'] as num?)?.toInt() ?? 0,
      referenceNote: json['reference_note'] as String? ?? '',
      performedByName: json['performed_by_name'] as String? ?? 'System Trigger',
      performedByBadge: json['performed_by_badge'] as String? ?? '',
      transactionRef: json['transaction_ref'] as String?,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

@immutable
class SlipLineItem {
  const SlipLineItem({
    required this.productId,
    required this.sku,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  final String productId;
  final String sku;
  final String name;
  final String category;
  final int quantity;
  final double unitPrice;
  final double lineTotal;

  factory SlipLineItem.fromJson(Map<String, dynamic> json) {
    return SlipLineItem(
      productId: json['product_id'] as String? ?? '',
      sku: json['sku'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0.0,
      lineTotal: (json['line_total'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

@immutable
class TransactionSlip {
  const TransactionSlip({
    required this.slipId,
    required this.slipNumber,
    required this.verificationHash,
    required this.issuedAt,
    required this.transactionId,
    required this.transactionRef,
    required this.transactionType,
    required this.status,
    required this.paymentMethod,
    required this.subtotal,
    required this.discountAmount,
    required this.taxRate,
    required this.taxAmount,
    required this.totalAmount,
    required this.notes,
    required this.clientId,
    required this.clientName,
    required this.clientEmail,
    required this.clientCompany,
    required this.salespersonId,
    required this.salespersonName,
    required this.salespersonBadge,
    required this.items,
    this.buildCode,
    this.buildName,
    this.emailStatus = EmailDeliveryStatus.archived,
    this.emailChannel = 'in_app_archive',
    this.emailedTo,
    this.emailedAt,
    this.emailMessageId,
  });

  final String slipId;
  final String slipNumber;
  final String verificationHash;
  final DateTime issuedAt;
  final String transactionId;
  final String transactionRef;
  final String transactionType;
  final String status;
  final PaymentMethod paymentMethod;
  final double subtotal;
  final double discountAmount;
  final double taxRate;
  final double taxAmount;
  final double totalAmount;
  final String notes;
  final String clientId;
  final String clientName;
  final String clientEmail;
  final String clientCompany;
  final String salespersonId;
  final String salespersonName;
  final String salespersonBadge;
  final List<SlipLineItem> items;
  final String? buildCode;
  final String? buildName;
  final EmailDeliveryStatus emailStatus;
  final String emailChannel;
  final String? emailedTo;
  final DateTime? emailedAt;
  final String? emailMessageId;

  bool get isVoided => status == 'voided';
  bool get isCustomBuild =>
      transactionType == 'custom_build_sale' || buildName != null;
  bool get isEmailed =>
      emailStatus == EmailDeliveryStatus.sent ||
      emailStatus == EmailDeliveryStatus.openedMailClient;
  String get effectiveRecipientEmail =>
      (emailedTo != null && emailedTo!.isNotEmpty) ? emailedTo! : clientEmail;

  TransactionSlip copyWith({
    String? status,
    EmailDeliveryStatus? emailStatus,
    String? emailChannel,
    String? emailedTo,
    DateTime? emailedAt,
    String? emailMessageId,
  }) {
    return TransactionSlip(
      slipId: slipId,
      slipNumber: slipNumber,
      verificationHash: verificationHash,
      issuedAt: issuedAt,
      transactionId: transactionId,
      transactionRef: transactionRef,
      transactionType: transactionType,
      status: status ?? this.status,
      paymentMethod: paymentMethod,
      subtotal: subtotal,
      discountAmount: discountAmount,
      taxRate: taxRate,
      taxAmount: taxAmount,
      totalAmount: totalAmount,
      notes: notes,
      clientId: clientId,
      clientName: clientName,
      clientEmail: clientEmail,
      clientCompany: clientCompany,
      salespersonId: salespersonId,
      salespersonName: salespersonName,
      salespersonBadge: salespersonBadge,
      items: items,
      buildCode: buildCode,
      buildName: buildName,
      emailStatus: emailStatus ?? this.emailStatus,
      emailChannel: emailChannel ?? this.emailChannel,
      emailedTo: emailedTo ?? this.emailedTo,
      emailedAt: emailedAt ?? this.emailedAt,
      emailMessageId: emailMessageId ?? this.emailMessageId,
    );
  }

  factory TransactionSlip.fromJson(Map<String, dynamic> json) {
    final payload =
        (json['slip_payload'] as Map?)?.cast<String, dynamic>() ?? const {};
    final rawItems = (payload['items'] as List?) ?? const [];
    final items = rawItems
        .whereType<Map>()
        .map((e) => SlipLineItem.fromJson(e.cast<String, dynamic>()))
        .toList();

    return TransactionSlip(
      slipId: json['slip_id'] as String? ?? json['id'] as String? ?? '',
      slipNumber: json['slip_number'] as String? ?? '',
      verificationHash: json['verification_hash'] as String? ?? '',
      issuedAt:
          DateTime.tryParse(json['issued_at']?.toString() ?? '') ??
          DateTime.now(),
      transactionId: json['transaction_id'] as String? ?? '',
      transactionRef: json['transaction_ref'] as String? ?? '',
      transactionType: json['transaction_type'] as String? ?? 'direct_sale',
      status: json['status'] as String? ?? 'completed',
      paymentMethod: PaymentMethodX.fromDb(json['payment_method'] as String?),
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      discountAmount: (json['discount_amount'] as num?)?.toDouble() ?? 0.0,
      taxRate: (json['tax_rate'] as num?)?.toDouble() ?? 0.0825,
      taxAmount: (json['tax_amount'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0.0,
      notes: json['notes'] as String? ?? '',
      clientId: json['client_id'] as String? ?? '',
      clientName: json['client_name'] as String? ?? 'Client',
      clientEmail: json['client_email'] as String? ?? '',
      clientCompany: json['client_company'] as String? ?? '',
      salespersonId: json['salesperson_id'] as String? ?? '',
      salespersonName: json['salesperson_name'] as String? ?? 'Nvidia Sales',
      salespersonBadge: json['salesperson_badge'] as String? ?? '',
      items: items,
      buildCode: json['build_code'] as String?,
      buildName: json['build_name'] as String?,
      emailStatus: EmailDeliveryStatusX.fromDb(
        json['email_delivery_status'] as String?,
      ),
      emailChannel: json['email_channel'] as String? ?? 'in_app_archive',
      emailedTo: json['emailed_to'] as String?,
      emailedAt: json['emailed_at'] != null
          ? DateTime.tryParse(json['emailed_at'].toString())
          : null,
      emailMessageId: json['email_message_id'] as String?,
    );
  }
}
