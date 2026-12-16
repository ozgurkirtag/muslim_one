# Muslim One 1.3.0+10 üretim kontrolü

## Takvim
[2026](https://vakithesaplama.diyanet.gov.tr/dinigunler.php?yil=2026), [2027](https://vakithesaplama.diyanet.gov.tr/icerik.php?icerik=154) ve [2028](https://vakithesaplama.diyanet.gov.tr/icerik.php?icerik=185) Diyanet gün listelerindeki Ramazan ve bayram başlangıçlarıyla karşılaştırıldı. Üç örnek de 29 gündür. Tarihler medeni gün bazındadır. Kandiller gecenin başladığı gün gösterilir. Diğer yıllar için hesaplanan tarihler tahminidir. Kullanıcının ±2 gün tercihi yerel takvimi ve ilgili bildirim tarihlerini kaydırır. Gözleme dayalı kesin tarih garantisi verilmez.

İmsak sahurun sonudur. Sahurun zorunlu bir başlangıç saati yoktur. Hatırlatma varsayılan olarak imsaktan 45 dakika öncedir. Bildirimler isteğe bağlı ve yaklaşık zamanlıdır. Android güç yönetimi geciktirebilir. Uygulama açılışında ve ayarlar değiştiğinde gelecek 370 gün için yenilenir. Uygulama paylaşımı düz metin ve kullanıcı eylemi gerektirir. Oruç işaretleri içerilmez.

## Hesap ve lisans
İmsakiye yerel [adhan_dart 2.0.2](https://pub.dev/packages/adhan_dart/versions/2.0.2/license) kullanır. MIT lisansı ticari kullanıma izin verir. Türkiye için 18° tan ve gün batımına 7 dakika ekleme uygulanır. Saatler resmi Diyanet çizelgesinin kopyası değildir. Diyanet kaynakları gün karşılaştırmasında kullanıldı. Yerel takvimlerle dakika farkları olabilir. Diğer ülkelerde ülke yöntemi veya Muslim World League ve kutup koşullarında yakın uygun enlem yaklaşımı uygulanır. Şehir verisi ve saat dilimi lisansları assets/cities.txt içindedir.

Mevcut günlük namaz ekranı [AlAdhan](https://aladhan.com/credits-and-terms) kullanmaya devam eder. 13 Kasım 2026 tarihli koşullar API'nin ücretsiz ve hesapsız olduğunu, en fazla 29 gün kayıt tutulduğunu ve garanti veya kullanım senaryosuna özel açık izin verilmediğini bildirir. Ticari kullanım yasağı görülmedi. Yazılı ticari lisans doğrulanmadı. Takvim akışı bu servise istek göndermez.

## Cihaz kontrolü
Gerçek telefonu ve Android 13+ izin ekranını ayrıca sınayın. Bildirim reddi ve kabulü, yeniden başlatma, saat dilimi ve şehir değişimi, farklı metin ölçekleri, uygulama güncellemesi sonrası kayıtların korunması ve paylaşımın oruç kaydı içermemesi kontrol edilmeli. Mağaza görselleri gerçek Flutter bileşenleriyle oluşturulmuş örnek tarihlidir. Yeniden üretim için flutter test test/store/render.dart çalışır.

Geçiş reklamını denemek için yalnız Google test kimlikli debug sürümünü kullanın. Gerçek reklama tıklamayın. UMP reklam izni, 120 saniyelik süre, üç uygun ayarlar ziyareti ve açık Tamam eylemi aranır. Geri tuşu reklamı tetiklemez. Ayarlar içindeki tanı listesi yalnız o oturumun son 24 olayını taşır. Birim hazır değilse geçiş hemen tamamlanır. Reklamın geç yüklenmesi durumunda sonraki uygun ayarlar onayına kadar saklanır. İbadet ekranlarında gösterim çağrısı yoktur.

## 16 Aralık 2026 kontrol sonuçları

- [Android Build 85](https://github.com/ozgurkirtag/muslim_one/actions/runs/49817035155) ile üretilen 1.3.0+10, [imza ve reklam kimliği kontrolünden](https://github.com/ozgurkirtag/muslim_one/actions/runs/49818551770) geçti. SHA-256 değeri `f52790ece9cde184cb014e333f0e4fca95f03161bbf249230f33bd21c56ca999`. Flutter analizi temiz, 46 Flutter testi başarılı.
- 2026 Ramazanı için İstanbul, Ankara, İzmir, Bursa, Antalya, Erzurum ve Van’da 203 şehir-gün [Diyanet imsakiyeleriyle](https://ramazan.diyanet.gov.tr/tr-TR/Imsakiye/ImsakiyePdf?ilceId=9541) karşılaştırıldı. İmsak 0–1 dakika önce, iftar 0–1 dakika sonra çıktı. AlAdhan yöntem 13 ile İstanbul, Ankara ve İzmir 2027 Ramazan ayı karşılaştırmasında her iki vakit için en büyük mutlak fark bir dakika oldu. 2027 için resmî dakika eşleşmesi doğrulanmadı.
- 2026 boyunca üç şehirde altı günlük vakit için AlAdhan ve [Diyanet](https://namazvakitleri.diyanet.gov.tr/tr-TR/9541/istanbul-icin-namaz-vakti) karşılaştırıldı. 6.570 vaktin 6.502’si en çok bir dakika farklı, 18 akşam ve 50 yatsı vakti iki dakika erkendi. İki dakikalık farkların tamamı Ramazan dışındaydı. 2026 Hicri gün numaralarında fark görülmedi.
- 2027 Ramazanı için dizindeki 4.350 Türkiye kaydı ile diğer saat dilimlerinden seçilen örnekler dahil 394 saat diliminde 4.743 yerleşim ve 137.547 satır kontrol edildi. Şehir tarihi ve imsak–iftar sırası doğruydu. Bu kontrol her şehrin yerel resmi takvimiyle karşılaştırma içermez.
- API 36 hedefli AAB'de yalnızca yaklaşık konum var. Tek seferlik konum kullanıcı eylemiyle alınır. Hassas ve arka plan konum izinleri çıkarıldı. Yaklaşık konumun belirsizliği yüksekse yön gizlenir. Kullanıcı koordinatları kendisi girebilir. [Google konum politikası](https://support.google.com/googleplay/android-developer/answer/17033915) uyarınca hassas konuma sürekli erişim talep edilmedi.
- Gerçek telefonda sensör kalibrasyonu, konum ve bildirim izin diyalogları, yeniden başlatma sonrası teslim, güç tasarrufu ve canlı video gösterimi doğrulanmadı.

## Google Play

[Ön doğrulamadan](https://github.com/ozgurkirtag/muslim_one/actions/runs/49819532395) sonra [üretim ve Alpha ile iki mağaza kaydı aynı işlemde incelemeye gönderildi](https://github.com/ozgurkirtag/muslim_one/actions/runs/49819681183). Son gönderimde tüm kanal durumları API’den başarıyla okundu. Play Console’da bekleyen konum beyanı kalmadı. Google incelemesi sonuçlanınca tüm kanallardaki etkin dağıtımları ve eski Alpha 4’ten kaynaklanan uygulama içi arama geçmişi beyanını tekrar denetleyin. Veri güvenliği CSV’si bu işlemde gönderilmedi.
