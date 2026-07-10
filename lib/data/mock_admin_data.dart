class AdminMetric {
  const AdminMetric({required this.label, required this.value, this.delta});

  final String label;
  final String value;
  final double? delta; // percentage change
}

class OperationalStat {
  const OperationalStat({
    required this.label,
    required this.dailyValue,
    required this.weeklyValue,
  });

  final String label;
  final String dailyValue;
  final String weeklyValue;
}

class RecentLedgerEvent {
  const RecentLedgerEvent({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.type,
    this.timestamp,
  });

  final String title;
  final String subtitle;
  final String amount;
  final String type; // mint, spend, reward, adjustment
  final DateTime? timestamp;
}

class MockAdminData {
  static const metrics = <AdminMetric>[
    AdminMetric(label: 'Circulating Supply', value: '4.2M KCC Coins', delta: 2.3),
    AdminMetric(label: 'Minted (24h)', value: '120k KCC Coins', delta: -1.1),
    AdminMetric(label: 'Burned (24h)', value: '32k KCC Coins', delta: 0.4),
    AdminMetric(label: 'Pending Payments', value: '18'),
  ];

  static const recentEvents = <RecentLedgerEvent>[
    RecentLedgerEvent(
      title: 'Mint via Stripe',
      subtitle: 'User #903 · Admin @finance · 10m ago',
      amount: '+1,500 KCC Coins',
      type: 'mint',
    ),
    RecentLedgerEvent(
      title: 'Mall Refund',
      subtitle: 'Order #8844 · Support · 30m ago',
      amount: '-450 KCC Coins',
      type: 'spend',
    ),
    RecentLedgerEvent(
      title: 'Task Reward Paid',
      subtitle: '"Refer a Friend" · Auto · 1h ago',
      amount: '-120 KCC Coins',
      type: 'reward',
    ),
    RecentLedgerEvent(
      title: 'Manual Adjustment',
      subtitle: 'User #431 · Finance Ops · 2h ago',
      amount: '+75 KCC Coins',
      type: 'adjustment',
    ),
  ];

  static const operationalStats = <OperationalStat>[
    OperationalStat(
      label: 'Gross volume',
      dailyValue: '280k KCC Coins',
      weeklyValue: '1.96M KCC Coins',
    ),
    OperationalStat(
      label: 'Active wallets',
      dailyValue: '12,430',
      weeklyValue: '53,210',
    ),
    OperationalStat(
      label: 'Reward payouts',
      dailyValue: '38 tasks · 4.7% fail',
      weeklyValue: '267 tasks · 3.8% fail',
    ),
    OperationalStat(
      label: 'Mall orders fulfilled',
      dailyValue: '64 orders · 92% SLA',
      weeklyValue: '403 orders · 96% SLA',
    ),
  ];
}
