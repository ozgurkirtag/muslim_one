# Muslim One sürüm işlemleri

## Dahili test

Android Build, main dalına gönderimde testleri çalıştırır ve imzalı AAB üretir. Dahili test için Actions → Android Build → Run workflow → main → Upload to Google Play Internal Testing kutusunu seçin. Alternatif olarak main üzerindeki birleştirme mesajı tam olarak `[play-internal] ` ile başlarsa aynı işlem otomatik yapılır. Her iki yöntem de aynı testlerden ve imza kontrollerinden geçer. Bir sürüm için yalnızca birini kullanın.

- `pubspec.yaml` en düşük hedefi belirtir. Google Play kanalları, paketler ve APK’lar içindeki en yüksek kodun bir fazlası alınır. Gerekirse yama numarası da artırılır. Yeni bir ana veya ara sürümde pubspec tabanını yükseltin. Nihai numara derlemede uygulanır, GitHub'a geri yazılmaz.
- `play/tr-TR/changelogs/<kod>.txt` Türkçe sürüm notudur. Eksikse `default.txt` kullanılır. Yayından önce değişikliklere uygun metin ekleyin.
- Yayın iş akışları aynı anda çalışmaz. Yüklemeden önce numaralar tekrar kontrol edilir. Çakışma, açık taslak, imza hatası veya özet uyuşmazlığında işlem durur. Başka araçtan yükleme yapıldıysa güncel envanterle yeniden derleyin.
- Play tarafından yükleme sırasında reddedilen veya başka bir düzenlemede kullanılan kodların tamamı API envanterinde görünmeyebilir. Aynı kodu zorlamayın. Gerektiğinde pubspec alt sınırını artırın.
- Commit çağrıları `changesInReviewBehavior=ERROR_IF_IN_REVIEW` kullanır. İnceleme engelinde otomatik iptal veya korumasız tekrar yoktur. İnceleme bittikten sonra dahili test akışını yeniden çalıştırın.

## Mağaza ve üretim

Actions → Play Console approval yalnızca main üzerinde depo sahibinin yeni manuel çağrısı ile çalışır. Yeniden çalıştırma yetmez. İşlemler birbirinden bağımsızdır.

| İşlem | Onay | Etki |
|---|---|---|
| validate-tr | Boş | Türkçe metinleri geçici düzenlemede doğrular ve siler |
| listing-tr | `listing-tr <kod>` | Yalnızca tr-TR başlık ve açıklamalarını değiştirir |
| production | `production <kod>` | Dahili testte aynı kodla tamamlanmış paketi Türkçe notlarıyla üretime gönderir |

Son iki işlemde version_code alanını ve onay alanındaki kodu aynı girin. Üretim tam dağıtım talebidir. Google incelemesi ve yönetilen yayın ayarları ayrıca geçerlidir. Play Console’da bekleyen değişiklikleri ve test sonuçlarını önce kontrol edin. Üretim işlemi mağaza metinlerini güncellemez.

Mevcut `GCP_WORKLOAD_IDENTITY_PROVIDER` ve `GCP_SERVICE_ACCOUNT` değişkenleri kullanılır. WIF sağlayıcısının izin verdiği iş akışlarını ve hizmet hesabının uygulama bazındaki test, mağaza yönetimi ve üretim izinlerini Play Console’da kontrol edin. Gerekmedikçe ek yetki vermeyin. İmzalama sırları değişmez.

## Veri güvenliği

[Beyan, kontroller ve CSV](safety/README.md). 1.2.1 ile şehir araması ve IANA saat dilimi cihazda işlenir. Eski kanalları da hesaba katın.

## 1.3.0+10 geçişi

Bu sürüm için Play Console approval iş akışındaki `validate-candidate` seçeneği imzalı AAB'nin SHA-256 değerini Play'den tekrar okur. Üretim 8, Alpha 4 ve dahili 10 dışında bir kanal, taslak veya kademeli yayın görürse durur. İki mağaza kaydını, ekran görüntülerini ve sürüm notlarını geçici bir düzenlemede kontrol eder. Play doğrulama işlemi sonrasında düzenlemeyi siler. Mevcut görseller silinmez.

`submit-candidate` aynı kontrolleri tekrarlar. Yayın sahibinin onayı, bekleyen Play incelemesi kontrolü, imzalı pakette izin doğrulaması, başarılı deneme ve aynı Git revizyonu gereklidir. Onay girişi `alpha production store 10 <tam Git SHA>` biçimindedir. Hedefler Alpha ve üretim kanalları ile Türkçe ve İngilizce mağaza kayıtlarıdır. Aynı kod başka sürümde tekrar kullanılamaz. Eski paketler yayından kalktıktan sonra Uygulama içeriği ile veri güvenliği beyanını yeniden kontrol edin.
