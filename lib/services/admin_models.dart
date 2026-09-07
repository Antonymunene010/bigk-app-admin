/// Data models used by the Admin API service.
///
/// Extracted from admin_api.dart for better code organization.
/// These models represent the data structures returned by the backend API.

/// Helper to parse a value that could be either a num or a String to double
double parseDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}

String formatKccCoins(dynamic value) {
  if (value == null) return '0';
  double parsedValue = 0.0;
  if (value is num) {
    parsedValue = value.toDouble();
  } else if (value is String) {
    final cleanStr = value.replaceAll('KCC Coins', '').replaceAll('KCC', '').replaceAll('K∘', '').trim();
    parsedValue = double.tryParse(cleanStr) ?? 0.0;
  }
  String formatted = parsedValue.toStringAsFixed(4);
  if (formatted.contains('.')) {
    formatted = formatted.replaceAll(RegExp(r'0+$'), '');
    if (formatted.endsWith('.')) {
      formatted = formatted.substring(0, formatted.length - 1);
    }
  }
  return formatted;
}

Map<String, dynamic>? parseJsonMap(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

class AdminUserDetail {
  const AdminUserDetail({
    required this.id,
    required this.name,
    required this.handle,
    required this.balance,
    required this.state,
    required this.joinedAt,
    required this.totalVolume,
    required this.lastActive,
    required this.accountStatus,
    required this.recentActivity,
  });

  final String id;
  final String name;
  final String handle;
  final String balance;
  final String state;
  final DateTime joinedAt;
  final String totalVolume;
  final String lastActive;
  final String accountStatus;
  final List<UserActivityEntry> recentActivity;

  factory AdminUserDetail.fromJson(Map<String, dynamic> json, List<UserActivityEntry> activity) {
    return AdminUserDetail(
      id: json['id'].toString(),
      name: json['display_name'] as String? ?? 'Unknown',
      handle: json['handle'] as String? ?? '@unknown',
      balance: '${formatKccCoins(json['balance'])} KCC Coins',
      state: json['state'] as String? ?? 'unknown',
      joinedAt: DateTime.parse(json['created_at'] as String? ?? DateTime.now().toIso8601String()),
      totalVolume: '${formatKccCoins(json['total_volume'])} KCC Coins lifetime',
      lastActive: _formatLastActive(json['updated_at'] as String?),
      accountStatus: _formatAccountStatus(json['state'] as String?),
      recentActivity: activity,
    );
  }

  static String _formatAccountStatus(String? state) {
    switch (state) {
      case 'active':
        return 'Active';
      case 'frozen':
        return 'Frozen';
      case 'suspended':
        return 'Suspended';
      default:
        return 'Unknown';
    }
  }

  static String _formatLastActive(String? timestamp) {
    if (timestamp == null) return 'Unknown';
    try {
      final date = DateTime.parse(timestamp);
      final diff = DateTime.now().difference(date);
      if (diff.inMinutes < 5) return 'just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes} minutes ago';
      if (diff.inHours < 24) return '${diff.inHours} hours ago';
      return '${diff.inDays} days ago';
    } catch (e) {
      return 'Unknown';
    }
  }
}

class AdminTransactionSummary {
  const AdminTransactionSummary({
    required this.id,
    required this.type,
    required this.amount,
    required this.counterparty,
    required this.channel,
    required this.status,
    required this.reference,
    required this.timestamp,
    required this.description,
    required this.fromWallet,
    required this.toWallet,
  });

  final String id;
  final String type;
  final String amount;
  final String counterparty;
  final String channel;
  final String status;
  final String reference;
  final DateTime timestamp;
  final String description;
  final String? fromWallet;
  final String? toWallet;

  factory AdminTransactionSummary.fromJson(Map<String, dynamic> json) {
    final type = json['type']?.toString() ?? 'unknown';
    final rawAmount = json['amount']?.toString() ?? '0.00';
    final amount = formatKccCoins(rawAmount);
    
    // Safe nested map conversion for minified builds
    Map<String, dynamic>? safeMap(dynamic value) {
      if (value == null) return null;
      if (value is Map) return Map<String, dynamic>.from(value);
      return null;
    }
    
    final metadata = safeMap(json['metadata']);
    final reference = json['reference']?.toString();
    
    // Get wallet info with safe conversion
    final fromWalletData = safeMap(json['from_wallet']);
    final toWalletData = safeMap(json['to_wallet']);
    final fromWalletName = fromWalletData?['display_name']?.toString();
    final toWalletName = toWalletData?['display_name']?.toString();
    
    // Build description based on type
    String description;
    String counterparty;
    String channel = 'System';
    
    final rawChannel = json['channel']?.toString();
    final metaChannel = metadata?['channel']?.toString();

    switch (type) {
      case 'mint':
        final metaDesc = metadata?['description']?.toString();
        final isStripeTopUp = metaDesc?.contains('Stripe') == true ||
            reference?.startsWith('cs_') == true ||
            reference?.startsWith('pi_') == true ||
            (rawChannel?.toLowerCase() == 'stripe') ||
            (metaChannel?.toLowerCase() == 'stripe') ||
            metaDesc?.toLowerCase().contains('top-up') == true ||
            metaDesc?.toLowerCase().contains('topup') == true;
        final isDuitNow = rawChannel?.toLowerCase() == 'duitnow' ||
            metaDesc?.toLowerCase().contains('duitnow') == true;
        if (isStripeTopUp) {
          description = metaDesc ?? 'KCC Coins Purchase via Stripe';
          channel = 'Stripe';
          counterparty = toWalletName ?? 'User';
        } else if (isDuitNow) {
          description = metaDesc ?? 'KCC Coins Top-up via DuitNow';
          channel = 'DuitNow';
          counterparty = toWalletName ?? 'User';
        } else {
          description = metaDesc ?? 'KCC Coins Mint';
          channel = rawChannel != null && rawChannel.isNotEmpty
              ? (rawChannel[0].toUpperCase() + rawChannel.substring(1))
              : 'System';
          counterparty = toWalletName ?? 'User';
        }
        break;
      case 'transfer':
        if (fromWalletName != null && toWalletName != null) {
          description = 'Transfer: $fromWalletName → $toWalletName';
          counterparty = '$fromWalletName → $toWalletName';
        } else {
          description = 'Wallet Transfer';
          counterparty = fromWalletName ?? toWalletName ?? 'Unknown';
        }
        channel = 'P2P';
        break;
      case 'reward':
        description = metadata?['description']?.toString() ?? 'Task Reward';
        counterparty = toWalletName ?? 'User';
        channel = 'Rewards';
        break;
      case 'redemption':
      case 'spend':
        description = metadata?['description']?.toString() ?? 'Mall Purchase';
        counterparty = fromWalletName ?? 'User';
        channel = 'Mall';
        break;
      default:
        description = metadata?['description']?.toString() ?? 'Transaction';
        counterparty = fromWalletName ?? toWalletName ?? 'Unknown';
    }
    
    return AdminTransactionSummary(
      id: json['external_id']?.toString() ?? json['id']?.toString() ?? '0',
      type: type,
      amount: amount.startsWith('-') ? amount : '+$amount',
      counterparty: counterparty,
      channel: channel,
      status: json['status']?.toString() ?? 'unknown',
      reference: reference ?? '-',
      timestamp: DateTime.parse(json['posted_at']?.toString() ?? json['created_at']?.toString() ?? DateTime.now().toIso8601String()),
      description: description,
      fromWallet: fromWalletName,
      toWallet: toWalletName,
    );
  }
}

class RewardTaskSummary {
  const RewardTaskSummary({
    required this.id,
    required this.externalId,
    required this.title,
    required this.taskType,
    this.description,
    this.icon,
    required this.rewardAmount,
    required this.maxClaimsPerUser,
    this.totalBudget,
    required this.claimedCount,
    required this.mode,
    required this.status,
    required this.pendingSubmissions,
    this.startsAt,
    this.endsAt,
    this.criteria,
    this.hideAfterClaim = false,
  });

  final int id;
  final String externalId;
  final String title;
  final String taskType;
  final String? description;
  final String? icon;
  final double rewardAmount;
  final int maxClaimsPerUser;
  final int? totalBudget;
  final int claimedCount;
  final String mode;
  final String status;
  final int pendingSubmissions;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final Map<String, dynamic>? criteria;
  final bool hideAfterClaim;

  String get reward => '${rewardAmount.toStringAsFixed(0)} KCC Coins';

  String get taskTypeLabel {
    switch (taskType) {
      case 'daily_checkin': return 'Daily Check In';
      case 'referral': return 'Referral';
      case 'first_purchase': return 'First Purchase';
      case 'first_transfer': return 'First Transfer';
      case 'mall_purchase_amount': return 'Mall Purchase';
      default: return 'Manual Task';
    }
  }

  bool get isAutomatic => taskType != 'manual';

  factory RewardTaskSummary.fromJson(Map<String, dynamic> json) {
    return RewardTaskSummary(
      id: json['id'] as int? ?? 0,
      externalId: json['external_id'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled Task',
      taskType: json['task_type'] as String? ?? 'manual',
      description: json['description'] as String?,
      icon: json['icon'] as String?,
      rewardAmount: double.tryParse(json['reward_amount']?.toString() ?? '0') ?? 0,
      maxClaimsPerUser: json['max_claims_per_user'] as int? ?? 1,
      totalBudget: json['total_budget'] as int?,
      claimedCount: json['claimed_count'] as int? ?? 0,
      mode: json['mode'] == 'auto' ? 'Auto' : 'Manual',
      status: _capitalizeFirst(json['status'] as String? ?? 'draft'),
      pendingSubmissions: json['pending_submissions'] as int? ?? 0,
      startsAt: json['starts_at'] != null ? DateTime.tryParse(json['starts_at']) : null,
      endsAt: json['ends_at'] != null ? DateTime.tryParse(json['ends_at']) : null,
      criteria: parseJsonMap(json['criteria']),
      hideAfterClaim: json['hide_after_claim'] as bool? ?? false,
    );
  }

  static String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}

/// Represents a user who claimed/completed a task
class TaskCompletionEntry {
  const TaskCompletionEntry({
    required this.id,
    required this.walletId,
    required this.walletHandle,
    required this.walletName,
    required this.rewardAmount,
    required this.status,
    required this.completedAt,
  });

  final int id;
  final int walletId;
  final String walletHandle;
  final String walletName;
  final double rewardAmount;
  final String status;
  final DateTime completedAt;

  factory TaskCompletionEntry.fromJson(Map<String, dynamic> json) {
    return TaskCompletionEntry(
      id: json['id'] as int? ?? 0,
      walletId: json['wallet_id'] as int? ?? 0,
      walletHandle: json['wallet_handle'] as String? ?? 'Unknown',
      walletName: json['wallet_name'] as String? ?? 'Unknown User',
      rewardAmount: parseDouble(json['reward_amount']),
      status: json['status'] as String? ?? 'completed',
      completedAt: DateTime.tryParse(json['completed_at'] ?? '') ?? DateTime.now(),
    );
  }
}

class AchievementSummary {
  const AchievementSummary({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.icon,
    required this.category,
    required this.rarity,
    required this.rarityColor,
    required this.xpReward,
    required this.coinReward,
    required this.isActive,
    required this.isHidden,
    required this.sortOrder,
    required this.completedCount,
    this.criteria,
  });

  final int id;
  final String code;
  final String name;
  final String description;
  final String icon;
  final String category;
  final String rarity;
  final String rarityColor;
  final int xpReward;
  final double coinReward;
  final bool isActive;
  final bool isHidden;
  final int sortOrder;
  final int completedCount;
  final Map<String, dynamic>? criteria;

  factory AchievementSummary.fromJson(Map<String, dynamic> json) {
    return AchievementSummary(
      id: json['id'] as int? ?? 0,
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? 'Untitled',
      description: json['description'] as String? ?? '',
      icon: json['icon'] as String? ?? 'star',
      category: json['category'] as String? ?? 'milestones',
      rarity: json['rarity'] as String? ?? 'common',
      rarityColor: json['rarity_color'] as String? ?? '#95A5A6',
      xpReward: json['xp_reward'] as int? ?? 0,
      coinReward: parseDouble(json['coin_reward']),
      isActive: json['is_active'] as bool? ?? true,
      isHidden: json['is_hidden'] as bool? ?? false,
      sortOrder: json['sort_order'] as int? ?? 0,
      completedCount: json['completed_count'] as int? ?? 0,
      criteria: parseJsonMap(json['criteria']),
    );
  }

  AchievementSummary copyWith({
    bool? isActive,
    bool? isHidden,
    String? name,
    String? description,
    int? xpReward,
    double? coinReward,
  }) {
    return AchievementSummary(
      id: id,
      code: code,
      name: name ?? this.name,
      description: description ?? this.description,
      icon: icon,
      category: category,
      rarity: rarity,
      rarityColor: rarityColor,
      xpReward: xpReward ?? this.xpReward,
      coinReward: coinReward ?? this.coinReward,
      isActive: isActive ?? this.isActive,
      isHidden: isHidden ?? this.isHidden,
      sortOrder: sortOrder,
      completedCount: completedCount,
      criteria: criteria,
    );
  }
}

class MallProduct {
  const MallProduct({
    required this.id,
    required this.name,
    required this.price,
    required this.priceValue,
    required this.inventory,
    required this.category,
    required this.status,
    this.imageUrl,
    this.description,
    this.sku,
    this.variantCount = 0,
  });

  final int id;
  final String name;
  final String price;
  final double priceValue;
  final int inventory;
  final String category;
  final String status;
  final String? imageUrl;
  final String? description;
  final String? sku;
  final int variantCount;

  factory MallProduct.fromJson(Map<String, dynamic> json) {
    final inventory = json['inventory'] as int? ?? 0;
    // Handle price - prefer fiat_price from backend (authoritative source), fallback to price
    final rawPrice = json['fiat_price'] ?? json['price'];
    final priceValue = rawPrice is num 
        ? rawPrice.toDouble() 
        : double.tryParse(rawPrice?.toString() ?? '0') ?? 0.0;
    String status = json['status'] as String? ?? 'active';
    
    // Normalize status for display
    if (status == 'live' || status == 'active') {
      if (inventory == 0) {
        status = 'out_of_stock';
      } else if (inventory < 10) {
        status = 'low_stock';
      }
    }

    return MallProduct(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? 'Unnamed Product',
      price: '\$${priceValue.toStringAsFixed(2)}',
      priceValue: priceValue,
      inventory: inventory,
      category: json['category'] as String? ?? 'Uncategorized',
      status: status,
      imageUrl: json['image_url'] as String?,
      description: json['description'] as String?,
      sku: json['sku'] as String?,
      variantCount: (json['variants'] as List?)?.length ?? 0,
    );
  }

  String get displayStatus {
    switch (status) {
      case 'active':
      case 'live':
        return 'Live';
      case 'paused':
        return 'Paused';
      case 'out_of_stock':
        return 'Out Of Stock';
      case 'low_stock':
        return 'Low stock';
      case 'archived':
        return 'Archived';
      default:
        return status;
    }
  }

  MallProduct copyWith({
    int? id,
    String? name,
    String? price,
    double? priceValue,
    int? inventory,
    String? category,
    String? status,
    String? imageUrl,
    String? description,
    String? sku,
    int? variantCount,
  }) {
    return MallProduct(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      priceValue: priceValue ?? this.priceValue,
      inventory: inventory ?? this.inventory,
      category: category ?? this.category,
      status: status ?? this.status,
      imageUrl: imageUrl ?? this.imageUrl,
      description: description ?? this.description,
      sku: sku ?? this.sku,
      variantCount: variantCount ?? this.variantCount,
    );
  }
}

class MallOrder {
  const MallOrder({
    required this.id,
    required this.externalId,
    required this.orderNumber,
    required this.itemName,
    required this.total,
    required this.quantity,
    required this.state,
    required this.placedAt,
    this.subtotalFiat,
    this.shippingFee,
    this.customerName,
    this.customerHandle,
    this.recipientName,
    this.recipientPhone,
    this.shippingAddress,
    this.city,
    this.province,
    this.postalCode,
    this.trackingNumber,
    this.carrier,
    this.dispatchedAt,
    this.fulfilledAt,
    this.productImageUrl,
  });

  final int id;
  final String externalId;
  final String? orderNumber;
  final String itemName;
  final String total;
  final double? subtotalFiat;
  final double? shippingFee;
  final int quantity;
  final String state;
  final DateTime placedAt;
  final String? customerName;
  final String? customerHandle;
  final String? recipientName;
  final String? recipientPhone;
  final String? shippingAddress;
  final String? city;
  final String? province;
  final String? postalCode;
  final String? trackingNumber;
  final String? carrier;
  final DateTime? dispatchedAt;
  final DateTime? fulfilledAt;
  final String? productImageUrl;

  factory MallOrder.fromJson(Map<String, dynamic> json) {
    final wallet = parseJsonMap(json['wallet']);
    final product = parseJsonMap(json['product']);
    // transformOrder nests shipping/customer under these keys
    final shipping = parseJsonMap(json['shipping']);
    final customer = parseJsonMap(json['customer']);
    final items = json['items'] as List<dynamic>?;

    // Resolve item name from items array or product
    String itemName = 'Unknown Product';
    String? imageUrl = product?['image_url'] as String?;
    int quantity = json['quantity'] as int? ?? 1;
    if (items != null && items.isNotEmpty) {
      final first = parseJsonMap(items[0]) ?? const {};
      itemName = first['name'] as String? ?? 'Unknown Product';
      quantity = first['qty'] as int? ?? 1;
      if (items.length > 1) itemName = '$itemName (+${items.length - 1} more)';
    } else if (product != null) {
      itemName = product['name'] as String? ?? 'Unknown Product';
    } else if (json['item_name'] != null) {
      itemName = json['item_name'] as String;
    }

    // Resolve currency for display
    final currency = json['merchant_currency'] ?? json['currency'] ?? json['payment_currency'] ?? 'USD';
    final totalValue = json['merchant_amount'] ?? json['total_fiat'] ?? json['total'] ?? '0.00';

    return MallOrder(
      id: json['id'] as int? ?? 0,
      externalId: json['external_id'] as String? ?? '',
      orderNumber: json['order_number'] as String?,
      itemName: itemName,
      total: '$totalValue $currency',
      subtotalFiat: (json['subtotal_fiat'] as num?)?.toDouble(),
      shippingFee: (json['shipping_fee'] as num?)?.toDouble(),
      quantity: quantity,
      state: json['status'] as String? ?? json['state'] as String? ?? 'pending',
      placedAt: DateTime.parse(json['placed_at'] as String? ?? json['created_at'] as String? ?? DateTime.now().toIso8601String()),
      customerName: customer?['name'] as String? ?? wallet?['display_name'] as String? ?? shipping?['name'] as String? ?? json['recipient_name'] as String?,
      customerHandle: customer?['handle'] as String? ?? wallet?['handle'] as String?,
      recipientName: shipping?['name'] as String? ?? json['recipient_name'] as String?,
      recipientPhone: shipping?['phone'] as String? ?? json['recipient_phone'] as String?,
      shippingAddress: shipping?['address'] as String? ?? json['shipping_address'] as String?,
      city: shipping?['city'] as String? ?? json['city'] as String?,
      province: shipping?['province'] as String? ?? json['province'] as String?,
      postalCode: shipping?['postal_code'] as String? ?? json['postal_code'] as String?,
      trackingNumber: json['tracking_number'] as String?,
      carrier: json['carrier'] as String?,
      dispatchedAt: json['dispatched_at'] != null ? DateTime.tryParse(json['dispatched_at'] as String) : null,
      fulfilledAt: json['fulfilled_at'] != null ? DateTime.tryParse(json['fulfilled_at'] as String) : null,
      productImageUrl: imageUrl,
    );
  }

  String get displayState {
    switch (state) {
      case 'pending':
        return 'Pending';
      case 'confirmed':
        return 'Confirmed';
      case 'processing':
        return 'Processing';
      case 'dispatched':
        return 'Dispatched';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        return state[0].toUpperCase() + state.substring(1);
    }
  }
}

class PaymentIntentSummary {
  const PaymentIntentSummary({
    required this.id,
    required this.channel,
    required this.amount,
    required this.state,
    required this.updatedAt,
    this.userName,
    this.userHandle,
  });

  final String id;
  final String channel;
  final String amount;
  final String state;
  final DateTime updatedAt;
  final String? userName;
  final String? userHandle;

  factory PaymentIntentSummary.fromJson(Map<String, dynamic> json) {
    final user = parseJsonMap(json['user']);
    return PaymentIntentSummary(
      id: json['external_id'] as String? ?? json['id'].toString(),
      channel: _capitalizeFirst(json['channel'] as String? ?? 'unknown'),
      amount: '${formatKccCoins(json['amount'])} KCC Coins',
      state: _capitalizeFirst(json['state'] as String? ?? 'pending'),
      updatedAt: DateTime.parse(json['updated_at'] as String? ?? DateTime.now().toIso8601String()),
      userName: user?['name'] as String?,
      userHandle: user?['handle'] as String?,
    );
  }

  static String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}

class AlertEvent {
  const AlertEvent({
    required this.title,
    required this.severity,
    required this.timestamp,
    required this.message,
  });

  final String title;
  final String severity;
  final DateTime timestamp;
  final String message;

  factory AlertEvent.fromJson(Map<String, dynamic> json) {
    return AlertEvent(
      title: json['title'] as String? ?? 'Untitled Alert',
      severity: json['severity'] as String? ?? 'info',
      timestamp: DateTime.parse(json['detected_at'] as String? ?? DateTime.now().toIso8601String()),
      message: json['message'] as String? ?? '',
    );
  }
}

class AuditLogEntry {
  const AuditLogEntry({
    required this.actor,
    required this.action,
    required this.target,
    required this.timestamp,
    required this.status,
  });

  final String actor;
  final String action;
  final String target;
  final DateTime timestamp;
  final String status;

  factory AuditLogEntry.fromJson(Map<String, dynamic> json) {
    return AuditLogEntry(
      actor: json['actor'] as String? ?? 'Unknown',
      action: json['action'] as String? ?? 'Unknown action',
      target: json['target'] as String? ?? 'Unknown target',
      timestamp: DateTime.parse(json['performed_at'] as String? ?? DateTime.now().toIso8601String()),
      status: _capitalizeFirst(json['status'] as String? ?? 'unknown'),
    );
  }

  static String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}

// ============ DASHBOARD VIEW MODELS ============

class AdminUserSummary {
  const AdminUserSummary({
    required this.id,
    required this.name,
    required this.handle,
    required this.balance,
    required this.state,
    this.email,
    this.role = 'user',
    this.isAdmin = false,
  });

  final String id;
  final String name;
  final String handle;
  final String balance;
  final String state;
  final String? email;
  final String role;
  final bool isAdmin;

  String get roleDisplay {
    switch (role) {
      case 'product_owner': return 'Product Owner';
      case 'super_admin': return 'Super Admin';
      case 'finance_admin': return 'Finance Admin';
      case 'ops_admin': return 'Operations Admin';
      case 'customer_support': return 'Customer Support';
      case 'rewards_manager': return 'Rewards Manager';
      case 'compliance_reviewer': return 'Compliance Reviewer';
      case 'technical_admin': return 'Technical Admin';
      case 'auditor': return 'Auditor';
      case 'wallet_admin': return 'Wallet Admin';
      default: return isAdmin ? 'Admin' : 'Standard User';
    }
  }

  factory AdminUserSummary.fromJson(Map<String, dynamic> json) {
    final isAdmin = json['is_admin'] == true || json['is_admin'] == 1 || json['is_admin'] == '1';
    final role = json['role'] as String? ?? (isAdmin ? 'super_admin' : 'user');
    return AdminUserSummary(
      id: json['id'].toString(),
      name: json['display_name'] as String? ?? 'Unknown',
      handle: json['handle'] as String? ?? '@unknown',
      balance: '${formatKccCoins(json['balance'])} KCC Coins',
      state: json['state'] as String? ?? 'unknown',
      email: json['email'] as String?,
      role: role,
      isAdmin: isAdmin,
    );
  }
}

class UserActivityEntry {
  const UserActivityEntry({
    required this.label,
    required this.amount,
    required this.relativeTime,
    required this.credit,
  });

  final String label;
  final String amount;
  final String relativeTime;
  final bool credit;

  factory UserActivityEntry.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String? ?? 'unknown';
    final amount = json['amount'] as String? ?? '0.00';
    final isCredit = json['is_credit'] as bool? ?? false;
    
    return UserActivityEntry(
      label: _formatTransactionType(type, isCredit),
      amount: '${isCredit ? '+' : '-'}${formatKccCoins(amount)} KCC Coins',
      relativeTime: _formatRelativeTime(json['posted_at'] as String? ?? json['created_at'] as String?),
      credit: isCredit,
    );
  }

  static String _formatTransactionType(String type, bool isCredit) {
    switch (type) {
      case 'mint':
        return 'Top-up';
      case 'spend':
      case 'redemption':
        return 'Mall purchase';
      case 'reward':
        return 'Task reward';
      case 'transfer':
        return isCredit ? 'Transfer received' : 'Transfer sent';
      case 'burn':
        return 'Burn';
      case 'adjustment':
        return 'Manual adjustment';
      default:
        if (type.isEmpty || type == 'unknown') return 'Transaction';
        return type
            .split('_')
            .map((w) => w.isEmpty
                ? w
                : '${w[0].toUpperCase()}${w.substring(1)}')
            .join(' ');
    }
  }

  static String _formatRelativeTime(String? timestamp) {
    if (timestamp == null) return 'Unknown';
    try {
      final date = DateTime.parse(timestamp);
      final diff = DateTime.now().difference(date);
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${diff.inDays}d ago';
    } catch (e) {
      return 'Unknown';
    }
  }
}


class CampaignSummary {
  const CampaignSummary({
    required this.id,
    required this.externalId,
    required this.title,
    this.subtitle,
    this.description,
    this.emailSubject,
    this.emailBody,
    required this.type,
    required this.status,
    this.startsAt,
    this.endsAt,
    this.heroImageUrl,
    required this.bannerGradient,
    this.ctaLabel,
    this.ctaRoute,
    this.targeting = const {},
    required this.tasksCount,
    this.tasks = const [],
  });

  final int id;
  final String externalId;
  final String title;
  final String? subtitle;
  final String? description;
  final String? emailSubject;
  final String? emailBody;
  final String type;
  final String status;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String? heroImageUrl;
  final List<String> bannerGradient;
  final String? ctaLabel;
  final String? ctaRoute;
  final Map<String, dynamic> targeting;
  final int tasksCount;
  final List<RewardTaskSummary> tasks;

  factory CampaignSummary.fromJson(Map<String, dynamic> json) {
    final tasks = (json['tasks'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((item) => RewardTaskSummary.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    return CampaignSummary(
      id: json['id'] as int? ?? 0,
      externalId: json['external_id'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled Campaign',
      subtitle: json['subtitle'] as String?,
      description: json['description'] as String?,
      emailSubject: json['email_subject'] as String?,
      emailBody: json['email_body'] as String?,
      type: json['type'] as String? ?? 'seasonal',
      status: _capitalizeFirst(json['status'] as String? ?? 'draft'),
      startsAt: json['starts_at'] != null ? DateTime.tryParse(json['starts_at']) : null,
      endsAt: json['ends_at'] != null ? DateTime.tryParse(json['ends_at']) : null,
      heroImageUrl: json['hero_image_url'] as String?,
      bannerGradient: (json['banner_gradient'] as List<dynamic>? ?? ['#2563EB', '#14B8A6'])
          .map((value) => value.toString())
          .toList(),
      ctaLabel: json['cta_label'] as String?,
      ctaRoute: json['cta_route'] as String?,
      targeting: parseJsonMap(json['targeting']) ?? const {},
      tasksCount: json['tasks_count'] as int? ?? tasks.length,
      tasks: tasks,
    );
  }

  static String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}
