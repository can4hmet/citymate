import 'package:citymate/features/legal/domain/legal_document.dart';

/// The legal texts shown at sign-up and from Settings.
///
/// **These are drafts.** CLAUDE.md §1.13 is explicit that text produced
/// this way is a starting template and must be reviewed by a lawyer before
/// real user data is collected or any payment is taken. The draft banner on
/// the document screen says so to the user too — a document that looks
/// final but has not been reviewed is worse than one that admits what it is.
///
/// They live in code rather than being fetched because they have to be
/// readable with no connection (§9), and because a legal text that can
/// change under the user without a version bump defeats the consent record.
abstract final class LegalDocuments {
  const LegalDocuments._();

  static const String termsId = 'terms_of_service';
  static const String privacyId = 'privacy_policy';
  static const String kvkkId = 'kvkk_notice';
  static const String marketingId = 'marketing_consent';
  static const String analyticsId = 'analytics_consent';

  /// Bumped whenever wording changes in a way that affects what was agreed
  /// to. Stored in the consent ledger alongside the document id.
  static const String currentVersion = '2026.08-draft';

  static final DateTime effectiveFrom = DateTime.utc(2026, 8, 7);

  static final LegalDocument terms = LegalDocument(
    id: termsId,
    title: 'Kullanım Koşulları',
    version: currentVersion,
    effectiveFrom: effectiveFrom,
    sections: const [
      LegalSection(
        heading: 'Hizmetin tanımı',
        body: [
          'CityMate, seçtiğiniz şehirdeki işletmeleri ve toplu taşıma ağını tek bir harita üzerinde gösteren bir şehir rehberidir. Bir navigasyon uygulaması değildir; adım adım yol tarifi vermez.',
          'İşletme bilgileri işletmelerin kendisinden, toplu taşıma verileri belediyelerin açık verilerinden gelir ve bilgi amacıyla sunulur.',
        ],
      ),
      LegalSection(
        heading: 'Hesabınız',
        body: [
          'Hesap oluştururken verdiğiniz bilgilerin doğruluğundan siz sorumlusunuz. Şifrenizi gizli tutmanız ve hesabınızla yapılan işlemlerden sorumlu olmanız beklenir.',
          'Hesabınızın izinsiz kullanıldığını düşünüyorsanız derhal bildirin; Ayarlar bölümünden tüm cihazlardan çıkış yapabilirsiniz.',
          'Uygulamayı kullanmak için en az 13 yaşında olmanız gerekir.',
        ],
      ),
      LegalSection(
        heading: 'Yasak davranışlar',
        body: [
          'Gerçeği yansıtmayan yorum ve puan girmek, bir işletmeyi haksız şekilde yükseltmek veya düşürmek amacıyla toplu içerik üretmek, sahte hesap açmak yasaktır.',
          'Hakaret, nefret söylemi, kişisel veri ifşası, telif ihlali içeren veya yanıltıcı içerik paylaşmak yasaktır.',
          'Uygulamanın altyapısına otomatik araçlarla aşırı yük bindirmek veya güvenlik önlemlerini aşmaya çalışmak yasaktır.',
        ],
      ),
      LegalSection(
        heading: 'İçeriğiniz',
        body: [
          'Paylaştığınız yorum ve fotoğraflar size aittir. Bunları uygulamada gösterebilmemiz için bize dünya çapında, telifsiz ve devredilebilir bir kullanım lisansı vermiş olursunuz. İçeriğinizi sildiğinizde bu lisans, halihazırda oluşturulmuş yedekler dışında sona erer.',
        ],
      ),
      LegalSection(
        heading: 'Hesabın askıya alınması',
        body: [
          'Bu koşulların ihlali hâlinde hesabınız uyarılabilir, geçici olarak askıya alınabilir veya kapatılabilir. Ciddi ihlaller dışında, kapatma öncesinde bilgilendirilirsiniz.',
          'Hesabınızı dilediğiniz zaman Ayarlar bölümünden kendiniz de silebilirsiniz.',
        ],
      ),
      LegalSection(
        heading: 'Sorumluluk sınırı',
        body: [
          'İşletmelerin girdiği çalışma saati, menü ve fiyat bilgilerinin doğruluğu garanti edilmez. Toplu taşıma sefer bilgileri resmî kaynaklardan alınır ve değişebilir. Bir yere gitmeden önce kritik bilgileri işletmeden teyit etmenizi öneririz.',
          'Nöbetçi eczane bilgisi resmî kaynaklardan derlenir; acil durumlarda 112 ve resmî kanalları esas alın.',
        ],
      ),
      LegalSection(
        heading: 'Uygulanacak hukuk',
        body: [
          'Bu koşullara Türkiye Cumhuriyeti hukuku uygulanır. Uyuşmazlıklarda Türkiye mahkemeleri ve icra daireleri yetkilidir. Tüketici sıfatınız varsa tüketici hakem heyetlerine başvurma hakkınız saklıdır.',
        ],
      ),
    ],
  );

  static final LegalDocument privacy = LegalDocument(
    id: privacyId,
    title: 'Gizlilik Politikası',
    version: currentVersion,
    effectiveFrom: effectiveFrom,
    sections: const [
      LegalSection(
        heading: 'Topladığımız veriler',
        body: [
          'Hesap verisi: adınız, e-posta adresiniz, hesap türünüz ve şifrenizin geri döndürülemez şekilde şifrelenmiş hâli. Şifrenizin kendisi hiçbir zaman saklanmaz.',
          'Kullanım verisi: yazdığınız yorumlar, verdiğiniz puanlar, favorileriniz, oluşturduğunuz randevular.',
          'Konum verisi: yalnızca izin verdiğinizde ve yalnızca size yakın yerleri gösterebilmek için. Konum geçmişiniz sunucuda tutulmaz.',
          'Teknik veri: hata kayıtları ve çökme raporları. Bu kayıtlara kişisel veri yazılmaz.',
        ],
      ),
      LegalSection(
        heading: 'Neden topluyoruz',
        body: [
          'Hesabınızı oluşturmak ve güvenliğini sağlamak, yorum ve randevu gibi işlevleri sunmak, uygulamayı iyileştirmek ve kötüye kullanımı önlemek için.',
          'Yalnızca gerekli olan veriyi toplarız. Bir özelliği kullanmıyorsanız o özelliğin verisi de toplanmaz.',
        ],
      ),
      LegalSection(
        heading: 'Kimlerle paylaşıyoruz',
        body: [
          'Altyapı sağlayıcımız (veritabanı ve kimlik doğrulama), bildirim servisi, harita veri sağlayıcısı ve ödeme için uygulama mağazaları. Bu tarafların her biri yalnızca kendi işlevi için gereken veriye erişir.',
          'Verilerinizi hiçbir zaman reklam amacıyla üçüncü taraflara satmayız.',
          'Yasal bir zorunluluk hâlinde, yalnızca talep edilen kapsamda yetkili mercilerle paylaşılabilir.',
        ],
      ),
      LegalSection(
        heading: 'Ne kadar saklıyoruz',
        body: [
          'Hesap verisi, hesabınız açık olduğu sürece saklanır. Hesabınızı sildiğinizde kişisel verileriniz 30 gün içinde silinir; yorumlarınız ya silinir ya da sizinle bağlantısı koparılarak anonimleştirilir.',
          'Yasal saklama yükümlülüğü bulunan kayıtlar (örneğin fatura) ilgili mevzuatın öngördüğü süre boyunca saklanır.',
        ],
      ),
      LegalSection(
        heading: 'Güvenlik',
        body: [
          'Tüm ağ trafiği şifrelenir. Oturum anahtarlarınız cihazınızın güvenli alanında (Android Keystore / iOS Keychain) saklanır. Sunucu tarafında her kullanıcı yalnızca kendi verisine erişebilir.',
          'Bir güvenlik açığı fark ederseniz security@citymate.app adresine bildirebilirsiniz.',
        ],
      ),
      LegalSection(
        heading: 'Haklarınız',
        body: [
          'Verilerinize erişme, düzeltme, silme, işlenmesine itiraz etme ve verilerinizi dışa aktarma haklarına sahipsiniz. Bu işlemlerin tamamı Ayarlar bölümünden yapılabilir.',
        ],
      ),
    ],
  );

  static final LegalDocument kvkk = LegalDocument(
    id: kvkkId,
    title: 'KVKK Aydınlatma Metni',
    version: currentVersion,
    effectiveFrom: effectiveFrom,
    sections: const [
      LegalSection(
        heading: 'Veri sorumlusu',
        body: [
          '6698 sayılı Kişisel Verilerin Korunması Kanunu uyarınca veri sorumlusu CityMate şirketidir. İletişim: kvkk@citymate.app',
        ],
      ),
      LegalSection(
        heading: 'İşlenen kişisel veri kategorileri',
        body: [
          'Kimlik verisi: ad, soyad.',
          'İletişim verisi: e-posta adresi, varsa telefon numarası.',
          'Konum verisi: yalnızca açık rızanızla, anlık konum.',
          'İşlem güvenliği verisi: giriş kayıtları, cihaz ve oturum bilgisi, IP adresi.',
          'Müşteri işlem verisi: yorumlar, puanlar, randevular, favoriler, abonelik durumu.',
        ],
      ),
      LegalSection(
        heading: 'İşleme amaçları',
        body: [
          'Üyelik kaydının oluşturulması ve yönetilmesi, hizmetin sunulması, hesap ve kullanıcı güvenliğinin sağlanması, kötüye kullanımın önlenmesi, yasal yükümlülüklerin yerine getirilmesi.',
        ],
      ),
      LegalSection(
        heading: 'Hukuki sebepler',
        body: [
          'Sözleşmenin kurulması ve ifası (m. 5/2-c): hesap oluşturma, randevu ve abonelik işlemleri.',
          'Hukuki yükümlülük (m. 5/2-ç): mevzuatın gerektirdiği kayıtlar.',
          'Meşru menfaat (m. 5/2-f): güvenlik, dolandırıcılık ve suistimal önleme.',
          'Açık rıza (m. 5/1): konum verisinin kişiselleştirme amacıyla işlenmesi, pazarlama bildirimleri, kullanım analitiği. Bu rızaların her biri ayrı verilir ve dilediğiniz zaman geri çekilebilir.',
        ],
      ),
      LegalSection(
        heading: 'Aktarım',
        body: [
          'Veriler, hizmetin sunulabilmesi için altyapı ve bildirim hizmeti sağlayıcılarına aktarılabilir. Yurt dışına aktarım söz konusu olduğunda Kanunun 9. maddesindeki şartlara uyulur.',
        ],
      ),
      LegalSection(
        heading: 'Kanun kapsamındaki haklarınız',
        body: [
          'Kişisel verinizin işlenip işlenmediğini öğrenme, işlenmişse bilgi talep etme, işlenme amacını ve amacına uygun kullanılıp kullanılmadığını öğrenme, yurt içinde veya dışında aktarıldığı üçüncü kişileri bilme, eksik veya yanlış işlenmişse düzeltilmesini isteme, silinmesini veya yok edilmesini isteme, bu işlemlerin aktarıldığı üçüncü kişilere bildirilmesini isteme, münhasıran otomatik sistemlerle analiz edilmesi suretiyle aleyhinize bir sonuç çıkmasına itiraz etme ve zarara uğramanız hâlinde zararın giderilmesini talep etme haklarına sahipsiniz.',
          'Başvurularınızı kvkk@citymate.app adresine veya Ayarlar bölümündeki Veri Sahibi Başvurusu ekranından iletebilirsiniz.',
        ],
      ),
    ],
  );

  static final Map<String, LegalDocument> byId = {
    termsId: terms,
    privacyId: privacy,
    kvkkId: kvkk,
  };
}
