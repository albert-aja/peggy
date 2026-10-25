package com.peggy.business.deeplink;

import com.peggy.business.deeplink.controller.DeepLinkController;
import com.peggy.business.deeplink.dto.DeepLinkDto;
import com.peggy.business.deeplink.service.DeepLinkService;
import com.peggy.shared.dto.BaseResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

class DeepLinkControllerTest {

    private DeepLinkService deepLinkService;
    private DeepLinkController deepLinkController;

    @BeforeEach
    void setUp() {
        deepLinkService = new DeepLinkService();
        deepLinkController = new DeepLinkController(deepLinkService);
    }

    @Test
    void testResolveCustomSchemeQris() {
        DeepLinkDto.ResolveRequest req = new DeepLinkDto.ResolveRequest("peggy://pay?qris=00020101021226460013ID.CO.MANDIRI&amount=50000");

        BaseResponse<DeepLinkDto.ResolveResponse> response = deepLinkController.resolve(req);

        assertNotNull(response);
        assertTrue(response.isSuccess());
        assertTrue(response.getData().isValid());
        assertEquals("QRIS_PAY", response.getData().getType());
        assertEquals("QRIS Bank Handoff", response.getData().getDestinationTitle());
        assertEquals("50000", response.getData().getParameters().get("amount"));
        assertTrue(response.getData().getCanonicalSchemeUri().startsWith("peggy://pay"));
    }

    @Test
    void testResolveUniversalLinkReferral() {
        DeepLinkDto.ResolveRequest req = new DeepLinkDto.ResolveRequest("https://peggy.app/join?ref=PEGGY-WINNER10");

        BaseResponse<DeepLinkDto.ResolveResponse> response = deepLinkController.resolve(req);

        assertNotNull(response);
        assertTrue(response.isSuccess());
        assertTrue(response.getData().isValid());
        assertEquals("REFERRAL", response.getData().getType());
        assertEquals("PEGGY-WINNER10", response.getData().getParameters().get("ref"));
        assertEquals("https://peggy.app/join?ref=PEGGY-WINNER10", response.getData().getUniversalLink());
    }

    @Test
    void testResolveTransactionDetails() {
        DeepLinkDto.ResolveRequest req = new DeepLinkDto.ResolveRequest("peggy://tx/tx-999-guid");

        BaseResponse<DeepLinkDto.ResolveResponse> response = deepLinkController.resolve(req);

        assertNotNull(response);
        assertTrue(response.isSuccess());
        assertTrue(response.getData().isValid());
        assertEquals("VIEW_TRANSACTION", response.getData().getType());
        assertEquals("tx-999-guid", response.getData().getParameters().get("id"));
    }

    @Test
    void testGenerateDeepLink() {
        DeepLinkDto.GenerateRequest req = new DeepLinkDto.GenerateRequest("REFERRAL", Map.of("ref", "PEGGY-HERO88"));

        BaseResponse<DeepLinkDto.GenerateResponse> response = deepLinkController.generate(req);

        assertNotNull(response);
        assertTrue(response.isSuccess());
        assertEquals("peggy://referral?ref=PEGGY-HERO88", response.getData().getCustomSchemeUri());
        assertEquals("https://peggy.app/join?ref=PEGGY-HERO88", response.getData().getUniversalLink());
    }

    @Test
    void testAssetLinksJsonEndpoint() {
        List<Map<String, Object>> assetLinks = deepLinkController.getAssetLinks();

        assertNotNull(assetLinks);
        assertFalse(assetLinks.isEmpty());
        Map<String, Object> entry = assetLinks.get(0);
        assertTrue(entry.containsKey("relation"));
        assertTrue(entry.containsKey("target"));

        @SuppressWarnings("unchecked")
        Map<String, Object> target = (Map<String, Object>) entry.get("target");
        assertEquals("com.peggy.mobile", target.get("package_name"));
    }

    @Test
    void testAppleAppSiteAssociationEndpoint() {
        Map<String, Object> aasa = deepLinkController.getAppleAppSiteAssociation();

        assertNotNull(aasa);
        assertTrue(aasa.containsKey("applinks"));

        @SuppressWarnings("unchecked")
        Map<String, Object> applinks = (Map<String, Object>) aasa.get("applinks");
        assertTrue(applinks.containsKey("details"));
    }
}
