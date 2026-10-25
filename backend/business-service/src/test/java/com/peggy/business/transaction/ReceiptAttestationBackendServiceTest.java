package com.peggy.business.transaction;

import com.peggy.business.transaction.dto.ReceiptAttestationVerifyRequest;
import com.peggy.business.transaction.dto.ReceiptAttestationVerifyResponse;
import com.peggy.business.transaction.service.ReceiptAttestationBackendService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.LocalDateTime;
import java.util.Base64;

import static org.junit.jupiter.api.Assertions.*;

class ReceiptAttestationBackendServiceTest {

    private ReceiptAttestationBackendService service;

    @BeforeEach
    void setUp() {
        service = new ReceiptAttestationBackendService();
    }

    @Test
    void shouldVerifyValidAttestationWithoutImageBytes() {
        ReceiptAttestationVerifyRequest req = ReceiptAttestationVerifyRequest.builder()
                .receiptId("rcpt_1001")
                .sha256Hash("e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
                .deviceId("PEG-DEV-UNIT01")
                .signature("valid_device_sig_abc123")
                .keyId("peggy_attest_v1")
                .attestationTimestamp(LocalDateTime.now())
                .fileSizeBytes(1024L)
                .build();

        ReceiptAttestationVerifyResponse res = service.verifyAndRegister(1L, req);

        assertTrue(res.isValid());
        assertTrue(res.isHashMatches());
        assertTrue(res.isSignatureMatches());
        assertEquals("VERIFIED", res.getProvenanceStatus());
        assertNotNull(res.getVerifiedAt());

        assertTrue(service.getAttestation(1L, "rcpt_1001").isPresent());
    }

    @Test
    void shouldVerifyAndMatchBase64ImageChecksum() throws Exception {
        byte[] payload = "Peggy camera receipt test image content".getBytes(StandardCharsets.UTF_8);
        MessageDigest digest = MessageDigest.getInstance("SHA-256");
        byte[] hash = digest.digest(payload);
        StringBuilder sb = new StringBuilder();
        for (byte b : hash) {
            sb.append(String.format("%02x", b));
        }
        String expectedSha256 = sb.toString();

        ReceiptAttestationVerifyRequest req = ReceiptAttestationVerifyRequest.builder()
                .receiptId("rcpt_1002")
                .sha256Hash(expectedSha256)
                .deviceId("PEG-DEV-UNIT02")
                .signature("valid_sig")
                .keyId("peggy_attest_v1")
                .attestationTimestamp(LocalDateTime.now())
                .fileSizeBytes((long) payload.length)
                .imageBase64(Base64.getEncoder().encodeToString(payload))
                .build();

        ReceiptAttestationVerifyResponse res = service.verifyAndRegister(1L, req);

        assertTrue(res.isValid());
        assertTrue(res.isHashMatches());
        assertEquals(expectedSha256, res.getCalculatedHash());
        assertEquals("VERIFIED", res.getProvenanceStatus());
    }

    @Test
    void shouldFailVerificationWhenImageBytesDoNotMatchExpectedSha256() {
        byte[] payload = "Original image bytes".getBytes(StandardCharsets.UTF_8);

        ReceiptAttestationVerifyRequest req = ReceiptAttestationVerifyRequest.builder()
                .receiptId("rcpt_1003")
                .sha256Hash("tampered_hash_that_does_not_match_bytes")
                .deviceId("PEG-DEV-UNIT03")
                .signature("valid_sig")
                .attestationTimestamp(LocalDateTime.now())
                .fileSizeBytes((long) payload.length)
                .imageBase64(Base64.getEncoder().encodeToString(payload))
                .build();

        ReceiptAttestationVerifyResponse res = service.verifyAndRegister(1L, req);

        assertFalse(res.isValid());
        assertFalse(res.isHashMatches());
        assertEquals("TAMPERED", res.getProvenanceStatus());
        assertTrue(res.getMessage().contains("SHA-256 mismatch"));
    }
}
