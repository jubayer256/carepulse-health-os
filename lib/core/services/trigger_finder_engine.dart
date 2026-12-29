import '../database/app_database.dart';

class TriggerInsight {
  final String title;
  final String description;
  final String category; // 'sleep' | 'hydration' | 'general'

  const TriggerInsight({
    required this.title,
    required this.description,
    required this.category,
  });
}

class TriggerFinderEngine {
  TriggerFinderEngine._();

  /// Deterministic rule-based correlation engine:
  /// Checks recent symptom logs & elevated BP against last 7 days of daily_wellness.
  static Future<List<TriggerInsight>> analyzeProfile(int profileId) async {
    final db = AppDatabase.instance;
    final symptoms = await db.getSymptoms(profileId, limit: 10);
    final wellness = await db.getRecentWellness(profileId, days: 7);
    final bpLogs = await db.getVitals(profileId, type: 'bp', limit: 10);

    final insights = <TriggerInsight>[];
    if (wellness.isEmpty) {
      return insights;
    }

    int shortSleepDays = 0;
    int lowWaterDays = 0;

    for (final w in wellness) {
      final sleep = (w['sleep_hours'] as num?)?.toDouble() ?? 0.0;
      final water = (w['water_ml'] as int?) ?? 0;
      final target = (w['water_target_ml'] as int?) ?? 2500;
      if (sleep > 0 && sleep < 6.0) shortSleepDays++;
      if (water > 0 && water < (target * 0.65)) lowWaterDays++;
    }

    final totalWellness = wellness.length;

    if (symptoms.isNotEmpty) {
      if (shortSleepDays / totalWellness >= 0.5) {
        insights.add(const TriggerInsight(
          title: 'Short Sleep Pattern Detected',
          description:
              'Frequent link with short sleep (< 6 hrs). Prioritizing 7–8 hrs sleep may reduce symptom frequency.',
          category: 'sleep',
        ));
      }
      if (lowWaterDays / totalWellness >= 0.5) {
        insights.add(const TriggerInsight(
          title: 'Low Hydration Link',
          description:
              'Frequent link with low hydration (< 65% of daily target). Try drinking water at regular intervals.',
          category: 'hydration',
        ));
      }
    }

    if (bpLogs.isNotEmpty) {
      final highBpCount = bpLogs
          .where((b) => ((b['value_primary'] as num?)?.toDouble() ?? 0) >= 130)
          .length;
      if (highBpCount >= 2 && shortSleepDays >= 2) {
        insights.add(const TriggerInsight(
          title: 'BP & Sleep Correlation',
          description:
              'Elevated BP readings appeared alongside short-sleep days. Track rest and salt intake closely.',
          category: 'sleep',
        ));
      }
    }

    if (insights.isEmpty) {
      insights.add(const TriggerInsight(
        title: 'All Habits Balanced',
        description:
            'No negative hydration or sleep triggers detected in your recent offline records.',
        category: 'general',
      ));
    }

    return insights;
  }
}
