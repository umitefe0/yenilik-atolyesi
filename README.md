# Giriş Kalkanı — Ümit Efe Özkaleli · Vaka 8

**Problem:** Her girişte ek doğrulama hesap güvenliğini artırırken meşru kullanıcıya ek adım yükler. Bu Ruby CLI, aynı sentetik girişleri iki politikayla işleyen bir giriş simülatörüdür.

| Vaka kartı | Uygulama |
|---|---|
| İyileşen ↔ bozulan | Hesap güvenliği: yakalanan saldırı (%) ↔ kullanılabilirlik: meşru giriş başına adım (adet) |
| Önce | Şifre sonrası herkese OTP; toplam 2 adım |
| TRIZ | **Koşulda ayırma:** ek doğrulama yalnızca yeni cihazda; normal girişte 1 adım, şüphelide engel |
| Karar noktası | Her girişin sinyallerinden **Normal / Yeni cihaz / Şüpheli / Hiçbiri** seçimi |
| Belirsizlik | Hiçbiri, seçilen olasılık <0.70 veya confidence <0.20: incelemede tut; cevap uydurma |
| Model | Varsayılan: ücretsiz **Perplexity Decider**, OpenRouter Decisions. `--provider jev`: TypeSafe Jev 1.14.0. İkisi aynı model değildir. |

**Çalıştır:** `ruby uygulama.rb` · **5 koşu:** `ruby uygulama.rb --benchmark` · **Test:** `ruby -Itest test/run.rb`

<!-- MEASUREMENTS_START -->
**Gerçek API ölçümü — 13 Aralık 2026, 17:37 (Türkiye):** Beş koşu, 40 canlı karar. Model: `perplexity/pplx-decider-v1.3-20261112`. Giriş/OTP ortamı sentetiktir; olasılıklar ve API süreleri gerçek servisten gelmiştir.

| Koşu | Saldırı yakalama önce → sonra | Meşru giriş adımı önce → sonra | Tamamlanan meşru önce → sonra | Yanlış engel / bekleyen sonra | API ort. ms |
|---|---|---|---|---|---|
| 1 | 2/3 → 2/3 | 2.00 → 1.20 | 5/5 → 3/5 | 1 / 1 | 439.93 |
| 2 | 2/3 → 2/3 | 2.00 → 1.20 | 5/5 → 3/5 | 1 / 1 | 416.28 |
| 3 | 2/3 → 2/3 | 2.00 → 1.20 | 5/5 → 3/5 | 1 / 1 | 419.54 |
| 4 | 2/3 → 2/3 | 2.00 → 1.20 | 5/5 → 3/5 | 1 / 1 | 425.68 |
| 5 | 2/3 → 2/3 | 2.00 → 1.20 | 5/5 → 3/5 | 1 / 1 | 437.46 |

**Toplam:** Saldırı yakalama **10/15 (%66,7) → 10/15 (%66,7)**; meşru giriş denemesi başına adım **2,00 → 1,20 (%40 azalma)**. Ancak meşru tamamlama **25/25 → 15/25 (%60)**: 5 yanlış engel ve 5 incelemede bekleyen meşru giriş vardır. Tamamlanan meşru girişlerin adım ortalaması 2,00 → 1,33; aynı kullanıcı alt kümesi değildir. Ortalama gerçek API süresi **427.78 ms**.

**Yorum:** Çelişki tamamen çözülmedi. Daha az adım, düşen tamamlama oranıyla birlikte değerlendirilmelidir. Uyarlamalı politika ele geçirilmiş OTP saldırısını yakalarken tanınan cihazla gizlenen saldırıyı kaçırdı; aynı yakalama oranı aynı saldırıların yakalandığı anlamına gelmez. Hiçbiri seçilen 5 olayda karar uydurulmadı.

[Ham ölçümler ve olay bazında olasılıklar](reports/decider-20261213T143730Z.json) · [Beş koşu tablosu](reports/decider-20261213T143730Z.md)
<!-- MEASUREMENTS_END -->

## Yapamadıklarım

- Meşru kullanıcı tamamlama oranındaki düşüş giderilmedi; yanlış engel ve inceleme sonrası kurtarma akışı sonraki geliştirmedir.
- **Jev ile canlı doğrulama yapılmadı.** Jev istemcisi ağsız test edildi; TypeSafe anahtarı gerekli. Önceki ödevde ücretsiz alternatif kullanılmıştı; yeni uzatma metninin Jev şartını Decider'ın karşıladığını kesin olarak iddia etmiyorum.
- Gerçek OTP, hesap sistemi veya üretim güvenliği uygulanmadı; giriş/OTP sonuçları sentetik simülasyondur.
- Eşikler kalibre edilmedi; veri küçük ve elle tasarlanmıştır. Gerçek saldırı tespiti başarısına genellenemez.

## Kurulum

Ruby **3.4** (`.ruby-version`) ve Minitest gerekir. Uygulamada üçüncü parti gem yoktur. Testte Minitest eksikse `gem install minitest`.

Anahtar Windows kullanıcı ortamında kayıtlıysa PowerShell'de:

```powershell
$env:OPENROUTER_API_KEY = [Environment]::GetEnvironmentVariable('OPENROUTER_API_KEY', 'User')
ruby uygulama.rb
```

Yeni anahtarı komut geçmişine veya dosyaya yazmadan yalnızca bu oturuma almak için (Windows PowerShell 5 ve 7):

```powershell
$gizli = Read-Host 'OpenRouter API anahtarı' -AsSecureString
$env:OPENROUTER_API_KEY = [System.Net.NetworkCredential]::new('', $gizli).Password
Remove-Variable gizli
ruby uygulama.rb
Remove-Item Env:OPENROUTER_API_KEY
```

Bash:

```bash
read -rs -p 'OpenRouter API anahtarı: ' OPENROUTER_API_KEY
export OPENROUTER_API_KEY
ruby uygulama.rb
unset OPENROUTER_API_KEY
```

Jev seçmek için aynı güvenli giriş yönteminde değişken adını `TYPESAFE_API_KEY` yapın:

```bash
ruby uygulama.rb --provider jev
ruby uygulama.rb --benchmark --provider jev
```

Varsayılan ücretsiz model sabittir; ücretli modele otomatik geçiş yoktur. Anahtar ENV.fetch ile okunur. `.env` dosyaları yok sayılır ve otomatik yüklenmez. API'ye yalnızca sentetik sinyaller gönderilir. Anahtar ve servis hata gövdesi yazdırılmaz.

Bu bilgisayarda proje klasöründen `powershell -NoProfile -File baslat.ps1` ile açabilirsiniz. Başlatıcı önce PATH içindeki Ruby'yi, yoksa bu çalışma alanına kurulan taşınabilir Ruby 3.4.13'ü kullanır. Başka bilgisayarda Ruby 3.4 kurulmalıdır.

## Canlı demoda ne oluyor?

`ruby uygulama.rb` sekiz olay için senin tahminini sorar. Sen düşünürken model çağrısı Thread içinde çalışır. `1-4` arasında seçim yaparsın; model yanıtı, gerçek API süresi (ms), dört olasılık ve uygulanan eylem görünür.

- **Normal:** Şifre adımı yeterli; simülasyonda girişe izin verilir.
- **Yeni cihaz:** OTP adımı uygulanır. Verideki OTP sonucu başarılıysa izin, başarısızsa engel.
- **Şüpheli:** Giriş engellenir.
- **Hiçbiri veya belirsiz:** İnceleme bekler; ne başarılı giriş ne yakalanmış saldırı sayılır.

Tahminin için `round(10 × (en yüksek olasılık − seçtiğin olasılık))` ceza puanı verilir. Hiçbiri/belirsizlikte puan verilmez. Ceza, modelle uyumu gösterir; güvenlik doğruluğunu göstermez.

`ruby uygulama.rb --auto` tahmin sorusunu atlar. `--run 2` ile 1-5 arasındaki başka bir veri grubunu gösterirsin. Varsayılan, ilk gruptur. Ağ/şema/HTTP hatasında program durur ve sahte modele geçmez.

## Ölçüm yöntemi ve varsayımlar

`data/login_events.json` içinde **5 ayrı koşu × 8 olay = 40 giriş** bulunur. Her koşuda 5 meşru giriş ve 3 saldırı vardır. Saat, seyahat hızı ve başarısız giriş sayısı koşular arasında değişir; koşullar bağımsız saha örnekleri değildir. Şifre kontrolünün zaten geçildiği varsayılır. Şifre=1, OTP=1 ek kullanıcı adımıdır. İnceleme sonrası yapılabilecek adımlar modellenmez.

Her olay, değişmeden hem herkese OTP hem uyarlamalı politikadan geçer. Gerçek saldırı etiketi ve OTP sonucu `truth` altında tutulur; model **yalnızca `signals` alanını** görür. Aynı sinyallere sahip meşru ve saldırgan olaylar da vardır; model gizli gerçeği bilemez. Bilerek zor örnekler eklenmiştir: OTP'si ele geçirilmiş saldırgan, tanınan cihazla gizlenen saldırgan, şüpheli görünen meşru kullanıcı, eksik sinyal.

| Ölçüt | Hesap |
|---|---|
| Yakalanan saldırı (%) | engellenen gerçek saldırı / tüm saldırılar × 100 |
| Kaçan saldırı | izin verilen gerçek saldırı adedi |
| Bekleyen saldırı | incelemedeki saldırı; yakalananlara eklenmez |
| Adım / meşru giriş denemesi | tüm meşru olaylarda gerçekleşen adım / meşru olay sayısı |
| Adım / tamamlanan meşru giriş | yalnızca izin verilen meşru olayların adımları / tamamlananlar |
| Meşru tamamlama (%) | izin verilen meşru giriş / tüm meşru girişler × 100 |
| Yanlış engel / bekleyen meşru | engellenen / incelemede kalan meşru kullanıcı adedi |
| Karar süresi (ms) | CLOCK_MONOTONIC ile HTTP gönderimi-cevabı arasındaki duvar süresi; ağ dahil |

**Daha az adım tek başına başarı değildir:** kullanıcıyı engellemek de adımı azaltabilir. Bu nedenle meşru tamamlama, yanlış engel ve bekleyen sayıları beraber raporlanır. Başarılı girişlerin ortalama adımı JSON raporunda ayrıca vardır. OTP ve kullanıcı bekleme süreleri gerçek zamanlı ölçülmez. API süresinden LLM'ye karşı hız kazancı çıkarılmaz.

```bash
ruby uygulama.rb --benchmark
```

Komut 40 gerçek karar çağrısı yapar; ücretsiz kota için çağrılar arasında 3.1 saniye bekler. Bekleme API süresine dahil değildir. Başarısız çağrı otomatik tekrarlanmaz. Tamamlanınca `reports/<sağlayıcı>-<UTC-zaman>.json` ve `.md` oluşur. JSON; tüm olayların gerçek model dağılımını, yanıt modelini, süreyi, politika sonuçlarını, eşikleri, Ruby sürümünü, veri/seçenek SHA256 değerlerini saklar. Hiçbir yerde rastgele veya sabit model olasılığı kullanılmaz; kontrollü sahte dağılımlar sadece testlerdedir. README tablosu rapordan alınır, kendiliğinden güncellenmez.

## Kod ve testler

| Dosya | Görevi |
|---|---|
| `uygulama.rb` | Yeni vakaya özel CLI, beş koşu ve rapor kaydı |
| `lib/login.rb` | Koşulda ayırma politikası, simülasyon, metrikler ve karne |
| `lib/client.rb` | Net::HTTP + JSON; Decider/Jev, katı yanıt doğrulama ve süre ölçümü |
| `data/login_options.json` | Kapalı seçenekler ve Hiçbiri |
| `data/login_events.json` | Model girdisi ve ayrı tutulan sentetik gerçek etiketler |
| `test/test_login.rb` | Politika, ölçüm, Hiçbiri, veri sızıntısı ve iki API sağlayıcısının ağsız testleri |

```bash
ruby -Itest test/run.rb
```

Yerel doğrulama: Ruby 3.4.13, **21 test, 203 doğrulama, 0 hata**. Eski 11 test de korunmuştur. CI aynı testleri ve Git'teki CLAUDE.md sembolik bağını kontrol eder. Windows sembolik bağ izni olmayan klonlarda CLAUDE.md bağlantı hedefini içeren düz dosya görünebilir; Git nesnesi 120000 modundadır, Linux CI'da bağ olarak açılır.

## Sunumda kısa anlatım

“Benim vakam girişte ek doğrulama. Herkese OTP istemek güvenliği artırıyor ama kullanıcıya fazladan adım getiriyor. TRIZ'in koşulda ayırma ilkesini uyguladım: normal giriş doğrudan ilerliyor, yeni cihaz OTP görüyor, şüpheli giriş engelleniyor. Karar modeli giriş sinyallerini dört kapalı seçenekten birine ayırıyor. Hiçbiri derse program karar uydurmuyor. Aynı olayları önceki ve yeni politikada çalıştırıp saldırı yakalama ve adım sayısını, yanlış engellerle birlikte ölçüyorum.”

Ölçümü anlatırken: “Adımlar %40 azaldı, saldırı yakalama %66,7 kaldı; fakat meşru tamamlama %60 oldu. Bu yüzden tam çözüm iddia etmiyorum; yanlış engelleri ve belirsiz olayları ayrıca raporluyorum.”

Gösterim sırası: README vaka kartı → `ruby uygulama.rb` → ekrandaki ms ve eylem → `lib/login.rb` içindeki `Policy` → beş koşu tablosu → test komutu. Kullanılan model Decider ise açıkça Decider de; Jev ile ölçüm yapılmadıysa Jev kullandığını söyleme.

## Önceki ödev ve kaynaklar

Önceki genel TRIZ atölyesi `ruby yenilik.rb` ile çalışır; [önceki README ve Workday araştırması](README_ONCEKI_ODEV.md) korunmuştur. **14 Aralık uzatma tesliminin ana uygulaması `uygulama.rb` dosyasıdır.**

- Vaka ve Jev + TRIZ fikri: YZM379, Dr. Nurettin Şenyer; 7 Aralık 2026 ödev uzatması, vaka 8 ve Ruby Cookbook. Yeni vaka şartnamesi önceki genel akışın yerine esas alınmıştır.
- [TypeSafe resmi API örneği](https://docs.typesafe.ai/introduction/quickstart) ve [Choice yanıt şeması](https://docs.typesafe.ai/primitives/choice): state/questions → answers/choice/probabilities/confidence.
- [OpenRouter Decider V1.3 free model sayfası](https://openrouter.ai/perplexity/pplx-decider-v1.3:free): 13 Aralık 2026 tarihinde ücretsiz karar modeli olarak kontrol edildi. Erişim/kota koşulları değişebilir.

Teslim: public repo bağlantısı; 14 Aralık 2026 Pazartesi 09:00. Beş canlı ölçüm tamamlandı. Ücretsiz Decider, Jev değildir; yeni metindeki Jev şartı için alternatif modelin öğretim üyesince kabul edilmesi gerekir.
