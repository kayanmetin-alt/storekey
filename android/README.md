# Şifre Kasası (Android)

Bu klasör, iOS projesindeki uygulamanın Android Studio (Kotlin + Jetpack Compose) karşılığıdır.

## Açma

- Android Studio’da **`android/`** klasörünü proje olarak açın.

## Not (Gradle Wrapper)

Bu repoda ikili dosya üretmediğim için `gradle/wrapper/gradle-wrapper.jar` ekli değil.
Android Studio genelde wrapper dosyalarını kendisi oluşturabilir; olmazsa:

```bash
cd android
gradle wrapper
```

Sonra tekrar senkronize edin.

## Özellikler (iOS ile bire bir)

- Kurulum: ana parola + güvenlik sorusu/cevap
- Giriş: parola + biyometrik, (opsiyonel) 5 yanlış → 30 sn kilit
- Kurtarma: güvenlik sorusu ile parola sıfırlama, artan ceza
- Kasa: liste/arama/ekle/düzenle/sil, kopyalayınca “Kopyalandı”
- Ayarlar: eski şifreleri sakla, listede maskele, biyometrik, güvenlik kilidi, otomatik kilitleme
- Otomatik kilit: arkaplana gidince ve 1 dk inaktivitede kilit

