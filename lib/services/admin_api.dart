import 'dart:async';
import 'package:flutter/foundation.dart';

import '../config/api_config.dart';
import '../data/mock_admin_data.dart';
import 'admin_auth_service.dart';
import 'admin_models.dart';
import 'api_client.dart';

export 'admin_models.dart';

// API Service
class AdminApi {
  AdminApi._();

  static final instance = AdminApi._();

  final AdminAuthService _authService = AdminAuthService();

  ApiClient get _client {
    final token = _authService.currentSession?.token;
    if (token == null) {
      throw ApiException(
        'Not authenticated. Please login again.',
        statusCode: 401,
      );
    }
    return ApiClient(
      baseUrl: ApiConfig.baseUrl,
      token: token,
      onAuthFailure: () async {
        debugPrint('[AdminApi] Auth failure callback triggered');
        await _authService.handleAuthFailure();
      },
    );
  }

  /// Handle API errors - check for auth failures and trigger logout if needed
  Future<void> _handleError(Object error) async {
    if (error is ApiException && error.isAuthError) {
      debugPrint('[AdminApi] Auth error detected - forcing logout');
      await _authService.handleAuthFailure();
    }
  }

  Future<List<AdminUserSummary>> fetchUsers({String? search, bool? isAdmin}) async {
    try {
      final queryParams = <String, String>{};
      if (search != null && search.trim().isNotEmpty) {
        queryParams['search'] = search.trim();
      }
      if (isAdmin != null) {
        queryParams['is_admin'] = isAdmin.toString();
      }
      final response = await _client.get(
        '/wallets',
        queryParams: queryParams.isNotEmpty ? queryParams : null,
      );
      final raw = response['data'];
      List<dynamic> data;
      if (raw is Map && raw['data'] is List) {
        data = raw['data'] as List<dynamic>;
      } else if (raw is List) {
        data = raw;
      } else {
        data = [];
      }
      return data.map<AdminUserSummary>((item) {
        if (item is Map) {
          return AdminUserSummary.fromJson(Map<String, dynamic>.from(item));
        }
        return AdminUserSummary.fromJson({});
      }).toList();
    } catch (e) {
      debugPrint('[AdminApi] fetchUsers error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<AdminUserSummary> createAdminUser(Map<String, dynamic> data) async {
    try {
      final response = await _client.post('/admin/users', body: data);
      final raw = response['data'] ?? response;
      return AdminUserSummary.fromJson(Map<String, dynamic>.from(raw as Map));
    } catch (e) {
      debugPrint('[AdminApi] createAdminUser error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<void> revokeAdminUser(String userId) async {
    try {
      await _client.post('/admin/users/$userId/revoke');
    } catch (e) {
      debugPrint('[AdminApi] revokeAdminUser error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<void> deleteAdminUser(String userId) async {
    try {
      await _client.delete('/admin/users/$userId/admin');
    } catch (e) {
      debugPrint('[AdminApi] deleteAdminUser error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<AdminUserDetail> fetchUserDetail(String userId) async {
    try {
      // Fetch user details
      final userResponse = await _client.get('/wallets/$userId');
      final userData = userResponse['data'] as Map<String, dynamic>;

      // Fetch recent transactions for this user
      final txResponse = await _client.get(
        '/ledger/transactions',
        queryParams: {'wallet_id': userId, 'limit': '5'},
      );
      final txData = txResponse['data'] as List<dynamic>;
      final recentActivity = txData
          .map(
            (item) => UserActivityEntry.fromJson(item as Map<String, dynamic>),
          )
          .toList();

      return AdminUserDetail.fromJson(userData, recentActivity);
    } catch (e) {
      debugPrint('[AdminApi] fetchUserDetail error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<void> updateUser(String userId, Map<String, dynamic> data) async {
    try {
      await _client.put('/wallets/$userId', body: data);
    } catch (e) {
      debugPrint('[AdminApi] updateUser error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  /// Change current admin password requiring old password.
  Future<void> changePassword(String oldPassword, String newPassword) async {
    try {
      await _client.post(
        '/admin/change-password',
        body: {
          'current_password': oldPassword,
          'new_password': newPassword,
        },
      );
    } catch (e) {
      debugPrint('[AdminApi] changePassword error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  /// Reset a user's password (admin override).
  /// This updates both the legacy wallet password AND KCC ID credential.
  Future<void> resetUserPassword(String userId, String newPassword) async {
    try {
      await _client.post(
        '/wallets/$userId/reset-password',
        body: {'password': newPassword},
      );
    } catch (e) {
      debugPrint('[AdminApi] resetUserPassword error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<void> assignUserRole(String userId, String role, {bool? isAdmin}) async {
    try {
      await _client.post(
        '/wallets/$userId/role',
        body: {
          'role': role,
          if (isAdmin != null) 'is_admin': isAdmin,
        },
      );
    } catch (e) {
      debugPrint('[AdminApi] assignUserRole error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<List<AdminTransactionSummary>> fetchTransactions({
    String? search,
    String? type,
    String? status,
    String? fromDate,
    String? toDate,
    String? userIdEmail,
    double? minAmount,
    double? maxAmount,
  }) async {
    try {
      final queryParams = <String, String>{};
      if (search != null && search.trim().isNotEmpty) {
        queryParams['search'] = search.trim();
      }
      if (type != null && type != 'all') {
        queryParams['type'] = type;
      }
      if (status != null && status != 'all') {
        queryParams['status'] = status;
      }
      if (fromDate != null && fromDate.isNotEmpty) {
        queryParams['from_date'] = fromDate;
      }
      if (toDate != null && toDate.isNotEmpty) {
        queryParams['to_date'] = toDate;
      }
      if (userIdEmail != null && userIdEmail.trim().isNotEmpty) {
        queryParams['user_id_email'] = userIdEmail.trim();
      }
      if (minAmount != null) {
        queryParams['min_amount'] = minAmount.toString();
      }
      if (maxAmount != null) {
        queryParams['max_amount'] = maxAmount.toString();
      }

      final response = await _client.get(
        '/ledger/transactions',
        queryParams: queryParams.isNotEmpty ? queryParams : null,
      );
      final rawData = response['data'];
      if (rawData == null) return <AdminTransactionSummary>[];

      // Handle paginated response
      List<dynamic> data;
      if (rawData is Map && rawData['data'] != null) {
        data = rawData['data'] as List<dynamic>;
      } else if (rawData is List) {
        data = rawData;
      } else {
        return <AdminTransactionSummary>[];
      }

      return data.map<AdminTransactionSummary>((item) {
        if (item is Map) {
          return AdminTransactionSummary.fromJson(
            Map<String, dynamic>.from(item),
          );
        }
        return AdminTransactionSummary.fromJson({});
      }).toList();
    } catch (e) {
      debugPrint('[AdminApi] fetchTransactions error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<List<RewardTaskSummary>> fetchRewardTasks() async {
    try {
      final response = await _client.get('/rewards/tasks');
      final data = response['data'] as List<dynamic>;
      return data.map<RewardTaskSummary>((item) {
        if (item is Map) {
          return RewardTaskSummary.fromJson(Map<String, dynamic>.from(item));
        }
        // Fallback for unexpected data structure
        throw const FormatException('Invalid reward task data');
      }).toList();
    } catch (e) {
      debugPrint('[AdminApi] fetchRewardTasks error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<RewardTaskSummary> createTask({
    required String title,
    required String taskType,
    String? description,
    String? icon,
    required double rewardAmount,
    int maxClaimsPerUser = 1,
    int? totalBudget,
    String status = 'draft',
    Map<String, dynamic>? criteria,
    DateTime? startsAt,
    DateTime? endsAt,
    bool hideAfterClaim = false,
  }) async {
    try {
      final body = <String, dynamic>{
        'title': title,
        'task_type': taskType,
        'reward_amount': rewardAmount,
        'max_claims_per_user': maxClaimsPerUser,
        'status': status,
        'hide_after_claim': hideAfterClaim,
      };
      if (description != null) body['description'] = description;
      if (icon != null) body['icon'] = icon;
      if (totalBudget != null) body['total_budget'] = totalBudget;
      if (criteria != null) body['criteria'] = criteria;
      if (startsAt != null) body['starts_at'] = startsAt.toIso8601String();
      if (endsAt != null) body['ends_at'] = endsAt.toIso8601String();

      final response = await _client.post('/rewards/tasks', body: body);
      return RewardTaskSummary.fromJson(
        response['data'] as Map<String, dynamic>,
      );
    } catch (e) {
      debugPrint('[AdminApi] createTask error: $e');
      rethrow;
    }
  }

  Future<RewardTaskSummary> updateTask(
    int taskId,
    Map<String, dynamic> updates,
  ) async {
    try {
      final response = await _client.put(
        '/rewards/tasks/$taskId',
        body: updates,
      );
      return RewardTaskSummary.fromJson(
        response['data'] as Map<String, dynamic>,
      );
    } catch (e) {
      debugPrint('[AdminApi] updateTask error: $e');
      rethrow;
    }
  }

  Future<void> deleteTask(int taskId) async {
    try {
      await _client.delete('/rewards/tasks/$taskId');
    } catch (e) {
      debugPrint('[AdminApi] deleteTask error: $e');
      rethrow;
    }
  }

  /// Fetch all completions/claims for a specific task
  Future<List<TaskCompletionEntry>> fetchTaskCompletions(int taskId) async {
    try {
      final response = await _client.get('/rewards/tasks/$taskId/completions');
      final data = response['data'] as List<dynamic>? ?? [];
      return data.map<TaskCompletionEntry>((item) {
        return TaskCompletionEntry.fromJson(Map<String, dynamic>.from(item));
      }).toList();
    } catch (e) {
      debugPrint('[AdminApi] fetchTaskCompletions error: $e');
      return [];
    }
  }

  Future<List<CampaignSummary>> fetchCampaigns({
    String? search,
    String? status,
    String? type,
  }) async {
    try {
      final queryParams = <String, String>{};
      if (search != null && search.trim().isNotEmpty)
        queryParams['search'] = search.trim();
      if (status != null && status != 'all') queryParams['status'] = status;
      if (type != null && type != 'all') queryParams['type'] = type;
      final response = await _client.get(
        '/rewards/campaigns',
        queryParams: queryParams.isNotEmpty ? queryParams : null,
      );
      final raw = response['data'];
      final data = raw is Map && raw['data'] is List
          ? raw['data'] as List<dynamic>
          : raw as List<dynamic>;
      return data
          .map(
            (item) => CampaignSummary.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList();
    } catch (e) {
      debugPrint('[AdminApi] fetchCampaigns error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<CampaignSummary> createCampaign(Map<String, dynamic> body) async {
    final response = await _client.post('/rewards/campaigns', body: body);
    return CampaignSummary.fromJson(
      Map<String, dynamic>.from(response['data'] as Map),
    );
  }

  Future<CampaignSummary> updateCampaign(
    int campaignId,
    Map<String, dynamic> body,
  ) async {
    final response = await _client.put(
      '/rewards/campaigns/$campaignId',
      body: body,
    );
    return CampaignSummary.fromJson(
      Map<String, dynamic>.from(response['data'] as Map),
    );
  }

  Future<void> deleteCampaign(int campaignId) async {
    await _client.delete('/rewards/campaigns/$campaignId');
  }

  Future<CampaignSummary> attachTaskToCampaign(
    int campaignId,
    int taskId,
  ) async {
    final response = await _client.post(
      '/rewards/campaigns/$campaignId/tasks/$taskId',
      body: {},
    );
    return CampaignSummary.fromJson(
      Map<String, dynamic>.from(response['data'] as Map),
    );
  }

  Future<CampaignSummary> detachTaskFromCampaign(
    int campaignId,
    int taskId,
  ) async {
    await _client.delete('/rewards/campaigns/$campaignId/tasks/$taskId');
    final response = await _client.get('/rewards/campaigns/$campaignId');
    return CampaignSummary.fromJson(
      Map<String, dynamic>.from(response['data'] as Map),
    );
  }

  Future<Map<String, dynamic>> previewCampaignAudience(int campaignId) async {
    final response = await _client.get(
      '/rewards/campaigns/$campaignId/audience-preview',
    );
    return Map<String, dynamic>.from(response['data'] as Map);
  }

  Future<Map<String, dynamic>> notifyCampaignAudience(
    int campaignId,
    List<String> channels,
  ) async {
    final response = await _client.post(
      '/rewards/campaigns/$campaignId/notify',
      body: {'channels': channels},
    );
    return Map<String, dynamic>.from(response['data'] as Map);
  }

  // Achievement Management
  Future<List<AchievementSummary>> fetchAchievements({
    String? category,
    String? status,
  }) async {
    try {
      String url = '/rewards/achievements';
      final params = <String>[];
      if (category != null && category != 'all')
        params.add('category=$category');
      if (status != null && status != 'all') params.add('status=$status');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      final response = await _client.get(url);
      final data = response['data'] as List<dynamic>;
      return data
          .map(
            (item) => AchievementSummary.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    } catch (e) {
      debugPrint('[AdminApi] fetchAchievements error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> fetchAchievementStats() async {
    try {
      final response = await _client.get('/rewards/achievements/stats');
      return response['data'] as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[AdminApi] fetchAchievementStats error: $e');
      return {'total': 0, 'active': 0, 'paused': 0};
    }
  }

  Future<AchievementSummary> createAchievement(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _client.post('/rewards/achievements', body: data);
      return AchievementSummary.fromJson(
        response['data'] as Map<String, dynamic>,
      );
    } catch (e) {
      debugPrint('[AdminApi] createAchievement error: $e');
      rethrow;
    }
  }

  Future<AchievementSummary> updateAchievement(
    int id,
    Map<String, dynamic> updates,
  ) async {
    try {
      final response = await _client.put(
        '/rewards/achievements/$id',
        body: updates,
      );
      return AchievementSummary.fromJson(
        response['data'] as Map<String, dynamic>,
      );
    } catch (e) {
      debugPrint('[AdminApi] updateAchievement error: $e');
      rethrow;
    }
  }

  Future<void> deleteAchievement(int id) async {
    try {
      await _client.delete('/rewards/achievements/$id');
    } catch (e) {
      debugPrint('[AdminApi] deleteAchievement error: $e');
      rethrow;
    }
  }

  Future<AchievementSummary> toggleAchievementStatus(int id) async {
    try {
      final response = await _client.post(
        '/rewards/achievements/$id/toggle',
        body: {},
      );
      return AchievementSummary.fromJson(
        response['data'] as Map<String, dynamic>,
      );
    } catch (e) {
      debugPrint('[AdminApi] toggleAchievementStatus error: $e');
      rethrow;
    }
  }

  Future<List<MallProduct>> fetchMallProducts() async {
    try {
      final response = await _client.get('/mall/products');
      final data = response['data'] as List<dynamic>;
      return data
          .map((item) => MallProduct.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[AdminApi] fetchMallProducts error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> fetchMallMetrics() async {
    try {
      final response = await _client.get('/kmall/metrics');
      return response['data'] as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[AdminApi] fetchMallMetrics error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<List<MallOrder>> fetchMallOrders() async {
    try {
      final response = await _client.get('/kmall/orders');
      // Handle paginated response
      List<dynamic> data;
      if (response['data'] is Map && response['data']['data'] != null) {
        data = response['data']['data'] as List<dynamic>;
      } else if (response['data'] is List) {
        data = response['data'] as List<dynamic>;
      } else {
        data = [];
      }
      return data
          .map((item) => MallOrder.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[AdminApi] fetchMallOrders error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<void> updateProduct(
    int productId,
    Map<String, dynamic> updates,
  ) async {
    try {
      await _client.put('/mall/products/$productId', body: updates);
    } catch (e) {
      debugPrint('[AdminApi] updateProduct error: $e');
      rethrow;
    }
  }

  Future<void> deleteProduct(int productId) async {
    try {
      await _client.delete('/mall/products/$productId');
    } catch (e) {
      debugPrint('[AdminApi] deleteProduct error: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getOrderDetails(int orderId) async {
    try {
      final response = await _client.get('/mall/orders/$orderId');
      return response['data'] as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[AdminApi] getOrderDetails error: $e');
      rethrow;
    }
  }

  Future<void> confirmOrder(int orderId) async {
    try {
      await _client.post('/mall/orders/$orderId/confirm');
    } catch (e) {
      debugPrint('[AdminApi] confirmOrder error: $e');
      rethrow;
    }
  }

  Future<void> dispatchOrder(int orderId, {String? trackingNumber}) async {
    try {
      await _client.post(
        '/mall/orders/$orderId/dispatch',
        body: {if (trackingNumber != null) 'tracking_number': trackingNumber},
      );
    } catch (e) {
      debugPrint('[AdminApi] dispatchOrder error: $e');
      rethrow;
    }
  }

  Future<void> processOrder(int orderId) async {
    try {
      await _client.post('/mall/orders/$orderId/process');
    } catch (e) {
      debugPrint('[AdminApi] processOrder error: $e');
      rethrow;
    }
  }

  Future<void> deliverOrder(int orderId) async {
    try {
      await _client.post('/mall/orders/$orderId/deliver');
    } catch (e) {
      debugPrint('[AdminApi] deliverOrder error: $e');
      rethrow;
    }
  }

  Future<void> cancelOrder(int orderId, {String? reason}) async {
    try {
      await _client.post(
        '/mall/orders/$orderId/cancel',
        body: {if (reason != null) 'reason': reason},
      );
    } catch (e) {
      debugPrint('[AdminApi] cancelOrder error: $e');
      rethrow;
    }
  }

  Future<List<PaymentIntentSummary>> fetchPaymentIntents() async {
    try {
      final response = await _client.get('/payments/intents');
      final data = response['data'] as List<dynamic>;
      return data
          .map(
            (item) =>
                PaymentIntentSummary.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    } catch (e) {
      debugPrint('[AdminApi] fetchPaymentIntents error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<void> cancelPaymentIntent(String intentId) async {
    try {
      await _client.delete('/payments/intents/$intentId');
    } catch (e) {
      debugPrint('[AdminApi] cancelPaymentIntent error: $e');
      rethrow;
    }
  }

  /// Process a refund for a payment
  Future<Map<String, dynamic>> processRefund({
    required String paymentIntentId,
    required double amount,
    required String reason,
  }) async {
    try {
      final response = await _client.post(
        '/payments/refunds',
        body: {
          'payment_intent_id': paymentIntentId,
          'amount': amount,
          'reason': reason,
        },
      );
      return response;
    } catch (e) {
      debugPrint('[AdminApi] processRefund error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<List<AlertEvent>> fetchAlertEvents() async {
    try {
      final response = await _client.get('/alerts');
      final data = response['data'] as List<dynamic>;
      return data
          .map((item) => AlertEvent.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[AdminApi] fetchAlertEvents error: $e');
      rethrow;
    }
  }

  Future<List<AuditLogEntry>> fetchAuditLogs() async {
    try {
      final response = await _client.get('/audit-logs');
      final data = response['data'] as List<dynamic>;
      return data
          .map((item) => AuditLogEntry.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[AdminApi] fetchAuditLogs error: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> fetchDashboardAnalytics() async {
    try {
      final response = await _client.get('/analytics/overview');
      final data = response['data'] as Map<String, dynamic>;

      // Safely extract values from API response (PHP json_encode an empty assoc array becomes a list [])
      final walletsData = data['wallets'] is Map
          ? data['wallets'] as Map<String, dynamic>
          : <String, dynamic>{};
      final transactionsData = data['transactions'] is Map
          ? data['transactions'] as Map<String, dynamic>
          : <String, dynamic>{};
      final paymentsData = data['payments'] is Map
          ? data['payments'] as Map<String, dynamic>
          : <String, dynamic>{};
      final systemData = data['system'] is Map
          ? data['system'] as Map<String, dynamic>
          : <String, dynamic>{};

      final totalSupply =
          (systemData['total_supply_kcoin'] as num?)?.toDouble() ?? 0.0;
      final totalTransactions = transactionsData['this_period'] as int? ?? 0;
      final totalVolume =
          (transactionsData['volume_kcoin'] as num?)?.toDouble() ?? 0.0;
      final activeWallets = walletsData['active'] as int? ?? 0;
      final pendingIntents = paymentsData['pending'] as int? ?? 0;

      // Build metrics
      final metrics = <AdminMetric>[
        AdminMetric(
          label: 'Circulating Supply',
          value: '${(totalSupply / 1000).toStringAsFixed(1)}K KCC Coins',
        ),
        AdminMetric(
          label: 'Total Transactions',
          value: totalTransactions.toString(),
        ),
        AdminMetric(
          label: 'Total Volume',
          value: '${(totalVolume / 1000).toStringAsFixed(1)}K KCC Coins',
        ),
        AdminMetric(
          label: 'Pending Payments',
          value: pendingIntents.toString(),
        ),
      ];

      // Build operational stats
      final operationalStats = <OperationalStat>[
        OperationalStat(
          label: 'Total supply',
          dailyValue: '${totalSupply.toStringAsFixed(2)} KCC Coins',
          weeklyValue: 'N/A',
        ),
        OperationalStat(
          label: 'Active wallets',
          dailyValue: activeWallets.toString(),
          weeklyValue: (walletsData['total'] as int? ?? 0).toString(),
        ),
        OperationalStat(
          label: 'Transaction volume',
          dailyValue: '${totalVolume.toStringAsFixed(2)} KCC Coins',
          weeklyValue: 'N/A',
        ),
        OperationalStat(
          label: 'Payment success rate',
          dailyValue:
              '${(paymentsData['success_rate'] as num? ?? 0).toStringAsFixed(1)}%',
          weeklyValue: 'N/A',
        ),
      ];

      // Fetch recent transactions for recent events
      final txResponse = await _client.get(
        '/ledger/transactions',
        queryParams: {'limit': '5'},
      );
      final txData = txResponse['data'] as List<dynamic>;

      final recentEvents = txData.map((item) {
        final json = item as Map<String, dynamic>;
        final type = json['type'] as String? ?? 'unknown';
        final amount = json['amount'] as String? ?? '0';
        final metadata = json['metadata'] is Map
            ? Map<String, dynamic>.from(json['metadata'] as Map)
            : null;
        final description = metadata?['description']?.toString();
        final reference = json['reference']?.toString() ??
            metadata?['reference']?.toString();
        final channel = _resolveChannel(
          json['channel'] as String?,
          type: type,
          description: description,
          reference: reference,
          metadata: metadata,
        );
        final postedAt = json['posted_at']?.toString() ??
            json['created_at']?.toString();
        DateTime? timestamp;
        if (postedAt != null) {
          timestamp = DateTime.tryParse(postedAt);
        }
        final timeLabel = _formatEventTime(timestamp);

        return RecentLedgerEvent(
          title: _formatTransactionType(
            type,
            channel: channel,
            description: description,
            reference: reference,
          ),
          subtitle: '$channel · $timeLabel',
          amount: '${formatKccCoins(amount)} KCC Coins',
          type: type,
          timestamp: timestamp,
        );
      }).toList();

      return {
        'metrics': metrics,
        'operationalStats': operationalStats,
        'recentEvents': recentEvents,
      };
    } catch (e) {
      debugPrint('[AdminApi] fetchDashboardAnalytics error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  static String _formatTransactionType(
    String type, {
    String? channel,
    String? description,
    String? reference,
  }) {
    final ch = (channel ?? '').toLowerCase();
    final desc = (description ?? '').toLowerCase();
    final ref = reference ?? '';
    final isTopUp = ch == 'stripe' ||
        ch == 'duitnow' ||
        desc.contains('top-up') ||
        desc.contains('topup') ||
        desc.contains('stripe') ||
        ref.startsWith('cs_') ||
        ref.startsWith('pi_');

    switch (type) {
      case 'mint':
        if (isTopUp) return 'Top-up';
        return 'Mint Transaction';
      case 'spend':
      case 'redemption':
        return 'Mall Purchase';
      case 'reward':
        return 'Reward Payout';
      case 'transfer':
        return 'Wallet Transfer';
      case 'burn':
        return 'Burn';
      case 'adjustment':
        return 'Manual Adjustment';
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

  static String _resolveChannel(
    String? raw, {
    required String type,
    String? description,
    String? reference,
    Map<String, dynamic>? metadata,
  }) {
    final fromMeta = metadata?['channel']?.toString();
    final value = (raw != null && raw.isNotEmpty && raw.toLowerCase() != 'unknown')
        ? raw
        : (fromMeta != null && fromMeta.isNotEmpty ? fromMeta : null);

    if (value != null && value.isNotEmpty) {
      return _capitalizeChannel(value);
    }

    final desc = (description ?? '').toLowerCase();
    final ref = reference ?? '';
    if (desc.contains('stripe') ||
        ref.startsWith('cs_') ||
        ref.startsWith('pi_') ||
        desc.contains('top-up') ||
        desc.contains('topup')) {
      return 'Stripe';
    }
    if (desc.contains('duitnow')) return 'DuitNow';

    switch (type) {
      case 'mint':
        return 'System';
      case 'reward':
        return 'Rewards';
      case 'transfer':
        return 'P2P';
      case 'spend':
      case 'redemption':
        return 'Mall';
      default:
        return type.isNotEmpty && type != 'unknown'
            ? _capitalizeChannel(type)
            : 'System';
    }
  }

  static String _capitalizeChannel(String value) {
    if (value.isEmpty) return value;
    final lower = value.toLowerCase();
    if (lower == 'stripe') return 'Stripe';
    if (lower == 'duitnow') return 'DuitNow';
    if (lower == 'p2p') return 'P2P';
    return '${value[0].toUpperCase()}${value.substring(1)}';
  }

  static String _formatEventTime(DateTime? timestamp) {
    if (timestamp == null) return '—';
    final local = timestamp.toLocal();
    final now = DateTime.now();
    final diff = now.difference(local);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '${local.day} ${months[local.month - 1]} ${local.year}, $h:$m';
  }

  // Treasury Statistics
  Future<Map<String, dynamic>> fetchTreasurySupply() async {
    try {
      final response = await _client.get('/treasury/supply');
      return response['data'] as Map<String, dynamic>? ?? {};
    } catch (e) {
      debugPrint('[AdminApi] fetchTreasurySupply error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> fetchTreasuryEconomics() async {
    try {
      final response = await _client.get('/treasury/economics');
      return response['data'] as Map<String, dynamic>? ?? {};
    } catch (e) {
      debugPrint('[AdminApi] fetchTreasuryEconomics error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> fetchInflationReport({int days = 30}) async {
    try {
      final response = await _client.get(
        '/treasury/inflation',
        queryParams: {'days': days.toString()},
      );
      return response['data'] as Map<String, dynamic>? ?? {};
    } catch (e) {
      debugPrint('[AdminApi] fetchInflationReport error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<void> recalculateTreasury() async {
    try {
      await _client.post('/treasury/recalculate');
    } catch (e) {
      debugPrint('[AdminApi] recalculateTreasury error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  // Treasury Operations
  Future<Map<String, dynamic>> mintCoins({
    required int walletId,
    required double amount,
    String? reference,
  }) async {
    try {
      final response = await _client.post(
        '/treasury/mint',
        body: {
          'wallet_id': walletId,
          'amount': amount,
          if (reference != null) 'reference': reference,
        },
      );
      return response;
    } catch (e) {
      debugPrint('[AdminApi] mintCoins error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> burnCoins({
    required int walletId,
    required double amount,
    String? reference,
  }) async {
    try {
      final response = await _client.post(
        '/treasury/burn',
        body: {
          'wallet_id': walletId,
          'amount': amount,
          if (reference != null) 'reference': reference,
        },
      );
      return response;
    } catch (e) {
      debugPrint('[AdminApi] burnCoins error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> issueManualReward({
    required String handle,
    required double amount,
    String? reason,
  }) async {
    try {
      final response = await _client.post(
        '/treasury/reward',
        body: {
          'handle': handle,
          'amount': amount,
          if (reason != null) 'reason': reason,
        },
      );
      return response;
    } catch (e) {
      debugPrint('[AdminApi] issueManualReward error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  /// Create a manual transaction (reward/debit)
  Future<Map<String, dynamic>> createManualTransaction({
    required String walletIdentifier,
    required double amount,
    required String type,
    required String reference,
  }) async {
    try {
      // If type is 'reward', use treasury mint endpoint
      // If type is 'debit', this would need a different backend endpoint
      if (type == 'reward') {
        // Try to resolve handle or use as wallet ID
        final response = await _client.post(
          '/treasury/reward',
          body: {
            'handle': walletIdentifier.startsWith('@')
                ? walletIdentifier.substring(1)
                : walletIdentifier,
            'amount': amount,
            'reason': reference,
          },
        );
        return response;
      } else {
        // For debit, we'd need a burn endpoint or adjustment
        final response = await _client.post(
          '/treasury/adjustment',
          body: {
            'wallet_identifier': walletIdentifier,
            'amount': -amount, // Negative for debit
            'reference': reference,
            'type': type,
          },
        );
        return response;
      }
    } catch (e) {
      debugPrint('[AdminApi] createManualTransaction error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  /// Reverse a transaction (creates an offsetting entry)
  Future<Map<String, dynamic>> reverseTransaction(
    String transactionId, {
    required String reason,
  }) async {
    try {
      final response = await _client.post(
        '/ledger/transactions/$transactionId/reverse',
        body: {'reason': reason},
      );
      return response;
    } catch (e) {
      debugPrint('[AdminApi] reverseTransaction error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  /// Clone a reward task
  Future<RewardTaskSummary> cloneTask(int taskId, {String? newTitle}) async {
    try {
      final response = await _client.post(
        '/rewards/tasks/$taskId/clone',
        body: {if (newTitle != null) 'title': newTitle},
      );
      return RewardTaskSummary.fromJson(
        response['data'] as Map<String, dynamic>,
      );
    } catch (e) {
      debugPrint('[AdminApi] cloneTask error: $e');
      rethrow;
    }
  }

  /// Fetch task submissions for admin review
  Future<List<Map<String, dynamic>>> fetchTaskSubmissions({
    String? status,
    int? taskId,
  }) async {
    try {
      final queryParams = <String, String>{};
      if (status != null && status != 'all') queryParams['status'] = status;
      if (taskId != null) queryParams['task_id'] = taskId.toString();

      final response = await _client.get(
        '/admin/task-submissions',
        queryParams: queryParams,
      );

      // Handle paginated response - 'data' contains the paginator which has 'data' array
      final dataWrapper = response['data'];
      List<dynamic> data;
      if (dataWrapper is Map && dataWrapper.containsKey('data')) {
        data = dataWrapper['data'] as List<dynamic>;
      } else if (dataWrapper is List) {
        data = dataWrapper;
      } else {
        data = [];
      }
      return data.map((item) => item as Map<String, dynamic>).toList();
    } catch (e) {
      debugPrint('[AdminApi] fetchTaskSubmissions error: $e');
      return [];
    }
  }

  /// Get task submission statistics
  Future<Map<String, dynamic>> getTaskSubmissionStats() async {
    try {
      final response = await _client.get('/admin/task-submissions/stats');
      return response['data'] as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[AdminApi] getTaskSubmissionStats error: $e');
      return {'pending': 0, 'approved': 0, 'rejected': 0, 'total': 0};
    }
  }

  Future<List<Map<String, dynamic>>> fetchSupportSubmissions({
    String? status,
    String? type,
  }) async {
    try {
      final queryParams = <String, String>{};
      if (status != null && status != 'all') queryParams['status'] = status;
      if (type != null && type != 'all') queryParams['type'] = type;

      final response = await _client.get(
        '/admin/support-submissions',
        queryParams: queryParams,
      );
      final dataWrapper = response['data'];
      List<dynamic> data;
      if (dataWrapper is Map && dataWrapper.containsKey('data')) {
        data = dataWrapper['data'] as List<dynamic>;
      } else if (dataWrapper is List) {
        data = dataWrapper;
      } else {
        data = [];
      }
      return data.map((item) => item as Map<String, dynamic>).toList();
    } catch (e) {
      debugPrint('[AdminApi] fetchSupportSubmissions error: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> getSupportSubmissionStats() async {
    try {
      final response = await _client.get('/admin/support-submissions/stats');
      return response['data'] as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[AdminApi] getSupportSubmissionStats error: $e');
      return {'new': 0, 'reviewing': 0, 'resolved': 0, 'today': 0, 'total': 0};
    }
  }

  Future<Map<String, dynamic>> updateSupportSubmissionStatus(
    int id,
    String status,
  ) async {
    try {
      final response = await _client.post(
        '/admin/support-submissions/$id/status',
        body: {'status': status},
      );
      return response['data'] as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[AdminApi] updateSupportSubmissionStatus error: $e');
      rethrow;
    }
  }

  Future<void> deleteSupportSubmission(int id) async {
    try {
      await _client.delete('/admin/support-submissions/$id');
    } catch (e) {
      debugPrint('[AdminApi] deleteSupportSubmission error: $e');
      rethrow;
    }
  }

  /// Approve a task submission
  Future<Map<String, dynamic>> approveTaskSubmission(
    int id, {
    String? notes,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (notes != null) body['notes'] = notes;

      final response = await _client.post(
        '/admin/task-submissions/$id/approve',
        body: body,
      );
      return response['data'] as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[AdminApi] approveTaskSubmission error: $e');
      rethrow;
    }
  }

  /// Reject a task submission
  Future<Map<String, dynamic>> rejectTaskSubmission(
    int id, {
    required String reason,
  }) async {
    try {
      final response = await _client.post(
        '/admin/task-submissions/$id/reject',
        body: {'reason': reason},
      );
      return response['data'] as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[AdminApi] rejectTaskSubmission error: $e');
      rethrow;
    }
  }

  /// Bulk approve task submissions
  Future<Map<String, dynamic>> bulkApproveTaskSubmissions(List<int> ids) async {
    try {
      final response = await _client.post(
        '/admin/task-submissions/bulk-approve',
        body: {'ids': ids},
      );
      return response as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[AdminApi] bulkApproveTaskSubmissions error: $e');
      rethrow;
    }
  }

  // ============== MERCHANT PAYOUT METHODS ==============

  /// Fetch merchant payout requests
  Future<List<Map<String, dynamic>>> fetchMerchantPayouts({
    String? status,
  }) async {
    try {
      final queryParams = <String, String>{};
      if (status != null) queryParams['status'] = status;

      final response = await _client.get(
        '/admin/payouts',
        queryParams: queryParams,
      );
      final data = response['data'] as List? ?? [];
      return data.map((item) => item as Map<String, dynamic>).toList();
    } catch (e) {
      debugPrint('[AdminApi] fetchMerchantPayouts error: $e');
      return [];
    }
  }

  /// Get payout statistics
  Future<Map<String, dynamic>> fetchPayoutStats() async {
    try {
      final response = await _client.get('/admin/payouts/stats');
      return response['data'] as Map<String, dynamic>? ??
          {'pending': 0, 'approved': 0, 'rejected': 0, 'total_amount': 0};
    } catch (e) {
      debugPrint('[AdminApi] fetchPayoutStats error: $e');
      return {'pending': 0, 'approved': 0, 'rejected': 0, 'total_amount': 0};
    }
  }

  /// Approve a payout request
  Future<Map<String, dynamic>> approvePayout(int payoutId) async {
    try {
      final response = await _client.post('/admin/payouts/$payoutId/approve');
      return response['data'] as Map<String, dynamic>? ?? {};
    } catch (e) {
      debugPrint('[AdminApi] approvePayout error: $e');
      rethrow;
    }
  }

  /// Reject a payout request
  Future<Map<String, dynamic>> rejectPayout(
    int payoutId, {
    String? reason,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (reason != null) body['reason'] = reason;

      final response = await _client.post(
        '/admin/payouts/$payoutId/reject',
        body: body,
      );
      return response['data'] as Map<String, dynamic>? ?? {};
    } catch (e) {
      debugPrint('[AdminApi] rejectPayout error: $e');
      rethrow;
    }
  }

  /// Get merchant payment details
  Future<Map<String, dynamic>> getMerchantPaymentDetails(int merchantId) async {
    try {
      final response = await _client.get(
        '/admin/merchants/$merchantId/payment-details',
      );
      return response['data'] as Map<String, dynamic>? ?? {};
    } catch (e) {
      debugPrint('[AdminApi] getMerchantPaymentDetails error: $e');
      return {};
    }
  }

  // =============================================================================
  // APP SETTINGS
  // =============================================================================

  /// Get all app settings grouped by category
  Future<Map<String, dynamic>> fetchAppSettings() async {
    try {
      final response = await _client.get('/admin/settings');
      final rawData = response['data'];
      if (rawData == null) return {};
      if (rawData is Map) {
        // Deep convert the nested structure
        // Backend returns: { "legal": [...], "contact": [...], ... }
        final result = <String, dynamic>{};
        for (final entry in rawData.entries) {
          final key = entry.key.toString();
          final value = entry.value;
          if (value is List) {
            // Convert each item in the list to Map<String, dynamic>
            result[key] = value.map((item) {
              if (item is Map) {
                return Map<String, dynamic>.from(item);
              }
              return item;
            }).toList();
          } else {
            result[key] = value;
          }
        }
        return result;
      }
      return {};
    } catch (e) {
      debugPrint('[AdminApi] fetchAppSettings error: $e');
      rethrow;
    }
  }

  /// Update a single app setting
  Future<void> updateAppSetting(String key, String value) async {
    try {
      await _client.put('/admin/settings/$key', body: {'value': value});
    } catch (e) {
      debugPrint('[AdminApi] updateAppSetting error: $e');
      rethrow;
    }
  }

  /// Bulk update multiple settings
  Future<void> bulkUpdateSettings(List<Map<String, String>> settings) async {
    try {
      await _client.post('/admin/settings/bulk', body: {'settings': settings});
    } catch (e) {
      debugPrint('[AdminApi] bulkUpdateSettings error: $e');
      rethrow;
    }
  }

  // ============ Account Management (B10.9, B11) ============

  /// Cancel a pending invitation by wallet/user ID
  Future<void> cancelUserInvitation(String userId) async {
    try {
      await _client.delete('/admin/users/$userId/cancel-invitation');
    } catch (e) {
      debugPrint('[AdminApi] cancelUserInvitation error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  /// Delete a user account
  Future<void> deleteUserAccount(
    String userId, {
    bool hardDelete = false,
    String? reason,
  }) async {
    try {
      await _client.delete(
        '/admin/users/$userId',
        body: {
          'hard_delete': hardDelete,
          if (reason != null && reason.trim().isNotEmpty)
            'reason': reason.trim(),
        },
      );
    } catch (e) {
      debugPrint('[AdminApi] deleteUserAccount error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  // Note: deleteMerchant already exists at line 1574, using that instead

  /// Invite a new user
  Future<Map<String, dynamic>> inviteUser({
    required String email,
    String? displayName,
  }) async {
    try {
      final response = await _client.post(
        '/admin/users/invite',
        body: {
          'email': email,
          if (displayName != null) 'display_name': displayName,
        },
      );
      return response['data'] as Map<String, dynamic>? ?? {};
    } catch (e) {
      debugPrint('[AdminApi] inviteUser error: $e');
      await _handleError(e);
      rethrow;
    }
  }

  /// List pending invitations
  Future<List<Map<String, dynamic>>> listInvitations({String? type}) async {
    try {
      final queryParams = <String, String>{};
      if (type != null) queryParams['type'] = type;

      final response = await _client.get(
        '/admin/invitations',
        queryParams: queryParams,
      );
      final data = response['data'] as List<dynamic>? ?? [];
      return data.map((e) => e as Map<String, dynamic>).toList();
    } catch (e) {
      debugPrint('[AdminApi] listInvitations error: $e');
      return [];
    }
  }

  /// Cancel an invitation
  Future<void> cancelInvitation(int invitationId) async {
    try {
      await _client.delete('/admin/invitations/$invitationId');
    } catch (e) {
      debugPrint('[AdminApi] cancelInvitation error: $e');
      rethrow;
    }
  }

  /// Resend an invitation
  Future<void> resendInvitation(int invitationId) async {
    try {
      await _client.post('/admin/invitations/$invitationId/resend');
    } catch (e) {
      debugPrint('[AdminApi] resendInvitation error: $e');
      rethrow;
    }
  }

  // ========== Roles & Permissions Matrix ==========
  Future<Map<String, dynamic>> fetchRolesMatrix() async {
    try {
      final response = await _client.get('/admin/roles/matrix');
      return response is Map<String, dynamic> ? response : <String, dynamic>{};
    } catch (e) {
      debugPrint('[AdminApi] fetchRolesMatrix error: $e');
      rethrow;
    }
  }

  Future<void> updateRolePermissions(String role, List<String> permissions) async {
    try {
      await _client.put(
        '/admin/roles/$role/permissions',
        body: {'permissions': permissions},
      );
    } catch (e) {
      debugPrint('[AdminApi] updateRolePermissions error: $e');
      rethrow;
    }
  }

  Future<void> resetRolePermissions(String role) async {
    try {
      await _client.post('/admin/roles/$role/reset');
    } catch (e) {
      debugPrint('[AdminApi] resetRolePermissions error: $e');
      rethrow;
    }
  }
}
