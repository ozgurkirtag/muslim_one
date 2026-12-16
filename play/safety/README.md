# Muslim One · Google Play Veri Güvenliği

[İçe aktarılabilir CSV](muslim-one.csv) · [Gizlilik politikası](https://ozgurkirtag.github.io/muslim_one/privacy-policy.html) · [Google yardım sayfası](https://support.google.com/googleplay/android-developer/answer/10787469)

Gönderim öncesindeki Alfa 4 şehir aramasını Open-Meteo'ya iletir. Kod 8 ve üzeri aramayı cihazda yapar. Kod 10 üretim ve Alfa incelemesine gönderildi. İnceleme tamamlandıktan sonra etkin paketleri kontrol edin. Oruç kaydı ve bildirimler yereldir. Kullanıcının başlattığı paylaşım oruç kaydını içermez. Kod 8'den itibaren arama ve saat dilimi cihazda işlenir. Eski aktif kanallar kaldırılana kadar ortak beyanda arama geçmişi kalır. Google'ın yalnızca dahili test istisnası üretim ve kapalı alfa sürümlerini kapsamıyor.

## Genel sorular

| Soru | Yanıt |
|---|---|
| Veri toplanıyor veya paylaşılıyor mu? | Evet |
| Aktarım sırasında şifreleme | Evet. Uygulama istekleri HTTPS. Google Mobile Ads verileri TLS. Statik inceleme, cihaz trafik kaydı yapılmadı. |
| Hesap oluşturma | Hiçbiri. Kullanıcı adı, parola, diğer doğrulama, OAuth ve diğer yöntemler seçilmez. |
| Başka yerde oluşturulan hesapla giriş | Hayır. Harici kimlik, kurumsal ve diğer hesaplar seçilmez. |
| Hesap silme bağlantısı | Uygulanmaz |
| Kullanıcının sunucu verisi silme talebi | Hayır. Yerel depolamayı temizleme ayrı bir işlemdir. Otomatik 90 gün seçeneği tüm SDK verileri için doğrulanmadı. URL boş. |
| Aile politikası, bağımsız güvenlik doğrulaması ve UPI rozeti | İsteğe bağlı alanlar boş. Hedef yaş kitlesi ayrıca Console'da kontrol edilmeli. |

## Seçilen türler ve tüm alt yanıtları

R = Reklam veya pazarlama, A = Analiz, G = Sahtekarlığı önleme, güvenlik ve uygunluk, İ = Uygulama işlevselliği. Tüm satırlarda geliştirici iletişimleri, kişiselleştirme ve hesap yönetimi amaçları kapalı. Reklam kişiselleştirmesi reklam amacı kapsamındadır.

| Tür | Toplama | Paylaşma | Geçici işleme | Toplama tercihi | Toplama amaçları | Paylaşma amaçları |
|---|---|---|---|---|---|---|
| Yaklaşık konum | Evet | Evet | Hayır | Zorunlu | R, A, G, İ | R, A, G, İ |
| Kilitlenme günlükleri | Evet | Evet | Hayır | Zorunlu | R, A, G | R, A, G |
| Teşhis bilgileri | Evet | Evet | Hayır | Zorunlu | R, A, G | R, A, G |
| Uygulama etkileşimleri | Evet | Evet | Hayır | Zorunlu | R, A, G | R, A, G |
| Cihaz veya diğer kimlikler | Evet | Evet | Hayır | Zorunlu | R, A, G | R, A, G |
| Uygulama içi arama geçmişi | Evet | Evet | Hayır | İsteğe bağlı | İ | İ |

Reklam kimliğini silmek bütün kimlikleri ve veri işlemeyi durdurmaz. Şehir seçimi isteğe bağlıdır. Hizmet sağlayıcı istisnası sözleşmeyle doğrulanmadığı için üçüncü taraf şehir ve vakit istekleri paylaşım olarak değerlendirildi. Zikir adı ve ilerlemesi uygulama tarafından dışarı gönderilmez. Kıblede GPS cihazda kalır.

## İşaretlenmeyen türler

Aşağıdakilerin her biri için toplama ve paylaşma kapalı, diğer alt sorular uygulanmaz.

| Kategori | Türler |
|---|---|
| Konum | Tam konum |
| Kişisel bilgiler | Ad, e-posta, kullanıcı kimlikleri, adres, telefon, ırk ve etnik köken, siyasi veya dini inançlar, cinsel yönelim, diğer kişisel bilgiler |
| Finans | Ödeme bilgileri, satın alma geçmişi, kredi puanı, diğer finansal bilgiler |
| Sağlık | Sağlık, fitness |
| Mesajlar | E-posta, SMS/MMS, diğer uygulama içi mesajlar |
| Fotoğraf ve video | Fotoğraflar, videolar |
| Ses | Ses kayıtları, müzik, diğer ses dosyaları |
| Dosyalar | Dosyalar ve dokümanlar |
| Takvim ve kişiler | Takvim etkinlikleri, kişiler |
| Etkinlik | Yüklü uygulamalar, kullanıcı üretimi diğer içerikler, diğer işlemler |
| Web | Web'e göz atma geçmişi |
| Performans | Diğer performans verileri |

## Doğrulama ve onay

Google yardım sunucusu HTTP 429 döndürdüğünden boş şema için [bir Play dışa aktarımının](https://github.com/trevlars/PhoneHome/blob/9549a36da36aa0ca75f49c4085784a70dd884c91/data_safety_export.csv) cevapları tamamen çıkarıldı. [İkinci](https://github.com/hcavarsan/pipedash/blob/4915d7fdd4e7481babcdbf1e2dd71677ba17ee00/android/fastlane/data_safety.csv) ve [üçüncü](https://github.com/xchat-app/xchat-app-main/blob/d7185a86eccabc14e8bdb372379b59f244f9e4e6/tool/play/data_safety.csv) örnekle 782 makine anahtarı karşılaştırıldı. Google sunucu kabulü yalnızca gönderimde doğrulanabilir.

Formu modelden üretmek için `SAFETY_MODE=generate python3 play/safety/form.py`, doğrulamak için `python3 play/safety/form.py` kullanın. Data safety akışının check modu yazma yapmaz. Submit yalnızca main dalında hesap sahibinin yeni çağrısını, aktif inceleme olmadığının teyidini ve tam dosya özetiyle onayını kabul eder. [applications.dataSafety](https://developers.google.com/android-publisher/api-ref/rest/v3/applications/dataSafety) doğrudan POST işlemidir. Edits koruması, salt okunur yetki sınaması ve deneme gönderimi yoktur. Yayın zinciri kendiliğinden beyan göndermez. Uygulama için politika beyanlarını yönetme yetkisi gerekebilir.
