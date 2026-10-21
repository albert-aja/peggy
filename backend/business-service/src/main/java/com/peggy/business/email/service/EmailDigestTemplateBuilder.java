package com.peggy.business.email.service;

import com.peggy.business.email.dto.CategorySpendDTO;
import com.peggy.business.email.dto.MonthlyDigestDTO;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.text.DecimalFormat;
import java.text.DecimalFormatSymbols;
import java.util.List;
import java.util.Locale;

/**
 * Builds responsive, brand-aligned HTML and plain-text email templates for Monthly Financial Digests.
 */
@Component
public class EmailDigestTemplateBuilder {

	/**
	 * Build responsive HTML email template.
	 */
	public String buildHtml(MonthlyDigestDTO digest) {
		String currency = digest.getCurrency() != null ? digest.getCurrency() : "IDR";
		String period = digest.getPeriodTitle() != null ? digest.getPeriodTitle() : "This Month";
		String name = digest.getDisplayName() != null ? digest.getDisplayName() : "Financial Champion";

		StringBuilder sb = new StringBuilder();
		sb.append("<!DOCTYPE html>\n");
		sb.append("<html lang=\"en\">\n");
		sb.append("<head>\n");
		sb.append("  <meta charset=\"UTF-8\">\n");
		sb.append("  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">\n");
		sb.append("  <title>Peggy Monthly Financial Digest - ").append(escapeHtml(period)).append("</title>\n");
		sb.append("</head>\n");
		sb.append("<body style=\"margin:0; padding:0; background-color:#F3F4F6; font-family:-apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; color:#1F2937;\">\n");
		sb.append("  <table border=\"0\" cellpadding=\"0\" cellspacing=\"0\" width=\"100%\" style=\"background-color:#F3F4F6; padding:24px 0;\">\n");
		sb.append("    <tr>\n");
		sb.append("      <td align=\"center\">\n");
		sb.append("        <table border=\"0\" cellpadding=\"0\" cellspacing=\"0\" width=\"600\" style=\"max-width:600px; width:100%; background-color:#FFFFFF; border-radius:16px; overflow:hidden; box-shadow:0 4px 6px -1px rgba(0,0,0,0.1);\">\n");

		// Header
		sb.append("          <tr>\n");
		sb.append("            <td style=\"background:linear-gradient(135deg, #064E3B 0%, #047857 50%, #10B981 100%); padding:36px 32px; text-align:center;\">\n");
		sb.append("              <div style=\"font-size:32px; font-weight:800; color:#FFFFFF; letter-spacing:-0.5px;\">🐷 Peggy</div>\n");
		sb.append("              <div style=\"font-size:14px; text-transform:uppercase; letter-spacing:2px; color:#A7F3D0; margin-top:6px; font-weight:600;\">Monthly Financial Intelligence</div>\n");
		sb.append("              <div style=\"margin-top:16px; font-size:24px; font-weight:700; color:#FFFFFF;\">").append(escapeHtml(period)).append("</div>\n");
		sb.append("            </td>\n");
		sb.append("          </tr>\n");

		// Greeting
		sb.append("          <tr>\n");
		sb.append("            <td style=\"padding:32px 32px 16px 32px;\">\n");
		sb.append("              <h1 style=\"font-size:20px; font-weight:700; color:#111827; margin:0 0 8px 0;\">Hi ").append(escapeHtml(name)).append(",</h1>\n");
		sb.append("              <p style=\"font-size:15px; line-height:1.6; color:#4B5563; margin:0;\">\n");
		sb.append("                Here is your comprehensive financial performance breakdown for <strong>").append(escapeHtml(period)).append("</strong>. ");
		sb.append("Your financial habits are bringing you closer to your long-term goals.\n");
		sb.append("              </p>\n");
		sb.append("            </td>\n");
		sb.append("          </tr>\n");

		// KPI Summary Cards
		sb.append("          <tr>\n");
		sb.append("            <td style=\"padding:16px 32px;\">\n");
		sb.append("              <table border=\"0\" cellpadding=\"0\" cellspacing=\"0\" width=\"100%\">\n");
		sb.append("                <tr>\n");
		// Income Card
		sb.append("                  <td width=\"48%\" style=\"background-color:#ECFDF5; border:1px solid #A7F3D0; border-radius:12px; padding:18px;\">\n");
		sb.append("                    <div style=\"font-size:12px; font-weight:600; text-transform:uppercase; color:#065F46;\">💰 Total Inflow</div>\n");
		sb.append("                    <div style=\"font-size:20px; font-weight:800; color:#047857; margin-top:6px;\">").append(formatMoney(digest.getTotalIncome(), currency)).append("</div>\n");
		sb.append("                  </td>\n");
		sb.append("                  <td width=\"4%\"></td>\n");
		// Expense Card
		sb.append("                  <td width=\"48%\" style=\"background-color:#FEF2F2; border:1px solid #FECACA; border-radius:12px; padding:18px;\">\n");
		sb.append("                    <div style=\"font-size:12px; font-weight:600; text-transform:uppercase; color:#991B1B;\">💳 Total Outflow</div>\n");
		sb.append("                    <div style=\"font-size:20px; font-weight:800; color:#DC2626; margin-top:6px;\">").append(formatMoney(digest.getTotalExpense(), currency)).append("</div>\n");
		sb.append("                  </td>\n");
		sb.append("                </tr>\n");
		sb.append("                <tr><td colspan=\"3\" style=\"height:12px;\"></td></tr>\n");
		sb.append("                <tr>\n");
		// Net Savings Card
		sb.append("                  <td width=\"48%\" style=\"background-color:#EFF6FF; border:1px solid #BFDBFE; border-radius:12px; padding:18px;\">\n");
		sb.append("                    <div style=\"font-size:12px; font-weight:600; text-transform:uppercase; color:#1E40AF;\">📈 Net Savings</div>\n");
		sb.append("                    <div style=\"font-size:20px; font-weight:800; color:#2563EB; margin-top:6px;\">").append(formatMoney(digest.getNetSavings(), currency)).append("</div>\n");
		sb.append("                  </td>\n");
		sb.append("                  <td width=\"4%\"></td>\n");
		// Savings Rate Card
		sb.append("                  <td width=\"48%\" style=\"background-color:#F5F3FF; border:1px solid #DDD6FE; border-radius:12px; padding:18px;\">\n");
		sb.append("                    <div style=\"font-size:12px; font-weight:600; text-transform:uppercase; color:#5B21B6;\">🎯 Savings Rate</div>\n");
		BigDecimal rate = digest.getSavingsRate() != null ? digest.getSavingsRate() : BigDecimal.ZERO;
		sb.append("                    <div style=\"font-size:20px; font-weight:800; color:#7C3AED; margin-top:6px;\">").append(rate.toPlainString()).append("%</div>\n");
		sb.append("                  </td>\n");
		sb.append("                </tr>\n");
		sb.append("              </table>\n");
		sb.append("            </td>\n");
		sb.append("          </tr>\n");

		// Financial Health Score & Badge
		sb.append("          <tr>\n");
		sb.append("            <td style=\"padding:12px 32px;\">\n");
		sb.append("              <div style=\"background-color:#F8FAFC; border:1px solid #E2E8F0; border-radius:12px; padding:18px; text-align:center;\">\n");
		sb.append("                <div style=\"font-size:12px; font-weight:700; text-transform:uppercase; color:#64748B;\">Peggy Financial Health Score</div>\n");
		sb.append("                <div style=\"font-size:36px; font-weight:900; color:#10B981; margin:6px 0;\">").append(digest.getFinancialHealthScore() != null ? digest.getFinancialHealthScore() : 80).append(" <span style=\"font-size:18px; color:#94A3B8; font-weight:500;\">/ 100</span></div>\n");
		sb.append("                <span style=\"display:inline-block; padding:4px 12px; background-color:#D1FAE5; color:#065F46; border-radius:9999px; font-size:12px; font-weight:700;\">").append(escapeHtml(digest.getFinancialHealthBadge() != null ? digest.getFinancialHealthBadge() : "Financially Resilient")).append("</span>\n");
		sb.append("              </div>\n");
		sb.append("            </td>\n");
		sb.append("          </tr>\n");

		// Top Categories
		List<CategorySpendDTO> topCats = digest.getTopCategories();
		if (topCats != null && !topCats.isEmpty()) {
			sb.append("          <tr>\n");
			sb.append("            <td style=\"padding:16px 32px;\">\n");
			sb.append("              <h3 style=\"font-size:16px; font-weight:700; color:#111827; margin:0 0 16px 0;\">📊 Top Spending Categories</h3>\n");
			sb.append("              <table border=\"0\" cellpadding=\"0\" cellspacing=\"0\" width=\"100%\">\n");
			for (CategorySpendDTO cat : topCats) {
				sb.append("                <tr>\n");
				sb.append("                  <td style=\"padding-bottom:12px;\">\n");
				sb.append("                    <div style=\"display:flex; justify-content:space-between; margin-bottom:4px;\">\n");
				sb.append("                      <span style=\"font-size:14px; font-weight:600; color:#374151;\">").append(escapeHtml(cat.getCategoryName())).append("</span>\n");
				sb.append("                      <span style=\"font-size:14px; font-weight:700; color:#111827;\">").append(formatMoney(cat.getAmount(), currency)).append(" (").append(cat.getPercentage() != null ? cat.getPercentage() : 0).append("%)</span>\n");
				sb.append("                    </div>\n");
				sb.append("                    <div style=\"background-color:#E5E7EB; border-radius:9999px; height:8px; overflow:hidden; width:100%;\">\n");
				BigDecimal pct = cat.getPercentage() != null ? cat.getPercentage() : BigDecimal.ZERO;
				int widthPct = Math.min(100, Math.max(5, pct.intValue()));
				sb.append("                      <div style=\"background-color:#10B981; height:8px; border-radius:9999px; width:").append(widthPct).append("%;\"></div>\n");
				sb.append("                    </div>\n");
				sb.append("                  </td>\n");
				sb.append("                </tr>\n");
			}
			sb.append("              </table>\n");
			sb.append("            </td>\n");
			sb.append("          </tr>\n");
		}

		// AI & Financial Insights Summary
		if (digest.getKeyInsightSummary() != null && !digest.getKeyInsightSummary().isBlank()) {
			sb.append("          <tr>\n");
			sb.append("            <td style=\"padding:16px 32px;\">\n");
			sb.append("              <div style=\"background-color:#F0FDF4; border-left:4px solid #10B981; padding:16px; border-radius:8px;\">\n");
			sb.append("                <div style=\"font-size:14px; font-weight:700; color:#065F46; margin-bottom:6px;\">💡 Peggy AI Smart Insight</div>\n");
			sb.append("                <div style=\"font-size:14px; line-height:1.5; color:#1F2937;\">").append(escapeHtml(digest.getKeyInsightSummary())).append("</div>\n");
			sb.append("              </div>\n");
			sb.append("            </td>\n");
			sb.append("          </tr>\n");
		}

		// Actionable Tips
		List<String> tips = digest.getActionableTips();
		if (tips != null && !tips.isEmpty()) {
			sb.append("          <tr>\n");
			sb.append("            <td style=\"padding:12px 32px 24px 32px;\">\n");
			sb.append("              <div style=\"font-size:14px; font-weight:700; color:#374151; margin-bottom:8px;\">🎯 Recommended Actions For Next Month:</div>\n");
			sb.append("              <ul style=\"margin:0; padding-left:20px; color:#4B5563; font-size:14px; line-height:1.6;\">\n");
			for (String tip : tips) {
				sb.append("                <li>").append(escapeHtml(tip)).append("</li>\n");
			}
			sb.append("              </ul>\n");
			sb.append("            </td>\n");
			sb.append("          </tr>\n");
		}

		// Call to action button
		sb.append("          <tr>\n");
		sb.append("            <td align=\"center\" style=\"padding:16px 32px 36px 32px;\">\n");
		sb.append("              <a href=\"https://peggy.app\" target=\"_blank\" style=\"display:inline-block; background-color:#10B981; color:#FFFFFF; text-decoration:none; padding:14px 32px; font-size:15px; font-weight:700; border-radius:10px; box-shadow:0 2px 4px rgba(16,185,129,0.3);\">Open Peggy App</a>\n");
		sb.append("            </td>\n");
		sb.append("          </tr>\n");

		// Footer
		sb.append("          <tr>\n");
		sb.append("            <td style=\"background-color:#F9FAFB; border-top:1px solid #E5E7EB; padding:24px 32px; text-align:center;\">\n");
		sb.append("              <div style=\"font-size:12px; color:#6B7280; line-height:1.5;\">\n");
		sb.append("                You received this monthly digest because you have an active Peggy account with digest preferences enabled.<br>\n");
		sb.append("                You can update your frequency or unsubscribe anytime in <strong>Peggy App &gt; Settings &gt; Email Notifications</strong>.\n");
		sb.append("              </div>\n");
		sb.append("              <div style=\"font-size:11px; color:#9CA3AF; margin-top:12px;\">\n");
		sb.append("                &copy; ").append(java.time.Year.now().getValue()).append(" Peggy Financial Technologies Inc. All rights reserved.\n");
		sb.append("              </div>\n");
		sb.append("            </td>\n");
		sb.append("          </tr>\n");

		sb.append("        </table>\n");
		sb.append("      </td>\n");
		sb.append("    </tr>\n");
		sb.append("  </table>\n");
		sb.append("</body>\n");
		sb.append("</html>\n");

		return sb.toString();
	}

	/**
	 * Build clean plain-text version for email clients that do not support HTML.
	 */
	public String buildText(MonthlyDigestDTO digest) {
		String currency = digest.getCurrency() != null ? digest.getCurrency() : "IDR";
		String period = digest.getPeriodTitle() != null ? digest.getPeriodTitle() : "This Month";
		String name = digest.getDisplayName() != null ? digest.getDisplayName() : "User";

		StringBuilder sb = new StringBuilder();
		sb.append("====================================================\n");
		sb.append("PEGGY MONTHLY FINANCIAL DIGEST - ").append(period).append("\n");
		sb.append("====================================================\n\n");
		sb.append("Hi ").append(name).append(",\n\n");
		sb.append("Here is your monthly financial performance snapshot:\n\n");
		sb.append("• Total Inflow (Income): ").append(formatMoney(digest.getTotalIncome(), currency)).append("\n");
		sb.append("• Total Outflow (Expense): ").append(formatMoney(digest.getTotalExpense(), currency)).append("\n");
		sb.append("• Net Savings: ").append(formatMoney(digest.getNetSavings(), currency)).append("\n");
		BigDecimal rate = digest.getSavingsRate() != null ? digest.getSavingsRate() : BigDecimal.ZERO;
		sb.append("• Savings Rate: ").append(rate.toPlainString()).append("%\n");
		sb.append("• Financial Health Score: ").append(digest.getFinancialHealthScore() != null ? digest.getFinancialHealthScore() : 80).append("/100 (").append(digest.getFinancialHealthBadge()).append(")\n\n");

		if (digest.getTopCategories() != null && !digest.getTopCategories().isEmpty()) {
			sb.append("TOP SPENDING CATEGORIES:\n");
			for (CategorySpendDTO cat : digest.getTopCategories()) {
				sb.append("- ").append(cat.getCategoryName()).append(": ")
						.append(formatMoney(cat.getAmount(), currency))
						.append(" (").append(cat.getPercentage()).append("%)\n");
			}
			sb.append("\n");
		}

		if (digest.getKeyInsightSummary() != null && !digest.getKeyInsightSummary().isBlank()) {
			sb.append("AI SMART INSIGHT:\n");
			sb.append(digest.getKeyInsightSummary()).append("\n\n");
		}

		if (digest.getActionableTips() != null && !digest.getActionableTips().isEmpty()) {
			sb.append("RECOMMENDED ACTIONS:\n");
			for (String tip : digest.getActionableTips()) {
				sb.append("• ").append(tip).append("\n");
			}
			sb.append("\n");
		}

		sb.append("Open the Peggy app for more details: https://peggy.app\n\n");
		sb.append("To adjust email settings, visit Settings > Email Notifications in the app.\n");
		return sb.toString();
	}

	public static String formatMoney(BigDecimal amount, String currency) {
		if (amount == null) amount = BigDecimal.ZERO;
		DecimalFormatSymbols symbols = new DecimalFormatSymbols(Locale.US);
		symbols.setGroupingSeparator(',');
		symbols.setDecimalSeparator('.');
		DecimalFormat df = new DecimalFormat("#,##0.00", symbols);
		if ("IDR".equalsIgnoreCase(currency)) {
			DecimalFormat idrDf = new DecimalFormat("#,##0", symbols);
			return "Rp " + idrDf.format(amount);
		}
		return currency + " " + df.format(amount);
	}

	private static String escapeHtml(String str) {
		if (str == null) return "";
		return str.replace("&", "&amp;")
				.replace("<", "&lt;")
				.replace(">", "&gt;")
				.replace("\"", "&quot;")
				.replace("'", "&#39;");
	}
}
