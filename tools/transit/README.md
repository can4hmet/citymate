# Mersin otobüs tarifesi için teknik ön kontrol

Yetkili kaynaktan edinilmiş **yerel bir GTFS Schedule ZIP** dosyasını
1–14 farklı hizmet günü için denetler. Ağ bağlantısı kurmaz, arşivi diske açmaz,
uygulamaya veya veritabanına veri yazmaz. [Kaynak ve izin durumu](../../docs/veri-kaynaklari.md#mersin-belediye-otobüsleri--30-aralık-2026)
ayrıca kontrol edilmelidir. Belediye sitesindeki sayfalar GTFS dosyası
yerine kullanılamaz.

## Çalıştırma

Python 3.11 veya üstü ve coğrafya araçlarında kullanılan Shapely gerekir.
Depo kökünden, etkin bir Python sanal ortamında çalıştırın. ZIP'i ve
raporu Git deposunun dışında tutun.

```sh
python3 -m pip install "shapely==2.2.0"
python3 -m unittest discover -s tools/transit
python3 tools/transit/check_gtfs.py /veri/tarife.zip --date 2026-12-30
```

Denetlenecek yerel hizmet günlerini belirleyin. Hafta içi, cumartesi,
pazar ve takvim istisnası olan bir günü karşılaştırmak için her tarihten
önce `--date` kullanın. Aşağıdaki tarihler örnektir. Son tarihin istisna
olup olmadığını veri kaynağından teyit edin.

```sh
python3 tools/transit/check_gtfs.py /veri/tarife.zip \
  --date 2026-12-30 --date 2026-12-26 --date 2026-12-27 --date 2027-01-01
```

Arşiv tabloları bir kez okunur. Aynı çizgi ve sıralı durak dizisi yalnız
bir kez coğrafi denetimden geçer. Hizmet takvimi her tarihe ayrı uygulanır.

| Çıkış | Anlamı |
| --- | --- |
| `0` | Seçilen bütün günlerde etkin otobüs seferi var. |
| `1` | Veri denetimi durdu veya en az bir günde etkin sefer yok. |
| `2` | Komut satırı geçersiz. En az bir, en çok 14 ayrı tarih verin. Aynı tarih ikinci kez kullanılamaz. |

## Günleri karşılaştırma

Tek tarihte günlük alanlar eskisi gibi JSON'un en üst düzeyinde bulunur.
Birden çok tarihte aynı alanlar `days` dizisinde, tarihler komuta hangi
sırayla verildiyse o sırada yer alır. Python'da tek tarih için
`check_feed(path, day)`, çoklu rapor için `check_feed_days(path, days)`
kullanın. Her gün bir `datetime.date` değeridir.

| `status` | Sonucun yorumu |
| --- | --- |
| `active` | Günün `active` ve `directions` alanları kullanılabilir. |
| `no_service` | Gün rapor dönemine dahil, etkin otobüs seferi yok. |
| `outside_period` | Gün rapor döneminin dışında kalıyor. O gün için hizmet durumu çıkarılamaz. |
| `invalid_feed` | Denetim tamamlanamadı. `issues` içindeki ilk hatayı giderin. Kısmi sayımları kullanmayın. |

`ok` yalnız tüm günler `active` ise doğru olur. Geçerli bir arşivde tek
günün boş çıkması ya da dönem dışında kalması diğer günleri etkilemez.
Veri hatasında tüm günler `invalid_feed` olur.

- `date` hizmet günüdür. `weekday` pazartesi 1, pazar 7 olacak şekilde
  haftanın gününü verir. `exceptions.added` ve `exceptions.removed`
  seçilen güne ait tarife istisnası kayıtlarını sayar. Bir kayıt birden
  fazla seferi etkileyebilir.
- `directions` içindeki her satır bir hat ve yön birleşimini özetler.
  `route_ref` o ZIP içindeki `routes.txt` satırını belirtir. Örneğin
  `routes.txt:2` ikinci satırdır. Farklı arşivlerde aynı satır başka bir
  hattı gösterebilir. Hat adı, ham kimlik ve koordinatlar rapora yazılmaz.
- `direction_id` kaynakta bildirilen `0` veya `1` değerini korur.
  Bu kodlara gidiş ve dönüş anlamı atanmaz. Alan eksik ya da boşsa
  belirsiz yön ayrı bir `null` grubudur.
- Her grupta `trips` sefer sayısını, `stops` farklı durak sayısını,
  `first_departure` ilk ve `last_departure` son başlangıç kalkışını
  gösterir. Ortak duraklar gün toplamında tek sayılır.

## Rapor

- `sha256` ZIP özetidir. `calendar_range` takvim ve ek hizmet günlerinin
  ilk ve son tarihlerini gösterir. Yayın tarihleri bu alanı değiştirmez.
- `effective_range` denetimde esas alınan dönemi gösterir. İki uç da
  dahildir. [GTFS yayın dönemi kuralı](https://github.com/google/transit/blob/68a4380eff479acf29f8feaa48eb002706f1868c/gtfs/spec/en/reference.md#L953)
  uyarınca `feed_info.txt` içindeki `feed_start_date` ve `feed_end_date`
  ilgili takvim sınırının yerini alır. GTFS, iki tarih de verilmişse
  başlangıcın bitişten sonra olmasına izin vermez. CityMate'in pilot
  kontrolü, tek tarih verildiğinde eksik uç için takvim sınırını kullanır.
  Bu işlem sonunda başlangıç bitişten sonraya düşerse araç güvenilir bir
  dönem hesaplayamadığı için `invalid_feed` döndürür. Tek tarihli paketler
  için bu ek kontrol CityMate'e özgüdür. Güncelleme tarihi ayrıca doğrulanır.
- Örneğin takvim 31 Temmuz'da bitiyor ve yayın 5 Ağustos'a kadar geçerliyse
  1 Ağustos `no_service`, 6 Ağustos `outside_period` olur. Yayın 28 Temmuz'da
  bitiyorsa 29 Temmuz için takvimde sefer bulunsa da durum `outside_period` olur.
- `counts` tablolardaki satırları sayar. `shapes` nokta, `unique_shapes`
  farklı çizgi kimliği sayısıdır. `bus_patterns` çizgi kimliği ile sıralı
  durak kimliklerinin farklı birleşimlerini sayar. `bus_route_patterns`
  bu birleşimleri hat kimliğine göre de ayırır.
- `active` o gün çalışan otobüslerin hat, hizmet, sefer, çizgi ve farklı
  durak sayılarını verir. `first_departure` ve `last_departure` tüm etkin
  otobüs seferlerinin ilk durak kalkışlarından hesaplanır. Örneğin
  pazartesi hizmet gününün `24:15:00` saati salı 00.15'i ifade eder.
- `issues` işlemi durduran hatayı bildirir. Tek günlük raporda hizmet
  yoksa nedeni de burada görünür. `warnings` kullanılmayan kayıtları,
  eksik ara durak saatlerini ve kapsam dışı dosyaları bildirir.

## Kapsam

[GTFS Schedule](https://gtfs.org/documentation/schedule/reference/) içindeki
`agency`, `routes`, `trips`, `stops`, `stop_times`, `shapes` ve en az bir
hizmet takvimi (`calendar` veya `calendar_dates`) gerekir. Saat dilimi
`Europe/Istanbul` olmalıdır. Takvim istisnaları ve varsa `feed_info`
başlangıç ve bitiş tarihleri dikkate alınır. `timepoint=0` olan ara
duraklarda boş bırakılan saatler tahmin edilmez. Sıklık temelli
`frequencies.txt` desteklenmez.

Seçilen günde çalışmayanlar dahil her otobüs seferinin (`route_type=3`)
çizgisi ve durakları uygulamanın [Mersin sınırında](../../app/assets/geo/cities/mersin.geojson)
kalmalıdır. İl dışına taşan veya kıyı çizgisiyle çelişen kayıtlar elle
incelenir. Duraklar kaynak çizgi boyunca geriye gitmeden eşleşmelidir.
Her durak için yerel düzlemde yaklaşık 100 m tolerans kullanılır. Aynı
yerden birden fazla kez geçen hatlarda en erken uygun nokta seçilir.
Durak noktaları birleştirilerek yeni güzergâh üretilmez.

Arşiv en fazla 128 MiB, açılmış toplam boyut 512 MiB, girdi sayısı 128,
tablo başına satır sayısı 3 milyondur. Tablolar bellekte işlendiği için
gereken bellek açılmış dosya boyutunu aşabilir. Bu araç belirli bir pilotu
sınar. GTFS'nin tüm isteğe bağlı alanlarını, yolcu biniş kurallarını,
sahadaki doğruluğu veya kullanım iznini onaylamaz.
