class InsightSignal {
  // 🆔 identity
  //   Used to:
  // find JSON config
  // map to ARB keys
  final String type; // "budget", "food_spending", etc.
  final String category; // optional: "food", "transport", etc.

  // 📊 core scoring signals (normalized 0 → 1)
  final double value; // severity ~ “How big is the issue?” || spent / budget = 0.85
  final double confidence; // data reliability ~ “How reliable is this insight?” || confidence = min(1, transactionCount / 30)
  final double frequency; // repetition ~ “How often does this happen?” || 10 times / 30 days = 0.33
  final double trend; // direction ~ “Is this getting better or worse?” || increasing fast → 1.0; stable → 0.5; decreasing → 0.0  
  final double recency; // freshness ~ “How recent is it?” || recency = 1 / (1 + daysAgo)

  // ⚙️ modifiers
  final double behaviorMultiplier; // repeat habit → 1.2 | one-time     → 0.8  
  final double userMultiplier; // bad financial health → 1.3 | good financial health → 0.8  
  final double categoryMultiplier; // essential (food) → 0.9 | non-essential → 1.2  

  final double penalty; // noise reduction ~ low data → 0.7 | anomaly → 0.6  

  double get multiplier =>
      behaviorMultiplier * userMultiplier * categoryMultiplier;

  // 🧠 optional metadata (for explanation / debugging)
  //   metadata: {
  //      "spent": 850000,
  //      "budget": 1000000,
  //      "transactionCount": 24,
  //      "daysAnalyzed": 30
  //   }
  final Map<String, dynamic>? metadata;

  InsightSignal({
    required this.type,
    required this.value,
    required this.confidence,
    required this.frequency,
    required this.trend,
    required this.recency,
    this.category = "",
    this.behaviorMultiplier = 1.0,
    this.userMultiplier = 1.0,
    this.categoryMultiplier = 1.0,
    this.penalty = 1.0,
    this.metadata,
  });
}

// example :

// final signal = InsightSignal(
//   type: "food_spending",
//   category: "food",

//   value: 0.85,
//   confidence: 0.9,
//   frequency: 0.7,
//   trend: 0.8,
//   recency: 0.9,

//   behaviorMultiplier: 1.2,
//   userMultiplier: 1.1,
//   categoryMultiplier: 0.9,

//   penalty: 1.0,

//   metadata: {
//     "spent": 850000,
//     "budget": 1000000
//   },
// );