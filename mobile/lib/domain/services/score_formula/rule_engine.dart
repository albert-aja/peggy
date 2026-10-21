int getLevel(double score) {
  if (score < 0.3) return 1;
  if (score < 0.6) return 2;
  if (score < 0.8) return 3;
  return 4;
}