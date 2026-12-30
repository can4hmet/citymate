# Mersin otobüs tarifesi için teknik ön kontrol

Yetkili kaynaktan edinilmiş **yerel bir GTFS Schedule ZIP** dosyasını tek
bir hizmet günü için denetler. Ağ bağlantısı kurmaz, arşivi diske açmaz,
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

Tarihi denetlenecek yerel hizmet günüyle değiştirin. Hafta içi, hafta sonu
ve takvim istisnası olan günleri ayrı ayrı sınayın. Başarıda çıkış kodu
`0`, ilk veri hatasında veya seçilen gün etkin otobüs bulunmazsa `1`,
hatalı komut satırında `2` döner. JSON çıktısında yalnızca `ok: true`
olan raporun tüm sayıları kullanılabilir. Hata durumunda sayım yarıda
kalmış olabilir. Tek bir günün hizmet vermemesi arşivin tümüyle bozuk
olduğu anlamına gelmez.

## Rapor

- `date`, `sha256` ve `calendar_range` seçilen gün, ZIP özeti ve hizmet
  takviminde bildirilen tarihlerin dış sınırlarıdır. Aralıktaki her gün
  sefer olmayabilir. Bunlar veri güncelleme tarihini göstermez.
- `counts` tablolardaki satırları sayar. `shapes` nokta, `unique_shapes`
  farklı çizgi kimliği sayısıdır. `bus_patterns` çizgi kimliği ile sıralı
  durak kimliklerinin farklı birleşimlerini sayar. `bus_route_patterns`
  bu birleşimleri hat kimliğine göre de ayırır.
- `active` o gün çalışan otobüslerin hat, hizmet, sefer, çizgi ve farklı
  durak sayılarını verir. `first_departure` ve `last_departure` tüm etkin
  otobüs seferlerinin ilk durak kalkışlarından hesaplanır. Örneğin
  pazartesi hizmet gününün `24:15:00` saati salı 00.15'i ifade eder.
- `issues` işlemi durduran hatayı, `warnings` kullanılmayan kayıtlar,
  eksik ara durak saatleri ve değerlendirme dışındaki dosyaları bildirir.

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
