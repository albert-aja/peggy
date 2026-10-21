# QRIS Scanner Implementation Guide

## Overview
The QRIS scanner automatically extracts transaction details from QRIS (Quick Response Code Indonesian Standard) codes on payment receipts and auto-fills the transaction form.

## Features Implemented

### 1. **QRIS Data Parser** (`lib/services/qris_parser.dart`)
- Parses EMV QR Code format (official QRIS standard)
- Extracts merchant data using TLV (Tag Length Value) decoding
- Fallback support for generic QR codes

**Extracted Data:**
- Merchant name (Tag 59)
- Merchant city/location (Tag 60)
- Merchant category code (Tag 52)
- Transaction amount (Tag 54)
- Currency (Tag 53, defaults to IDR)
- Terminal ID (Tag 31)
- Bill/reference number (Tag 62)

**Automatic Category Mapping:**
- Converts merchant category codes (MCC) to Peggy categories
- Examples:
  - `541x` → Food
  - `592x, 596x` → Shopping
  - `412x, 451x` → Transport
  - `799x` → Entertainment
  - `806x, 809x` → Health
  - `481x` → Utilities

### 2. **Scanner Screen** (`lib/screens/qris_scanner_screen.dart`)
- Real-time QR code detection
- Animated scanning frame with corner brackets
- Flash/torch toggle for low-light scanning
- Instruction text overlay
- Auto-validates QRIS format

**UI Elements:**
- Full-screen camera preview
- Scanning frame with animated border
- Flash toggle button
- "Point camera at QRIS code" instruction

### 3. **Transaction Form Integration** (`lib/screens/add_transaction_screen.dart`)
- "Scan QRIS Receipt" button at top of form
- Auto-fills on successful scan:
  - Title → Merchant name
  - Amount → Transaction amount
  - Category → Auto-detected category
  - Description → Location (if available)
- User can edit any auto-filled field before saving

## Usage Flow

```
1. User opens "Add Transaction" screen
2. Taps "Scan QRIS Receipt" button
3. QrisScannerScreen opens with camera
4. User points camera at QRIS code on receipt
5. Scanner auto-detects and validates QRIS format
6. Returns parsed data to transaction form
7. Form auto-fills with extracted details
8. User reviews and adjusts if needed
9. Taps "Save" to create transaction
```

## Technical Details

### QRIS Format (EMV QR Code)
- **Standard:** EMV QR Code Specification for Indonesia
- **Encoding:** TLV (Tag Length Value) format
- **Common Tags:**
  - `00` - Payload Format Indicator
  - `52` - Merchant Category Code (MCC)
  - `53` - Transaction Currency
  - `54` - Transaction Amount
  - `59` - Merchant Name
  - `60` - Merchant City
  - `62` - Additional Data
  - `63` - CRC Checksum

### Dependencies
- `mobile_scanner: ^5.0.0` - QR code detection

### Permissions

**Android** (`android/app/src/main/AndroidManifest.xml`):
```xml
<uses-permission android:name="android.permission.CAMERA" />
```

**iOS** (`ios/Runner/Info.plist`):
```xml
<key>NSCameraUsageDescription</key>
<string>Camera access is required to scan QRIS codes on receipts</string>
```

## Data Validation

The scanner validates:
- ✓ Valid QRIS/QR format
- ✓ Merchant name exists
- ✓ Proper TLV encoding
- ✓ Currency code (defaults to IDR)

Invalid codes show error: "Invalid QRIS code. Please try again."

## Example QRIS Data

Raw QRIS code on receipt:
```
00020126360007ID.COM.OVO011893600915080123456789520441125802PH5913PT ABC JAYA6007JAKARTA62410518TEST1234567890634018E7
```

Parsed data:
- Merchant Name: PT ABC JAYA
- Merchant City: JAKARTA
- Merchant Category: 5241 (Restaurant/Food)
- Suggested Category: Food
- Currency: IDR

## Error Handling

- **Missing camera permission:** Gracefully handled by mobile_scanner
- **Invalid QRIS format:** Shows error and allows retry
- **No detected barcode:** Scanner keeps trying, no error shown
- **Empty fields:** User can manually fill any field

## Future Enhancements

1. **Barcode History:** Save recent QRIS scans for quick re-entry
2. **Multi-currency support:** Better handling of non-IDR transactions
3. **Receipt OCR:** Extract text from receipt images
4. **Merchant Database:** Link to merchant database for better categorization
5. **Batch scanning:** Multiple transactions from single receipt

## Testing

To test QRIS scanner:
1. Generate QRIS code for testing: https://qris.online or use real merchant receipts
2. Run app and open "Add Transaction"
3. Tap "Scan QRIS Receipt"
4. Point camera at QRIS code
5. Verify form auto-fills correctly
6. Edit if needed and save

## File Structure

```
lib/
├── services/
│   └── qris_parser.dart          # QRIS data extraction
├── screens/
│   ├── qris_scanner_screen.dart  # Scanner UI
│   └── add_transaction_screen.dart (MODIFIED)
└── models/
    └── transaction.dart          # Transaction model

android/
└── app/src/main/
    └── AndroidManifest.xml       (MODIFIED - added camera permission)

ios/
└── Runner/
    └── Info.plist                (MODIFIED - added camera usage description)
```

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Camera won't open | Check camera permission in app settings |
| QRIS won't scan | Ensure code is fully visible, lighting is adequate |
| Amount not extracted | Some QRIS codes may not include amount; fill manually |
| Wrong category detected | Check merchant category code; can edit manually |
| App crashes on scan | Verify mobile_scanner plugin is properly installed |

## API Reference

### QrisData Class
```dart
QrisData({
  String? merchantName,
  String? merchantCity,
  String? merchantCategory,
  double? amount,
  String? currency,
  String? transactionReference,
  String? billNumber,
  String? terminalId,
  String? invoiceNumber,
  String? rawData,
})

// Properties
bool get isValid  // Validates merchant name exists
String getSuggestedCategory()  // Returns category based on MCC
```

### QrisParser Class
```dart
static QrisData parseQris(String qrData)
  // Parses QRIS QR code string
  // Returns: QrisData object with extracted fields

static QrisData _parseEmvQr(String data)
  // Internal: Parse EMV QR format

static QrisData _parseGenericQr(String data)
  // Internal: Fallback parser for non-standard codes
```

## References
- EMV QR Code Specification: https://www.emvco.com/
- QRIS Standard (Indonesia): https://www.iku.gov.id/
- Mobile Scanner Package: https://pub.dev/packages/mobile_scanner
