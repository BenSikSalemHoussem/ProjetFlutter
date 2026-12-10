/// Cuisine ("area") of a recipe, shown on the meal detail screen.
///
/// TheMealDB gives it in English only, and a few of our seeded meals have a
/// wrong one (Turkish Lahmacun is "Vietnamese", Yemeni Mandi is "India").
/// This table corrects those and translates the name into the app language.
library;

/// Our corrections, by TheMealDB id.
const Map<String, String> _areaFixes = {
  '53251': 'Turkish', // Turkish Lahmacun
  '53359': 'Yemeni', // Beef Mandi
};

/// English area -> [French, Arabic].
const Map<String, List<String>> _names = {
  'Algerian': ['Algérienne', 'جزائري'],
  'American': ['Américaine', 'أمريكي'],
  'Argentinian': ['Argentine', 'أرجنتيني'],
  'Australian': ['Australienne', 'أسترالي'],
  'British': ['Britannique', 'بريطاني'],
  'Canadian': ['Canadienne', 'كندي'],
  'Chinese': ['Chinoise', 'صيني'],
  'Croatian': ['Croate', 'كرواتي'],
  'Dutch': ['Néerlandaise', 'هولندي'],
  'Egyptian': ['Égyptienne', 'مصري'],
  'Filipino': ['Philippine', 'فلبيني'],
  'French': ['Française', 'فرنسي'],
  'Greek': ['Grecque', 'يوناني'],
  'Indian': ['Indienne', 'هندي'],
  'Irish': ['Irlandaise', 'إيرلندي'],
  'Italian': ['Italienne', 'إيطالي'],
  'Jamaican': ['Jamaïcaine', 'جامايكي'],
  'Japanese': ['Japonaise', 'ياباني'],
  'Kenyan': ['Kényane', 'كيني'],
  'Malaysian': ['Malaisienne', 'ماليزي'],
  'Mexican': ['Mexicaine', 'مكسيكي'],
  'Moroccan': ['Marocaine', 'مغربي'],
  'Polish': ['Polonaise', 'بولندي'],
  'Portuguese': ['Portugaise', 'برتغالي'],
  'Russian': ['Russe', 'روسي'],
  'Saudi Arabian': ['Saoudienne', 'سعودي'],
  'Spanish': ['Espagnole', 'إسباني'],
  'Syrian': ['Syrienne', 'سوري'],
  'Thai': ['Thaïlandaise', 'تايلاندي'],
  'Tunisian': ['Tunisienne', 'تونسي'],
  'Turkish': ['Turque', 'تركي'],
  'Vietnamese': ['Vietnamienne', 'فيتنامي'],
  'Yemeni': ['Yéménite', 'يمني'],
};

/// Name to display, or '' when there is nothing useful to show.
String cuisineName({required String mealId, required String area, required String lang}) {
  var en = _areaFixes[mealId] ?? area.trim();
  if (en == 'India') en = 'Indian'; // spelled both ways in TheMealDB
  if (en.isEmpty || en == 'Unknown') return '';
  final names = _names[en];
  if (names == null || lang == 'en') return en;
  return lang == 'ar' ? names[1] : names[0];
}
