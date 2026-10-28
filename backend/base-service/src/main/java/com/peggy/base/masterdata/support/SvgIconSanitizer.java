package com.peggy.base.masterdata.support;

import com.peggy.base.common.exception.BusinessException;
import org.w3c.dom.*;
import org.xml.sax.InputSource;
import org.xml.sax.SAXParseException;
import org.xml.sax.helpers.DefaultHandler;

import javax.xml.XMLConstants;
import javax.xml.parsers.DocumentBuilderFactory;
import java.io.StringReader;
import java.util.*;
import java.util.regex.Pattern;

/** Deliberately small, self-contained SVG profile supported by flutter_svg. */
public final class SvgIconSanitizer {
    public static final int MAX_BYTES = 131072;
    private static final String NS = "http://www.w3.org/2000/svg";
    private static final Set<String> SHAPES = Set.of("path", "rect", "circle", "ellipse", "line", "polyline", "polygon");
    private static final Set<String> COMMON = Set.of("fill", "stroke", "stroke-width", "stroke-linecap",
            "stroke-linejoin", "stroke-miterlimit", "fill-rule", "clip-rule", "opacity", "fill-opacity", "stroke-opacity", "transform");
    private static final Map<String, Set<String>> GEOMETRY = Map.of(
            "path", Set.of("d"), "rect", Set.of("x", "y", "width", "height", "rx", "ry"),
            "circle", Set.of("cx", "cy", "r"), "ellipse", Set.of("cx", "cy", "rx", "ry"),
            "line", Set.of("x1", "y1", "x2", "y2"), "polyline", Set.of("points"), "polygon", Set.of("points"));
    private static final Pattern NUMBER = Pattern.compile("[-+]?(?:\\d*\\.\\d+|\\d+\\.?\\d*)(?:[eE][-+]?\\d+)?");
    private static final Pattern COLOR = Pattern.compile("(?:#[0-9a-fA-F]{3,4}|#[0-9a-fA-F]{6}|#[0-9a-fA-F]{8}|none|currentColor|black|white|red|green|blue|transparent)");
    private SvgIconSanitizer() {}

    public record Result(String svg, List<String> removed, String profile) {}

    public static Result sanitize(String source) {
        if (source == null || source.isBlank() || source.length() > MAX_BYTES ||
                source.getBytes(java.nio.charset.StandardCharsets.UTF_8).length > MAX_BYTES) throw invalid("SVG must be between 1 and 131072 bytes");
        try {
            var factory = DocumentBuilderFactory.newInstance();
            factory.setNamespaceAware(true);
            factory.setFeature(XMLConstants.FEATURE_SECURE_PROCESSING, true);
            factory.setFeature("http://apache.org/xml/features/disallow-doctype-decl", true);
            factory.setFeature("http://xml.org/sax/features/external-general-entities", false);
            factory.setFeature("http://xml.org/sax/features/external-parameter-entities", false);
            factory.setAttribute(XMLConstants.ACCESS_EXTERNAL_DTD, "");
            factory.setAttribute(XMLConstants.ACCESS_EXTERNAL_SCHEMA, "");
            factory.setXIncludeAware(false);
            factory.setExpandEntityReferences(false);
            var builder = factory.newDocumentBuilder();
            builder.setErrorHandler(new DefaultHandler() {
                @Override public void fatalError(SAXParseException error) throws SAXParseException { throw error; }
                @Override public void error(SAXParseException error) throws SAXParseException { throw error; }
            });
            Element root = builder.parse(new InputSource(new StringReader(source))).getDocumentElement();
            if (!"svg".equals(root.getTagName()) || !validNamespace(root)) throw invalid("Expected an SVG root");
            double[] box = root.hasAttribute("viewBox") ? numbers(root.getAttribute("viewBox")) :
                    new double[]{0, 0, number(root.getAttribute("width")), number(root.getAttribute("height"))};
            if (box.length != 4 || box[2] < 0.001 || box[3] < 0.001) throw invalid("SVG needs a positive viewBox or numeric width and height (minimum 0.001)");
            var removed = new LinkedHashSet<String>();
            int[] counts = {0, 0};
            String content = clean(root, 0, counts, removed);
            if (counts[1] == 0) throw invalid("SVG has no supported drawable geometry");
            double scale = 24 / Math.max(box[2], box[3]);
            double x = (24 - box[2] * scale) / 2 - box[0] * scale;
            double y = (24 - box[3] * scale) / 2 - box[1] * scale;
            if (Math.abs(x) > 1_000_000 || Math.abs(y) > 1_000_000) throw invalid("Normalized SVG transform exceeds bounds");
            if (scale != 1 || x != 0 || y != 0) {
                content = "<g transform=\"matrix(" + scale + " 0 0 " + scale + " " + x + " " + y + ")\">" + content + "</g>";
            }
            return new Result("<svg xmlns=\"" + NS + "\" width=\"24\" height=\"24\" viewBox=\"0 0 24 24\">" + content + "</svg>",
                    List.copyOf(removed), "flutter-svg-static-v1");
        } catch (BusinessException error) {
            throw error;
        } catch (org.xml.sax.SAXException | java.io.IOException error) {
            throw invalid("Malformed SVG XML; DTDs and entities are not allowed");
        } catch (javax.xml.parsers.ParserConfigurationException error) {
            throw new IllegalStateException("Secure SVG parser unavailable", error);
        }
    }

    private static boolean validNamespace(Element element) {
        return element.getNamespaceURI() == null || NS.equals(element.getNamespaceURI());
    }

    private static String clean(Element element, int depth, int[] counts, Set<String> removed) {
        if (++counts[0] > 256 || depth > 16) throw invalid("SVG exceeds 256 elements or 16 levels");
        String tag = element.getTagName();
        if (!validNamespace(element) || !(depth == 0 || tag.equals("g") || SHAPES.contains(tag))) {
            removed.add("element:" + tag);
            return "";
        }
        StringBuilder attributes = new StringBuilder();
        NamedNodeMap attrs = element.getAttributes();
        for (int i = 0; i < attrs.getLength(); i++) {
            Attr attr = (Attr) attrs.item(i);
            String name = attr.getName();
            if (depth == 0 && Set.of("xmlns", "width", "height", "viewBox", "version").contains(name)) continue;
            if (COMMON.contains(name) || GEOMETRY.getOrDefault(tag, Set.of()).contains(name)) {
                validateAttribute(name, attr.getValue());
                attributes.append(" ").append(name).append("=\"").append(attr.getValue().trim()).append("\"");
            } else {
                removed.add("attribute:" + name);
            }
        }
        if (SHAPES.contains(tag)) {
            validateShape(element, tag);
            counts[1]++;
        }
        StringBuilder children = new StringBuilder();
        for (Node node = element.getFirstChild(); node != null; node = node.getNextSibling()) {
            if (node instanceof Element child) children.append(clean(child, depth + 1, counts, removed));
        }
        String outputTag = depth == 0 ? "g" : tag;
        if (depth == 0 && attributes.isEmpty()) return children.toString();
        return "<" + outputTag + attributes + ">" + children + "</" + outputTag + ">";
    }

    private static void validateShape(Element element, String tag) {
        if (tag.equals("path")) validatePath(element.getAttribute("d"));
        if (tag.equals("rect") && (number(element.getAttribute("width")) <= 0 || number(element.getAttribute("height")) <= 0))
            throw invalid("Rectangle needs positive dimensions");
        if (tag.equals("circle") && number(element.getAttribute("r")) <= 0) throw invalid("Circle needs a positive radius");
        if (tag.equals("ellipse") && (number(element.getAttribute("rx")) <= 0 || number(element.getAttribute("ry")) <= 0))
            throw invalid("Ellipse needs positive radii");
        if (tag.equals("polygon") || tag.equals("polyline")) {
            double[] points = numbers(element.getAttribute("points"));
            if (points.length < (tag.equals("polygon") ? 6 : 4) || points.length % 2 != 0) throw invalid("Invalid point pairs");
        }
    }

    private static void validateAttribute(String name, String value) {
        if (name.equals("d")) { validatePath(value); return; }
        if (name.equals("points")) { numbers(value); return; }
        if (name.equals("fill") || name.equals("stroke")) {
            if (!COLOR.matcher(value.trim()).matches()) throw invalid("Use a hex color, basic color, none or currentColor");
            return;
        }
        if (name.equals("transform")) {
            var matcher = Pattern.compile("(matrix|translate|scale|rotate|skewX|skewY)\\s*\\(([^()]*)\\)").matcher(value);
            int end = 0;
            while (matcher.find()) {
                if (!value.substring(end, matcher.start()).matches("[\\s,]*")) throw invalid("Invalid SVG transform");
                int count = numbers(matcher.group(2)).length;
                boolean valid = switch (matcher.group(1)) {
                    case "matrix" -> count == 6;
                    case "rotate" -> count == 1 || count == 3;
                    case "translate", "scale" -> count == 1 || count == 2;
                    default -> count == 1;
                };
                if (!valid) throw invalid("Invalid transform arguments");
                end = matcher.end();
            }
            if (end == 0 || !value.substring(end).isBlank()) throw invalid("Invalid SVG transform");
            return;
        }
        if (Set.of("stroke-linecap", "stroke-linejoin", "fill-rule", "clip-rule").contains(name)) {
            Set<String> allowed = switch (name) {
                case "stroke-linecap" -> Set.of("butt", "round", "square");
                case "stroke-linejoin" -> Set.of("miter", "round", "bevel");
                default -> Set.of("nonzero", "evenodd");
            };
            if (!allowed.contains(value)) throw invalid("Invalid SVG drawing rule");
            return;
        }
        double numeric = number(value);
        if ((name.contains("opacity") && (numeric < 0 || numeric > 1)) ||
                (Set.of("width", "height", "r", "rx", "ry", "stroke-width", "stroke-miterlimit").contains(name) && numeric < 0))
            throw invalid("SVG dimension or opacity out of range");
    }

    private static void validatePath(String value) {
        if (value.isBlank() || value.length() > 65536) throw invalid("Invalid SVG path length");
        var commands = Pattern.compile("([MmLlHhVvCcSsQqTtAaZz])([^MmLlHhVvCcSsQqTtAaZz]*)").matcher(value);
        int end = 0;
        boolean first = true;
        while (commands.find()) {
            if (!value.substring(end, commands.start()).isBlank()) throw invalid("Invalid path command");
            char command = Character.toUpperCase(commands.group(1).charAt(0));
            if (first && command != 'M') throw invalid("Path must start with moveto");
            first = false;
            double[] args = numbers(commands.group(2));
            int arity = switch (command) {
                case 'M', 'L', 'T' -> 2; case 'H', 'V' -> 1; case 'C' -> 6;
                case 'S', 'Q' -> 4; case 'A' -> 7; default -> 0;
            };
            if (arity == 0 ? args.length != 0 : args.length == 0 || args.length % arity != 0)
                throw invalid("Invalid path argument count");
            if (command == 'A') for (int i = 0; i < args.length; i += 7) {
                if (args[i] < 0 || args[i + 1] < 0 || (args[i + 3] != 0 && args[i + 3] != 1) ||
                        (args[i + 4] != 0 && args[i + 4] != 1)) throw invalid("Invalid arc parameters");
            }
            end = commands.end();
        }
        if (first || end != value.length()) throw invalid("Invalid path data");
    }

    private static double[] numbers(String value) {
        var matcher = NUMBER.matcher(value);
        var values = new ArrayList<Double>();
        int end = 0;
        while (matcher.find()) {
            String gap = value.substring(end, matcher.start());
            if (values.isEmpty() ? !gap.isBlank() : !gap.matches("\\s*,?\\s*")) throw invalid("Invalid numeric SVG data");
            values.add(number(matcher.group()));
            end = matcher.end();
        }
        if (!value.substring(end).isBlank()) throw invalid("Invalid numeric SVG data");
        return values.stream().mapToDouble(Double::doubleValue).toArray();
    }

    private static double number(String value) {
        if (!NUMBER.matcher(value).matches()) throw invalid("Expected a finite SVG number");
        double numeric = Double.parseDouble(value);
        if (!Double.isFinite(numeric) || Math.abs(numeric) > 1_000_000) throw invalid("SVG number exceeds bounds");
        return numeric;
    }

    public static String sanitizeReference(String value) {
        if (value == null || value.isBlank()) return value;
        String trimmed = value.trim();
        if (trimmed.startsWith("<")) return sanitize(trimmed).svg();
        if (trimmed.startsWith("data:image/")) {
            if (trimmed.length() > 700000 || !trimmed.matches("data:image/(png|jpeg);base64,[A-Za-z0-9+/=]+"))
                throw invalid("Only PNG/JPEG data images up to 512 KiB are allowed");
            try {
                byte[] bytes = Base64.getDecoder().decode(trimmed.substring(trimmed.indexOf(',') + 1));
                if (bytes.length > 524288) throw invalid("Raster icon exceeds 512 KiB");
                try (var stream = javax.imageio.ImageIO.createImageInputStream(new java.io.ByteArrayInputStream(bytes))) {
                    var readers = javax.imageio.ImageIO.getImageReaders(stream);
                    if (!readers.hasNext()) throw invalid("Invalid raster image");
                    var reader = readers.next();
                    try {
                        reader.setInput(stream);
                        String format = reader.getFormatName().toLowerCase(Locale.ROOT);
                        if (!trimmed.startsWith("data:image/" + (format.equals("jpeg") ? "jpeg" : format) + ";") ||
                                reader.getWidth(0) > 1024 || reader.getHeight(0) > 1024)
                            throw invalid("Raster icon must be PNG/JPEG, at most 1024 by 1024");
                        if (reader.read(0) == null) throw invalid("Raster image cannot be decoded");
                    } finally { reader.dispose(); }
                }
            } catch (java.io.IOException | IllegalArgumentException error) {
                throw invalid("Invalid raster image");
            }
            return trimmed;
        }
        if (trimmed.length() > 2048 || !(trimmed.matches("https://[^\\s<>\"']+") ||
                trimmed.matches("/(?!/)[a-zA-Z0-9_./-]+"))) throw invalid("Use SVG markup, an HTTPS URL or an absolute asset path");
        if (!trimmed.matches("(?i).+\\.(png|jpe?g)(\\?[^<>\"']*)?"))
            throw invalid("Import SVG markup for sanitization; new remote icons must be PNG/JPEG");
        return trimmed;
    }

    private static BusinessException invalid(String message) {
        return new BusinessException("INVALID_SVG_ICON", message);
    }
}
