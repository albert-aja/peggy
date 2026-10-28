import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:peggy/data/models/category.dart';

class MasterDataIcon extends StatelessWidget {
  final String? source;
  final Widget fallback;
  final double size;
  final Color? color;

  const MasterDataIcon({
    super.key,
    required this.source,
    required this.fallback,
    this.size = 24,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final value = source?.trim() ?? '';
    if (value.isEmpty) return fallback;
    Widget onError(Object error) {
      debugPrint('Master data icon rendering failed: ${error.runtimeType}');
      return fallback;
    }

    final effectiveColor = color ?? IconTheme.of(context).color ?? Colors.black;
    if (value.startsWith('<svg')) {
      return SvgPicture.string(
        value,
        width: size,
        height: size,
        theme: SvgTheme(currentColor: effectiveColor),
        errorBuilder: (context, error, stackTrace) => onError(error),
      );
    }
    if (value.startsWith('data:image/png;base64,') ||
        value.startsWith('data:image/jpeg;base64,')) {
      try {
        return Image.memory(
          base64Decode(value.substring(value.indexOf(',') + 1)),
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => onError(error),
        );
      } on FormatException catch (error) {
        return onError(error);
      }
    }
    if (Uri.tryParse(value)?.scheme == 'https' &&
        RegExp(r'\.(png|jpe?g)(\?|$)', caseSensitive: false).hasMatch(value)) {
      return Image.network(
        value,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => onError(error),
      );
    }
    debugPrint('Unsupported master data icon source; using fallback');
    return fallback;
  }
}

class CategoryIcon extends StatelessWidget {
  final Category category;
  final double size;
  final Color? color;

  const CategoryIcon({
    super.key,
    required this.category,
    this.size = 24,
    this.color,
  });

  @override
  Widget build(BuildContext context) => MasterDataIcon(
    source: category.svgPath,
    size: size,
    color: color ?? category.color,
    fallback: Icon(category.icon, size: size, color: color ?? category.color),
  );
}
