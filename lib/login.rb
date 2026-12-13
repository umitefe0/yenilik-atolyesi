# frozen_string_literal: true

require_relative 'client'
require 'digest'
require 'time'

module Giris
  ROOT = File.expand_path('..', __dir__)
  OPTIONS = JSON.parse(File.read(File.join(ROOT, 'data/login_options.json'), encoding: 'UTF-8')).freeze
  LABELS = { 'normal' => 'Normal', 'new_device' => 'Yeni cihaz',
             'suspicious' => 'Şüpheli', 'other' => 'Hiçbiri' }.freeze
  Outcome = Data.define(:action, :steps, :status)

  # All events already passed the password step. OTP possession is evaluator-only truth.
  # No real account is authenticated by this educational simulator.
  class Policy
    def self.action(decision)
      return :review if decision.choice == 'other'
      return :review if decision.probabilities.fetch(decision.choice) < 0.70 || decision.confidence < 0.20

      { 'normal' => :allow, 'new_device' => :otp, 'suspicious' => :block }.fetch(decision.choice)
    end

    def self.apply(action, truth)
      case action
      when :allow then Outcome.new(action:, steps: 1, status: :allowed)
      when :otp
        Outcome.new(action:, steps: 2, status: truth.fetch('otp_pass') ? :allowed : :blocked)
      when :block then Outcome.new(action:, steps: 1, status: :blocked)
      when :review then Outcome.new(action:, steps: 1, status: :pending)
      else raise ArgumentError, 'Bilinmeyen politika eylemi'
      end
    end
  end

  class Metrics
    def self.calculate(rows, side)
      attacks = rows.select { |r| r.fetch(:truth).fetch('attack') }
      legitimate = rows.reject { |r| r.fetch(:truth).fetch('attack') }
      count = ->(set, status) { set.count { |r| r.fetch(side).status == status } }
      caught = count.call(attacks, :blocked)
      missed = count.call(attacks, :allowed)
      pending = count.call(attacks, :pending)
      completed = legitimate.select { |r| r.fetch(side).status == :allowed }
      {
        attacks: attacks.size, caught:, missed:, pending_attacks: pending,
        catch_pct: attacks.empty? ? nil : 100.0 * caught / attacks.size,
        legitimate: legitimate.size,
        steps_per_legitimate: legitimate.empty? ? nil : legitimate.sum { |r| r.fetch(side).steps }.fdiv(legitimate.size),
        steps_per_completed_login: completed.empty? ? nil : completed.sum { |r| r.fetch(side).steps }.fdiv(completed.size),
        completed: completed.size,
        completion_pct: legitimate.empty? ? nil : 100.0 * completed.size / legitimate.size,
        false_blocks: count.call(legitimate, :blocked), pending_legitimate: count.call(legitimate, :pending)
      }
    end
  end

  class Simulator
    def initialize(client:, output: $stdout)
      @client, @output = client, output
    end

    def run(events, interactive: false, input: $stdin)
      events.map do |event|
        signals = event.fetch('signals')
        @output.puts "\n#{event.fetch('id')} | #{JSON.generate(signals)}"
        # Only observed signals cross the API boundary; labels/OTP outcome stay local.
        job = Thread.new do
          @client.decide(state: signals, question: 'Bu giriş olayı hangi sınıfa ait?', options: OPTIONS)
        end
        job.report_on_exception = false
        guess = nil
        if interactive
          @output.puts 'Tahminin: 1 Normal | 2 Yeni cihaz | 3 Şüpheli | 4 Hiçbiri'
          loop do
            answer = input.gets
            break if answer.nil?
            if answer.strip.match?(/\A[1-4]\z/)
              guess = OPTIONS.keys[answer.to_i - 1]
              break
            end
            @output.puts '1-4 arasında bir sayı gir.'
          end
        end
        decision = job.value
        action = Policy.action(decision)
        before = Policy.apply(:otp, event.fetch('truth'))
        after = Policy.apply(action, event.fetch('truth'))
        @output.puts format('Model: %s | karar: %s | %.2f ms | eylem: %s',
                            decision.model, LABELS.fetch(decision.choice), decision.elapsed_ms, action)
        @output.puts decision.probabilities.map { |id, p| "#{LABELS.fetch(id)}: #{format('%.1f%%', p * 100)}" }.join(' | ')
        @output.puts "Önce #{before.steps} adım / #{before.status} -> Sonra #{after.steps} adım / #{after.status}"
        @output.puts 'Karar verilmedi; inceleme bekliyor. Saldırı yakalandı olarak sayılmaz.' if action == :review
        penalty = if guess && guess != 'other' && action != :review
                    (10 * (decision.probabilities.values.max - decision.probabilities.fetch(guess))).round
                  end
        @output.puts(penalty ? "Modelle uyum cezası: #{penalty} (doğruluk puanı değildir)" : 'Karne: puanlanmadı') if interactive
        { id: event.fetch('id'), truth: event.fetch('truth'), before:, after:, decision:, penalty: }
      end
    end
  end

  def self.report(rows, run_id)
    { run: run_id, before: Metrics.calculate(rows, :before), after: Metrics.calculate(rows, :after),
      mean_decision_ms: rows.sum { |r| r.fetch(:decision).elapsed_ms }.fdiv(rows.size),
      events: rows.map do |r|
        { id: r.fetch(:id), truth: r.fetch(:truth), before: r.fetch(:before).to_h,
          after: r.fetch(:after).to_h, decision: r.fetch(:decision).to_h }
      end }
  end

  def self.table(reports)
    lines = ['| Koşu | Saldırı yakalama önce → sonra | Meşru giriş adımı önce → sonra | Tamamlanan meşru önce → sonra | Yanlış engel / bekleyen sonra | API ort. ms |',
             '|---|---|---|---|---|---|']
    reports.each do |r|
      b, a = r.values_at(:before, :after)
      lines << format('| %s | %d/%d → %d/%d | %.2f → %.2f | %d/%d → %d/%d | %d / %d | %.2f |',
                      r[:run], b[:caught], b[:attacks], a[:caught], a[:attacks],
                      b[:steps_per_legitimate], a[:steps_per_legitimate], b[:completed], b[:legitimate],
                      a[:completed], a[:legitimate], a[:false_blocks], a[:pending_legitimate], r[:mean_decision_ms])
    end
    lines.join("\n")
  end
end
