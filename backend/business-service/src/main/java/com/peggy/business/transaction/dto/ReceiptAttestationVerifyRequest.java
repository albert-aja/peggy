package com.peggy.business.transaction.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ReceiptAttestationVerifyRequest {
    @NotBlank
    private String receiptId;

    private Long transactionId;

    @NotBlank
    private String sha256Hash;

    private Long fileSizeBytes;

    @NotBlank
    private String deviceId;

    @NotBlank
    private String signature;

    private String keyId;

    private LocalDateTime attestationTimestamp;

    /**
     * Optional base64-encoded receipt bytes to execute live server-side bit-for-bit SHA256 checksum re-computation.
     */
    private String imageBase64;
}
