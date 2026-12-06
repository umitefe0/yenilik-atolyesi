# Proje kuralları

- Ruby 3.4; uygulamada yalnızca standart kütüphane. Testlerde Minitest.
- Çalıştır: `ruby yenilik.rb`. Test: `ruby -Itest test/run.rb`.
- Anahtar yalnızca `ENV.fetch('OPENROUTER_API_KEY')`; anahtarı dosyaya, loga veya geçmişe koyma.
- API: OpenRouter Decisions `choice`, sabit `perplexity/pplx-decider-v1.3:free`; ücretli modele otomatik geçiş yok.
- Serbest metin chatbot veya rastgele karar ikamesi yok. Fortune 500 + Jev araştırması ayrı korunur.
- JSON anahtarları String; iç uygulama satırları Symbol. Zorunlu alanlarda fetch, matris erişiminde dig.
- Monkey patch ve method_missing yasak. Ağ istemcisi transport bağımlılığıyla test edilir.
- Kararlar kullanıcı seçiminden önce başlatılır; mevcut adımın kullanıcı cevabı API'ye gönderilmez.
- Model yanıtları karneye kadar gizli. other/düşük güven/hatalı yanıt: fail-closed, rozet yok.
- Araştırmada yalnızca doğrulanabilir kaynaklar. Çıkarımı, üretici iddiasını ve ölçümü ayır.
- Matris eğitim amaçlı yazılım uyarlamasıdır; klasik TRIZ matrisinin birebir kopyası değildir.
- CLAUDE.md bu dosyaya göreli sembolik bağ olmalıdır.
