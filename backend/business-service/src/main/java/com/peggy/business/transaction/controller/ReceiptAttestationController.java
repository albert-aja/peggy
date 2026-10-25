package com.peggy.business.transaction.controller;

import com.peggy.business.transaction.dto.ReceiptAttestationDto;
import com.peggy.business.transaction.dto.ReceiptAttestationVerifyRequest;
import com.peggy.business.transaction.dto.ReceiptAttestationVerifyResponse;
import com.peggy.business.transaction.service.ReceiptAttestationBackendService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Controller exposing endpoints for verifying and querying offline cryptographic receipt attestations.
 */
@RestController
@RequestMapping("/api/receipts/attestation")
@RequiredArgsConstructor
public class ReceiptAttestationController {

    private final ReceiptAttestationBackendService attestationService;

    @PostMapping("/verify")
    public BaseResponse<ReceiptAttestationVerifyResponse> verifyAttestation(
            @RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
            @Valid @RequestBody ReceiptAttestationVerifyRequest request) {
        return BaseResponse.ok(attestationService.verifyAndRegister(userId, request));
    }

    @GetMapping("/{receiptId}")
    public BaseResponse<ReceiptAttestationDto> getAttestation(
            @RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
            @PathVariable String receiptId) {
        return attestationService.getAttestation(userId, receiptId)
                .map(BaseResponse::ok)
                .orElse(BaseResponse.ok(null));
    }

    @GetMapping
    public BaseResponse<List<ReceiptAttestationDto>> listAttestations(
            @RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId) {
        return BaseResponse.ok(attestationService.listUserAttestations(userId));
    }
}
