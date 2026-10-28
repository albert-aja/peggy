package com.peggy.base.masterdata.controller;

import com.peggy.base.masterdata.support.SvgIconSanitizer;
import com.peggy.shared.dto.BaseResponse;
import org.springframework.web.bind.annotation.*;
import java.util.List;

@RestController
@RequestMapping("/api/masterdata/icons")
public class IconAssetController {
    public record Asset(String id, String name, String svg) {}
    public record SvgRequest(String svg) {}

    private static Asset asset(String id, String path) {
        return new Asset(id, id, SvgIconSanitizer.sanitize(
                "<svg viewBox=\"0 0 24 24\"><path fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\" d=\"" + path + "\"/></svg>").svg());
    }

    @GetMapping
    public BaseResponse<List<Asset>> list() {
        return BaseResponse.ok(List.of(
                asset("food", "M4 3 V9 Q4 12 7 12 V21 M10 3 V9 Q10 12 7 12 M7 3 V9 M20 3 Q14 8 18 12 H20 V21 Z"),
                asset("transport", "M4 16 H20 V10 L17 5 H7 L4 10 Z M4 10 H20 M7 16 V19 M17 16 V19"),
                asset("shopping", "M4 7 H20 V21 H4 Z M8 7 V5 Q12 -1 16 5 V7"),
                asset("home", "M3 11 L12 3 L21 11 M5 10 V21 H19 V10 M9 21 V14 H15 V21"),
                asset("health", "M9 3 H15 V9 H21 V15 H15 V21 H9 V15 H3 V9 H9 Z"),
                asset("education", "M2 9 L12 4 L22 9 L12 14 Z M6 11 V18 Q12 22 18 18 V11 M22 9 V18"),
                asset("bank", "M3 9 L12 3 L21 9 Z M5 10 V19 M10 10 V19 M14 10 V19 M19 10 V19 M3 21 H21"),
                asset("wallet", "M3 5 H20 V21 H3 Z M3 5 V3 H18 M15 11 H21 V16 H15 Z")
        ));
    }

    @PostMapping("/sanitize")
    public BaseResponse<SvgIconSanitizer.Result> sanitize(@RequestBody SvgRequest request) {
        return BaseResponse.ok(SvgIconSanitizer.sanitize(request.svg()));
    }
}
