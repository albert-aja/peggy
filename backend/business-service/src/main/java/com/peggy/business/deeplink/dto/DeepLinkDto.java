package com.peggy.business.deeplink.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.Map;

public class DeepLinkDto {

    @Data
    @Builder
    @NoArgsConstructor
    @AllArgsConstructor
    public static class ResolveRequest {
        private String url;
    }

    @Data
    @Builder
    @NoArgsConstructor
    @AllArgsConstructor
    public static class ResolveResponse {
        private boolean valid;
        private String type;
        private String targetScreen;
        private String canonicalSchemeUri;
        private String universalLink;
        private String destinationTitle;
        private Map<String, String> parameters;
    }

    @Data
    @Builder
    @NoArgsConstructor
    @AllArgsConstructor
    public static class GenerateRequest {
        private String type;
        private Map<String, String> parameters;
    }

    @Data
    @Builder
    @NoArgsConstructor
    @AllArgsConstructor
    public static class GenerateResponse {
        private String type;
        private String customSchemeUri;
        private String universalLink;
        private String webFallbackUrl;
    }
}
