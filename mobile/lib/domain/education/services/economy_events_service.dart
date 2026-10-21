import 'package:peggy/domain/education/models/economy_event_model.dart';

class EconomyEventsService {
  static final List<EconomyEvent> _events = [
    const EconomyEvent(
      id: 'event_great_depression',
      slug: 'great-depression',
      title: 'The Great Depression',
      category: 'Systemic Crisis',
      startYear: 1929,
      endYear: 1939,
      geographicScope: 'Worldwide (Origin: United States)',
      summary:
          'The worst economic downturn in modern industrialized history, triggered by the Wall Street stock market crash of October 1929 and aggravated by widespread bank failures and deflation.',
      causes:
          'Rampant margin debt speculation in the late 1920s, catastrophic agricultural oversupply, lack of deposit insurance leading to cascading bank runs, and restrictive Federal Reserve monetary tightening.',
      consequences:
          'Global GDP contracted by 15%, US unemployment reached 25%, and international trade collapsed by over 50%. Led to the creation of the SEC, FDIC deposit insurance, and Social Security in the United States.',
      relatedConceptIds: ['concept_gdp', 'concept_recession', 'concept_fiscal_policy'],
      linkedLessonIds: [3],
      milestones: [
        EventMilestone(
          dateLabel: 'Oct 24, 1929',
          title: 'Black Thursday Crash',
          description: 'Record panic selling hits the New York Stock Exchange, wiping out billions in margin equity.',
        ),
        EventMilestone(
          dateLabel: '1930 – 1933',
          title: 'Cascading Banking Panics',
          description: 'Over 9,000 American commercial banks fail as terrified depositors line up to withdraw cash.',
        ),
        EventMilestone(
          dateLabel: '1933',
          title: 'The New Deal & Banking Act',
          description: 'FDIC created to insure bank deposits; Glass-Steagall separates commercial banking from speculative investment.',
        ),
      ],
    ),
    const EconomyEvent(
      id: 'event_nixon_shock',
      slug: 'nixon-shock-1971',
      title: '1971 Suspension of Dollar-Gold Convertibility',
      category: 'Monetary Shift',
      startYear: 1971,
      endYear: 1971,
      geographicScope: 'Global (United States / Bretton Woods)',
      summary:
          'President Richard Nixon unilaterally cancelled direct convertibility of the United States dollar into gold, permanently ending the 1944 Bretton Woods fixed exchange rate system.',
      causes:
          'Heavy US spending on the Vietnam War and domestic programs led to massive dollar inflation. Foreign governments, led by France, began demanding physical gold redemption for their US dollar reserves.',
      consequences:
          'Transitioned all major world currencies to pure floating fiat money systems backed solely by government decree and market confidence. Gold soared from \$35/oz to over \$800/oz by 1980.',
      relatedConceptIds: ['concept_inflation', 'concept_purchasing_power', 'concept_monetary_policy'],
      linkedLessonIds: [2],
      milestones: [
        EventMilestone(
          dateLabel: 'Aug 15, 1971',
          title: 'The Nixon Address',
          description: 'Nixon announces "temporary" closure of the gold window and a 90-day freeze on wages and prices.',
        ),
        EventMilestone(
          dateLabel: '1973',
          title: 'Birth of Modern Floating Currencies',
          description: 'The Smithsonian Agreement collapses, and world currencies begin freely floating against each other.',
        ),
      ],
    ),
    const EconomyEvent(
      id: 'event_1970s_inflation',
      slug: '1970s-inflation-volcker',
      title: 'The 1970s Stagflation & The Volcker Shock',
      category: 'Inflation Crisis',
      startYear: 1973,
      endYear: 1982,
      geographicScope: 'United States & Developed Economies',
      summary:
          'A prolonged decade of high inflation combined with stagnant economic growth ("stagflation"), ended only when Federal Reserve Chairman Paul Volcker dramatically hiked interest rates to 20%.',
      causes:
          'Dual OPEC oil embargo shocks (1973 and 1979) severely restricted energy supply, while loose monetary policy failed to anchor long-term consumer inflation expectations.',
      consequences:
          'Taught modern central banks that price stability is essential. Volcker\'s rate hikes caused a painful recession in 1981–1982, but successfully stamped out runaway inflation for four decades.',
      relatedConceptIds: ['concept_inflation', 'concept_interest_rates', 'concept_monetary_policy'],
      linkedLessonIds: [2, 4],
      milestones: [
        EventMilestone(
          dateLabel: '1973',
          title: 'First OPEC Oil Embargo',
          description: 'Oil prices quadruple overnight, sparking cost-push inflation in gasoline and consumer goods.',
        ),
        EventMilestone(
          dateLabel: '1979 – 1981',
          title: 'Volcker Hikes Fed Funds to 20%',
          description: 'The Federal Reserve aggressively tightens credit, willing to endure a recession to crush inflation expectations.',
        ),
      ],
    ),
    const EconomyEvent(
      id: 'event_japanese_bubble',
      slug: 'japanese-asset-bubble',
      title: 'The Japanese Asset Price Bubble',
      category: 'Asset Bubble',
      startYear: 1986,
      endYear: 1991,
      geographicScope: 'Japan',
      summary:
          'An extraordinary speculative boom in Japanese real estate and stock markets where the land under the Tokyo Imperial Palace was famously valued higher than all of California.',
      causes:
          'Rapid financial deregulation, excessive bank lending collateralized by real estate, and low interest rates following the 1985 Plaza Accord.',
      consequences:
          'The Nikkei 225 plunged from nearly 39,000 in 1989 to under 15,000 by 1992. Ushered in Japan\'s "Lost Decades" of persistent deflation and slow growth.',
      relatedConceptIds: ['concept_interest_rates', 'concept_liquidity', 'concept_stocks'],
      linkedLessonIds: [4],
      milestones: [
        EventMilestone(
          dateLabel: 'Dec 1989',
          title: 'Nikkei Hits Peak of 38,915',
          description: 'Japanese stock index peaks at unprecedented price-to-earnings multiples.',
        ),
        EventMilestone(
          dateLabel: '1990 – 1992',
          title: 'The Bubble Bursts',
          description: 'Bank of Japan sharply hikes rates; real estate prices collapse by up to 80% over the next decade.',
        ),
      ],
    ),
    const EconomyEvent(
      id: 'event_dotcom_bubble',
      slug: 'dot-com-bubble',
      title: 'The Dot-com Bubble',
      category: 'Market Bubble',
      startYear: 1995,
      endYear: 2000,
      geographicScope: 'Global (Centering on NASDAQ)',
      summary:
          'A rapid speculative frenzy driven by early internet adoption where unprofitable tech startups were bid up to astronomical market capitalizations purely on web traffic promises.',
      causes:
          'Cheap capital, abundant venture financing, uncritical media hype, and speculative retail exuberance surrounding the dawn of the public internet.',
      consequences:
          'The NASDAQ Composite plummeted 78% between March 2000 and October 2002. Hundreds of internet companies went bankrupt, while resilient survivors (Amazon, eBay) eventually redefined the global economy.',
      relatedConceptIds: ['concept_stocks', 'concept_market_capitalization', 'concept_liquidity'],
      linkedLessonIds: [1],
      milestones: [
        EventMilestone(
          dateLabel: 'March 10, 2000',
          title: 'NASDAQ Peaks at 5,048',
          description: 'Tech valuations reach stratospheric highs before capital calls and venture burn rates unravel.',
        ),
        EventMilestone(
          dateLabel: '2001 – 2002',
          title: 'Widespread Tech Insolvency',
          description: 'Pets.com, Webvan, and WorldCom collapse; trillions in speculative paper wealth vanishes.',
        ),
      ],
    ),
    const EconomyEvent(
      id: 'event_2008_gfc',
      slug: '2008-global-financial-crisis',
      title: 'The 2008 Global Financial Crisis',
      category: 'Systemic Crisis',
      startYear: 2007,
      endYear: 2009,
      geographicScope: 'Global (Origin: US Subprime Mortgage Market)',
      summary:
          'The collapse of the US housing bubble and complex mortgage-backed securities (MBS) triggered the failure of Lehman Brothers and a freeze in global interbank lending.',
      causes:
          'Predatory subprime mortgage origination, excessive financial leverage, opaque credit default swaps, and AAA ratings applied to toxic debt bundles.',
      consequences:
          'The Great Recession: major banks bailed out through TARP, emergency interest rate cuts to 0%, and the inauguration of Quantitative Easing (QE) by global central banks.',
      relatedConceptIds: ['concept_liquidity', 'concept_quantitative_easing', 'concept_recession', 'concept_interest_rates'],
      linkedLessonIds: [3, 5],
      milestones: [
        EventMilestone(
          dateLabel: 'Sept 15, 2008',
          title: 'Lehman Brothers Files Bankruptcy',
          description: 'The largest bankruptcy in US history causes global money markets to freeze overnight.',
        ),
        EventMilestone(
          dateLabel: 'Nov 2008',
          title: 'Federal Reserve Launches QE1',
          description: 'Central bank begins purchasing mortgage-backed securities and Treasuries to restart credit.',
        ),
      ],
    ),
    const EconomyEvent(
      id: 'event_euro_debt_crisis',
      slug: 'european-sovereign-debt-crisis',
      title: 'European Sovereign Debt Crisis',
      category: 'Sovereign Debt Crisis',
      startYear: 2010,
      endYear: 2012,
      geographicScope: 'Eurozone (Greece, Ireland, Portugal, Spain, Italy)',
      summary:
          'Several Eurozone member states were unable to refinance their government debt or bail out over-indebted domestic banking systems without external assistance.',
      causes:
          'A shared currency (Euro) with unified monetary policy but separate national fiscal budgets, alongside unsustainable public deficits and real estate crashes.',
      consequences:
          'Severe austerity programs across southern Europe, creation of the European Stability Mechanism (ESM), and Mario Draghi\'s historic pledge to do "whatever it takes to preserve the euro".',
      relatedConceptIds: ['concept_public_debt', 'concept_bonds', 'concept_fiscal_policy'],
      linkedLessonIds: [3],
      milestones: [
        EventMilestone(
          dateLabel: 'May 2010',
          title: 'First Greek Bailout Package',
          description: 'EU and IMF approve €110 billion rescue package tied to strict national budget austerity.',
        ),
        EventMilestone(
          dateLabel: 'July 26, 2012',
          title: '"Whatever It Takes"',
          description: 'ECB President Mario Draghi halts sovereign bond speculation with a single definitive speech.',
        ),
      ],
    ),
    const EconomyEvent(
      id: 'event_covid_crash',
      slug: 'covid-19-market-crash',
      title: 'The COVID-19 Market Shock & Rebound',
      category: 'Market Shock',
      startYear: 2020,
      endYear: 2020,
      geographicScope: 'Global',
      summary:
          'The fastest 30% drop in stock market history as worldwide pandemic lockdowns brought economic travel and commerce to a sudden halt, followed by historic monetary and fiscal stimulus.',
      causes:
          'Unprecedented global health containment measures halting business operations, disrupted supply chains, and complete uncertainty regarding vaccine timelines.',
      consequences:
          'Unprecedented coordinated stimulus: direct stimulus checks to citizens, zero interest rates, and trillions in central bank asset purchases, sparking rapid asset recovery followed by high 2021–2022 inflation.',
      relatedConceptIds: ['concept_inflation', 'concept_quantitative_easing', 'concept_fiscal_policy'],
      linkedLessonIds: [2, 5],
      milestones: [
        EventMilestone(
          dateLabel: 'March 23, 2020',
          title: 'Market Bottom & Fed Unlimited QE',
          description: 'S&P 500 hits low; Federal Reserve announces open-ended asset purchases to preserve market functioning.',
        ),
      ],
    ),
  ];

  static List<EconomyEvent> get all => _events;

  static EconomyEvent? findById(String id) {
    try {
      return _events.firstWhere((e) => e.id == id);
    } catch (_) {
      return null;
    }
  }

  static List<EconomyEvent> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _events;
    return _events.where((e) {
      return e.title.toLowerCase().contains(q) ||
          e.summary.toLowerCase().contains(q) ||
          e.causes.toLowerCase().contains(q) ||
          e.category.toLowerCase().contains(q);
    }).toList();
  }
}
