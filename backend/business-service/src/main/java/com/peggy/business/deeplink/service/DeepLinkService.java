package com.peggy.business.deeplink.service;

import com.peggy.business.deeplink.dto.DeepLinkDto;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.net.URI;
import java.net.URLDecoder;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.*;

@Slf4j
@Service
public class DeepLinkService {

    public DeepLinkDto.ResolveResponse resolveDeepLink(String rawUrl) {
        if (rawUrl == null || rawUrl.isBlank()) {
            return DeepLinkDto.ResolveResponse.builder()
                    .valid(false)
                    .type("UNKNOWN")
                    .targetScreen("Unknown")
                    .canonicalSchemeUri("")
                    .universalLink("")
                    .destinationTitle("Invalid URL")
                    .parameters(Collections.emptyMap())
                    .build();
        }

        try {
            String trimmed = rawUrl.trim();
            URI uri = URI.create(trimmed);

            String scheme = uri.getScheme() != null ? uri.getScheme().toLowerCase() : "";
            String host = uri.getHost() != null ? uri.getHost().toLowerCase() : "";
            String path = uri.getPath() != null ? uri.getPath() : "";
            Map<String, String> params = parseQueryParams(uri.getRawQuery());

            String target = "";
            List<String> segments = new ArrayList<>();
            if (path != null && !path.isEmpty()) {
                String cleanPath = path.replaceAll("^/+", "");
                if (!cleanPath.isEmpty()) {
                    segments.addAll(Arrays.asList(cleanPath.split("/")));
                }
            }

            if ("peggy".equals(scheme)) {
                target = !host.isEmpty() ? host : (!segments.isEmpty() ? segments.get(0) : "");
            } else if (host.contains("peggy.app") || host.contains("peggy.finance")) {
                if (!segments.isEmpty()) {
                    target = segments.get(0).toLowerCase();
                    if (segments.size() > 1) {
                        segments = segments.subList(1, segments.size());
                    } else {
                        segments = Collections.emptyList();
                    }
                }
            } else {
                target = !segments.isEmpty() ? segments.get(0).toLowerCase() : "";
            }

            String type = "UNKNOWN";
            String title = "Peggy Home";
            String targetScreen = "HomeScreen";

            switch (target.toLowerCase()) {
                case "pay":
                case "qris":
                    type = "QRIS_PAY";
                    title = "QRIS Bank Handoff";
                    targetScreen = "QrisScannerScreen / BankHandoff";
                    break;
                case "tx":
                case "transaction":
                    if (!segments.isEmpty() && "create".equalsIgnoreCase(segments.get(0))) {
                        type = "CREATE_TRANSACTION";
                        title = "Add Transaction";
                        targetScreen = "AddTransactionScreen";
                    } else if (!segments.isEmpty()) {
                        type = "VIEW_TRANSACTION";
                        title = "Transaction Details";
                        targetScreen = "TransactionDetailScreen";
                        params.put("id", segments.get(0));
                    } else {
                        type = "CREATE_TRANSACTION";
                        title = "Add Transaction";
                        targetScreen = "AddTransactionScreen";
                    }
                    break;
                case "pocket":
                case "pockets":
                    type = "VIEW_POCKET";
                    title = "Pocket Details";
                    targetScreen = "PocketScreen";
                    if (!segments.isEmpty()) {
                        params.put("id", segments.get(0));
                    }
                    break;
                case "join":
                case "referral":
                case "invite":
                    type = "REFERRAL";
                    title = "Referral & Rewards";
                    targetScreen = "ReferralScreen";
                    if (!segments.isEmpty()) {
                        params.put("code", segments.get(0));
                    }
                    break;
                case "goal":
                case "goals":
                    type = "VIEW_GOAL";
                    title = "Budgets & Goals";
                    targetScreen = "BudgetsGoalsScreen";
                    if (!segments.isEmpty()) {
                        params.put("id", segments.get(0));
                    }
                    break;
                case "insights":
                    type = "INSIGHTS";
                    title = "Financial Insights";
                    targetScreen = "InsightsScreen";
                    break;
                case "currency":
                    type = "CURRENCY";
                    title = "Currency Exchange";
                    targetScreen = "CurrencyExchangeScreen";
                    break;
                case "support":
                    type = "SUPPORT";
                    title = "Support Helpdesk";
                    targetScreen = "SupportCenterScreen";
                    break;
                case "calendar":
                    type = "CALENDAR";
                    title = "Financial Calendar";
                    targetScreen = "CalendarScreen";
                    break;
                case "aquascape":
                    type = "AQUASCAPE";
                    title = "Aquascape Virtual Aquarium";
                    targetScreen = "AquascapeMainScreen";
                    break;
                case "search":
                    type = "SEARCH";
                    title = "Advanced Search";
                    targetScreen = "AdvancedSearchScreen";
                    break;
                default:
                    type = "UNKNOWN";
                    title = "Unknown Target";
                    targetScreen = "HomeScreen";
                    break;
            }

            DeepLinkDto.GenerateResponse gen = generateDeepLink(type, params);

            return DeepLinkDto.ResolveResponse.builder()
                    .valid(!"UNKNOWN".equals(type))
                    .type(type)
                    .targetScreen(targetScreen)
                    .canonicalSchemeUri(gen.getCustomSchemeUri())
                    .universalLink(gen.getUniversalLink())
                    .destinationTitle(title)
                    .parameters(params)
                    .build();

        } catch (Exception e) {
            log.error("Failed to parse deep link: {}", rawUrl, e);
            return DeepLinkDto.ResolveResponse.builder()
                    .valid(false)
                    .type("ERROR")
                    .targetScreen("Unknown")
                    .canonicalSchemeUri("")
                    .universalLink("")
                    .destinationTitle("Parsing Error: " + e.getMessage())
                    .parameters(Collections.emptyMap())
                    .build();
        }
    }

    public DeepLinkDto.GenerateResponse generateDeepLink(String type, Map<String, String> parameters) {
        Map<String, String> params = parameters != null ? parameters : Collections.emptyMap();
        String normalizedType = type != null ? type.toUpperCase() : "UNKNOWN";

        String host = "home";
        String path = "";
        String universalPath = "/home";

        switch (normalizedType) {
            case "QRIS_PAY":
            case "PAY":
                host = "pay";
                universalPath = "/pay";
                break;
            case "CREATE_TRANSACTION":
                host = "tx";
                path = "/create";
                universalPath = "/tx/create";
                break;
            case "VIEW_TRANSACTION":
                host = "tx";
                if (params.containsKey("id")) {
                    path = "/" + params.get("id");
                    universalPath = "/tx/" + params.get("id");
                } else {
                    universalPath = "/tx";
                }
                break;
            case "VIEW_POCKET":
                host = "pocket";
                if (params.containsKey("id")) {
                    path = "/" + params.get("id");
                    universalPath = "/pocket/" + params.get("id");
                } else {
                    universalPath = "/pocket";
                }
                break;
            case "REFERRAL":
                host = "referral";
                universalPath = "/join";
                break;
            case "VIEW_GOAL":
                host = "goals";
                if (params.containsKey("id")) {
                    path = "/" + params.get("id");
                    universalPath = "/goals/" + params.get("id");
                } else {
                    universalPath = "/goals";
                }
                break;
            case "INSIGHTS":
                host = "insights";
                universalPath = "/insights";
                break;
            case "CURRENCY":
                host = "currency";
                universalPath = "/currency";
                break;
            case "SUPPORT":
                host = "support";
                universalPath = "/support";
                break;
            case "CALENDAR":
                host = "calendar";
                universalPath = "/calendar";
                break;
            case "AQUASCAPE":
                host = "aquascape";
                universalPath = "/aquascape";
                break;
            case "SEARCH":
                host = "search";
                universalPath = "/search";
                break;
            default:
                host = "home";
                universalPath = "/home";
                break;
        }

        StringBuilder query = new StringBuilder();
        if (!params.isEmpty()) {
            query.append("?");
            int i = 0;
            for (Map.Entry<String, String> entry : params.entrySet()) {
                if (i++ > 0) query.append("&");
                query.append(URLEncoder.encode(entry.getKey(), StandardCharsets.UTF_8));
                query.append("=");
                query.append(URLEncoder.encode(entry.getValue(), StandardCharsets.UTF_8));
            }
        }

        String customScheme = "peggy://" + host + path + query;
        String universal = "https://peggy.app" + universalPath + query;
        String fallback = "https://peggy.app" + universalPath;

        return DeepLinkDto.GenerateResponse.builder()
                .type(normalizedType)
                .customSchemeUri(customScheme)
                .universalLink(universal)
                .webFallbackUrl(fallback)
                .build();
    }

    private Map<String, String> parseQueryParams(String rawQuery) {
        Map<String, String> result = new HashMap<>();
        if (rawQuery == null || rawQuery.isBlank()) return result;

        String[] pairs = rawQuery.split("&");
        for (String pair : pairs) {
            int idx = pair.indexOf("=");
            if (idx > 0) {
                String key = URLDecoder.decode(pair.substring(0, idx), StandardCharsets.UTF_8);
                String val = URLDecoder.decode(pair.substring(idx + 1), StandardCharsets.UTF_8);
                result.put(key, val);
            }
        }
        return result;
    }
}
