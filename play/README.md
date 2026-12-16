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

Kıble sensör verisi cihazda kalır. Şehir aramaları Open-Meteo'ya, seçili şehrin koordinatları Open-Meteo ve AlAdhan'a gider. Play veri güvenliği formunda uygulama içi arama geçmişi ve yaklaşık konum için uygulama işlevselliğini ayrıca değerlendirin. Reklam izinleri için AdMob Gizlilik ve Mesajlaşma ekranında ilgili bölgelerin mesajlarını ve gizlilik bağlantısını doğrulayın.
