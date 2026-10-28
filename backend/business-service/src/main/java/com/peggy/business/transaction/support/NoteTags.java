package com.peggy.business.transaction.support;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.peggy.business.common.exception.BusinessException;

import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.regex.Pattern;

/** Storage-free hashtags shared by transaction search and reporting. */
public final class NoteTags {
    private static final ObjectMapper JSON = new ObjectMapper();
    private static final Pattern TAG = Pattern.compile(
            "(?<![\\p{L}\\p{N}_#&/])#([\\p{L}\\p{N}_]{1,40})(?![\\p{L}\\p{N}_])");
    private static final Pattern LETTER = Pattern.compile("\\p{L}");

    private NoteTags() {}

    public static String normalize(String tag) {
        return tag.trim().replaceFirst("^#+", "").toLowerCase(Locale.ROOT);
    }

    public static List<String> extract(String text) {
        var tags = new LinkedHashSet<String>();
        if (text != null) {
            var matcher = TAG.matcher(text);
            while (matcher.find()) {
                if (LETTER.matcher(matcher.group(1)).find()) {
                    tags.add(matcher.group(1).toLowerCase(Locale.ROOT));
                }
            }
        }
        return new ArrayList<>(tags);
    }

    public static JsonNode metadata(String raw) {
        if (raw == null || raw.isBlank()) return JSON.createObjectNode();
        try {
            JsonNode node = JSON.readTree(raw);
            if (!node.isObject()) {
                throw new BusinessException("INVALID_METADATA", "Transaction metadata must be a JSON object");
            }
            return node;
        } catch (JsonProcessingException e) {
            throw new BusinessException("INVALID_METADATA", "Invalid transaction metadata JSON");
        }
    }

    public static String withDescription(String raw, String description) {
        if (description == null) return raw;
        ObjectNode node = (ObjectNode) metadata(raw);
        node.put("description", description);
        return node.toString();
    }

    public static String description(String raw) {
        return metadata(raw).path("description").asText("");
    }

    public static List<String> fromMetadata(String raw) {
        JsonNode node = metadata(raw);
        var tags = new LinkedHashSet<>(extract(node.path("description").asText("")));
        for (JsonNode split : node.path("splits")) {
            tags.addAll(extract(split.path("note").asText("")));
        }
        return new ArrayList<>(tags);
    }

    public static boolean matches(List<String> actual, List<String> requested, boolean all) {
        if (requested == null || requested.isEmpty()) return true;
        var normalized = requested.stream().map(NoteTags::normalize);
        return all ? normalized.allMatch(actual::contains) : normalized.anyMatch(actual::contains);
    }
}
