import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/models/receipt_attestation.dart';
import 'package:peggy/domain/services/receipt_attestation_service.dart';
import 'package:peggy/presentation/widgets/receipt_attestation_badge.dart';
import 'package:peggy/presentation/widgets/receipt_attestation_sheet.dart';

void main() {
  testWidgets('ReceiptAttestationBadge renders short hash and opens modal sheet on tap', (WidgetTester tester) async {
    final attestation = ReceiptAttestation(
      id: 'test_att_1',
      receiptId: 'rcpt_starbucks_99',
      transactionId: 'tx_coffee_1',
      userId: 'user_1',
      sha256Hash: 'a1b2c3d4e5f67890123456789abcdef0123456789abcdef0123456789abcdef0',
      fileSizeBytes: 45000,
      fileName: 'starbucks_receipt.jpg',
      mimeType: 'image/jpeg',
      capturedAt: DateTime.utc(2026, 10, 25, 8, 30),
      attestationTimestamp: DateTime.utc(2026, 10, 25, 8, 30),
      deviceId: 'PEG-DEV-TESTWIDGET',
      signature: 'test_sig_abc',
      keyId: 'peggy_attest_v1',
      provenanceStatus: ReceiptAttestationStatus.attested,
      metadata: {'width': 1080, 'height': 1920},
      burnInApplied: false,
      createdAt: DateTime.utc(2026, 10, 25, 8, 30),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ReceiptAttestationBadge(attestation: attestation),
          ),
        ),
      ),
    );

    // Verify badge text
    expect(find.textContaining('SHA-256'), findsOneWidget);
    expect(find.textContaining('a1b2c3'), findsOneWidget);
    expect(find.byIcon(Icons.verified_user), findsOneWidget);

    // Tap badge to open ReceiptAttestationSheet
    await tester.tap(find.byType(ReceiptAttestationBadge));
    await tester.pumpAndSettle();

    // Verify sheet contents
    expect(find.text('Receipt Provenance Attestation'), findsOneWidget);
    expect(find.text('Offline SHA-256 Tamper-Evident Seal'), findsOneWidget);
    expect(find.text('SHA-256 Hash Stamp'), findsOneWidget);
    expect(find.text(attestation.sha256Hash), findsOneWidget);
    expect(find.text('PEG-DEV-TESTWIDGET'), findsOneWidget);
    expect(find.text('Re-Verify Integrity'), findsOneWidget);
    expect(find.text('Export Proof'), findsOneWidget);

    // Tap Re-Verify Integrity button
    await tester.tap(find.text('Re-Verify Integrity'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.textContaining('verified'), findsWidgets);
  });
}
