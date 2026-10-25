import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/services/estatement_parser_service.dart';
import 'package:peggy/domain/services/pdf_statement_extractor_service.dart';

void main() {
  group('PdfStatementExtractorService Unit Tests', () {
    late PdfStatementExtractorService extractor;

    setUp(() {
      extractor = PdfStatementExtractorService();
    });

    test('isPdf detects PDF magic bytes and filename', () {
      final validPdfHeader = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x34]);
      expect(extractor.isPdf(validPdfHeader), isTrue);

      final nonPdfBytes = Uint8List.fromList([0x48, 0x65, 0x6C, 0x6C, 0x6F]);
      expect(extractor.isPdf(nonPdfBytes), isFalse);
      expect(extractor.isPdf(nonPdfBytes, fileName: 'bank_statement.pdf'), isTrue);
    });

    test('detectBankFromPdf identifies Indonesian banks from filename and content', () {
      final emptyBytes = Uint8List(0);
      expect(extractor.detectBankFromPdf(emptyBytes, fileName: 'eStatement_BCA_202610.pdf'), 'BCA');
      expect(extractor.detectBankFromPdf(emptyBytes, fileName: 'rekening_koran_mandiri_livin.pdf'), 'Bank Mandiri');
      expect(extractor.detectBankFromPdf(emptyBytes, fileName: 'brimo_mutasi_rekening.pdf'), 'BRI');
      expect(extractor.detectBankFromPdf(emptyBytes, fileName: 'bni_statement_oct2026.pdf'), 'BNI');
      expect(extractor.detectBankFromPdf(emptyBytes, fileName: 'octo_cimb_niaga.pdf'), 'CIMB Niaga');
      expect(extractor.detectBankFromPdf(emptyBytes, fileName: 'jenius_statement.pdf'), 'Jenius');
      expect(extractor.detectBankFromPdf(emptyBytes, fileName: 'generic_document.pdf'), 'Bank Statement');
    });

    test('createSampleEncryptedPdf generates encrypted PDF detected by isEncryptedPdf', () {
      final samplePdf = extractor.createSampleEncryptedPdf(
        bankName: 'BCA',
        password: '24051995',
        statementContent: EStatementParserService.sampleBcaText,
        formatHint: 'DDMMYYYY',
      );

      expect(samplePdf.isNotEmpty, isTrue);
      expect(extractor.isPdf(samplePdf), isTrue);
      expect(extractor.isEncryptedPdf(samplePdf), isTrue);
    });

    test('unlockAndExtract succeeds with correct passcode and parses transactions', () async {
      final samplePdf = extractor.createSampleEncryptedPdf(
        bankName: 'BCA',
        password: '24051995',
        statementContent: EStatementParserService.sampleBcaText,
        formatHint: 'DDMMYYYY',
      );

      final result = await extractor.unlockAndExtract(
        pdfBytes: samplePdf,
        password: '24051995',
        fileName: 'eStatement_BCA.pdf',
      );

      expect(result.success, isTrue);
      expect(result.errorMessage, isNull);
      expect(result.detectedBank, 'BCA');
      expect(result.extractedText, isNotNull);
      expect(result.parsedStatement, isNotNull);
      expect(result.parsedStatement!.rows.isNotEmpty, isTrue);
      expect(result.executionTimeMs, greaterThanOrEqualTo(0));
    });

    test('unlockAndExtract fails with incorrect passcode', () async {
      final samplePdf = extractor.createSampleEncryptedPdf(
        bankName: 'BCA',
        password: '24051995',
        statementContent: EStatementParserService.sampleBcaText,
        formatHint: 'DDMMYYYY',
      );

      final result = await extractor.unlockAndExtract(
        pdfBytes: samplePdf,
        password: '99999999', // wrong passcode
        fileName: 'eStatement_BCA.pdf',
      );

      expect(result.success, isFalse);
      expect(result.errorMessage, isNotNull);
      expect(result.errorMessage, contains('Incorrect passcode'));
      expect(result.parsedStatement, isNull);
    });

    test('unlockAndExtract handles empty passcode gracefully', () async {
      final samplePdf = extractor.createSampleEncryptedPdf(
        bankName: 'Mandiri',
        password: '15081992',
        statementContent: EStatementParserService.sampleMandiriCsv,
        formatHint: 'DDMMYYYY',
      );

      final result = await extractor.unlockAndExtract(
        pdfBytes: samplePdf,
        password: '   ',
      );

      expect(result.success, isFalse);
      expect(result.errorMessage, contains('cannot be empty'));
    });
  });
}
