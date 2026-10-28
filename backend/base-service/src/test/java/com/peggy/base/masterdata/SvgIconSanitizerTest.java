package com.peggy.base.masterdata;

import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.masterdata.controller.IconAssetController;
import com.peggy.base.masterdata.support.SvgIconSanitizer;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import static org.junit.jupiter.api.Assertions.*;

class SvgIconSanitizerTest {
    @Test void stripsActiveAndExternalContentAndNormalizesGeometry() {
        var result = SvgIconSanitizer.sanitize("""
            <svg xmlns="http://www.w3.org/2000/svg" viewBox="10 20 48 24" onload="alert(1)">
              <script>alert(1)</script><foreignObject><div>unsafe</div></foreignObject>
              <image href="https://invalid/image.svg"/><use href="https://invalid/#x"/>
              <style>path {fill:url(https://invalid)}</style>
              <path d="M10 20 L58 44 Z" style="fill:red" onclick="alert(1)" fill="#123456"/>
            </svg>""");
        assertTrue(result.svg().contains("viewBox=\"0 0 24 24\""));
        assertTrue(result.svg().contains("matrix(0.5 0 0 0.5 -5.0 -4.0)"));
        assertFalse(result.svg().contains("alert"));
        assertFalse(result.svg().contains("https:"));
        assertFalse(result.svg().contains("style"));
        assertTrue(result.removed().contains("element:script"));
        assertTrue(result.removed().contains("attribute:onload"));
        assertTrue(result.svg().contains("fill=\"#123456\""));
    }

    @Test void fitsWidthHeightAndIsIdempotent() {
        String output = SvgIconSanitizer.sanitize("<svg width=\"48\" height=\"48\"><circle cx=\"24\" cy=\"24\" r=\"20\"/></svg>").svg();
        assertEquals(output, SvgIconSanitizer.sanitize(output).svg());
    }

    @ParameterizedTest
    @ValueSource(strings = {
        "<!DOCTYPE svg [<!ENTITY x SYSTEM 'file:///not-accessed'>]><svg viewBox='0 0 24 24'>&x;</svg>",
        "<svg><script/></svg>", "<svg viewBox='0 0 0 24'><path d='M1 1L2 2'/></svg>",
        "<svg viewBox='0 0 NaN 24'><path d='M1 1L2 2'/></svg>",
        "<svg viewBox='0 0 24 24'><path d='M1 1 L2'/></svg>",
        "<svg viewBox='0 0 24 24'><path d='M,,1,,,2 L3 4'/></svg>",
        "<svg viewBox='0 0 24 24'><path d='L1 1'/></svg>",
        "<svg viewBox='0 0 24 24'><path d='M1 1 A2 2 0 3 0 4 4'/></svg>",
        "<svg viewBox='0 0 24 24'><path d='M1 1 L2 2' fill='url(https://invalid)'/></svg>",
        "<svg viewBox='0 0 24 24'><path d='M1 1 L2 2' transform='translate(1 2 3)'/></svg>",
        "<svg viewBox='0 0 24 24'><rect width='-1' height='2'/></svg>",
        "<svg viewBox='0 0 24 24'><polygon points='1 2 3'/></svg>",
        "<svg viewBox='0 0 24 24'><path d='M1 1 L2 2' opacity='2'/></svg>",
        "<svg xmlns='https://invalid' viewBox='0 0 24 24'><path d='M1 1L2 2'/></svg>",
        "<svg viewBox='0 0 24 24'><foreignObject><svg><path d='M1 1L2 2'/></svg></foreignObject></svg>",
        "<svg viewBox='0 0 24 24'><path d='M1 1 L2 2'></svg>"
    })
    void rejectsUnsupportedOrMalformedInput(String source) {
        assertThrows(BusinessException.class, () -> SvgIconSanitizer.sanitize(source));
    }

    @Test void enforcesResourceLimits() {
        assertThrows(BusinessException.class, () -> SvgIconSanitizer.sanitize(" ".repeat(131073)));
        assertThrows(BusinessException.class, () -> SvgIconSanitizer.sanitize(
                "<svg viewBox='0 0 24 24'>" + "<circle r='1'/>".repeat(256) + "</svg>"));
        assertThrows(BusinessException.class, () -> SvgIconSanitizer.sanitize(
                "<svg viewBox='0 0 24 24'>" + "<g>".repeat(17) + "<circle r='1'/>" + "</g>".repeat(17) + "</svg>"));
    }

    @Test void preservesSafeRasterReferencesAndRejectsBypasses() {
        assertEquals("/assets/logo.png", SvgIconSanitizer.sanitizeReference("/assets/logo.png"));
        assertEquals("https://example.invalid/logo.jpg", SvgIconSanitizer.sanitizeReference("https://example.invalid/logo.jpg"));
        for (String value : new String[]{"javascript:alert(1)", "//invalid/logo.png", "data:image/svg+xml;base64,abc",
                "https://invalid/external.svg", "data:image/png;base64,AAAA", "/image.svg"}) {
            assertThrows(BusinessException.class, () -> SvgIconSanitizer.sanitizeReference(value));
        }
    }

    @Test void acceptsBoundedPngAndRejectsOversizedDimensions() throws Exception {
        var image = new java.awt.image.BufferedImage(24, 24, java.awt.image.BufferedImage.TYPE_INT_ARGB);
        var bytes = new java.io.ByteArrayOutputStream();
        javax.imageio.ImageIO.write(image, "png", bytes);
        String data = "data:image/png;base64," + java.util.Base64.getEncoder().encodeToString(bytes.toByteArray());
        assertEquals(data, SvgIconSanitizer.sanitizeReference(data));
        assertThrows(BusinessException.class, () -> SvgIconSanitizer.sanitizeReference(data.replace("image/png", "image/jpeg")));
        bytes.reset();
        javax.imageio.ImageIO.write(new java.awt.image.BufferedImage(1025, 1, java.awt.image.BufferedImage.TYPE_INT_ARGB), "png", bytes);
        String oversized = "data:image/png;base64," + java.util.Base64.getEncoder().encodeToString(bytes.toByteArray());
        assertThrows(BusinessException.class, () -> SvgIconSanitizer.sanitizeReference(oversized));
    }

    @Test void catalogContainsOnlyCanonicalIcons() {
        var assets = new IconAssetController().list().getData();
        assertEquals(8, assets.size());
        for (var asset : assets) {
            assertEquals(asset.svg(), SvgIconSanitizer.sanitize(asset.svg()).svg());
        }
    }
}
