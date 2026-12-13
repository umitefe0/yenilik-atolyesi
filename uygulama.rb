# frozen_string_literal: true

Encoding.default_external = Encoding::UTF_8
require 'optparse'
require 'fileutils'
require File.expand_path('lib/login', File.dirname(__FILE__))

config = { provider: :decider, benchmark: false, run: 1, interactive: true, interval: 3.1 }
parser = OptionParser.new do |o|
  o.banner = 'Kullanım: ruby uygulama.rb [--benchmark] [--provider decider|jev]'
  o.on('--benchmark', 'Beş koşu, 40 canlı karar; JSON ve tablo kaydet') { config[:benchmark] = true; config[:interactive] = false }
  o.on('--provider NAME', %w[decider jev], 'Varsayılan ücretsiz Decider; Jev açık seçim gerektirir') { |v| config[:provider] = v.to_sym }
  o.on('--run N', Integer, 'Demo veri grubu: 1-5') { |v| config[:run] = v }
  o.on('--auto', 'Kullanıcı tahmini sormadan çalıştır') { config[:interactive] = false }
  o.on('--help') { puts o; exit }
end

begin
  parser.parse!
  raise OptionParser::InvalidArgument, 'Fazladan argüman' unless ARGV.empty?
  raise OptionParser::InvalidArgument, '--run 1-5 olmalı' unless (1..5).cover?(config[:run])
  key_name = config[:provider] == :jev ? 'TYPESAFE_API_KEY' : 'OPENROUTER_API_KEY'
  key = ENV.fetch(key_name) { abort "#{key_name} tanımlı değil. README kurulum adımlarını izleyin." }
  client = Yenilik::Client.new(key:, provider: config[:provider])
  path = File.join(Giris::ROOT, 'data/login_events.json')
  all_runs = JSON.parse(File.read(path, encoding: 'UTF-8'))
  runs = config[:benchmark] ? all_runs : [all_runs.fetch(config[:run] - 1)]
  puts "GİRİŞ KALKANI | Ümit Efe Özkaleli | Vaka 8 | Sağlayıcı: #{config[:provider]}"
  puts 'Sentetik girişler; gerçek hesap/OTP yok. Önce: herkese OTP. Sonra: koşula göre doğrulama.'
  puts 'Jev değildir: ücretsiz Decider karar modeli kullanılıyor.' if config[:provider] == :decider
  reports = []
  runs.each do |run|
    rows = []
    run.fetch('events').each do |event|
      # Keep the free endpoint below 20 requests/minute. No automatic retry/fallback.
      sleep config[:interval] unless reports.empty? && rows.empty?
      rows.concat(Giris::Simulator.new(client:).run([event], interactive: config[:interactive]))
    end
    reports << Giris.report(rows, run.fetch('run'))
    puts "\n#{Giris.table([reports.last])}"
  end
  if config[:benchmark]
    result = { measured_at: Time.now.iso8601, ruby: RUBY_VERSION, provider: config[:provider],
               dataset_sha256: Digest::SHA256.file(path).hexdigest,
               options_sha256: Digest::SHA256.file(File.join(Giris::ROOT, 'data/login_options.json')).hexdigest,
               policy: { min_probability: 0.70, min_confidence: 0.20 }, runs: reports }
    stamp = Time.now.utc.strftime('%Y%m%dT%H%M%SZ')
    base = File.join(Giris::ROOT, 'reports', "#{config[:provider]}-#{stamp}")
    FileUtils.mkdir_p(File.dirname(base))
    File.write("#{base}.json", JSON.pretty_generate(result) + "\n")
    File.write("#{base}.md", "# Canlı #{config[:provider]} ölçümü\n\n#{Giris.table(reports)}\n")
    puts "\nÖlçüm kaydedildi: #{base}.json ve .md"
  end
rescue Yenilik::Error, OptionParser::ParseError => e
  warn e.message
  warn 'Çalışma durdu; eksik koşular tamamlanmış ölçüm olarak kaydedilmedi.'
  exit 1
rescue Interrupt
  warn "\nKullanıcı durdurdu; sahte sonuç üretilmedi."
  exit 130
end
