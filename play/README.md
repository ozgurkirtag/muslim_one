# Muslim One için Google Play hazırlığı

`python3 play/release.py` çevrimdışı olarak metin uzunluklarını ve pubspec build numarasına ait sürüm notunu kontrol eder. Yeni sürümlerde `tr-TR/changelogs/<versionCode>.txt` ekleyin. Play Console’da paket adını ve son kullanılan sürüm kodunu kontrol edin. Geçerli kod 6 veya üzerindeyse yeni bir kodla tekrar derleyin.

## Bir defalık bağlantı

1. Google Cloud projesinde Google Play Android Developer API, IAM Service Account Credentials API ve Security Token Service API hizmetlerini etkinleştirin. Bu uygulama için ayrı bir hizmet hesabı oluşturun. JSON anahtarı indirmeyin.
2. Play Console → Kullanıcılar ve izinler bölümünden hizmet hesabının e-posta adresini yalnızca `com.kirtagapps.muslimone` için davet edin. Uygulama bilgilerini görüntüleme ve test kanallarına sürüm yükleme izinlerini verin. Liste doğrulaması için mağaza varlığını yönetme izni de gerekir. Üretim izni vermeyin.
3. Google Cloud IAM → Workload Identity Federation bölümünde GitHub Actions için havuz ve OIDC sağlayıcısı oluşturun. Issuer olarak `https://token.actions.githubusercontent.com`, eşlemeler olarak `google.subject=assertion.sub` ve `attribute.repository_id=assertion.repository_id` girin. Sağlayıcının koşulunu aşağıdaki gibi sınırlayın.

```
assertion.repository_id == '1303084054' &&
assertion.ref == 'refs/heads/main' &&
assertion.workflow_ref == 'ozgurkirtag/muslim_one/.github/workflows/play.yml@refs/heads/main' &&
assertion.sub == 'repo:ozgurkirtag/muslim_one:environment:play-internal'
```

4. Hizmet hesabı üzerinde `principalSet://iam.googleapis.com/projects/PROJECT_NUMBER/locations/global/workloadIdentityPools/POOL_ID/attribute.repository_id/1303084054` üyesine yalnızca `roles/iam.workloadIdentityUser` verin. PROJECT_NUMBER ve POOL_ID yerine havuzun proje numarası ve kimliğini kullanın.
5. GitHub → Settings → Environments altında `play-internal` ortamını yalnızca main dalı ve zorunlu inceleyen ile yapılandırın. Ortam değişkenlerine `PLAY_WIF_PROVIDER` (projects/…/locations/global/workloadIdentityPools/…/providers/…) ve `PLAY_SERVICE_ACCOUNT` (e-posta) ekleyin. Ortam onayı tanımlanana kadar bağlantıyı etkinleştirmeyin.
6. Geçiş reklamı kimliği release sürümünde tanımlıdır. AdMob panelindeki iki dakika başına bir gösterim sınırını uygulamadaki 120 saniyelik alt sınırla birlikte koruyun. Geçiş reklamı yalnızca her üçüncü uygun Ayarlar ziyaretinde, kullanıcı onay simgesine dokunduğunda hazırsa gösterilir. Sistem geri hareketi reklam açmaz. Video seçimini AdMob yapar. AdMob Gizlilik ve Mesajlaşma bölümünde ilgili bölgelerin izin mesajlarını yapılandırın. Testlerde yalnızca debug sürümünü ve test cihazlarını kullanın.

## Onay sonrası kullanım

- İş akışı main dalına alındıktan sonra Actions → Play Console preparation → Run workflow üzerinden çalışır. Başka bir Play Console düzenlemesi açıkken çalıştırmayın.
- `validate-tr` yalnızca Türkçe listeyi geçici bir düzenlemede doğrular ve siler. Mağaza değişmez. Son onaydan sonra Play Console → Ana mağaza girişi → Türkçe bölümüne title, short_description ve full_description dosyalarını uygulayın. Diğer dilleri koruyun.
- `internal-draft` için aynı main commit'inin başarılı Android Build çalışmasının sayısal kimliğini girin. İmzalı AAB ve Türkçe notlar dahili test kanalına taslak olarak kaydedilir. Bu işlem sürüm kodunu kullanabilir. Açık bir taslak varsa önce inceleyin.
- İş akışı üretime çıkamaz. Play Console’da uygulama imzalama sertifikasını, ön lansman raporunu, veri güvenliği ve reklam beyanlarını kontrol edin. Üretim ve mağaza metinlerinin yayımlanması ayrı onay gerektirir.
