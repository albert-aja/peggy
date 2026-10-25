package com.peggy.business.transaction.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.Map;

/**
 * Data transfer object for Offline Cryptographic Receipt Attestation.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ReceiptAttestationDto {
    private String id;
    private String receiptId;
    private Long transactionId;
    private Long userId;
    private String sha256Hash;
    private Long fileSizeBytes;
    private String fileName;
    private String mimeType;
    private LocalDateTime capturedAt;
    private LocalDateTime attestationTimestamp;
    private String deviceId;
    private String signature;
    private String keyId;
    private String provenanceStatus;
    private Map<String, Object> metadata;
    private Boolean burnInApplied;
    private LocalDateTime createdAt;
}
