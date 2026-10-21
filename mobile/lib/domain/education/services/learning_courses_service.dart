import 'package:flutter/material.dart';
import 'package:peggy/domain/education/models/course_model.dart';
import 'package:peggy/domain/education/models/lesson_step_model.dart';

class LearningCoursesService {
  static final List<CurriculumCourse> _courses = [
    CurriculumCourse(
      id: 1,
      slug: 'understanding-the-economy',
      title: 'Understanding the Economy',
      description: 'The master path from basic purchasing power to central banking and market bubbles.',
      difficultyLevel: 'Beginner to Intermediate',
      icon: Icons.school,
      units: [
        // =====================================================================
        // UNIT 1: FOUNDATIONS OF MONEY & BUDGETING
        // =====================================================================
        CurriculumUnit(
          id: 1,
          pathId: 1,
          unitOrder: 1,
          title: 'Unit 1: The Foundations of Money',
          description: 'Purchasing power, fiat currency & value storage fundamentals',
          themeColor: const Color(0xFF00897B),
          lessons: [
            CurriculumLesson(
              id: 1,
              slug: 'what-is-purchasing-power',
              unitId: 1,
              lessonOrder: 1,
              title: 'What Is Purchasing Power?',
              summary: 'Discover why a dollar today rarely buys the same amount of goods tomorrow.',
              xpReward: 25,
              type: 'lesson',
              associatedConceptIds: ['concept_purchasing_power', 'concept_inflation'],
              steps: [
                const LessonStep(
                  id: 's1_1',
                  type: LessonStepType.explanation,
                  title: 'Money vs. Real Value',
                  content:
                      'Money is simply a tool used to exchange and store value. What matters most is not the nominal number on your bill, but how many physical goods or services that bill can purchase.',
                  highlightBox: 'Purchasing power measures the real value of your money in actual goods.',
                  linkedConceptId: 'concept_purchasing_power',
                ),
                const LessonStep(
                  id: 's1_2',
                  type: LessonStepType.example,
                  title: 'The Grocery Store Test',
                  content:
                      'If a basket of groceries costs \$100 this year, but the identical basket costs \$105 next year due to 5% inflation, your \$100 bill has lost purchasing power.',
                  highlightBox: 'Inflation quietly decreases what each unit of currency can buy.',
                  linkedConceptId: 'concept_inflation',
                ),
                const LessonStep(
                  id: 's1_3',
                  type: LessonStepType.multipleChoice,
                  title: 'Check Your Knowledge',
                  content: 'Test your understanding of purchasing power under inflation.',
                  question: 'When general inflation rises by 5%, what happens to the purchasing power of uninvested cash?',
                  options: ['It increases', 'It decreases', 'It stays identical', 'It doubles'],
                  correctIndex: 1,
                  explanation: 'Inflation means prices have risen, so the same cash buys fewer goods and services.',
                ),
                const LessonStep(
                  id: 's1_4',
                  type: LessonStepType.trueFalse,
                  title: 'True or False',
                  content: 'Is holding idle cash risk-free?',
                  question: 'Holding 100% of your long-term savings in physical cash guarantees you will never lose wealth.',
                  options: ['True', 'False'],
                  correctIndex: 1,
                  explanation: 'False! While cash has zero nominal volatility, it steadily loses real value over time to inflation.',
                ),
                const LessonStep(
                  id: 's1_5',
                  type: LessonStepType.keyTakeaway,
                  title: 'Key Takeaway',
                  content:
                      'Keep emergency reserves liquid and safe in Peggy, but invest long-term capital into assets that outgrow inflation.',
                  highlightBox: 'Grow real purchasing power, not just paper numbers.',
                ),
              ],
            ),
            CurriculumLesson(
              id: 2,
              slug: 'fiat-money-vs-gold',
              unitId: 1,
              lessonOrder: 2,
              title: 'Fiat Money & The Gold Standard',
              summary: 'Learn what backs modern currencies and why the world abandoned gold.',
              xpReward: 30,
              type: 'lesson',
              associatedConceptIds: ['concept_monetary_policy'],
              associatedEventIds: ['event_nixon_shock'],
              steps: [
                const LessonStep(
                  id: 's2_1',
                  type: LessonStepType.explanation,
                  title: 'What Is Fiat Currency?',
                  content:
                      'Today, virtually all global currencies (USD, EUR, IDR, JPY) are "fiat money". They are not backed by physical gold in a vault, but by the decree, tax-collecting power, and trust in the issuing government.',
                  linkedEventId: 'event_nixon_shock',
                ),
                const LessonStep(
                  id: 's2_2',
                  type: LessonStepType.multipleChoice,
                  title: 'Check Your Knowledge',
                  content: 'Identify what backs modern currencies.',
                  question: 'What backed the US Dollar prior to the 1971 Nixon Shock?',
                  options: ['Crude oil barrels', 'Direct convertibility to gold', 'Cryptocurrency reserves', 'Corporate bonds'],
                  correctIndex: 1,
                  explanation: 'Under the 1944 Bretton Woods agreement, foreign central banks could redeem US dollars for gold at \$35/oz.',
                ),
                const LessonStep(
                  id: 's2_3',
                  type: LessonStepType.fillBlank,
                  title: 'Fill in the Blank',
                  content: 'Complete the statement regarding modern currency systems.',
                  question: 'Currencies backed purely by government decree rather than gold are known as _____ money.',
                  options: ['Fiat', 'Commodity', 'Crypto', 'Fractional'],
                  correctIndex: 0,
                  correctAnswerText: 'Fiat',
                  explanation: '"Fiat" is Latin for "let it be done"—money by legal decree.',
                ),
              ],
            ),
            CurriculumLesson(
              id: 3,
              slug: 'budget-discipline-checkpoint',
              unitId: 1,
              lessonOrder: 3,
              title: 'Checkpoint: Money Master Assessment',
              summary: 'Test your foundational knowledge and claim bonus XP.',
              xpReward: 50,
              type: 'quiz',
              steps: [
                const LessonStep(
                  id: 's3_1',
                  type: LessonStepType.multipleChoice,
                  title: 'Question 1',
                  content: 'Frameworks for daily income allocation.',
                  question: 'Which popular budgeting rule divides take-home income into 50% Needs, 30% Wants, and 20% Savings?',
                  options: ['The 80/20 Pareto rule', 'The 50/30/20 framework', 'The 4% retirement rule', 'The Debt snowball method'],
                  correctIndex: 1,
                  explanation: 'The 50/30/20 rule is an intuitive benchmark to ensure you save consistently without deprivation.',
                ),
                const LessonStep(
                  id: 's3_2',
                  type: LessonStepType.trueFalse,
                  title: 'Question 2',
                  content: 'Assessing sunk costs.',
                  question: 'Should money already spent on non-refundable concert tickets dictate whether you force yourself to attend when feeling sick?',
                  options: ['True (You paid for it)', 'False (Sunk cost should be ignored)'],
                  correctIndex: 1,
                  explanation: 'Sunk costs cannot be recovered; only future benefits and costs should guide current decisions.',
                ),
              ],
            ),
          ],
        ),

        // =====================================================================
        // UNIT 2: MACROECONOMICS, INFLATION & CENTRAL BANKS
        // =====================================================================
        CurriculumUnit(
          id: 2,
          pathId: 1,
          unitOrder: 2,
          title: 'Unit 2: Inflation & Central Banking',
          description: 'How interest rates, money supply, and central banks shape the world',
          themeColor: const Color(0xFF1E88E5),
          lessons: [
            CurriculumLesson(
              id: 4,
              slug: 'how-interest-rates-work',
              unitId: 2,
              lessonOrder: 1,
              title: 'How Interest Rates Move Everything',
              summary: 'Explore the "price of money" and how borrowing costs ripple across society.',
              xpReward: 35,
              type: 'lesson',
              associatedConceptIds: ['concept_interest_rates', 'concept_bonds'],
              associatedEventIds: ['event_1970s_inflation'],
              steps: [
                const LessonStep(
                  id: 's4_1',
                  type: LessonStepType.explanation,
                  title: 'The Economic Accelerator & Brake',
                  content:
                      'Think of benchmark interest rates as the accelerator and brake pedal of the economy. Cutting rates presses the gas pedal by making loans cheap; raising rates taps the brakes to cool overheating prices.',
                  highlightBox: 'Low rates stimulate borrowing; high rates cool inflation.',
                  linkedConceptId: 'concept_interest_rates',
                ),
                const LessonStep(
                  id: 's4_2',
                  type: LessonStepType.multipleChoice,
                  title: 'Check Your Knowledge',
                  content: 'Rate impact on existing fixed-income bonds.',
                  question: 'When market interest rates increase, what typically happens to the market price of existing fixed-rate bonds?',
                  options: ['Bond prices rise', 'Bond prices fall', 'Bond prices stay locked', 'Bonds turn into equities'],
                  correctIndex: 1,
                  explanation: 'Bond prices and interest rates move inversely: when new bonds offer higher yields, existing lower-yield bonds lose resale value.',
                ),
              ],
            ),
            CurriculumLesson(
              id: 5,
              slug: 'central-banks-and-qe',
              unitId: 2,
              lessonOrder: 2,
              title: 'Central Banks & Quantitative Easing',
              summary: 'How central banks rescue liquidity during systemic panics.',
              xpReward: 40,
              type: 'lesson',
              associatedConceptIds: ['concept_monetary_policy', 'concept_quantitative_easing'],
              associatedEventIds: ['event_2008_gfc', 'event_covid_crash'],
              steps: [
                const LessonStep(
                  id: 's5_1',
                  type: LessonStepType.explanation,
                  title: 'When Normal Rate Cuts Are Not Enough',
                  content:
                      'When interest rates hit zero during the 2008 crisis, central banks used Quantitative Easing (QE) to buy trillions in sovereign bonds directly, injecting massive liquidity into commercial banks.',
                  linkedConceptId: 'concept_quantitative_easing',
                  linkedEventId: 'event_2008_gfc',
                ),
                const LessonStep(
                  id: 's5_2',
                  type: LessonStepType.trueFalse,
                  title: 'True or False',
                  content: 'QE mechanisms.',
                  question: 'Quantitative easing involves physically printing paper dollar bills and dropping them from helicopters.',
                  options: ['True', 'False'],
                  correctIndex: 1,
                  explanation: 'False! QE is executed electronically by crediting commercial bank reserve balances in exchange for securities.',
                ),
              ],
            ),
          ],
        ),

        // =====================================================================
        // UNIT 3: FINANCIAL MARKETS & BUBBLES
        // =====================================================================
        CurriculumUnit(
          id: 3,
          pathId: 1,
          unitOrder: 3,
          title: 'Unit 3: Financial Markets & Crisis History',
          description: 'Anatomy of speculative bubbles, herd mentality, and market crashes',
          themeColor: const Color(0xFF8E24AA),
          lessons: [
            CurriculumLesson(
              id: 6,
              slug: 'anatomy-of-a-market-bubble',
              unitId: 3,
              lessonOrder: 1,
              title: 'Anatomy of a Market Bubble',
              summary: 'Learn the psychological stages from smart-money displacement to euphoric blow-off tops.',
              xpReward: 45,
              type: 'lesson',
              associatedConceptIds: ['concept_stocks', 'concept_market_capitalization'],
              associatedEventIds: ['event_dotcom_bubble', 'event_japanese_bubble'],
              steps: [
                const LessonStep(
                  id: 's6_1',
                  type: LessonStepType.explanation,
                  title: 'The 5 Stages of Every Bubble',
                  content:
                      'From the Dutch Tulip Mania of 1637 to the 2000 Dot-com boom, all bubbles share 5 distinct phases: 1) Displacement, 2) Boom, 3) Euphoria ("This time is different!"), 4) Profit Taking, and 5) Panic.',
                  linkedEventId: 'event_dotcom_bubble',
                ),
                const LessonStep(
                  id: 's6_2',
                  type: LessonStepType.multipleChoice,
                  title: 'Check Your Knowledge',
                  content: 'Recognizing bubble psychology.',
                  question: 'What dangerous phrase is most commonly heard near the euphoric peak of speculative financial bubbles?',
                  options: ['"Save your money in cash"', '"Valuations are too high"', '"This time is different!"', '"Diversification is essential"'],
                  correctIndex: 2,
                  explanation: 'Sir John Templeton famously warned: "The four most dangerous words in investing are: \'This time it\'s different.\'"',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ];

  static List<CurriculumCourse> get allCourses => _courses;

  static CurriculumCourse? findCourseById(int id) {
    try {
      return _courses.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  static CurriculumLesson? findLessonById(int lessonId) {
    for (final c in _courses) {
      for (final u in c.units) {
        for (final l in u.lessons) {
          if (l.id == lessonId) return l;
        }
      }
    }
    return null;
  }
}
