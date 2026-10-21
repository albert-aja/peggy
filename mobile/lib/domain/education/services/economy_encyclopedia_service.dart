import 'package:peggy/domain/education/models/economy_concept_model.dart';

class EconomyEncyclopediaService {
  static final List<EconomyConcept> _concepts = [
    const EconomyConcept(
      id: 'concept_inflation',
      slug: 'inflation',
      title: 'Inflation',
      category: 'Macroeconomics',
      shortDescription: 'The general increase in prices and gradual fall in the purchasing value of money.',
      definition:
          'Inflation is the rate at which the general level of prices for goods and services rises, eroding purchasing power over time. Central banks usually target a mild rate (~2%) to encourage economic activity without destabilizing the currency.',
      readTimeMinutes: 4,
      tags: ['prices', 'money', 'purchasing power', 'central banks', 'cpi'],
      relatedConceptIds: ['concept_purchasing_power', 'concept_interest_rates', 'concept_monetary_policy'],
      relatedEventIds: ['event_1970s_inflation', 'event_covid_crash'],
      linkedLessonIds: [1, 2],
      sections: [
        ConceptSection(
          type: ConceptSectionType.whyItMatters,
          heading: 'Why Inflation Matters to You',
          content:
              'If prices rise faster than your income or savings returns, you lose purchasing power every year. \$100 kept in cash today will buy fewer groceries ten years from now.',
          bulletPoints: [
            'Erodes idle cash savings without compound returns.',
            'Reduces real debt burden for borrowers while penalizing fixed-income lenders.',
            'Forces central banks to raise interest rates when it runs too hot.',
          ],
        ),
        ConceptSection(
          type: ConceptSectionType.howItWorks,
          heading: 'How Inflation Happens',
          content:
              'Economists typically classify inflation into Demand-Pull (too much money chasing too few goods) and Cost-Push (supply shocks making raw materials, energy, or wages significantly more expensive).',
        ),
        ConceptSection(
          type: ConceptSectionType.realWorldExample,
          heading: 'Real-World Example',
          content:
              'In the 1970s, OPEC oil embargoes quadrupled crude oil prices, raising transport and manufacturing costs globally and producing widespread double-digit inflation.',
        ),
        ConceptSection(
          type: ConceptSectionType.commonMisconceptions,
          heading: 'Common Misconceptions',
          content:
              'Myth: "Zero inflation or deflation is the ideal economic state." Reality: Deflation leads consumers to postpone purchases, triggering recessionary spirals and unemployment.',
        ),
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Peggy Insight',
          content:
              'Keep emergency reserves safe and liquid, but allocate long-term wealth into productive assets or interest-yielding accounts that historically outpace consumer inflation.',
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_gdp',
      slug: 'gdp',
      title: 'Gross Domestic Product (GDP)',
      category: 'Macroeconomics',
      shortDescription: 'The total monetary value of all finished goods and services produced within a country.',
      definition:
          'GDP measures the size and health of a nation\'s economy over a specific time period. It can be measured through expenditure: GDP = Consumption + Investment + Government Spending + (Exports - Imports).',
      readTimeMinutes: 3,
      tags: ['economy', 'growth', 'output', 'production', 'recession'],
      relatedConceptIds: ['concept_recession', 'concept_fiscal_policy'],
      relatedEventIds: ['event_great_depression', 'event_2008_gfc'],
      linkedLessonIds: [3],
      sections: [
        ConceptSection(
          type: ConceptSectionType.whyItMatters,
          heading: 'Why GDP Is Closely Watched',
          content:
              'GDP growth indicates expanding employment, business profits, and tax revenue. When real GDP contracts for consecutive quarters, the economy enters a technical recession.',
        ),
        ConceptSection(
          type: ConceptSectionType.howItWorks,
          heading: 'Real vs Nominal GDP',
          content:
              'Nominal GDP measures output at current market prices, whereas Real GDP strips out the effect of inflation to reveal actual physical volume changes in production.',
        ),
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Peggy Insight',
          content:
              'A growing GDP creates job security and entrepreneurship tailwinds, but individual financial health depends on your personal savings rate and budget discipline.',
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_interest_rates',
      slug: 'interest-rates',
      title: 'Interest Rates',
      category: 'Monetary & Banking',
      shortDescription: 'The cost of borrowing money or the reward for lending and depositing capital.',
      definition:
          'Interest rates serve as the price of time and risk in the financial system. When central banks set the benchmark policy rate, it cascades through mortgage rates, business loans, and savings account yields.',
      readTimeMinutes: 4,
      tags: ['borrowing', 'lending', 'central banks', 'mortgage', 'yields'],
      relatedConceptIds: ['concept_inflation', 'concept_monetary_policy', 'concept_bonds'],
      relatedEventIds: ['event_1970s_inflation', 'event_japanese_bubble', 'event_2008_gfc'],
      linkedLessonIds: [4, 5],
      sections: [
        ConceptSection(
          type: ConceptSectionType.whyItMatters,
          heading: 'How Rates Impact Borrowers & Savers',
          content:
              'Low interest rates make borrowing inexpensive for homes and business expansion, but punish conservative cash savers. High interest rates cool down runaway borrowing but raise debt repayment burdens.',
        ),
        ConceptSection(
          type: ConceptSectionType.howItWorks,
          heading: 'The Central Bank Lever',
          content:
              'When inflation accelerates, central banks raise the policy rate to make credit tighter. When unemployment rises during a downturn, they cut rates to stimulate lending and investment.',
        ),
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Peggy Insight',
          content:
              'When rates rise, prioritize paying off variable-rate consumer debt and take advantage of higher savings yield rates on your cash pockets.',
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_monetary_policy',
      slug: 'monetary-policy',
      title: 'Monetary Policy',
      category: 'Monetary & Banking',
      shortDescription: 'Actions taken by a nation\'s central bank to control money supply and interest rates.',
      definition:
          'Monetary policy involves setting benchmark interest rates, reserve requirements, and open market operations to achieve price stability, maximum sustainable employment, and balanced economic growth.',
      readTimeMinutes: 4,
      tags: ['central bank', 'fed', 'interest', 'money supply', 'inflation'],
      relatedConceptIds: ['concept_interest_rates', 'concept_quantitative_easing', 'concept_liquidity'],
      relatedEventIds: ['event_1970s_inflation', 'event_2008_gfc', 'event_covid_crash'],
      linkedLessonIds: [5],
      sections: [
        ConceptSection(
          type: ConceptSectionType.whyItMatters,
          heading: 'The Power of the Central Bank',
          content:
              'Unlike elected governments that tax and spend, central banks operate as independent authorities targeting macroeconomic stability through financial liquidity and monetary conditions.',
        ),
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Peggy Insight',
          content:
              'Keep an eye on central bank policy directions—they indicate whether credit conditions are becoming supportive or restrictive across financial markets.',
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_fiscal_policy',
      slug: 'fiscal-policy',
      title: 'Fiscal Policy',
      category: 'Fiscal Policy',
      shortDescription: 'The use of government spending and taxation to influence macroeconomic conditions.',
      definition:
          'Fiscal policy is managed by the executive and legislative branches of government. By adjusting tax rates and public spending (infrastructure, defense, welfare), governments influence aggregate economic demand.',
      readTimeMinutes: 3,
      tags: ['government', 'taxes', 'budget', 'spending', 'stimulus'],
      relatedConceptIds: ['concept_public_debt', 'concept_gdp', 'concept_monetary_policy'],
      relatedEventIds: ['event_great_depression', 'event_euro_debt_crisis', 'event_covid_crash'],
      linkedLessonIds: [3],
      sections: [
        ConceptSection(
          type: ConceptSectionType.whyItMatters,
          heading: 'Deficits and Stimulus',
          content:
              'When government spending exceeds tax receipts, a budget deficit occurs, funded by issuing sovereign bonds. Expansive fiscal stimulus can pull economies out of severe depressions.',
        ),
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Peggy Insight',
          content:
              'Tax laws and public subsidies frequently change with fiscal policy shifts—understanding your tax deductions improves your personal wealth preservation.',
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_recession',
      slug: 'recession',
      title: 'Recession',
      category: 'Macroeconomics',
      shortDescription: 'A significant, widespread contraction in economic activity lasting several months.',
      definition:
          'A recession is characterized by declining GDP, rising unemployment, reduced industrial production, falling wholesale-retail sales, and contracting corporate earnings across the broader economy.',
      readTimeMinutes: 4,
      tags: ['downturn', 'unemployment', 'business cycle', 'gdp', 'crisis'],
      relatedConceptIds: ['concept_gdp', 'concept_liquidity', 'concept_monetary_policy'],
      relatedEventIds: ['event_great_depression', 'event_dotcom_bubble', 'event_2008_gfc'],
      linkedLessonIds: [3],
      sections: [
        ConceptSection(
          type: ConceptSectionType.whyItMatters,
          heading: 'Personal Resilience During Recessions',
          content:
              'Job security and wage growth are challenged during recessions. Individuals with low emergency buffers and heavy consumer debt face the highest financial vulnerability.',
        ),
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Peggy Insight',
          content:
              'Building a 3 to 6-month essential expenses buffer in your Peggy pockets provides psychological peace and practical resilience throughout any recessionary cycle.',
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_bonds',
      slug: 'bonds',
      title: 'Bonds',
      category: 'Markets & Investing',
      shortDescription: 'Fixed-income debt instruments representing a loan made by an investor to a borrower.',
      definition:
          'A bond is an IOU issued by governments or corporations. The issuer promises to pay periodic coupon interest payments and return the principal face value at maturity.',
      readTimeMinutes: 3,
      tags: ['fixed income', 'debt', 'yield', 'coupons', 'investing'],
      relatedConceptIds: ['concept_interest_rates', 'concept_stocks', 'concept_public_debt'],
      relatedEventIds: ['event_euro_debt_crisis'],
      linkedLessonIds: [4],
      sections: [
        ConceptSection(
          type: ConceptSectionType.howItWorks,
          heading: 'The Inverse Relationship with Interest Rates',
          content:
              'When market interest rates rise, existing bond prices fall (because newly issued bonds offer higher coupons). When interest rates fall, existing bond prices rise.',
        ),
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Peggy Insight',
          content:
              'Bonds generally offer lower volatility than equities and steady predictable cash flow, anchoring balanced portfolios.',
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_stocks',
      slug: 'stocks',
      title: 'Stocks & Equities',
      category: 'Markets & Investing',
      shortDescription: 'Securities representing fractional ownership in a corporation.',
      definition:
          'Stockholders own a claim on the company\'s assets and earnings. They benefit from capital appreciation when the share price climbs and potential dividend distributions.',
      readTimeMinutes: 4,
      tags: ['equities', 'shares', 'ownership', 'market cap', 'dividends'],
      relatedConceptIds: ['concept_market_capitalization', 'concept_bonds', 'concept_liquidity'],
      relatedEventIds: ['event_dotcom_bubble', 'event_2008_gfc', 'event_covid_crash'],
      linkedLessonIds: [1],
      sections: [
        ConceptSection(
          type: ConceptSectionType.whyItMatters,
          heading: 'Wealth Generation Over Time',
          content:
              'Over multi-decade horizons, diversified equity indexes (like the S&P 500) have historically outperformed inflation and cash savings, reflecting human innovation and productivity growth.',
        ),
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Peggy Insight',
          content:
              'Invest for the long term with diversified index funds or established businesses. Avoid day trading on short-term market noise.',
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_liquidity',
      slug: 'liquidity',
      title: 'Liquidity',
      category: 'Fundamentals',
      shortDescription: 'The ease and speed with which an asset can be converted into cash without loss of value.',
      definition:
          'Cash is the most liquid asset. Real estate and private equity are illiquid because selling them requires time, fees, and uncertain buyer demand.',
      readTimeMinutes: 3,
      tags: ['cash', 'emergency fund', 'assets', 'solvency', 'markets'],
      relatedConceptIds: ['concept_purchasing_power', 'concept_recession'],
      relatedEventIds: ['event_2008_gfc'],
      linkedLessonIds: [1],
      sections: [
        ConceptSection(
          type: ConceptSectionType.whyItMatters,
          heading: 'Solvency vs Liquidity',
          content:
              'You can own valuable property (high net worth), but if you lack cash to pay tomorrow\'s medical bill or mortgage payment, you face a liquidity crisis.',
        ),
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Peggy Insight',
          content:
              'Always keep liquid funds for unexpected emergencies in a dedicated Peggy cash pocket separate from long-term locked investments.',
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_purchasing_power',
      slug: 'purchasing-power',
      title: 'Purchasing Power',
      category: 'Fundamentals',
      shortDescription: 'The amount of real goods or services that one unit of currency can buy.',
      definition:
          'Purchasing power reflects the real purchasing strength of your money after adjusting for inflation. It determines your actual standard of living rather than your nominal bank balance.',
      readTimeMinutes: 3,
      tags: ['money', 'inflation', 'value', 'lifestyle', 'wealth'],
      relatedConceptIds: ['concept_inflation', 'concept_gdp'],
      relatedEventIds: ['event_1970s_inflation', 'event_nixon_shock'],
      linkedLessonIds: [1],
      sections: [
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Peggy Insight',
          content:
              'Focus on real purchasing power growth, not just nominal numbers. Consistent saving plus prudent investing protects your future lifestyle.',
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_quantitative_easing',
      slug: 'quantitative-easing',
      title: 'Quantitative Easing (QE)',
      category: 'Monetary & Banking',
      shortDescription: 'Unconventional monetary policy where central banks purchase government bonds to inject liquidity.',
      definition:
          'When benchmark interest rates reach near-zero, central banks use QE to expand their balance sheet by purchasing long-term sovereign and mortgage bonds, reducing long-term yields and boosting credit availability.',
      readTimeMinutes: 4,
      tags: ['central bank', 'liquidity', 'stimulus', 'fed', 'balance sheet'],
      relatedConceptIds: ['concept_monetary_policy', 'concept_interest_rates', 'concept_inflation'],
      relatedEventIds: ['event_2008_gfc', 'event_covid_crash'],
      linkedLessonIds: [5],
      sections: [
        ConceptSection(
          type: ConceptSectionType.howItWorks,
          heading: 'How QE Expands Credit',
          content:
              'By buying bonds directly from commercial banks, central banks credit bank reserves, encouraging institutions to lend capital into the real economy.',
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_market_capitalization',
      slug: 'market-capitalization',
      title: 'Market Capitalization',
      category: 'Markets & Investing',
      shortDescription: 'The total market value of a publicly traded company\'s outstanding shares.',
      definition:
          'Market Cap = Total Shares Outstanding × Current Share Price. Companies are generally divided into Large-Cap (\$10B+), Mid-Cap (\$2B-\$10B), and Small-Cap (< \$2B).',
      readTimeMinutes: 3,
      tags: ['stocks', 'valuation', 'investing', 'size', 'shares'],
      relatedConceptIds: ['concept_stocks'],
      relatedEventIds: ['event_dotcom_bubble'],
      linkedLessonIds: [1],
      sections: [
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Peggy Insight',
          content:
              'A low share price (e.g. \$2) does not mean a company is cheap, nor does a \$500 share price mean it is expensive—always assess total market cap and underlying earnings.',
        ),
      ],
    ),
  ];

  static List<EconomyConcept> get all => _concepts;

  static List<String> get categories => [
        'All',
        'Macroeconomics',
        'Monetary & Banking',
        'Markets & Investing',
        'Fiscal Policy',
        'Fundamentals',
      ];

  static EconomyConcept? findById(String id) {
    try {
      return _concepts.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  static List<EconomyConcept> search(String query, {String? category}) {
    final q = query.trim().toLowerCase();
    return _concepts.where((c) {
      if (category != null && category != 'All' && c.category != category) {
        return false;
      }
      if (q.isEmpty) return true;
      return c.title.toLowerCase().contains(q) ||
          c.shortDescription.toLowerCase().contains(q) ||
          c.definition.toLowerCase().contains(q) ||
          c.tags.any((t) => t.toLowerCase().contains(q));
    }).toList();
  }
}
