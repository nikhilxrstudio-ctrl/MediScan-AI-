/// Supported output languages for generated medical report explanations.
enum ReportLanguage {
  english('en', 'English', 'English'),
  gujarati('gu', 'Gujarati', 'ગુજરાતી'),
  hindi('hi', 'Hindi', 'हिन्दी'),
  bengali('bn', 'Bengali', 'বাংলা'),
  marathi('mr', 'Marathi', 'मराठी'),
  tamil('ta', 'Tamil', 'தமிழ்'),
  telugu('te', 'Telugu', 'తెలుగు'),
  kannada('kn', 'Kannada', 'ಕನ್ನಡ'),
  punjabi('pa', 'Punjabi', 'ਪੰਜਾਬੀ'),
  urdu('ur', 'Urdu', 'اردو');

  const ReportLanguage(this.code, this.englishName, this.nativeName);

  final String code;
  final String englishName;
  final String nativeName;

  String get displayLabel =>
      englishName == nativeName ? englishName : '$englishName ($nativeName)';

  static ReportLanguage fromCode(String? code) {
    if (code == null || code.trim().isEmpty) {
      return ReportLanguage.english;
    }
    final normalized = code.trim().toLowerCase();
    for (final language in ReportLanguage.values) {
      if (language.code == normalized) {
        return language;
      }
    }
    return ReportLanguage.english;
  }
}
