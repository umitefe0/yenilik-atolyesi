# Proje kuralları

- Ruby 3.4; uygulamada yalnızca standart kütüphane. Testlerde Minitest.
- Yeni vaka: `ruby uygulama.rb`. Beş canlı koşu: `ruby uygulama.rb --benchmark`. Eski atölye: `ruby yenilik.rb`. Test: `ruby -Itest test/run.rb`.
- Anahtar yalnızca ENV.fetch ile OPENROUTER_API_KEY veya TYPESAFE_API_KEY; anahtarı dosyaya, loga veya geçmişe koyma.
- API: OpenRouter Decisions `choice`, sabit `perplexity/pplx-decider-v1.3:free`; ücretli modele otomatik geçiş yok.
- Jev yalnızca açık `--provider jev` seçimiyle TypeSafe API üzerinden jev-1.14.0 kullanır. Decider sonucuna Jev sonucu deme.
- Giriş vakasında TRIZ koşulda ayırma uygulanır: normal=geçir, yeni cihaz=OTP, şüpheli=engelle, other/belirsiz=incelemede tut.
- Sentetik gerçek etiket ve OTP sonucu API'ye gönderilmez. Olasılıklar API'den gelir; sabit sahte dağılımlar yalnızca testte.
- Güvenlik yakalanan saldırı (%) ve kullanılabilirlik adım/giriş ile ölçülür; yanlış engel, bekleyen ve meşru tamamlama oranını da göster.
- Benchmark aynı olayları iki politikada değerlendirir. En az beş tamamlanmış koşu; başarısız API çağrısını başarılı ölçüm gibi yazma.
- Serbest metin chatbot veya rastgele karar ikamesi yok. Fortune 500 + Jev araştırması ayrı korunur.
- JSON anahtarları String; iç uygulama satırları Symbol. Zorunlu alanlarda fetch, matris erişiminde dig.
- Monkey patch ve method_missing yasak. Ağ istemcisi transport bağımlılığıyla test edilir.
- Kararlar kullanıcı seçiminden önce başlatılır; mevcut adımın kullanıcı cevabı API'ye gönderilmez.
- Eski atölyede model yanıtları karneye kadar gizli; giriş demosunda kullanıcının olay tahmininden sonra gösterilir. other/düşük güven/hatalı yanıt: fail-closed, rozet yok.
- Araştırmada yalnızca doğrulanabilir kaynaklar. Çıkarımı, üretici iddiasını ve ölçümü ayır.
- Matris eğitim amaçlı yazılım uyarlamasıdır; klasik TRIZ matrisinin birebir kopyası değildir.
- CLAUDE.md bu dosyaya göreli sembolik bağ olmalıdır.
