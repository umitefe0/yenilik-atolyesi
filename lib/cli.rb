# frozen_string_literal: true

require_relative 'score'

module Yenilik
  class CLI
    def initialize(client:, input: $stdin, output: $stdout)
      @client, @input, @output = client, input, output
    end

    def run
      @output.puts 'YENİLİK ATÖLYESİ | İnsan × Decider (ücretsiz) × TRIZ'
      @output.puts 'Niyetiniz OpenRouter üzerinden Perplexity karar modeline gönderilir. Model görüşü doğru cevap garantisi değildir.'
      loop do
        round
        break unless ask('Yeni senaryo? [e/H]').downcase == 'e'
      end
    rescue EOFError
      @output.puts "\nGirdi sonlandı; oturum kapatıldı."
    end

    private

    def ask(prompt)
      @output.puts prompt
      @output.flush
      line = @input.gets
      raise EOFError unless line

      line.strip
    end

    def choose(options)
      options.values.each_with_index { |label, i| @output.puts "  #{i + 1}. #{label}" }
      loop do
        value = ask('Seçiminiz:')
        return options.keys.fetch(value.to_i - 1) if value.match?(/\A[1-9]\d*\z/) && value.to_i <= options.size

        @output.puts "1–#{options.size} arasında bir sayı girin."
      end
    end

    def step(label, state, question, options)
      @output.puts "\n#{label} — #{question}"
      worker = Thread.new do
        Thread.current.report_on_exception = false
        @client.decide(state: state.dup, question: question, options: options)
      end
      selected = choose(options)
      decision = worker.value
      { label: label, selected: selected, decision: decision, options: options }
    ensure
      worker&.kill if worker&.alive?
      worker&.join
    end

    def round
      intent = ask("\nAdım 1 — Yazılım mühendisliği probleminiz nedir?")
      while intent.empty? || intent.length > 4000
        intent = ask('1–4000 karakterlik bir problem girin:')
      end
      rows = []
      state = { 'intent' => intent }
      rows << step('Adım 2 (Problem)', state, 'Öncelikle ne iyileştirilmeli?', Catalog::PROBLEMS)
      return report(rows) if Score.blocked?(rows.last.fetch(:decision), rows.last.fetch(:selected))

      state['improvement'] = Catalog::PROBLEMS.fetch(rows.last.fetch(:selected))
      rows << step('Adım 3 (Çelişki)', state, 'Bu problemi çözerken ne bozulur / negatif etkilenir?', Catalog::IMPACTS)
      return report(rows) if Score.blocked?(rows.last.fetch(:decision), rows.last.fetch(:selected))

      state['negative_effect'] = Catalog::IMPACTS.fetch(rows.last.fetch(:selected))
      options = Catalog.solutions(rows.first.fetch(:selected), rows.last.fetch(:selected))
      rows << step('Adım 3 (Çözüm)', state, 'Bu çelişkiyi hangi çözüm en iyi azaltır?', options)
      report(rows)
    rescue Error => e
      @output.puts "UYARI: #{e.message} Bu tur için rozet verilmedi."
    end

    def report(rows)
      @output.puts "\n#{'=' * 64}\nADIM 4 — KARNE\n#{'=' * 64}"
      penalties = rows.map do |row|
        decision, options = row.values_at(:decision, :options)
        ranked = decision.probabilities.sort_by { |id, probability| [-probability, id] }
        @output.puts row.fetch(:label)
        ranked.each_with_index do |(id, probability), i|
          @output.puts format('  %d. %5.1f%%  %s', i + 1, probability * 100, options.fetch(id))
        end
        penalty = Score.penalty(decision, row.fetch(:selected))
        @output.puts "  Sen: #{options.fetch(row.fetch(:selected))} → #{penalty.nil? ? 'PUANLANMADI' : "#{penalty} ceza puanı"}"
        @output.puts format('  API: %.1f ms | confidence: %.2f | model: %s', decision.elapsed_ms, decision.confidence, decision.model)
        @output.puts format('  Ödevdeki 5000–11000 ms LLM referansına oran: %.1f–%.1fx', 5000 / [decision.elapsed_ms, 0.001].max, 11000 / [decision.elapsed_ms, 0.001].max)
        penalty
      end
      @output.puts 'LLM referansı ölçülmedi; aynı görev/donanım kıyası veya hız garantisi değildir.'
      if penalties.any?(nil) || rows.size < 3
        @output.puts 'FAIL-CLOSED: Diğer/hiçbiri veya düşük güven. Problemi netleştirin; tur puanlanmadı, rozet yok.'
      else
        total = penalties.sum
        message = "Toplam: #{total}/30 ceza | Rozet: #{Score.badge(total)}"
        message = "\e[32m#{message}\e[0m" if @output.tty? && !ENV.key?('NO_COLOR')
        @output.puts message
      end
    end
  end
end
