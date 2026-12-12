<div align="center">

# 💜 EVita

**Beslenme, su ve egzersiz takibini tek ekranda toplayan, yapay zekâ destekli kişisel sağlık asistanı**

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?logo=firebase&logoColor=black)
![Cloud Functions](https://img.shields.io/badge/Cloud%20Functions-Node.js%2022-339933?logo=nodedotjs&logoColor=white)
![Gemini](https://img.shields.io/badge/Google%20Gemini-8E75B2?logo=googlegemini&logoColor=white)

<img src="docs/images/06-ana-sayfa.jpg" width="230" alt="Ana sayfa: günlük kalori ve makro özeti" />
&nbsp;
<img src="docs/images/07-ana-sayfa-koyu.jpg" width="230" alt="Ana sayfa, koyu tema" />
&nbsp;
<img src="docs/images/23-ai-ogun-onerisi.jpg" width="230" alt="EVita AI öğün önerisi" />

</div>

---

> Bu depo, EVita'nın nasıl tasarlandığını ve geliştirildiğini göstermek için hazırlanmıştır. Firebase yapılandırma dosyaları ve API anahtarları depoda **bulunmaz**; bu nedenle uygulama klonlanıp olduğu gibi çalıştırılamaz.

## 📖 Proje Hakkında

Beslenme takibi yapan uygulamaların çoğu ya yalnızca kalori sayar ya da yapay zekâyı kullanıcının verisinden kopuk, genel bir sohbet botu olarak sunar. EVita'da amaç, kullanıcının **o günkü gerçek kayıtlarına** (öğünler, makrolar, su, egzersiz, hedefler) bakarak öneri veren bir asistanı, sade bir takip deneyimiyle birleştirmekti.

Uygulama; e-posta doğrulamalı hesap sistemi, Türkçe bir besin ve antrenman veritabanı, günlük özet ekranı ve **EVita AI** asistanından oluşur. Asistan sık sorulan soruları cihaz üzerinde kural tabanlı bir motorla anında yanıtlar; serbest sorular ise sunucu tarafındaki bir Cloud Function aracılığıyla Google Gemini'ye gider.

## ✨ Özellikler

| Alan | Neler var |
|---|---|
| 🔐 **Hesap** | E-posta ile kayıt ve giriş, zorunlu e-posta doğrulama, şifre sıfırlama |
| 🍽️ **Beslenme** | Sabah / Öğle / Akşam / Ara Öğün kaydı; 96 besin ve 24 tarif içinde arama; gram, dilim, avuç, kaşık gibi ölçü seçenekleri; kalori, protein, karbonhidrat ve yağın otomatik hesabı |
| 💧 **Su** | Tek dokunuşla su ekleme; içeceklerden gelen sıvı ayrıca hesaplanır, elle girilen suyla iki kez sayılmaz |
| 🏃 **Spor** | 15 kategoride 121 aktivite; yakılan kalori MET değeri × kullanıcının kilosu × süre ile hesaplanır; adım hedefi ve günlük adım kaydı |
| 🤖 **EVita AI** | Hedefe göre (kilo vermek / korumak / almak) öğün önerisi, günlük beslenme değerlendirmesi, tarif ve düşük tempolu spor önerileri |
| 👤 **Profil** | Boy, kilo, yaş; kalori ve makro hedefleri |
| 🎨 **Tema** | Açık, koyu ve cihaz temasını izleyen mod |
| 📅 **Geçmiş** | Tarihler arasında gezinerek geçmiş günlerin kayıtlarını görme ve düzenleme |

## 📱 Ekran Görüntüleri

### Hesap ve oturum

<p>
  <img src="docs/images/01-giris.jpg" width="190" alt="Giriş" />
  <img src="docs/images/02-kayit.jpg" width="190" alt="Kayıt ol" />
  <img src="docs/images/03-sifremi-unuttum.jpg" width="190" alt="Şifremi unuttum" />
  <img src="docs/images/04-eposta-dogrulama.jpg" width="190" alt="E-posta doğrulama" />
</p>

### Günlük özet ve beslenme

İlk açılışta boş bir gün, öğün eklendikten sonra kalori halkası ve makro çubukları dolar.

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

### Spor

Antrenman listesi aranabilir; süre seçildikçe yakılan kalori, kullanıcının kilosuna göre anında güncellenir.

<p>
  <img src="docs/images/13-antrenman-sec.jpg" width="190" alt="Antrenman seçimi" />
  <img src="docs/images/14-antrenman-ara.jpg" width="190" alt="Antrenman arama" />
  <img src="docs/images/15-antrenman-sure.jpg" width="190" alt="Süre seçimi ve hesaplanan kalori" />
  <img src="docs/images/16-spor.jpg" width="190" alt="Günün antrenmanları" />
</p>
<p>
  <img src="docs/images/12-spor-koyu.jpg" width="190" alt="Spor ekranı, koyu tema" />
</p>

### EVita AI

Öğün sorularında asistan önce hedefi sorar, ardından o öğünde zaten yenenleri dikkate alarak alternatif sunar.

<p>
  <img src="docs/images/21-ai-karsilama.jpg" width="190" alt="Asistan karşılama ekranı" />
  <img src="docs/images/22-ai-hedef-sec.jpg" width="190" alt="Hedef seçimi" />
  <img src="docs/images/23-ai-ogun-onerisi.jpg" width="190" alt="Öğün önerisi" />
  <img src="docs/images/24-ai-spor.jpg" width="190" alt="Düşük tempolu spor önerisi" />
</p>
<p>
  <img src="docs/images/25-ai-koyu.jpg" width="190" alt="EVita AI, koyu tema" />
</p>

### Profil ve tema

<p>
  <img src="docs/images/17-profil.jpg" width="190" alt="Profil" />
  <img src="docs/images/19-profil-bilgileri.jpg" width="190" alt="Kişisel bilgiler" />
  <img src="docs/images/20-beslenme-hedefleri.jpg" width="190" alt="Beslenme hedefleri" />
  <img src="docs/images/18-profil-koyu.jpg" width="190" alt="Profil, koyu tema" />
</p>

## 🏗️ Mimari

```mermaid
flowchart LR
    subgraph Cihaz["📱 Flutter uygulaması"]
        UI["Ekranlar<br/>(giriş, ana sayfa, spor, profil, AI)"]
        FSvc["FirestoreService<br/>+ InputLimits"]
        Engine["EvitaAiEngine<br/>kural tabanlı yerel motor"]
        AISvc["EvitaAiService"]
        JSON[("Yerel JSON<br/>besin + antrenman")]
    end

    subgraph Firebase["☁️ Firebase"]
        Auth["Authentication<br/>e-posta doğrulama"]
        FS[("Cloud Firestore<br/>güvenlik kuralları")]
        CF["Cloud Function<br/>askEvita"]
        SM["Secret Manager<br/>Gemini anahtarı"]
    end

    Gemini["Google Gemini API"]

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

### EVita AI soru akışı

1. Kullanıcının sorusu önce cihaz üzerindeki `EvitaAiEngine`'e gider. Öğün önerisi, günlük beslenme değerlendirmesi ve düşük tempolu spor gibi sık sorular burada, ağ isteği olmadan ve tutarlı biçimde yanıtlanır.
2. Eşleşmeyen sorular (ör. tarif istekleri), günün özetiyle birlikte `askEvita` Cloud Function'ına gönderilir.
3. Fonksiyon; oturumu, e-posta doğrulamasını, mesaj uzunluğunu ve kullanıcı başına kotayı kontrol eder, ardından Gemini'yi sunucu tarafında çağırır. Anahtar uygulamaya hiç girmez.
4. Model çıktısı yalnızca ekranda gösterilir; hiçbir veriyi değiştirmez ya da işlem tetiklemez.

### Firestore veri modeli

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
aiUsage/{uid}   # yapay zekâ günlük kotası; yalnızca Cloud Function yazar
```

## 🧠 Teknik Kararlar ve Öne Çıkan Detaylar

**Hibrit yapay zekâ: yerel motor + Gemini.** Her soruyu modele göndermek hem yavaş hem maliyetliydi; ayrıca "kahvaltıda ne yemeliyim?" gibi sorularda tutarsız cevaplar üretiyordu. Sık soruları kural tabanlı bir motora taşıdım: Türkçe karakterleri sadeleştirip anahtar kelimeye göre niyeti buluyor, hedefe ve o öğünde zaten yenenlere göre öneri üretiyor. Model yalnızca gerçekten serbest metin gereken yerde devreye giriyor.

**API anahtarı uygulamada değil, sunucuda.** İlk sürümde Gemini anahtarı `--dart-define` ile derlemeye gömülüyordu. Bu yöntemde anahtar APK'dan çıkarılabildiği için Gemini çağrısını bir Firebase Cloud Function'a (`functions/`) taşıdım. Anahtar Secret Manager'da duruyor. Fonksiyon kullanıcı başına günde 50 istek ve 3 saniyede 1 istek sınırı uyguluyor; sayaç, eş zamanlı isteklerin aynı hakkı iki kez kullanamaması için Firestore transaction'ı içinde düşülüyor.

**Prompt enjeksiyonuna karşı yapı.** Sistem talimatı ayrı alanda (`systemInstruction`) gönderiliyor. Sohbet geçmişi düz metin olarak birleştirilmek yerine gerçek `user` / `model` rolleriyle iletiliyor; böylece kullanıcı "EVita AI: …" yazarak modelin önceki cevabını taklit edemiyor. Kullanıcı verisi `<uygulama_verisi>` etiketi içinde veri olarak işaretleniyor ve geçersiz roller sunucuda reddediliyor.

**Güvenliği istemciye değil, kurallara bağlamak.** `firestore.rules` her kullanıcıyı yalnızca kendi verisiyle sınırlıyor. Kayıtta ya da profil güncellemesinde `role` alanı belirlenemiyor. Günlük veriler e-posta doğrulaması istiyor. Her alan tip ve aralık kontrolünden geçiyor; örneğin eksi kalori ya da 0 dakikalık antrenman reddediliyor. Aynı sınırlar uygulamada `InputLimits` içinde tutuluyor, böylece kullanıcı hatalı girişte anlaşılır bir mesaj görüyor. Geliştirme sırasında alt koleksiyonlar için kullanılan `{document=**}` kalıbının kullanıcı belgesinin kendisini de kapsadığını ve rol korumasını deldiğini emülatör testiyle tespit edip kuralları yeniden yapılandırdım.

**Yarış durumuna karşı sıralı hesaplama.** Günlük toplamlar her ekleme ya da silmede alt koleksiyonlardan yeniden hesaplanıyor. Kullanıcı hızlıca arka arkaya su eklediğinde iki hesaplamanın birbirinin sonucunu ezmemesi için aynı gün belgesi üzerindeki işlemler bir kuyrukta sırayla çalıştırılıyor.

**Kaynaklı, Türkçe besin veritabanı.** 19 kategoride 96 besin, 304 ölçü seçeneği ve 24 tarif içeren JSON veritabanını USDA FoodData Central ve Türkiye Beslenme Rehberi (TÜBER 2022) değerlerini referans alarak hazırladım. Arama; besin adı, kategori ve takma adlar üzerinde Türkçe karakterlerden bağımsız çalışıyor, bu sayede "haslanmis" ya da "yumurta haşlama" yazmak da "Haşlanmış Yumurta"yı buluyor. Değerler ortalama değerlerdir ve uygulamada yalnızca bilgilendirme amacıyla kullanılır.

**Hata mesajlarında bilgi sızdırmamak.** Kullanıcıya ham hata metni gösterilmiyor, ayrıntılar yalnızca debug modunda loglanıyor. Giriş ve şifre sıfırlama ekranları, girilen e-postanın kayıtlı olup olmadığını ele vermeyecek şekilde aynı mesajı gösteriyor. Sunucu logları istem ya da sağlık verisi içermiyor.

## 🛠️ Kullanılan Teknolojiler

| Katman | Teknoloji |
|---|---|
| Mobil uygulama | Flutter, Dart 3.11, Material 3 |
| Kimlik doğrulama | Firebase Authentication (e-posta / şifre, e-posta doğrulama) |
| Veritabanı | Cloud Firestore + güvenlik kuralları |
| Sunucu | Cloud Functions for Firebase (Node.js 22, callable function), Secret Manager |
| Yapay zekâ | Google Gemini API (`gemini-2.5-flash`), kural tabanlı yerel motor |
| Test | `flutter_test`, Node.js `node:test`, `@firebase/rules-unit-testing` + Firebase Emulator Suite |

## 📂 Proje Yapısı

```
lib/
├── main.dart                   # Firebase başlatma
├── app.dart                    # MaterialApp, açık/koyu tema
├── auth_gate.dart              # Oturum ve e-posta doğrulama durumuna göre yönlendirme
├── pages/                      # Giriş, kayıt, doğrulama, şifre sıfırlama, ana sayfa, EVita AI
├── services/
│   ├── firestore_service.dart  # Firestore okuma/yazma, günlük toplamların hesabı
│   ├── input_limits.dart       # Girdi aralıkları (firestore.rules ile aynı)
│   ├── evita_ai_engine.dart    # Cihaz üzerindeki kural tabanlı cevap motoru
│   └── evita_ai_service.dart   # askEvita Cloud Function istemcisi
└── theme/                      # Renk paleti ve tema
assets/data/                    # Besin ve antrenman veritabanları (JSON)
functions/                      # Cloud Function: Gemini proxy, kota, istek doğrulama
firestore.rules                 # Firestore güvenlik kuralları
firestore-tests/                # Kuralların emülatör testleri
test/                           # Flutter birim testleri
```

## 🧪 Test ve Doğrulama

| Kapsam | Test | Durum |
|---|---|---|
| Yerel AI motoru, girdi sınırları, parola politikası, AI istek yükü | `flutter test` | ✅ 18 test geçiyor |
| Cloud Function istek doğrulama ve kota mantığı | `cd functions && npm test` | ✅ 13 test geçiyor |
| Firestore kuralları: başka kullanıcının verisi, rol yükseltme, aralık dışı değerler | `cd firestore-tests && npm test` (emülatör) | ✅ 18 test geçiyor |
| `askEvita` uçtan uca: oturumsuz / doğrulanmamış / geçersiz istek / kota | Firebase Emulator Suite | ✅ elle doğrulandı |
| Statik analiz | `flutter analyze` | ✅ sorun yok |

Arayüz akışları Android üzerinde elle denendi (yukarıdaki ekran görüntüleri); otomatik widget veya entegrasyon testi henüz yok.

## 🚧 Bilinen Sınırlamalar ve Sonraki Adımlar

- **Su hatırlatması** şu an ana sayfadaki bir hatırlatma kartıdır; zamanlanmış bildirim (push / local notification) yoktur.
- **Tema tercihi** uygulama kapatıldığında sıfırlanır; kalıcı hâle getirilmesi planlanıyor.
- Giriş ekranındaki **"Beni hatırla"** seçeneği şimdilik görseldir. Oturum, Firebase Authentication tarafından zaten cihazda korunur.
- `home_page.dart` tek dosyada büyüdü; beslenme, spor ve profil sekmelerinin ayrı widget'lara bölünmesi planlanıyor.
- Firebase App Check eklenerek Cloud Function'ın yalnızca gerçek uygulamadan çağrılması sağlanabilir.
- Besin veritabanı yerel JSON dosyasındadır; kullanıcıların kendi besinlerini ekleyebilmesi henüz desteklenmiyor.

## ⚠️ Sorumluluk Reddi

EVita bir tıbbi cihaz değildir ve tanı ya da tedavi önermez. Verilen öneriler genel bilgilendirme amaçlıdır; kronik hastalık, hamilelik, yeme bozukluğu gibi durumlarda bir doktora veya diyetisyene danışılmalıdır. Cihazda yanıtlanamayan sorular, günlük beslenme özeti ve profil bilgileriyle birlikte Google Gemini'ye gönderilir; kullanıcı bu konuda sohbet ekranında bilgilendirilir.
