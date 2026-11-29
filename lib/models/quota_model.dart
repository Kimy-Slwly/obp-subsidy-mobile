class QuotaModel {
  static const double fleetMonthlyPoolLimit = 5400.0;
  static const double defaultSubsidizedRate = 2.15;
  static const double defaultMarketRate = 3.35;

  final double currentBalance;
  final double monthlyLimit;
  final double subsidizedRate;
  final double marketRate;
  final int resetDaysRemaining;
  final String resetDate;

  const QuotaModel({
    required this.currentBalance,
    required this.monthlyLimit,
    this.subsidizedRate = defaultSubsidizedRate,
    this.marketRate = defaultMarketRate,
    required this.resetDaysRemaining,
    required this.resetDate,
  });

  double get consumed => (monthlyLimit - currentBalance).clamp(0.0, monthlyLimit);
  double get percentageUsed =>
      monthlyLimit > 0 ? ((consumed / monthlyLimit) * 100).clamp(0.0, 100.0) : 0.0;
  double get percentageRemaining =>
      monthlyLimit > 0 ? ((currentBalance / monthlyLimit) * 100).clamp(0.0, 100.0) : 0.0;

  static String formatNextResetDate([DateTime? referenceDate]) {
    const monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final now = referenceDate ?? DateTime.now();
    int nextMonth = now.month + 1;
    int nextYear = now.year;
    if (nextMonth > 12) {
      nextMonth = 1;
      nextYear += 1;
    }
    return '1 ${monthNames[nextMonth - 1]} $nextYear';
  }

  static int calcDaysRemaining([DateTime? referenceDate]) {
    final now = referenceDate ?? DateTime.now();
    int nextMonth = now.month + 1;
    int nextYear = now.year;
    if (nextMonth > 12) {
      nextMonth = 1;
      nextYear += 1;
    }
    final nextFirst = DateTime(nextYear, nextMonth, 1);
    return nextFirst.difference(now).inDays.clamp(1, 31);
  }

  static QuotaModel empty() => QuotaModel(
        currentBalance: 0.0,
        monthlyLimit: 0.0,
        subsidizedRate: defaultSubsidizedRate,
        marketRate: defaultMarketRate,
        resetDaysRemaining: calcDaysRemaining(),
        resetDate: formatNextResetDate(),
      );
}
