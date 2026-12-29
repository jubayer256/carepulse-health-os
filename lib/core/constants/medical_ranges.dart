import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class RangeEvaluation {
  final String labelEn;
  final String labelBn;
  final Color color;
  final double normalizedScore; // 0.0 to 1.0 for gauge meter

  const RangeEvaluation({
    required this.labelEn,
    required this.labelBn,
    required this.color,
    required this.normalizedScore,
  });
}

class MedicalRanges {
  MedicalRanges._();

  /// Evaluates Blood Pressure using AHA/ACC guidelines.
  static RangeEvaluation evaluateBp(double sys, double dia) {
    if (sys >= 180 || dia >= 120) {
      return const RangeEvaluation(
        labelEn: 'Hypertensive Crisis',
        labelBn: 'অতি উচ্চ রক্তচাপ (জরুরি)',
        color: AppColors.danger,
        normalizedScore: 0.96,
      );
    }
    if (sys >= 140 || dia >= 90) {
      return const RangeEvaluation(
        labelEn: 'High BP (Stage 2)',
        labelBn: 'উচ্চ রক্তচাপ (স্টেজ ২)',
        color: AppColors.danger,
        normalizedScore: 0.82,
      );
    }
    if ((sys >= 130 && sys <= 139) || (dia >= 80 && dia <= 89)) {
      return const RangeEvaluation(
        labelEn: 'High BP (Stage 1)',
        labelBn: 'উচ্চ রক্তচাপ (স্টেজ ১)',
        color: Color(0xFFF97316),
        normalizedScore: 0.65,
      );
    }
    if (sys >= 120 && sys <= 129 && dia < 80) {
      return const RangeEvaluation(
        labelEn: 'Elevated',
        labelBn: 'সামান্য বেশি',
        color: AppColors.warning,
        normalizedScore: 0.45,
      );
    }
    if (sys < 90 || dia < 60) {
      return const RangeEvaluation(
        labelEn: 'Low BP',
        labelBn: 'নিম্ন রক্তচাপ',
        color: AppColors.warning,
        normalizedScore: 0.15,
      );
    }
    return const RangeEvaluation(
      labelEn: 'Normal',
      labelBn: 'স্বাভাবিক',
      color: AppColors.success,
      normalizedScore: 0.30,
    );
  }

  /// Evaluates Blood Sugar in mmol/L (Bangladesh/WHO standard) or mg/dL.
  /// Here we store & evaluate in mmol/L by default (with mg/dL helper).
  static RangeEvaluation evaluateSugarMmol(double mmol, {bool isFasting = true}) {
    if (mmol < 3.9) {
      return const RangeEvaluation(
        labelEn: 'Low (Hypoglycemia)',
        labelBn: 'সুগার কম',
        color: AppColors.danger,
        normalizedScore: 0.12,
      );
    }
    if (isFasting) {
      if (mmol <= 5.5) {
        return const RangeEvaluation(
          labelEn: 'Normal (Fasting)',
          labelBn: 'স্বাভাবিক (খালি পেটে)',
          color: AppColors.success,
          normalizedScore: 0.30,
        );
      }
      if (mmol <= 6.9) {
        return const RangeEvaluation(
          labelEn: 'Prediabetes',
          labelBn: 'প্রি-ডায়াবেটিস সীমা',
          color: AppColors.warning,
          normalizedScore: 0.58,
        );
      }
      return const RangeEvaluation(
        labelEn: 'High (Diabetes Range)',
        labelBn: 'বেশি (ডায়াবেটিস সীমা)',
        color: AppColors.danger,
        normalizedScore: 0.85,
      );
    } else {
      if (mmol <= 7.8) {
        return const RangeEvaluation(
          labelEn: 'Normal (Post-Meal)',
          labelBn: 'স্বাভাবিক (খাওয়ার পর)',
          color: AppColors.success,
          normalizedScore: 0.32,
        );
      }
      if (mmol <= 11.0) {
        return const RangeEvaluation(
          labelEn: 'Elevated (Post-Meal)',
          labelBn: 'সামান্য বেশি',
          color: AppColors.warning,
          normalizedScore: 0.62,
        );
      }
      return const RangeEvaluation(
        labelEn: 'High (Post-Meal)',
        labelBn: 'উচ্চ সুগার',
        color: AppColors.danger,
        normalizedScore: 0.88,
      );
    }
  }

  static RangeEvaluation evaluateBmi(double bmi) {
    if (bmi < 18.5) {
      return const RangeEvaluation(
        labelEn: 'Underweight',
        labelBn: 'ওজন কম',
        color: AppColors.warning,
        normalizedScore: 0.20,
      );
    }
    if (bmi < 25.0) {
      return const RangeEvaluation(
        labelEn: 'Normal Weight',
        labelBn: 'স্বাভাবিক ওজন',
        color: AppColors.success,
        normalizedScore: 0.40,
      );
    }
    if (bmi < 30.0) {
      return const RangeEvaluation(
        labelEn: 'Overweight',
        labelBn: 'অতিরিক্ত ওজন',
        color: AppColors.warning,
        normalizedScore: 0.65,
      );
    }
    return const RangeEvaluation(
      labelEn: 'Obese',
      labelBn: 'স্থূলতা',
      color: AppColors.danger,
      normalizedScore: 0.88,
    );
  }
}
