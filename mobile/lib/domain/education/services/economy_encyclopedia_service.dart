import 'package:peggy/domain/education/models/economy_concept_model.dart';

class EconomyEncyclopediaService {
  static final List<EconomyConcept> _concepts = [
    const EconomyConcept(
      id: 'concept_inflation',
      slug: 'inflation',
      title: 'Inflation',
      category: 'Macroeconomics',
      shortDescription:
          'The general increase in prices and gradual fall in the purchasing value of money.',
      definition:
          'Inflation is the rate at which the general level of prices for goods and services rises, eroding purchasing power over time. Central banks usually target a mild rate (~2-3%) to encourage economic activity without destabilizing the currency.',
      readTimeMinutes: 4,
      tags: [
        'inflation',
        'inflasi',
        'prices',
        'money',
        'purchasing power',
        'cpi',
        'ihk',
        'indeks harga konsumen',
      ],
      relatedConceptIds: [
        'concept_purchasing_power',
        'concept_interest_rates',
        'concept_monetary_policy',
      ],
      relatedEventIds: ['event_1970s_inflation', 'event_covid_crash'],
      linkedLessonIds: [1, 2],
      translations: {
        'id': LocalizedConceptContent(
          title: 'Inflasi',
          category: 'Makroekonomi',
          shortDescription:
              'Kenaikan harga barang dan jasa secara umum dan berkelanjutan yang mengikis nilai riil dan daya beli uang.',
          definition:
              'Inflasi adalah laju kenaikan harga umum barang dan komoditas dalam suatu periode, yang mengakibatkan penurunan daya beli uang. Bank Indonesia mengelola suku bunga acuan (BI-Rate) untuk menjaga inflasi tetap stabil dalam kisaran target nasional.',
        ),
      },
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
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Mengapa Inflasi Berdampak bagi Anda',
              content:
                  'Jika harga barang naik lebih cepat dari kenaikan penghasilan atau imbal hasil tabungan, daya beli riil Anda menurun. Uang kas yang didiamkan akan kehilangan nilai seiring waktu.',
              bulletPoints: [
                'Mengikis nilai riil tabungan kas yang tidak diinvestasikan.',
                'Menaikkan biaya kebutuhan pokok bulanan (sembako, transportasi, listrik).',
                'Mendorong bank sentral menaikkan suku bunga acuan untuk meredam lonjakan harga.',
              ],
            ),
          },
        ),
        ConceptSection(
          type: ConceptSectionType.howItWorks,
          heading: 'How Inflation Happens',
          content:
              'Economists typically classify inflation into Demand-Pull (too much money chasing too few goods) and Cost-Push (supply shocks making raw materials, energy, or wages significantly more expensive).',
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Bagaimana Inflasi Terjadi',
              content:
                  'Inflasi umumnya dipicu oleh dua faktor utama: Tarikan Permintaan (Demand-Pull, saat konsumsi masyarakat melonjak melebihi ketersediaan pasokan barang) dan Dorongan Biaya (Cost-Push, saat harga energi, BBM, pupuk, atau logistik global meningkat tajam).',
            ),
          },
        ),
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Peggy Insight',
          content:
              'Keep emergency reserves safe and liquid in cash pockets, but allocate surplus wealth into productive assets or yield-bearing envelopes that outpace consumer inflation.',
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Wawasan Manajemen Finansial Peggy',
              content:
                  'Simpan dana darurat di kantong kas yang likuid, namun alokasikan sisa dana jangka menengah-panjang ke instrumen produktif (seperti SBN atau reksa dana) agar daya beli keluarga terlindungi dari inflasi.',
            ),
          },
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_interest_rates',
      slug: 'interest-rates',
      title: 'Interest Rates & BI-Rate',
      category: 'Monetary & Banking',
      shortDescription:
          'The cost of borrowing money or the reward for lending and depositing capital.',
      definition:
          'Interest rates serve as the price of time and credit in the economy. When Bank Indonesia sets the BI-Rate, it directly impacts commercial bank loan rates, mortgage repayments, and time deposit yields.',
      readTimeMinutes: 4,
      tags: [
        'interest rates',
        'suku bunga',
        'suku bunga bi',
        'bi-rate',
        'bi rate',
        'borrowing',
        'deposito',
        'kpr',
      ],
      relatedConceptIds: [
        'concept_inflation',
        'concept_monetary_policy',
        'concept_bonds',
        'concept_sbn',
      ],
      relatedEventIds: [
        'event_1970s_inflation',
        'event_japanese_bubble',
        'event_2008_gfc',
      ],
      linkedLessonIds: [4, 5],
      translations: {
        'id': LocalizedConceptContent(
          title: 'Suku Bunga Acuan (BI-Rate)',
          category: 'Moneter & Perbankan',
          shortDescription:
              'Tingkat suku bunga kebijakan yang ditetapkan Bank Indonesia sebagai sinyal operasional kebijakan moneter.',
          definition:
              'Suku Bunga Acuan (BI-Rate) adalah instrumen utama Bank Indonesia untuk mengendalikan inflasi dan menjaga stabilitas nilai tukar Rupiah. Perubahan BI-Rate memengaruhi bunga deposito perbankan, bunga kredit modal kerja, dan cicilan KPR masyarakat.',
        ),
      },
      sections: [
        ConceptSection(
          type: ConceptSectionType.whyItMatters,
          heading: 'How Rates Impact Borrowers & Savers',
          content:
              'Low interest rates make loans cheaper for home purchases and business expansion, but lower savings yields. High interest rates curb inflation but increase loan repayment installments.',
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Pengaruh bagi Peminjam dan Penabung',
              content:
                  'Ketika suku bunga acuan naik, bunga deposito bank dan imbal hasil SBN biasanya ikut naik menguntungkan penabung. Namun di sisi lain, cicilan pinjaman berbunga mengambang (floating rate KPR) akan bertambah mahal.',
            ),
          },
        ),
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Peggy Insight',
          content:
              'When rates rise, prioritize paying off high-interest variable debt and leverage higher yield rates on your savings and fixed-income envelopes.',
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Wawasan Manajemen Finansial Peggy',
              content:
                  'Saat suku bunga dalam tren naik, percepat pelunasan utang berbunga mengambang dan manfaatkan kupon deposito atau instrumen surat berharga negara untuk memaksimalkan imbal hasil kantong tabungan Anda.',
            ),
          },
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_sbn',
      slug: 'sbn',
      title: 'Sovereign Debt & SBN',
      category: 'Markets & Investing',
      shortDescription:
          'Government-backed bonds and retail securities (ORI, SR, SBR, ST) funding national development.',
      definition:
          'Surat Berharga Negara (SBN) are sovereign debt securities issued by the Ministry of Finance. Available in retail offerings (Obligasi Negara Ritel - ORI, Sukuk Ritel - SR, Savings Bond Ritel - SBR, Sukuk Tabungan - ST), they provide guaranteed periodic coupon returns backed by state law.',
      readTimeMinutes: 4,
      tags: [
        'sbn',
        'surat berharga negara',
        'ori',
        'sukuk',
        'sbr',
        'obligasi ritel',
        'sukuk ritel',
        'sovereign bonds',
      ],
      relatedConceptIds: [
        'concept_bonds',
        'concept_interest_rates',
        'concept_fiscal_policy',
      ],
      relatedEventIds: [],
      linkedLessonIds: [4],
      translations: {
        'id': LocalizedConceptContent(
          title: 'Surat Berharga Negara (SBN)',
          category: 'Pasar & Investasi',
          shortDescription:
              'Instrumen surat utang yang diterbitkan Pemerintah RI (ORI, Sukuk Ritel, SBR, ST) dengan pengembalian pokok dan kupon dijamin undang-undang.',
          definition:
              'Surat Berharga Negara (SBN) adalah surat pengakuan utang yang diterbitkan oleh pemerintah Indonesia melalui Kementerian Keuangan untuk membiayai APBN. SBN ritel menawarkan imbal hasil berupa kupon berkala yang pajaknya lebih rendah (10%) dibanding bunga deposito bank (20%).',
        ),
      },
      sections: [
        ConceptSection(
          type: ConceptSectionType.whyItMatters,
          heading: 'Security and Predictable Cash Flow',
          content:
              'SBN is 100% backed by the state budget (APBN), eliminating credit default risk for retail investors while offering competitive monthly or semi-annual coupons.',
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Keamanan Bebas Gagal Bayar',
              content:
                  'Pembayaran pokok dan kupon SBN dijamin secara penuh oleh Undang-Undang APBN, menjadikannya salah satu instrumen investasi dengan risiko kredit terendah di Indonesia.',
            ),
          },
        ),
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Peggy Insight',
          content:
              'SBN coupons can be mapped as recurring income in your Peggy cash-flow calendar, funding monthly family obligations with zero volatility.',
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Integrasi di Peggy',
              content:
                  'Kupon bulanan dari SBN (seperti ST atau SBR) dapat dicatat sebagai pendapatan pasif berkala di Kalender Finansial Peggy untuk membiayai pengeluaran rutin atau dialokasikan kembali ke kantong tujuan masa depan.',
            ),
          },
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_capital_gain',
      slug: 'capital-gain',
      title: 'Capital Gain',
      category: 'Markets & Investing',
      shortDescription:
          'The profit realized when an asset or security is sold at a price higher than its purchase cost.',
      definition:
          'A capital gain occurs when the selling price of an asset (such as stocks, mutual funds, gold, or real estate) exceeds its original purchase price (cost basis). It is only realized upon actual sale; unrealized gain represents paper profit while holding.',
      readTimeMinutes: 3,
      tags: [
        'capital gain',
        'capital gains',
        'keuntungan modal',
        'profit',
        'saham',
        'reksa dana',
        'investing',
        'returns',
      ],
      relatedConceptIds: [
        'concept_stocks',
        'concept_market_capitalization',
        'concept_purchasing_power',
      ],
      relatedEventIds: [],
      linkedLessonIds: [1],
      translations: {
        'id': LocalizedConceptContent(
          title: 'Capital Gain (Keuntungan Modal)',
          category: 'Pasar & Investasi',
          shortDescription:
              'Keuntungan finansial yang diperoleh saat menjual aset investasi dengan harga lebih tinggi dibanding harga belinya.',
          definition:
              'Capital Gain adalah selisih positif antara harga jual dan harga beli suatu aset investasi (misalnya saham, reksa dana, emas, atau tanah). Keuntungan ini baru menjadi pendapatan riil (realized) ketika aset tersebut dicairkan atau dijual.',
        ),
      },
      sections: [
        ConceptSection(
          type: ConceptSectionType.howItWorks,
          heading: 'Realized vs Unrealized Gain',
          content:
              'Unrealized capital gains fluctuate daily with market price movements on paper. Realized capital gains are locked in when you complete an execution sale transaction.',
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Keuntungan Riil vs Di Atas Kertas',
              content:
                  'Unrealized gain adalah estimasi laba saat aset masih Anda miliki di portofolio. Begitu Anda mengeksekusi penjualan dan menerima dana kas, keuntungan tersebut menjadi Realized Capital Gain.',
            ),
          },
        ),
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Peggy Insight',
          content:
              'When logging investment liquidation in Peggy, record the cost-basis return into your principal pocket and allocate the net capital gain into dedicated savings goals.',
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Pencatatan di Peggy',
              content:
                  'Saat mencatat pencairan investasi di Peggy, pisahkan modal awal kembali ke kantong asal dan alokasikan porsi capital gain ke kantong tabungan tujuan (Goal Pocket) agar keuntungan tidak langsung habis terkonsumsi.',
            ),
          },
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_gdp',
      slug: 'gdp',
      title: 'Gross Domestic Product (GDP)',
      category: 'Macroeconomics',
      shortDescription:
          'The total monetary value of all finished goods and services produced within a country.',
      definition:
          'GDP measures the total economic output and health of a nation over a period. It is commonly calculated via the expenditure approach: GDP = Household Consumption + Private Investment + Government Spending + Net Exports.',
      readTimeMinutes: 3,
      tags: [
        'gdp',
        'pdb',
        'produk domestik bruto',
        'economy',
        'growth',
        'output',
        'recession',
      ],
      relatedConceptIds: ['concept_recession', 'concept_fiscal_policy'],
      relatedEventIds: ['event_great_depression', 'event_2008_gfc'],
      linkedLessonIds: [3],
      translations: {
        'id': LocalizedConceptContent(
          title: 'Produk Domestik Bruto (PDB)',
          category: 'Makroekonomi',
          shortDescription:
              'Nilai total seluruh barang dan jasa yang diproduksi di dalam batas wilayah suatu negara selama periode tertentu.',
          definition:
              'PDB (Produk Domestik Bruto) mencerminkan ukuran dan pertumbuhan ekonomi suatu negara. Komponen utamanya terdiri dari konsumsi rumah tangga (C), investasi dunia usaha (I), belanja pemerintah (G), serta ekspor neto (X - M).',
        ),
      },
      sections: [
        ConceptSection(
          type: ConceptSectionType.whyItMatters,
          heading: 'Why GDP Matters',
          content:
              'GDP growth signals job creation, business expansion, and rising government revenue. Consecutive contractions indicate economic recession.',
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Arti Pertumbuhan PDB',
              content:
                  'Pertumbuhan PDB yang positif menandakan peningkatan aktivitas usaha dan lapangan kerja. Jika PDB mengalami kontraksi selama dua kuartal berturut-turut, perekonomian secara teknikal memasuki resesi.',
            ),
          },
        ),
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Peggy Insight',
          content:
              'Economic growth provides positive tailwinds, but household financial resilience rests on personal savings discipline and living within your means.',
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Wawasan Peggy',
              content:
                  'PDB mengukur kondisi makro nasional, namun ketahanan keuangan keluarga Anda tetap ditentukan oleh rasio tabungan bulanan dan kepatuhan pada anggaran amplop pribadi.',
            ),
          },
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_monetary_policy',
      slug: 'monetary-policy',
      title: 'Monetary Policy',
      category: 'Monetary & Banking',
      shortDescription:
          'Actions taken by a nation\'s central bank to control money supply and credit conditions.',
      definition:
          'Monetary policy involves setting policy interest rates, banking reserve requirements, and open market operations to achieve price stability, sustainable employment, and balanced financial growth.',
      readTimeMinutes: 4,
      tags: [
        'monetary policy',
        'kebijakan moneter',
        'central bank',
        'bank indonesia',
        'fed',
        'liquidity',
      ],
      relatedConceptIds: [
        'concept_interest_rates',
        'concept_inflation',
        'concept_liquidity',
      ],
      relatedEventIds: [
        'event_1970s_inflation',
        'event_2008_gfc',
        'event_covid_crash',
      ],
      linkedLessonIds: [5],
      translations: {
        'id': LocalizedConceptContent(
          title: 'Kebijakan Moneter',
          category: 'Moneter & Perbankan',
          shortDescription:
              'Kebijakan yang dijalankan bank sentral untuk mengontrol jumlah uang beredar dan suku bunga demi stabilitas ekonomi.',
          definition:
              'Kebijakan Moneter dijalankan oleh Bank Indonesia secara independen untuk menjaga kestabilan nilai Rupiah terhadap barang dan jasa (inflasi) serta nilai tukar terhadap mata uang negara lain, melalui instrumen suku bunga, giro wajib minimum, dan operasi pasar terbuka.',
        ),
      },
      sections: [
        ConceptSection(
          type: ConceptSectionType.whyItMatters,
          heading: 'Impact on Financial Markets',
          content:
              'When the central bank tightens monetary policy, liquidity contracts and debt becomes costlier. When it loosens policy, money supply expands.',
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Dampak Terhadap Likuiditas',
              content:
                  'Kebijakan moneter ketat (hawkish) memperlambat inflasi namun menaikkan biaya kredit. Sebaliknya, kebijakan akomodatif (dovish) menurunkan suku bunga untuk mendorong ekspansi dunia usaha.',
            ),
          },
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_fiscal_policy',
      slug: 'fiscal-policy',
      title: 'Fiscal Policy',
      category: 'Fiscal Policy',
      shortDescription:
          'The use of government spending and taxation to influence macroeconomic conditions.',
      definition:
          'Fiscal policy is managed by the government and parliament. By adjusting tax brackets, tariffs, subsidies, and public infrastructure expenditure, governments steer aggregate domestic demand.',
      readTimeMinutes: 3,
      tags: [
        'fiscal policy',
        'kebijakan fiskal',
        'apbn',
        'pajak',
        'taxes',
        'budget',
        'subsidi',
      ],
      relatedConceptIds: [
        'concept_gdp',
        'concept_monetary_policy',
        'concept_sbn',
      ],
      relatedEventIds: [
        'event_great_depression',
        'event_euro_debt_crisis',
        'event_covid_crash',
      ],
      linkedLessonIds: [3],
      translations: {
        'id': LocalizedConceptContent(
          title: 'Kebijakan Fiskal',
          category: 'Kebijakan Fiskal',
          shortDescription:
              'Kebijakan pendapatan (pajak) dan belanja negara (APBN) yang dikelola pemerintah untuk menggerakkan perekonomian.',
          definition:
              'Kebijakan Fiskal dikelola oleh Kementerian Keuangan bersama DPR melalui APBN. Melalui instrumen perpajakan (PPN, PPh), belanja subsidi, dan pembangunan infrastruktur publik, pemerintah mengarahkan prioritas pertumbuhan ekonomi nasional.',
        ),
      },
      sections: [
        ConceptSection(
          type: ConceptSectionType.whyItMatters,
          heading: 'Taxes, Subsidies, and Inflation',
          content:
              'Changes in government fuel subsidies or value-added tax rates directly shift everyday living expenses for households.',
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Pajak, Subsidi, dan Pengeluaran Harian',
              content:
                  'Penyesuaian tarif pajak (seperti PPN) atau alokasi subsidi energi secara langsung memengaruhi harga barang eceran dan biaya operasional rumah tangga.',
            ),
          },
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_recession',
      slug: 'recession',
      title: 'Recession',
      category: 'Macroeconomics',
      shortDescription:
          'A significant, widespread contraction in economic activity lasting several months.',
      definition:
          'A recession is characterized by declining real GDP, rising unemployment, reduced corporate revenues, and contracting consumer spending across the broader economy.',
      readTimeMinutes: 4,
      tags: [
        'recession',
        'resesi',
        'downturn',
        'unemployment',
        'krisis',
        'gdp',
      ],
      relatedConceptIds: [
        'concept_gdp',
        'concept_liquidity',
        'concept_monetary_policy',
      ],
      relatedEventIds: [
        'event_great_depression',
        'event_dotcom_bubble',
        'event_2008_gfc',
      ],
      linkedLessonIds: [3],
      translations: {
        'id': LocalizedConceptContent(
          title: 'Resesi Ekonomi',
          category: 'Makroekonomi',
          shortDescription:
              'Periode penurunan aktivitas ekonomi yang signifikan dan meluas selama beberapa bulan atau kuartal berturut-turut.',
          definition:
              'Resesi ditandai dengan penurunan pertumbuhan PDB riil, meningkatnya angka pemutusan hubungan kerja (PHK), penurunan penjualan ritel, serta lesunya laba dunia usaha yang berdampak ke seluruh sektor masyarakat.',
        ),
      },
      sections: [
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Building Recession Resilience',
          content:
              'Maintain an emergency buffer covering 3 to 6 months of essential living expenses in liquid cash pockets to navigate downturns calmly.',
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Kesiapan Finansial Menghadapi Resesi',
              content:
                  'Menyiapkan dana darurat sebesar 3 hingga 6 bulan pengeluaran pokok di kantong kas likuid Peggy memberikan perlindungan utama dari risiko kehilangan pendapatan saat kondisi ekonomi lesu.',
            ),
          },
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_bonds',
      slug: 'bonds',
      title: 'Bonds & Fixed Income',
      category: 'Markets & Investing',
      shortDescription:
          'Debt instruments where an investor loans capital to an issuer in exchange for coupon interest.',
      definition:
          'A bond represents an IOU issued by a government or corporation. The borrower promises periodic interest coupon payments and returns the principal face value upon maturity.',
      readTimeMinutes: 3,
      tags: [
        'bonds',
        'obligasi',
        'fixed income',
        'surat utang',
        'coupons',
        'yield',
      ],
      relatedConceptIds: [
        'concept_sbn',
        'concept_interest_rates',
        'concept_stocks',
      ],
      relatedEventIds: ['event_euro_debt_crisis'],
      linkedLessonIds: [4],
      translations: {
        'id': LocalizedConceptContent(
          title: 'Obligasi & Surat Utang',
          category: 'Pasar & Investasi',
          shortDescription:
              'Instrumen surat utang berpendapatan tetap di mana penerbit membayar kupon bunga berkala kepada pemegang obligasi.',
          definition:
              'Obligasi adalah sertifikat pengakuan utang yang diterbitkan oleh korporasi atau negara kepada investor. Pemegang obligasi menerima pembayaran kupon bunga secara berkala dan pengembalian dana pokok secara penuh saat jatuh tempo.',
        ),
      },
      sections: [
        ConceptSection(
          type: ConceptSectionType.howItWorks,
          heading: 'Interest Rate Inversion',
          content:
              'Bond market prices move inversely to benchmark interest rates: when rates rise, existing fixed-coupon bonds drop in trading value.',
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Hubungan Terbalik dengan Suku Bunga',
              content:
                  'Harga obligasi di pasar sekunder berbanding terbalik dengan suku bunga acuan: saat suku bunga naik, harga obligasi lama cenderung turun karena pasar menawarkan kupon baru yang lebih tinggi.',
            ),
          },
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_stocks',
      slug: 'stocks',
      title: 'Stocks & Equities',
      category: 'Markets & Investing',
      shortDescription:
          'Financial securities representing fractional equity ownership in a corporation.',
      definition:
          'Shareholders own a proportional claim on corporate assets and net earnings. They earn returns through capital price appreciation and dividend cash disbursements.',
      readTimeMinutes: 4,
      tags: ['stocks', 'saham', 'equities', 'ihsg', 'bursa efek', 'dividends'],
      relatedConceptIds: [
        'concept_capital_gain',
        'concept_market_capitalization',
        'concept_bonds',
      ],
      relatedEventIds: [
        'event_dotcom_bubble',
        'event_2008_gfc',
        'event_covid_crash',
      ],
      linkedLessonIds: [1],
      translations: {
        'id': LocalizedConceptContent(
          title: 'Saham & Ekuitas',
          category: 'Pasar & Investasi',
          shortDescription:
              'Surat bukti kepemilikan bagian modal pada suatu perseroan terbatas (PT) atau perusahaan publik yang tercatat di bursa.',
          definition:
              'Saham memberikan hak kepemilikan proporsional atas laba dan aset perusahaan. Investor saham memperoleh imbal hasil melalui dua jalur utama: pembagian dividen kas dari laba bersih dan kenaikan harga saham (capital gain) di pasar modal.',
        ),
      },
      sections: [
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Long-Term Investing Mindset',
          content:
              'Historical equity indices compound wealth across decades. Avoid reactive day trading and maintain disciplined dollar-cost averaging.',
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Pendekatan Investasi Jangka Panjang',
              content:
                  'Berinvestasi saham pada perusahaan berfundamental sehat dengan horizon jangka panjang terbukti mampu mengalahkan inflasi. Hindari spekulasi harian yang rentan emosional.',
            ),
          },
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_liquidity',
      slug: 'liquidity',
      title: 'Liquidity',
      category: 'Fundamentals',
      shortDescription:
          'The ease and speed with which an asset can be converted into cash without substantial value loss.',
      definition:
          'Cash is the most liquid asset. Real estate, private equity, and locked term deposits are less liquid because converting them to ready spendable cash requires time and transaction costs.',
      readTimeMinutes: 3,
      tags: [
        'liquidity',
        'likuiditas',
        'cash',
        'emergency fund',
        'dana darurat',
      ],
      relatedConceptIds: ['concept_purchasing_power', 'concept_recession'],
      relatedEventIds: ['event_2008_gfc'],
      linkedLessonIds: [1],
      translations: {
        'id': LocalizedConceptContent(
          title: 'Likuiditas',
          category: 'Dasar Keuangan',
          shortDescription:
              'Tingkat kemudahan dan kecepatan suatu aset untuk dicairkan menjadi uang tunai tanpa mengalami penurunan nilai.',
          definition:
              'Uang tunai dan saldo rekening bank adalah aset paling likuid karena siap digunakan bertransaksi kapan saja. Sebaliknya, properti dan tanah adalah aset tidak likuid karena membutuhkan waktu dan biaya untuk menjualnya.',
        ),
      },
      sections: [
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Liquidity in Pocket Management',
          content:
              'Keep immediate spending and safety reserves in liquid personal cash pockets, reserving illiquid vehicles strictly for long-term horizons.',
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Penerapan Likuiditas di Peggy',
              content:
                  'Pastikan kantong belanja harian dan dana darurat tersimpan dalam instrumen yang likuid di Peggy, agar kewajiban mendesak dapat langsung terpenuhi tanpa harus menjual aset investasi saat harga sedang turun.',
            ),
          },
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_purchasing_power',
      slug: 'purchasing-power',
      title: 'Purchasing Power',
      category: 'Fundamentals',
      shortDescription:
          'The real quantity of goods and services that one unit of currency can purchase.',
      definition:
          'Purchasing power measures the real economic value of money after adjusting for inflation. It dictates real household living standards rather than nominal numerical bank figures.',
      readTimeMinutes: 3,
      tags: [
        'purchasing power',
        'daya beli',
        'money',
        'real value',
        'konsumsi',
      ],
      relatedConceptIds: ['concept_inflation', 'concept_gdp'],
      relatedEventIds: ['event_1970s_inflation', 'event_nixon_shock'],
      linkedLessonIds: [1],
      translations: {
        'id': LocalizedConceptContent(
          title: 'Daya Beli (Purchasing Power)',
          category: 'Dasar Keuangan',
          shortDescription:
              'Kemampuan riil satu unit mata uang untuk membeli sejumlah barang atau jasa kebutuhan pokok.',
          definition:
              'Daya beli mencerminkan nilai riil uang Anda. Jika nominal gaji Anda tetap namun harga barang-barang kebutuhan pokok naik karena inflasi, maka daya beli Anda sesungguhnya mengalami penurunan.',
        ),
      },
      sections: [
        ConceptSection(
          type: ConceptSectionType.peggyTakeaway,
          heading: 'Protecting Real Purchasing Power',
          content:
              'Measure financial progress by how well your income covers your desired lifestyle basket, not just nominal balance digits.',
          translations: {
            'id': LocalizedSectionContent(
              heading: 'Menjaga Nilai Riil Uang',
              content:
                  'Fokuslah pada pertumbuhan daya beli riil, bukan sekadar melihat nominal saldo di rekening. Pertumbuhan tabungan yang melampaui laju inflasi menjaga gaya hidup Anda di masa depan.',
            ),
          },
        ),
      ],
    ),
    const EconomyConcept(
      id: 'concept_quantitative_easing',
      slug: 'quantitative-easing',
      title: 'Quantitative Easing (QE)',
      category: 'Monetary & Banking',
      shortDescription:
          'Central bank bond purchases injected into financial markets to lower long-term yields and spur lending.',
      definition:
          'When short-term interest rates reach zero, central banks expand their balance sheet by purchasing sovereign and corporate bonds directly from commercial banks to inject liquidity and lower borrowing costs.',
      readTimeMinutes: 4,
      tags: [
        'quantitative easing',
        'pelonggaran kuantitatif',
        'qe',
        'central bank',
        'stimulus',
      ],
      relatedConceptIds: [
        'concept_monetary_policy',
        'concept_interest_rates',
        'concept_inflation',
      ],
      relatedEventIds: ['event_2008_gfc', 'event_covid_crash'],
      linkedLessonIds: [5],
      translations: {
        'id': LocalizedConceptContent(
          title: 'Pelonggaran Kuantitatif (QE)',
          category: 'Moneter & Perbankan',
          shortDescription:
              'Kebijakan moneter non-konvensional di mana bank sentral membeli obligasi pemerintah untuk menyuntikkan likuiditas ke pasar keuangan.',
          definition:
              'Pelonggaran Kuantitatif (Quantitative Easing) dilakukan saat suku bunga acuan sudah mendekati 0%. Bank sentral membeli obligasi jangka panjang dari perbankan komersial guna menekan yield bunga jangka panjang dan mendorong penyaluran kredit ke perekonomian riil.',
        ),
      },
      sections: [],
    ),
    const EconomyConcept(
      id: 'concept_market_capitalization',
      slug: 'market-capitalization',
      title: 'Market Capitalization',
      category: 'Markets & Investing',
      shortDescription:
          'The total market value of a publicly traded enterprise\'s outstanding equity shares.',
      definition:
          'Market Capitalization equals total shares outstanding multiplied by the current share price. It categorizes firms into Large-Cap, Mid-Cap, and Small-Cap tiers.',
      readTimeMinutes: 3,
      tags: [
        'market cap',
        'market capitalization',
        'kapitalisasi pasar',
        'valuation',
        'shares',
      ],
      relatedConceptIds: ['concept_stocks', 'concept_capital_gain'],
      relatedEventIds: ['event_dotcom_bubble'],
      linkedLessonIds: [1],
      translations: {
        'id': LocalizedConceptContent(
          title: 'Kapitalisasi Pasar (Market Cap)',
          category: 'Pasar & Investasi',
          shortDescription:
              'Total nilai pasar dari keseluruhan lembar saham yang beredar pada suatu perusahaan publik.',
          definition:
              'Kapitalisasi pasar dihitung dari total jumlah saham beredar dikalikan dengan harga pasar saham saat ini. Nilai ini mencerminkan ukuran perusahaan di bursa efek, mulai dari saham berkapitalisasi besar (Blue Chip/Big Cap) hingga lapis dua dan tiga.',
        ),
      },
      sections: [],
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

  static List<String> categoriesForLocale([String? locale]) {
    if (locale == 'id') {
      return [
        'Semua',
        'Makroekonomi',
        'Moneter & Perbankan',
        'Pasar & Investasi',
        'Kebijakan Fiskal',
        'Dasar Keuangan',
      ];
    }
    return categories;
  }

  static EconomyConcept? findById(String id) {
    try {
      return _concepts.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  static List<EconomyConcept> search(
    String query, {
    String? category,
    String? locale,
  }) {
    final q = query.trim().toLowerCase();
    return _concepts.where((c) {
      if (category != null && category != 'All' && category != 'Semua') {
        final matchesCatEn = c.category == category;
        final matchesCatLoc = c.getCategory(locale) == category;
        if (!matchesCatEn && !matchesCatLoc) return false;
      }
      if (q.isEmpty) return true;

      final titleEn = c.title.toLowerCase();
      final titleLoc = c.getTitle(locale).toLowerCase();
      final descEn = c.shortDescription.toLowerCase();
      final descLoc = c.getShortDescription(locale).toLowerCase();
      final defEn = c.definition.toLowerCase();
      final defLoc = c.getDefinition(locale).toLowerCase();

      return titleEn.contains(q) ||
          titleLoc.contains(q) ||
          descEn.contains(q) ||
          descLoc.contains(q) ||
          defEn.contains(q) ||
          defLoc.contains(q) ||
          c.tags.any((t) => t.toLowerCase().contains(q));
    }).toList();
  }
}
