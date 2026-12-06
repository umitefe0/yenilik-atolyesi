# frozen_string_literal: true

# Windows kullanıcı dizinlerindeki Türkçe karakterleri ve terminal girdisini koru.
Encoding.default_external = Encoding::UTF_8
require File.expand_path('lib/cli', File.dirname(__FILE__))

if $PROGRAM_NAME == __FILE__
  begin
    Yenilik::CLI.new(client: Yenilik::Client.new).run
  rescue KeyError
    warn 'OPENROUTER_API_KEY eksik. Ücretsiz OpenRouter anahtarını ortam değişkeni olarak tanımlayın (README).'
    exit 1
  rescue Yenilik::Error => e
    warn e.message
    exit 1
  rescue Interrupt
    warn "\nTur iptal edildi."
    exit 130
  end
end
