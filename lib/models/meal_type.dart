const List<String> mealTypes = <String>[
  'Breakfast',
  'Lunch',
  'Dinner',
  'Snack',
];

String normalizeMealType(String type) {
  switch (type.trim()) {
    case 'Mic dejun':
      return 'Breakfast';
    case 'Pranz':
      return 'Lunch';
    case 'Cina':
      return 'Dinner';
    case 'Gustare':
      return 'Snack';
    default:
      return type.trim().isEmpty ? 'Snack' : type.trim();
  }
}

String mealTypeForTime(DateTime time) {
  final hour = time.hour;
  if (hour < 11) {
    return 'Breakfast';
  }
  if (hour < 16) {
    return 'Lunch';
  }
  if (hour < 22) {
    return 'Dinner';
  }
  return 'Snack';
}
