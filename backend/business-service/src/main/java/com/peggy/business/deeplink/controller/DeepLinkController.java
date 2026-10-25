package com.peggy.business.deeplink.controller;

import com.peggy.business.deeplink.dto.DeepLinkDto;
import com.peggy.business.deeplink.service.DeepLinkService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequiredArgsConstructor
public class DeepLinkController {

    private final DeepLinkService deepLinkService;

    @PostMapping("/api/deeplink/resolve")
    public BaseResponse<DeepLinkDto.ResolveResponse> resolve(@RequestBody DeepLinkDto.ResolveRequest request) {
        return BaseResponse.ok(deepLinkService.resolveDeepLink(request.getUrl()));
    }

    @PostMapping("/api/deeplink/generate")
    public BaseResponse<DeepLinkDto.GenerateResponse> generate(@RequestBody DeepLinkDto.GenerateRequest request) {
        return BaseResponse.ok(deepLinkService.generateDeepLink(request.getType(), request.getParameters()));
    }

    /**
     * Android Digital Asset Links definition for verified App Links
     */
    @GetMapping(value = "/.well-known/assetlinks.json", produces = MediaType.APPLICATION_JSON_VALUE)
    public List<Map<String, Object>> getAssetLinks() {
        return List.of(
                Map.of(
                        "relation", List.of("delegate_permission/common.handle_all_urls"),
                        "target", Map.of(
                                "namespace", "android_app",
                                "package_name", "com.peggy.mobile",
                                "sha256_cert_fingerprints", List.of(
                                        "14:6D:E9:01:F8:85:E1:4E:95:A1:2C:9A:8B:3F:8D:7A:9B:4C:5D:6E:7F:8A:9B:0C:1D:2E:3F:4A:5B:6C:7D:8E"
                                )
                        )
                )
        );
    }

    /**
     * Apple App Site Association definition for iOS Universal Links
     */
    @GetMapping(value = "/.well-known/apple-app-site-association", produces = MediaType.APPLICATION_JSON_VALUE)
    public Map<String, Object> getAppleAppSiteAssociation() {
        return Map.of(
                "applinks", Map.of(
                        "apps", List.of(),
                        "details", List.of(
                                Map.of(
                                        "appID", "ABC123XYZ.com.peggy.mobile",
                                        "paths", List.of("/pay*", "/tx/*", "/pocket/*", "/join*", "/goals*", "/insights*", "/currency*", "/support*")
                                )
                        )
                )
        );
    }
}
