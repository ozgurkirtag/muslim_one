# 1.3.0 • Dahili test kapsamı

## Takvim
[2026](https://vakithesaplama.diyanet.gov.tr/dinigunler.php?yil=2026), [2027](https://vakithesaplama.diyanet.gov.tr/icerik.php?icerik=154) ve [2028](https://vakithesaplama.diyanet.gov.tr/icerik.php?icerik=185) Diyanet gün listelerindeki Ramazan ve bayram başlangıçlarıyla karşılaştırıldı. Üç örnek de 29 gündür. Tarihler medeni gün bazındadır. Kandiller gecenin başladığı gün gösterilir. Diğer yıllar için hesaplanan tarihler tahminidir. Kullanıcının ±2 gün tercihi yerel takvimi ve ilgili bildirim tarihlerini kaydırır. Gözleme dayalı kesin tarih garantisi verilmez.

İmsak sahurun sonudur. Sahurun zorunlu bir başlangıç saati yoktur. Hatırlatma varsayılan olarak imsaktan 45 dakika öncedir. Bildirimler isteğe bağlı ve yaklaşık zamanlıdır. Android güç yönetimi geciktirebilir. Uygulama açılışında ve ayarlar değiştiğinde gelecek 370 gün için yenilenir. Uygulama paylaşımı düz metin ve kullanıcı eylemi gerektirir. Oruç işaretleri içerilmez.

## Hesap ve lisans
İmsakiye yerel [adhan_dart 2.0.2](https://pub.dev/packages/adhan_dart/versions/2.0.2/license) kullanır. MIT lisansı ticari kullanıma izin verir. Türkiye için 18° tan ve gün batımına 7 dakika ekleme uygulanır. Saatler resmi Diyanet çizelgesinin kopyası değildir. Diyanet kaynakları gün karşılaştırmasında kullanıldı. İller bazında bire bir dakika uyumu doğrulanmadı. Diğer ülkelerde ülke yöntemi veya Muslim World League ve kutup koşullarında yakın uygun enlem yaklaşımı uygulanır. Şehir verisi ve saat dilimi lisansları assets/cities.txt içindedir.

Mevcut günlük namaz ekranı [AlAdhan](https://aladhan.com/credits-and-terms) kullanmaya devam eder. 13 Kasım 2026 tarihli koşullar API'nin ücretsiz ve hesapsız olduğunu, en fazla 29 gün kayıt tutulduğunu ve garanti veya kullanım senaryosuna özel açık izin verilmediğini bildirir. Ticari kullanım yasağı görülmedi. Yazılı ticari lisans doğrulanmadı. Takvim akışı bu servise istek göndermez.

## Cihaz kontrolü
Gerçek telefonu ve Android 13+ izin ekranını ayrıca sınayın. Bildirim reddi ve kabulü, yeniden başlatma, saat dilimi ve şehir değişimi, farklı metin ölçekleri, uygulama güncellemesi sonrası kayıtların korunması ve paylaşımın oruç kaydı içermemesi kontrol edilmeli. Mağaza görselleri gerçek Flutter bileşenleriyle oluşturulmuş örnek tarihlidir. Yeniden üretim için flutter test test/store/render.dart çalışır.

Geçiş reklamını denemek için yalnız Google test kimlikli debug sürümünü kullanın. Gerçek reklama tıklamayın. UMP reklam izni, 120 saniyelik süre, üç uygun ayarlar ziyareti ve açık Tamam eylemi aranır. Geri tuşu reklamı tetiklemez. Ayarlar içindeki tanı listesi yalnız o oturumun son 24 olayını taşır. Birim hazır değilse geçiş hemen tamamlanır. Reklamın geç yüklenmesi durumunda sonraki uygun ayarlar onayına kadar saklanır. İbadet ekranlarında gösterim çağrısı yoktur.

## Onay sınırı
Yalnızca dahili test dağıtımı yapıldı. Üretim sürümü, mağaza metinleri ve ekran görüntülerinin Play'de değiştirilmesi ayrı onay gerektirir. Alfa 4 ortak beyan kapsamındadır. CSV değişmedi.
