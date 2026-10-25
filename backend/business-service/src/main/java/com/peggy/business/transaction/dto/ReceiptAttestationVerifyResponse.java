package com.peggy.business.transaction.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ReceiptAttestationVerifyResponse {
    private boolean valid;
    private boolean hashMatches;
    private boolean signatureMatches;
    private boolean timestampValid;
    private String calculatedHash;
    private String expectedHash;
    private String receiptId;
    private String deviceId;
    private String provenanceStatus;
    private String message;
    private LocalDateTime verifiedAt;
}
