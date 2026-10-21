import 'package:flutter/material.dart';

class InstitutionModel {
  final String id;
  final String name;
  final String code;
  final String type; // 'bank', 'ewallet', 'cash', 'other'
  final String countryCode; // 'ID', 'US', 'GLOBAL'
  final int itemOrder;
  final String? iconLogo;

  InstitutionModel({
    required this.id,
    required this.name,
    required this.code,
    this.type = 'bank',
    this.countryCode = 'ID',
    this.itemOrder = 0,
    this.iconLogo,
  });

  factory InstitutionModel.fromJson(Map<String, dynamic> json) {
    return InstitutionModel(
      id: (json['id'] ?? json['code'] ?? json['name'] ?? '').toString(),
      name: (json['name'] ?? '') as String,
      code: (json['code'] ?? json['name'] ?? '') as String,
      type: (json['type'] ?? 'bank').toString().toLowerCase(),
      countryCode: (json['countryCode'] ?? json['country_code'] ?? 'ID').toString().toUpperCase(),
      itemOrder: json['itemOrder'] != null
          ? (json['itemOrder'] as num).toInt()
          : (json['item_order'] != null ? (json['item_order'] as num).toInt() : 0),
      iconLogo: (json['iconLogo'] ?? json['icon_logo']) as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'code': code,
      'type': type,
      'countryCode': countryCode,
      'itemOrder': itemOrder,
      if (iconLogo != null) 'iconLogo': iconLogo,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'code': code,
      'type': type,
      'country_code': countryCode,
      'item_order': itemOrder,
      'icon_logo': iconLogo,
    };
  }

  factory InstitutionModel.fromMap(Map<String, dynamic> map) {
    return InstitutionModel(
      id: map['id']?.toString() ?? '',
      name: map['name'] as String? ?? '',
      code: map['code'] as String? ?? '',
      type: map['type'] as String? ?? 'bank',
      countryCode: map['country_code'] as String? ?? 'ID',
      itemOrder: map['item_order'] != null ? (map['item_order'] as num).toInt() : 0,
      iconLogo: map['icon_logo'] as String?,
    );
  }

  /// Visual brand styling
  Color get brandColor {
    final lower = name.toLowerCase();
    if (lower.contains('bca')) return const Color(0xFF005BAC);
    if (lower.contains('mandiri')) return const Color(0xFF003876);
    if (lower.contains('bri')) return const Color(0xFF00529C);
    if (lower.contains('bni')) return const Color(0xFFE55300);
    if (lower.contains('bsi')) return const Color(0xFF00A39D);
    if (lower.contains('jago')) return const Color(0xFF7A38FF);
    if (lower.contains('cimb')) return const Color(0xFFED1B2D);
    if (lower.contains('permata')) return const Color(0xFF86BC25);
    if (lower.contains('gopay')) return const Color(0xFF00AED6);
    if (lower.contains('ovo')) return const Color(0xFF4C2A86);
    if (lower.contains('dana')) return const Color(0xFF118EEA);
    if (lower.contains('shopeepay')) return const Color(0xFFEE4D2D);
    if (lower.contains('linkaja')) return const Color(0xFFE2211C);
    if (lower.contains('cash')) return const Color(0xFF2E7D32);
    if (lower.contains('chase')) return const Color(0xFF117ACA);
    if (lower.contains('america')) return const Color(0xFFE31837);
    if (lower.contains('wells')) return const Color(0xFFD71E28);
    if (lower.contains('paypal')) return const Color(0xFF003087);
    return Colors.blueGrey;
  }

  /// Monogram initials
  String get monogram {
    final lower = name.toLowerCase();
    if (lower.contains('bca')) return 'BCA';
    if (lower.contains('mandiri')) return 'MDR';
    if (lower.contains('bri')) return 'BRI';
    if (lower.contains('bni')) return 'BNI';
    if (lower.contains('bsi')) return 'BSI';
    if (lower.contains('jago')) return 'JAG';
    if (lower.contains('cimb')) return 'CIMB';
    if (lower.contains('gopay')) return 'GPY';
    if (lower.contains('ovo')) return 'OVO';
    if (lower.contains('dana')) return 'DNA';
    if (lower.contains('shopeepay')) return 'SPY';
    if (lower.contains('cash')) return 'CASH';

    final words = name.split(' ');
    if (words.length > 1) {
      return (words[0][0] + words[1][0]).toUpperCase();
    }
    return name.substring(0, name.length >= 3 ? 3 : name.length).toUpperCase();
  }
}
