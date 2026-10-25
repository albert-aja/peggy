import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:peggy/domain/models/receipt_attestation.dart';
import 'package:peggy/presentation/widgets/receipt_attestation_sheet.dart';

/// Compact interactive chip badge indicating offline cryptographic provenance.
class ReceiptAttestationBadge extends StatelessWidget {
  final ReceiptAttestation attestation;
  final Uint8List? currentImageBytes;
  final bool compact;

  const ReceiptAttestationBadge({
    super.key,
    required this.attestation,
    this.currentImageBytes,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          ReceiptAttestationSheet.show(
            context,
            attestation: attestation,
            currentImageBytes: currentImageBytes,
          );
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 10,
            vertical: compact ? 3 : 5,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF10B981).withValues(alpha: isDark ? 0.2 : 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF10B981).withValues(alpha: 0.5),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.verified_user,
                color: Color(0xFF10B981),
                size: 13,
              ),
              const SizedBox(width: 5),
              Text(
                compact ? 'SHA-256' : 'SHA-256: ${attestation.shortHash}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF10B981),
                  letterSpacing: 0.2,
                ),
              ),
              if (!compact) ...[
                const SizedBox(width: 4),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 9,
                  color: Color(0xFF10B981),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
