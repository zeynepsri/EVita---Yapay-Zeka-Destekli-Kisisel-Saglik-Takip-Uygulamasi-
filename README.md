# EVita

EVita; öğünleri, içilen suyu ve egzersizi tek yerde tuttuğum, içinde küçük bir yapay zekâ asistanı olan bir Flutter uygulaması. Asistan genel bir sohbet botu gibi değil, kullanıcının o gün girdiği kayıtlara bakarak cevap veriyor: ne yediğini, hedefini, kaç kalori yaktığını biliyor.

<p>
  <img src="docs/images/06-ana-sayfa.jpg" width="230" alt="Ana sayfa: günlük kalori ve makro özeti" />
  <img src="docs/images/07-ana-sayfa-koyu.jpg" width="230" alt="Ana sayfa, koyu tema" />
  <img src="docs/images/23-ai-ogun-onerisi.jpg" width="230" alt="EVita AI öğün önerisi" />
</p>

**Kullandıklarım:** Flutter / Dart, Firebase (Auth, Firestore, Cloud Functions), Google Gemini

> Not: Firebase yapılandırma dosyaları ve API anahtarları repoda yok. Yani projeyi klonlayıp direkt çalıştıramazsınız; repo daha çok kodu ve nasıl kurduğumu göstermek için burada.

## Uygulamada neler var

- **Hesap:** E-posta ile kayıt ve giriş. E-posta doğrulanmadan uygulamaya girilmiyor, şifre sıfırlama da var.
- **Beslenme:** Sabah, öğle, akşam ve ara öğün için kayıt. 96 besin ve 24 tarif arasından arama yapılabiliyor; miktar gram olarak ya da dilim, avuç, kaşık gibi ölçülerle girilebiliyor. Kalori, protein, karbonhidrat ve yağ otomatik hesaplanıyor.
- **Su:** Tek dokunuşla su ekleniyor. İçeceklerden gelen sıvı ayrıca hesaplanıyor, elle eklenen suyla üst üste sayılmıyor.
- **Spor:** 15 kategoride 121 aktivite var. Yakılan kalori MET değeri × kilo × süre formülüyle hesaplanıyor. Günlük adım hedefi ve adım kaydı da tutuluyor.
- **EVita AI:** Hedefe göre (kilo vermek, korumak ya da almak) öğün önerisi, günün beslenmesine dair kısa bir değerlendirme, tarif ve düşük tempolu spor önerileri.
- **Profil:** Boy, kilo, yaş ve kalori/makro hedefleri.
- **Geçmiş günler:** Tarihler arasında geri gidip eski kayıtlar görülebiliyor ve düzenlenebiliyor.
- Açık tema, koyu tema ya da cihazın temasını takip etme seçeneği.

## Ekran görüntüleri

**Giriş, kayıt, şifre sıfırlama ve e-posta doğrulama**

<p>
  <img src="docs/images/01-giris.jpg" width="190" alt="Giriş" />
  <img src="docs/images/02-kayit.jpg" width="190" alt="Kayıt ol" />
  <img src="docs/images/03-sifremi-unuttum.jpg" width="190" alt="Şifremi unuttum" />
  <img src="docs/images/04-eposta-dogrulama.jpg" width="190" alt="E-posta doğrulama" />
</p>

**Günlük özet ve beslenme.** Gün boşken ana sayfa böyle görünüyor; öğün ekledikçe kalori halkası ve makro çubukları doluyor.

<p>
  <img src="docs/images/05-ana-sayfa-bos.jpg" width="190" alt="Boş gün" />
  <img src="docs/images/06-ana-sayfa.jpg" width="190" alt="Öğün eklenmiş gün" />
  <img src="docs/images/08-besin-sec.jpg" width="190" alt="Besin seçimi" />
  <img src="docs/images/09-besin-detay.jpg" width="190" alt="Miktar ve hesaplanan değerler" />
</p>
<p>
  <img src="docs/images/10-olcu-secimi.jpg" width="190" alt="Ölçü birimi seçimi" />
  <img src="docs/images/11-ogunler-koyu.jpg" width="190" alt="Öğün listesi, koyu tema" />
  <img src="docs/images/07-ana-sayfa-koyu.jpg" width="190" alt="Günlük özet, koyu tema" />
</p>

**Spor.** Antrenman listesinde arama yapılabiliyor. Süreyi değiştirdikçe yakılan kalori kullanıcının kilosuna göre yeniden hesaplanıyor.

<p>
  <img src="docs/images/13-antrenman-sec.jpg" width="190" alt="Antrenman seçimi" />
  <img src="docs/images/14-antrenman-ara.jpg" width="190" alt="Antrenman arama" />
  <img src="docs/images/15-antrenman-sure.jpg" width="190" alt="Süre seçimi ve hesaplanan kalori" />
  <img src="docs/images/16-spor.jpg" width="190" alt="Günün antrenmanları" />
</p>
<p>
  <img src="docs/images/12-spor-koyu.jpg" width="190" alt="Spor ekranı, koyu tema" />
</p>

**EVita AI.** Öğün önerisi istendiğinde asistan önce hedefi soruyor, sonra o öğünde yenmiş olanları da hesaba katarak öneri veriyor.

<p>
  <img src="docs/images/21-ai-karsilama.jpg" width="190" alt="Asistan karşılama ekranı" />
  <img src="docs/images/22-ai-hedef-sec.jpg" width="190" alt="Hedef seçimi" />
  <img src="docs/images/23-ai-ogun-onerisi.jpg" width="190" alt="Öğün önerisi" />
  <img src="docs/images/24-ai-spor.jpg" width="190" alt="Düşük tempolu spor önerisi" />
</p>
<p>
  <img src="docs/images/25-ai-koyu.jpg" width="190" alt="EVita AI, koyu tema" />
</p>

**Profil**

<p>
  <img src="docs/images/17-profil.jpg" width="190" alt="Profil" />
  <img src="docs/images/19-profil-bilgileri.jpg" width="190" alt="Kişisel bilgiler" />
  <img src="docs/images/20-beslenme-hedefleri.jpg" width="190" alt="Beslenme hedefleri" />
  <img src="docs/images/18-profil-koyu.jpg" width="190" alt="Profil, koyu tema" />
</p>

## Nasıl çalışıyor

```mermaid
flowchart LR
    subgraph Cihaz["Flutter uygulaması"]
        UI["Ekranlar"]
        FSvc["FirestoreService<br/>+ InputLimits"]
        Engine["EvitaAiEngine<br/>(kural tabanlı)"]
        AISvc["EvitaAiService"]
        JSON[("Besin + antrenman<br/>JSON")]
    end

    subgraph Firebase
        Auth["Authentication"]
        FS[("Firestore")]
        CF["askEvita<br/>Cloud Function"]
        SM["Secret Manager"]
    end

    Gemini["Gemini API"]

    UI --> FSvc --> FS
    UI --> Auth
    UI --> JSON
    UI --> Engine
    Engine -- "eşleşmeyen soru" --> AISvc
    AISvc -- "callable + ID token" --> CF
    CF --> SM
    CF -- "kota (aiUsage)" --> FS
    CF --> Gemini
```

Asistana yazılan bir soru önce cihazdaki `EvitaAiEngine`'e gidiyor. Öğün önerisi, günün değerlendirmesi, hafif spor önerisi gibi sık gelen sorular burada cevaplanıyor; internete çıkmaya gerek kalmıyor ve aynı soruya her seferinde tutarlı bir cevap dönüyor. Motorun tanımadığı sorular (mesela tarif istekleri) günün özetiyle birlikte `askEvita` fonksiyonuna gönderiliyor. Fonksiyon oturumu, e-posta doğrulamasını, mesaj uzunluğunu ve kullanıcının kotasını kontrol ettikten sonra Gemini'yi sunucu tarafında çağırıyor. Modelin cevabı sadece ekranda gösteriliyor, hiçbir veriyi değiştirmiyor.

Firestore'daki yapı şöyle:

```
users/{uid}
  email, role, createdAt
  profile { name, heightCm, weightKg, age, gender }
  goals   { dailyStepGoal, dailyWaterGoalMl, dailyCalorieGoal, dailyProteinGoal, ... }
  dailyRecords/{yyyy-MM-dd}
    totalCalories, totalProtein, totalCarbs, totalFat
    waterMl (= içeceklerden gelen sıvı + manualWaterMl), manualWaterMl
    burnedCalories, stepCount
    meals/{Sabah | Öğle | Akşam | Ara Öğün}/items/{id}
    workouts/{id}
aiUsage/{uid}   # günlük AI kotası, sadece Cloud Function yazabiliyor
```

## Geliştirirken aldığım bazı kararlar

**Neden her soru Gemini'ye gitmiyor?** İlk başta bütün soruları modele gönderiyordum. Hem yavaştı hem de "kahvaltıda ne yesem?" gibi basit bir soruya her seferinde farklı, bazen alakasız cevaplar geliyordu. Sık gelen soruları kural tabanlı bir motora aldım. Motor Türkçe karakterleri sadeleştirip anahtar kelimelerden ne sorulduğunu çıkarıyor, kullanıcının hedefine ve o öğünde yediklerine göre öneri üretiyor. Gemini sadece gerçekten serbest metin gereken durumlarda devreye giriyor.

**API anahtarını uygulamadan çıkardım.** İlk sürümde Gemini anahtarını `--dart-define` ile derlemeye gömüyordum. Sonra anahtarın APK'dan çıkarılabileceğini fark edip çağrıyı bir Cloud Function'a (`functions/`) taşıdım; anahtar artık Secret Manager'da. Fonksiyon kullanıcı başına günde 50 istek ve 3 saniyede 1 istek sınırı koyuyor. Aynı anda gelen iki isteğin aynı hakkı kullanmaması için sayaç Firestore transaction'ı içinde düşülüyor.

**Prompt injection.** Sistem talimatını ayrı `systemInstruction` alanında gönderiyorum. Sohbet geçmişini tek bir metin olarak birleştirmek yerine gerçek `user` / `model` rolleriyle iletiyorum; böylece kullanıcı mesajına "EVita AI: …" yazarak modelin önceki cevabıymış gibi davranamıyor. Uygulamadan gelen veriler `<uygulama_verisi>` etiketi içinde gidiyor, geçersiz roller de sunucuda reddediliyor.

**Güvenlik kurallarda.** `firestore.rules` her kullanıcıyı sadece kendi verisine erişebilecek şekilde sınırlıyor. Kayıt sırasında ya da profil güncellerken `role` alanı değiştirilemiyor, günlük kayıtlar için e-postanın doğrulanmış olması gerekiyor ve her alan tip/aralık kontrolünden geçiyor (eksi kalori ya da 0 dakikalık antrenman kabul edilmiyor). Aynı sınırları uygulamada `InputLimits` içinde de tuttum ki kullanıcı yanlış bir şey girdiğinde anlaşılır bir mesaj görsün. Bu kısımda bir hatayı emülatör testleri sayesinde yakaladım: alt koleksiyonlar için yazdığım `{document=**}` kuralı kullanıcı belgesinin kendisini de kapsıyordu ve rol korumasını işe yaramaz hâle getiriyordu. Kuralları bu yüzden yeniden düzenledim.

**Üst üste gelen yazma işlemleri.** Günlük toplamlar her ekleme ya da silmede alt koleksiyonlardan baştan hesaplanıyor. Kullanıcı arka arkaya hızlıca su eklediğinde iki hesaplama birbirinin sonucunun üzerine yazabiliyordu. Bunu önlemek için aynı gün belgesine yapılan işlemleri bir kuyruğa koyup sırayla çalıştırıyorum.

**Besin veritabanı.** 19 kategoride 96 besin, 304 ölçü seçeneği ve 24 tariften oluşan JSON dosyasını USDA FoodData Central ve TÜBER 2022 (Türkiye Beslenme Rehberi) değerlerine bakarak kendim hazırladım. Arama Türkçe karakterlere takılmıyor; "haslanmis" ya da "yumurta haşlama" yazınca da "Haşlanmış Yumurta" çıkıyor. Değerler ortalama değerler, sadece bilgi amaçlı.

**Hata mesajları.** Kullanıcıya ham hata metni göstermiyorum, ayrıntılar sadece debug modunda loglanıyor. Giriş ve şifre sıfırlama ekranları, girilen e-postanın kayıtlı olup olmadığını belli etmemek için her durumda aynı mesajı veriyor. Sunucu loglarına da prompt ya da sağlık verisi yazılmıyor.

## Klasör yapısı

```
lib/
├── main.dart                   # Firebase'i başlatıyor
├── app.dart                    # MaterialApp, açık/koyu tema
├── auth_gate.dart              # Oturum ve e-posta doğrulamasına göre yönlendirme
├── pages/                      # Giriş, kayıt, doğrulama, şifre sıfırlama, ana sayfa, EVita AI
├── services/
│   ├── firestore_service.dart  # Firestore okuma/yazma, günlük toplamlar
│   ├── input_limits.dart       # Girdi sınırları (firestore.rules ile aynı)
│   ├── evita_ai_engine.dart    # Cihazdaki kural tabanlı motor
│   └── evita_ai_service.dart   # askEvita istemcisi
└── theme/                      # Renkler ve tema
assets/data/                    # Besin ve antrenman verileri (JSON)
functions/                      # Cloud Function: Gemini proxy, kota, istek kontrolü
firestore.rules                 # Firestore güvenlik kuralları
firestore-tests/                # Kuralların emülatör testleri
test/                           # Flutter birim testleri
```

Kullandığım sürümler: Flutter / Dart 3.11 (Material 3), Node.js 22, `gemini-2.5-flash`.

## Testler

| Ne test ediliyor | Komut | Sonuç |
|---|---|---|
| Yerel AI motoru, girdi sınırları, parola kuralları, AI istek içeriği | `flutter test` | 18 test geçiyor |
| Cloud Function istek kontrolü ve kota | `cd functions && npm test` | 13 test geçiyor |
| Firestore kuralları (başkasının verisine erişim, rol yükseltme, aralık dışı değerler) | `cd firestore-tests && npm test` (emülatörle) | 18 test geçiyor |
| `askEvita` uçtan uca: oturum yok / e-posta doğrulanmamış / geçersiz istek / kota dolu | Firebase Emulator Suite | Elle denedim |
| Statik analiz | `flutter analyze` | Uyarı yok |

Arayüzü Android'de elle test ettim (ekran görüntüleri oradan). Widget veya entegrasyon testi henüz yazmadım.

## Eksikler ve yapmak istediklerim

- Su hatırlatması şimdilik ana sayfadaki bir karttan ibaret, gerçek bir bildirim gönderilmiyor.
- Tema tercihi uygulama kapanınca sıfırlanıyor, kaydedilmesi lazım.
- Giriş ekranındaki "Beni hatırla" kutusu şu an bir işe yaramıyor; oturum zaten Firebase Auth tarafından cihazda tutuluyor.
- `home_page.dart` fazla büyüdü. Beslenme, spor ve profil sekmelerini ayrı widget'lara bölmem gerekiyor.
- Cloud Function'ın sadece gerçek uygulamadan çağrılabilmesi için Firebase App Check eklemeyi düşünüyorum.
- Besinler yerel bir JSON dosyasında; kullanıcı kendi besinini ekleyemiyor.

## Önemli not

EVita bir tıbbi cihaz değil; teşhis koymuyor, tedavi önermiyor. Öneriler genel bilgi amaçlı. Kronik bir rahatsızlık, hamilelik ya da yeme bozukluğu gibi durumlarda doktora veya diyetisyene danışmak gerekir. Cihazdaki motorun cevaplayamadığı sorular, günün beslenme özeti ve profil bilgileriyle birlikte Google Gemini'ye gönderiliyor; kullanıcı bu konuda sohbet ekranında bilgilendiriliyor.
