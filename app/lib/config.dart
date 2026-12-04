/// Аппын тогтмол утгууд.
/// Сервер шаардлагагүй: цаг агаарыг Open-Meteo-оос шууд авч,
/// өгөгдлийг Hive (NoSQL) санд утсан дотор хадгална.
class AppConfig {
  /// Байршил олдохгүй үед харуулах анхны хот
  static const defaultCityName = 'Улаанбаатар';
  static const defaultCountry = 'Монгол';
  static const defaultLat = 47.9077;
  static const defaultLon = 106.8832;
}
