# Цаг агаар — Flutter + NoSQL (Hive) аппликейшн

F.ITM309 Мобайл технологи — бие даалтын ажил (Сэдэв №1: Цаг агаарын аппликейшн)

Багийн гишүүд: Ц.Номинжин (B241940137), Г.Анужин (B241940083), Л.Ариунзаяа (B241940061)

| Хэсэг | Технологи |
|---|---|
| Мобайл апп | **Flutter** (Dart), Provider, http, geolocator |
| Өгөгдлийн сан | **Hive — NoSQL** (утсан дотор хадгална, сервер шаардлагагүй) |
| Цаг агаарын эх сурвалж | [Open-Meteo](https://open-meteo.com) — үнэгүй, API түлхүүргүй |

Сервер (Node.js гэх мэт) байхгүй: апп цаг агаарын мэдээг Open-Meteo-оос **шууд** татаж,
хэрэглэгчийн өгөгдлийг **Hive NoSQL** санд хадгална.

## Боломжууд

- Одоогийн цаг агаар: температур, мэдрэгдэх температур, монгол тайлбар
- 24 цагийн болон 7 хоногийн таамаг
- Чийгшил, салхи, даралт, UV индекс, нар мандах/жаргах, үзэгдэх орчин, хур тунадас
- GPS-ээр одоогийн байршлын цаг агаар
- Дэлхийн аль ч хотыг монгол/англиар хайх
- Хот хадгалах (☆), хайлтын түүх — **Hive NoSQL** санд
- Кэш (10 мин) — интернэтгүй үед сүүлд татсан мэдээг харуулна
- °C / °F нэгж солих
- Цаг агаараас хамаарч өнгө солигддог дэвсгэр (өдөр/шөнө, цас, бороо ...)

## NoSQL өгөгдлийн сан (Hive)

Hive нь утсан дотор ажилладаг NoSQL (түлхүүр-утга) сан. "Box" бүр нь NoSQL-ийн
"collection"-той адил бөгөөд утга бүрийг JSON баримт хэлбэрээр хадгална:

| Box | Түлхүүр | Баримт (жишээ) |
|---|---|---|
| `favorites` | `1764400000000000` | `{"name":"Дархан","country":"Монгол","lat":49.48,"lon":105.96,"createdAt":"2026-11-29T13:20:00"}` |
| `history` | `Дархан\|Монгол` | `{"name":"Дархан","country":"Монгол","lat":49.48,"lon":105.96,"searchedAt":"..."}` |
| `cache` | `wx:47.91:106.88:metric` | `{"data":{...цаг агаар...},"expiresAt":"..."}` |
| `settings` | `units`, `lastCity` | `"metric"`, `{"name":"Улаанбаатар",...}` |

Код: `app/lib/services/local_db.dart`

## Бүтэц

```
app/
├── lib/
│   ├── main.dart                 Доод навигаци: Цаг агаар / Хотууд / Тохиргоо
│   ├── config.dart               Анхны хот (Улаанбаатар)
│   ├── models/weather.dart       City, WeatherData ...
│   ├── services/
│   │   ├── local_db.dart         Hive NoSQL сан (favorites, history, cache, settings)
│   │   ├── weather_service.dart  Open-Meteo руу шууд хүсэлт
│   │   └── location_service.dart GPS
│   ├── providers/app_state.dart  Аппын төлөв
│   ├── screens/                  home, search, favorites, settings
│   ├── widgets/                  weather_widgets.dart
│   └── utils/                    wmo.dart (монгол тайлбар), weather_style.dart (дүрс, өнгө)
├── test/widget_test.dart         Тест
└── android/app/src/main/AndroidManifest.xml  Интернэт, байршлын зөвшөөрөл
```

## Ажиллуулах

Flutter 3.22+ хэрэгтэй. Сервер асаах шаардлагагүй.

```bash
cd app
flutter create . --org mn.edu.sict --project-name tsag_agaar --platforms android,ios,web,linux
flutter pub get
flutter run            # Android эмулятор эсвэл утас
flutter run -d linux   # Linux компьютер (GPS-гүй, Улаанбаатар харуулна)
flutter test           # тест
```

`flutter create .` нь android/ios хавтасны дутуу файлуудыг үүсгэнэ, бэлэн `lib/` кодыг дарж бичихгүй.
Өмнө нь серверт хувилбарыг ажиллуулж байсан бол `flutter create`-ийг дахин хийх шаардлагагүй,
зөвхөн `flutter pub get` хийнэ.

**iOS дээр** `ios/Runner/Info.plist` файлд байршлын зөвшөөрлийн тайлбар нэмнэ:

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Таны байршлын цаг агаарыг харуулахад ашиглана</string>
```
