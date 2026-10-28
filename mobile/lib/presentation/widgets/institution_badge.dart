import 'package:flutter/material.dart';
import 'package:peggy/data/models/institution_model.dart';
import 'package:peggy/domain/services/institution_service.dart';
import 'package:peggy/presentation/widgets/master_data_icon.dart';

class InstitutionBadge extends StatelessWidget {
  final String institutionName;
  final double size;
  final bool showLabel;
  final TextStyle? labelStyle;

  const InstitutionBadge({
    super.key,
    required this.institutionName,
    this.size = 28,
    this.showLabel = false,
    this.labelStyle,
  });

  @override
  Widget build(BuildContext context) {
    final inst =
        InstitutionService().findByName(institutionName) ??
        InstitutionModel(
          id: 'custom',
          name: institutionName,
          code: institutionName,
          type: 'bank',
        );

    final color = inst.brandColor;
    final monogram = inst.monogram;

    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.25),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: MasterDataIcon(
        source: inst.iconLogo,
        size: size * 0.72,
        color: Colors.white,
        fallback: inst.type == 'cash'
            ? Icon(Icons.wallet, color: Colors.white, size: size * 0.6)
            : Text(
                monogram,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: size * 0.36,
                  letterSpacing: -0.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.clip,
              ),
      ),
    );

    if (!showLabel) return badge;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        badge,
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            inst.name,
            style:
                labelStyle ??
                const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
