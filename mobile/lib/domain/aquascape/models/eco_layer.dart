import 'package:flutter/material.dart';

enum EcoLayerType {
  surface,
  coralReef,
  twilight,
  deepOcean,
}

class EcoLayerConfig {
  final EcoLayerType type;
  final String title;
  final String financialDomain;
  final String question;
  final double startY;
  final double endY;

  // Day colors
  final Color dayTopColor;
  final Color dayBottomColor;

  // Sunset colors
  final Color sunsetTopColor;
  final Color sunsetBottomColor;

  // Night colors
  final Color nightTopColor;
  final Color nightBottomColor;

  const EcoLayerConfig({
    required this.type,
    required this.title,
    required this.financialDomain,
    required this.question,
    required this.startY,
    required this.endY,
    required this.dayTopColor,
    required this.dayBottomColor,
    required this.sunsetTopColor,
    required this.sunsetBottomColor,
    required this.nightTopColor,
    required this.nightBottomColor,
  });

  double get height => endY - startY;

  static const List<EcoLayerConfig> all = [
    EcoLayerConfig(
      type: EcoLayerType.surface,
      title: 'Sunlit Surface',
      financialDomain: 'Financial Flow',
      question: 'Is your cash flow running smoothly?',
      startY: 0,
      endY: 800,
      dayTopColor: Color(0xFF64B5F6),
      dayBottomColor: Color(0xFF1E88E5),
      sunsetTopColor: Color(0xFFFFB74D),
      sunsetBottomColor: Color(0xFFE65100),
      nightTopColor: Color(0xFF0D1B2A),
      nightBottomColor: Color(0xFF1B263B),
    ),
    EcoLayerConfig(
      type: EcoLayerType.coralReef,
      title: 'Vibrant Coral Reef',
      financialDomain: 'Financial Structure',
      question: 'Is your financial foundation balanced?',
      startY: 800,
      endY: 1700,
      dayTopColor: Color(0xFF1E88E5),
      dayBottomColor: Color(0xFF0D47A1),
      sunsetTopColor: Color(0xFFE65100),
      sunsetBottomColor: Color(0xFF4A148C),
      nightTopColor: Color(0xFF1B263B),
      nightBottomColor: Color(0xFF111D33),
    ),
    EcoLayerConfig(
      type: EcoLayerType.twilight,
      title: 'Twilight & Exotic Zone',
      financialDomain: 'Financial Patterns',
      question: 'Are your spending patterns steady vs baseline?',
      startY: 1700,
      endY: 2450,
      dayTopColor: Color(0xFF0D47A1),
      dayBottomColor: Color(0xFF1A1B4B),
      sunsetTopColor: Color(0xFF4A148C),
      sunsetBottomColor: Color(0xFF190F3B),
      nightTopColor: Color(0xFF111D33),
      nightBottomColor: Color(0xFF0A0F24),
    ),
    EcoLayerConfig(
      type: EcoLayerType.deepOcean,
      title: 'Bioluminescent Deep Ocean',
      financialDomain: 'Financial Resilience',
      question: 'How much safety buffer and breathing room do you have?',
      startY: 2450,
      endY: 3200,
      dayTopColor: Color(0xFF1A1B4B),
      dayBottomColor: Color(0xFF050814),
      sunsetTopColor: Color(0xFF190F3B),
      sunsetBottomColor: Color(0xFF050814),
      nightTopColor: Color(0xFF0A0F24),
      nightBottomColor: Color(0xFF02040A),
    ),
  ];

  static EcoLayerConfig fromY(double y) {
    if (y < 800) return all[0];
    if (y < 1700) return all[1];
    if (y < 2450) return all[2];
    return all[3];
  }
}
