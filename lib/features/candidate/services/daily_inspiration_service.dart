import '../models/daily_inspiration_models.dart';

/// Deterministic, research-stage-aware Daily Inspiration service
class DailyInspirationService {
  DailyInspirationService._();

  /// Resolves the lifecycle stage enum from raw candidate stage / role string
  static DailyInspirationStage resolveStage(String? stage) {
    if (stage == null || stage.isEmpty) {
      return DailyInspirationStage.general;
    }

    final lower = stage.toLowerCase();

    if (lower.contains('pre-research') || lower.contains('nomination')) {
      return DailyInspirationStage.preResearch;
    }

    if (lower.contains('post-proposal') ||
        (lower.contains('proposal') && lower.contains('correction'))) {
      return DailyInspirationStage.postProposalCorrection;
    }

    if (lower.contains('proposal')) {
      return DailyInspirationStage.proposal;
    }

    if (lower.contains('post-viva') ||
        (lower.contains('viva') && lower.contains('correction'))) {
      return DailyInspirationStage.postVivaCorrection;
    }

    if (lower.contains('viva prep') || lower.contains('viva preparation')) {
      return DailyInspirationStage.vivaPreparation;
    }

    if (lower.contains('thesis') ||
        lower.contains('research') ||
        lower.contains('development') ||
        lower.contains('candidature')) {
      return DailyInspirationStage.thesisDevelopment;
    }

    if (lower.contains('viva')) {
      return DailyInspirationStage.vivaPreparation;
    }

    return DailyInspirationStage.general;
  }

  /// Returns a deterministic Daily Inspiration quotation for the given candidate, lifecycle stage, and calendar date
  static DailyInspirationQuote getInspiration({
    required String candidateId,
    String? stage,
    DateTime? date,
  }) {
    final localDate = date ?? DateTime.now();
    final resolvedStage = resolveStage(stage);
    final pool = DailyInspirationLibrary.quotesForStage(resolvedStage);

    if (pool.isEmpty) {
      return DailyInspirationLibrary.allQuotes.first;
    }

    // Compute candidate-specific integer hash
    int candidateHash = 0;
    for (int i = 0; i < candidateId.length; i++) {
      candidateHash = (candidateHash * 31 + candidateId.codeUnitAt(i)) & 0x7FFFFFFF;
    }

    // Day of year calculation based on local calendar date
    final int dayOfYear = localDate.difference(DateTime(localDate.year, 1, 1)).inDays + 1;
    final int year = localDate.year;

    // Combined prime-weighted deterministic seed
    final int combinedSeed = (candidateHash + dayOfYear * 17 + year * 37) & 0x7FFFFFFF;
    final int index = combinedSeed % pool.length;

    return pool[index];
  }

  /// Formats the local date for display in the Daily Inspiration card (e.g. "20 September 2026")
  static String formatCardDate(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    final monthName = months[(date.month - 1).clamp(0, 11)];
    return '${date.day} $monthName ${date.year}';
  }
}
