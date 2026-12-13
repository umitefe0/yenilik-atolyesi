# Yenilik Atölyesi — İnsan × Decision API × TRIZ

Yazılım mühendisliği çelişkilerini keşfetmek için Ruby CLI. Kullanıcı ile OpenRouter üzerinden ücretsiz Perplexity Decider V1.3 karar modeli aynı adayları değerlendirir; kararlar tur bitene kadar gizlenir. Olasılık farkı ceza puanına dönüşür.

## Kurulum ve çalıştırma

Ruby **3.4** gerekir (`.ruby-version`). Uygulama Net::HTTP, URI ve JSON kullanır. Testler Ruby kurulumuyla gelen Minitest'i kullanır; eksikse `gem install minitest` çalıştırın.

1. [OpenRouter API keys](https://openrouter.ai/keys) sayfasından ücretsiz hesapla anahtar oluşturun. Bakiye yüklemeniz gerekmez.
2. Anahtarı yalnızca ortam değişkenine tanımlayın. `.env` otomatik yüklenmez. Anahtarı GitHub'a veya sohbete koymayın.
3. Proje dizininde `ruby yenilik.rb` çalıştırın.

PowerShell 7 — anahtarı komut geçmişine yazmadan:

```powershell
$env:OPENROUTER_API_KEY = Read-Host 'OpenRouter API anahtarı' -MaskInput
ruby yenilik.rb
Remove-Item Env:OPENROUTER_API_KEY
```

Bash:

```bash
read -rs -p 'OpenRouter API anahtarı: ' OPENROUTER_API_KEY; echo
export OPENROUTER_API_KEY
ruby yenilik.rb
unset OPENROUTER_API_KEY
```

Model `perplexity/pplx-decider-v1.3:free` olarak sabittir. İstek `https://openrouter.ai/api/alpha/decisions` adresine gider; ücretli modele otomatik geçiş veya chat completions çağrısı yoktur. Karne yanıtın model kimliğini gösterir. Niyet ve önceki adımların bağlamı OpenRouter üzerinden Perplexity'ye gönderilir; uygulama bunları diske kaydetmez.

### Ücretsiz kullanım sınırı

6 Aralık 2026 tarihinde [model sayfası](https://openrouter.ai/perplexity/pplx-decider-v1.3%3Afree/) modeli ücretsiz bir karar modeli olarak listeliyor. [OpenRouter ücretsiz modeller açıklaması](https://openrouter.ai/collections/free-models/) `:free` modeller için kredi alımının gerekmediğini, ücretsiz hesaplarda 20 istek/dakika ve 50 istek/gün sınırını belirtiyor. Başarısız denemeler de kotadan sayılır. Tam tur üç istek kullanır; diğer kullanım yoksa günlük 16 tam tur sığar. Kota veya servis hatasında uygulama durur, ücretli modele geçmez. Ücretsiz erişim koşulları değişebilir.

Ödev ücretsiz Decision API kullanımına izin verdiği için uygulama Decider kullanır. Aşağıdaki Fortune 500 + Jev araştırması ise ödevin ayrı araştırma şartını karşılamak üzere korunmuştur.

## Dört adım

1. **Niyet:** Örneğin “AI ile günde 10.000 satır kod üretiyoruz; inceleme yetişmiyor.”
2. **Problem:** Beş yazılım problemi ve `other` arasından seçim.
3. **Çelişki ve çözüm:** Beş negatif etki ve `other`; ardından seçilen çelişkiye özel üç çözüm ve `other`.
4. **Karne:** Tüm adayların olasılıkları, kullanıcı tercihi, ceza, confidence, gerçek API süresi ve rozet. Yeni senaryo için `e` girilir.

Her seçim ekranından önce bir Ruby Thread API isteğini başlatır; kullanıcı aynı sırada karar verir. Model, mevcut adımda kullanıcının hangi cevabı verdiğini görmez. Sonraki adımlar kullanıcının önceki seçimlerine koşulludur; böylece insan ve model aynı çelişkiyi değerlendirir. Yanıtlar tur sonuna kadar gösterilmez. Boş/geçersiz girişler yeniden sorulur; EOF oturumu, Ctrl+C işlemi kapatır.

## Puan ve fail-closed

`ceza = round(10 × (en yüksek olasılık − kullanıcının seçtiği olasılık))`

Her adım 0–10, tamamlanan tur 0–30 ceza alır. Örneğin en iyi aday %80, kullanıcının seçtiği ikinci aday %15 ise ceza `round(6.5) = 7` olur. Toplam 0–3: **Çelişki Ustası**, 4–10: **Dikkatli Mühendis**, 11–30: **Keşif Çırağı**. Bu, modelle uyum oyunudur; nesnel mühendislik doğruluğu sınavı değildir.

Kullanıcı veya model `other` seçerse, modelin en yüksek olasılığı 0.55'in altındaysa ya da confidence 0.20'nin altındaysa tur durur; bağımlı API çağrıları yapılmaz ve rozet verilmez. Eşikler uygulamanın eğitim amaçlı tercihidir, deneysel olarak optimize edilmemiştir. Uygun aday olmadığında seçim zorlanmaz.

Yanıtın tüm adayları kapsaması, olasılıkların sayısal ve [0,1] aralığında olması, toplamın 1'e en fazla 0.001 sapması, seçimin maksimum olasılığa ait olması doğrulanır. Hatalı JSON, şema, ağ veya HTTP hatasında sahte sonuç üretilmez. Servis hatası gövdeleri ve anahtar yazdırılmaz. Bağlantı/okuma/yazma zaman aşımı 5/15/10 saniyedir; otomatik tekrar yoktur.

## TRIZ yazılım matrisi

`lib/catalog.rb`, 5 problem × 5 olumsuz etki için 25 açık eşleme içerir. Bu, klasik 39×39 TRIZ matrisinin birebir aktarımı değil, TRIZ ilkelerinden esinlenen eğitim amaçlı yazılım uyarlamasıdır.

| Çelişki örneği | Çözüm adayları | Gerekçe |
| --- | --- | --- |
| Gecikme azalırken bellek büyüyor | Sınırlı önbellek, ölçüm, sınırlı paralellik | TTL/kapasite sınırı ve ölçümle kaynak maliyetini denetle |
| İnceleme hızlanırken kalite düşüyor | Kademeli doğrulama, küçük değişiklik, paralel inceleme | Riskli kodu daha yoğun incele; değişikliği böl |
| Tekrar azalırken bağımlılık artıyor | Adaptör, küçük değişiklik, kademeli doğrulama | Bağımlılığı küçük arayüz arkasına al, geçişi doğrula |

Eşlemeler aday üretir, tek doğru çözümü ilan etmez. Önbelleklemenin veri bayatlığı, kuyrukların teslim garantileri gibi ayrıntıları gerçek sistemde ayrıca değerlendirin.

## Kaynakçalı araştırma: Fortune 500 + Jev

**Workday, Fortune 2026 listesinde 430. sıradadır.** Kaynak: [Fortune şirket profili](https://fortune.com/company/workday/). Erişim: 6 Aralık 2026.

**Doğrulanan kullanım:** Workday'nin 13 Ekim 2026 tarihli resmî duyurusu, Sana'nın göreve uyarlanan arayüzünde TypeSafe Jev kullanıldığını belirtir. Maaş sorgusunda ilgili bilgi gösterilir; izin veya toplantı talebinde etkileşimli tarih seçici/takvim sunulur. Amaç, kullanıcıyı menüler arasında dolaştırmadan işi tamamlatmak ve gereksiz tıklamaları azaltmaktır. Kaynak: [Workday Newsroom — Sana Is the New Workday Home](https://en-sg.newsroom.workday.com/2026-10-13-Sana-Is-the-New-Workday-Home-A-Dynamic-Agentic-Experience-Built-to-Finish-the-Work,-Not-Just-Answer-Questions), özellikle “A Simpler, More Personalized Way to Get Work Done”. Erişim: 6 Aralık 2026.

**Neden bu karar katmanında Jev?** TypeSafe'in birincil dokümanı, Jev'in tanımlı adaylardan seçim ve olasılık döndürdüğünü açıklar. Workday duyurusu gerçek zamanlı, göreve uygun etkileşimi vurgular. Bu iki kaynaktan teknik çıkarımım: uygun etkileşimi seçme kararı, serbest metin üretmek yerine sınırları belli bir karar arayüzüne uygundur. Bu çıkarım Workday'nin yayımlanmış bir LLM/Jev A/B testi değildir; duyuru sayısal bir hız/maliyet kıyası veya bütün LLM'lerin değiştirildiği iddiasını içermez. Jev'in metin/HTML üreten bir chatbot olduğunu da iddia etmiyorum. Kaynak: [TypeSafe Choice dokümanı](https://docs.typesafe.ai/primitives/choice).

**Ödevle bağlantı:** Bu projede de serbest metin çözüm ürettirmek yerine önceden belirlenmiş problem, çelişki ve çözüm adayları değerlendirilir. İş akışını Ruby yönetir; belirsizlikte insanın problemi yeniden tanımlaması istenir.

### API ve ölçüm kaynakları

- [OpenRouter Decider V1.3 (free)](https://openrouter.ai/perplexity/pplx-decider-v1.3%3Afree/): uygulamada kullanılan model; `state`, `questions`, `choice`, aday olasılıkları.
- [OpenRouter Decisions API örneği](https://openrouter.ai/blog/tutorials/how-to-use-jev/): ortak karar uç noktası ve HTTP şeması.
- [Ücretsiz kullanım ve limitler](https://openrouter.ai/collections/free-models/): ücretsiz model varyantları kredi satın alımı gerektirmez.

Aşağıdaki TypeSafe kaynakları araştırmanın Jev kısmına aittir:

- [TypeSafe System One API](https://docs.typesafe.ai/api/system-one): `POST https://api.typesafe.ai/v1/systemone`, Bearer kimlik doğrulama, `state`, `model`, `questions` ve `answers` şeması. Erişim: 6 Aralık 2026.
- [TypeSafe Choice](https://docs.typesafe.ai/primitives/choice): kapalı aday kümesi, `choice`, `probabilities`, `confidence`. Erişim: 6 Aralık 2026.
- [TypeSafe model sınırlamaları](https://docs.typesafe.ai/model-jaggedness): model hatasız kabul edilmez.

## Süre ölçümü ve kalibrasyon sınırı

Monoton saatle istek başlangıcından HTTP yanıtının alınmasına kadar geçen süre ölçülür; ağ/TLS/servis beklemesi dahildir, kullanıcının düşünme süresi dahil değildir. Her adımın süresi karnede milisaniye olarak basılır. Ödev metnindeki generative LLM **5000–11000 ms** referansı ayrıca oranlanır; bu projede LLM çağrısı ölçülmediğinden kontrollü benchmark veya hızlanma kanıtı değildir. Tek bir API süresi p50/p95 tahmini sayılmaz.

Olasılıklar doğrudan karar API'sinden gelir. Bu projenin TRIZ alanında ayrı bir kalibrasyon veri seti ve ECE/Brier değerlendirmesi yoktur; üreticinin kalibrasyon iddiası bu uygulama için bağımsız doğrulanmış değildir. `confidence`, seçeneğin olasılığıyla aynı kavram olarak kullanılmaz.

## Testler

Ruby 3.4 ile ağsız testler ve GitHub Actions kullanılır. Canlı API doğrulaması ayrıca gereklidir.

```bash
ruby -Itest test/run.rb
```

Testler ağa ve API anahtarına ihtiyaç duymaz. Transport bağımlılığı fake JSON ile değiştirilir; CLI'nin normal çalışmasında fake/rand modu yoktur. Puanlama sınırları, 25 matris hücresi, istek şeması, hatalı dağılımlar, HTTP/JSON/zaman aşımı, tam tur, other ve tekrar tur davranışı sınanır. GitHub Actions Ruby 3.4 ile aynı komutu çalıştırır.

## Örnek karne

Aşağıdaki örnek **sentetik test verisidir; canlı Decider çıktısı değildir**. 123.4 ms yalnızca örnek yer tutucudur. Gerçek çalışmada dağılımlar, süreler ve model kimliği API'den gelir.

```text
ADIM 4 — KARNE
Adım 2 (Problem)
  1.  80.0%  Yavaş yanıt / yüksek gecikme
  ... kalan beş adayın her biri %4.0 ...
  Sen: Yavaş yanıt / yüksek gecikme → 0 ceza puanı
  API: 123.4 ms | confidence: 0.70 | model: test-fixture
Adım 3 (Çelişki)
  1.  80.0%  Bellek / kaynak tüketimi artar
  ... kalan beş adayın her biri %4.0 ...
  Sen: Bellek / kaynak tüketimi artar → 0 ceza puanı
Adım 3 (Çözüm)
  1.  80.0%  Sınırlı önbellek + TTL (TRIZ 10: önceden eylem)
  ... kalan üç adayın her biri yaklaşık %6.7 ...
  Sen: Sınırlı önbellek + TTL (TRIZ 10: önceden eylem) → 0 ceza puanı
LLM referansı ölçülmedi; aynı görev/donanım kıyası veya hız garantisi değildir.
Toplam: 0/30 ceza | Rozet: Çelişki Ustası
```

## Dosyalar ve teslim durumu

- `yenilik.rb`: giriş noktası.
- `lib/client.rb`: ücretsiz OpenRouter Decisions HTTP istemcisi ve yanıt doğrulama.
- `lib/catalog.rb`: adaylar ve çelişki matrisi.
- `lib/score.rb`: fail-closed ve puanlama.
- `lib/cli.rb`: paralel seçim, karne ve çoklu tur.
- `test/`: ağsız Minitest testleri.
- `AGENTS.md`, `CLAUDE.md → AGENTS.md`: geliştirme kuralları.

**Canlı doğrulama (6 Aralık 2026):** Yerel ortam değişkenindeki anahtarla `ruby yenilik.rb` giriş noktası üzerinden üç gerçek OpenRouter Decisions isteği çalıştırıldı. Yanıttaki model kimliği `perplexity/pplx-decider-v1.3-20261112`; istenen ücretsiz model `perplexity/pplx-decider-v1.3:free` idi. Niyet → problem → çelişki → çözüm → karne akışı başarıyla tamamlandı.

Senaryo: Her istekte yeniden hesaplanan raporların gecikmesi; sonuçları RAM'de tutmanın bellek maliyeti; sınırlı kapasite ve TTL önerisi. Bu kontrollü akış testi çözümü niyet içinde açıkça belirtir; bağımsız model doğruluk değerlendirmesi değildir. Terminal girdisinde sırasıyla `1`, `1`, `1`, `h` kullanıldı.

| Adım | Modelin en güçlü adayı | Olasılık | API süresi |
| --- | --- | --- | --- |
| Problem | Yavaş yanıt / yüksek gecikme | %99.0 | 757.3 ms |
| Çelişki | Bellek / kaynak tüketimi artar | %73.4 | 446.5 ms |
| Çözüm | Sınırlı önbellek + TTL | %99.9 | 437.7 ms |

Gerçek terminal sonucu: `Toplam: 0/30 ceza | Rozet: Çelişki Ustası`. Bunlar tek turda ölçülen değerlerdir; gelecekteki süre veya model doğruluğu garantisi değildir. Anahtar kayda veya repoya eklenmedi.

**Canlı fail-closed kontrolü:** Yazılımla ilgisiz bir çorba seçimi sorusunda model `%95.2 other` döndürdü (547.1 ms). Kullanıcı da `other` seçti. Program tek karar çağrısından sonra durdu, `PUANLANMADI` ve `FAIL-CLOSED` gösterdi; çözüm çağrısı ve rozet üretmedi.

Windows'ta sembolik bağları korumak için Developer Mode açıkken `git -c core.symlinks=true clone REPO_URL` kullanın. Repo içinde CLAUDE.md Git sembolik bağ modunda tutulur. Bireysel ödev için kodu ve araştırmayı okuyup kendi kararlarınızı açıklayabilecek şekilde gözden geçirin.
