# frozen_string_literal: true

module Yenilik
  class Error < StandardError; end

  module Catalog
    OTHER = { 'other' => 'Diğer / hiçbiri / yeterli bilgi yok' }.freeze
    PROBLEMS = {
      'latency' => 'Yavaş yanıt / yüksek gecikme',
      'review' => 'Kod inceleme darboğazı',
      'duplication' => 'Kod tekrarı / bakım zorluğu',
      'reliability' => 'Hatalar / düşük güvenilirlik',
      'delivery' => 'Yavaş teslimat / dağıtım'
    }.merge(OTHER).freeze
    IMPACTS = {
      'memory' => 'Bellek / kaynak tüketimi artar',
      'complexity' => 'Sistem karmaşıklığı artar',
      'quality' => 'Doğruluk / kalite azalır',
      'dependency' => 'Dış bağımlılık artar',
      'cost' => 'İşletme / bakım maliyeti artar'
    }.merge(OTHER).freeze
    SOLUTIONS = {
      'cache' => 'Sınırlı önbellek + TTL (TRIZ 10: önceden eylem)',
      'parallel' => 'Sınırlı paralelleştirme (TRIZ 1: bölümlendirme)',
      'staged' => 'Risk bazlı kademeli doğrulama (TRIZ 3: yerel kalite)',
      'abstraction' => 'Küçük arayüz / adaptör (TRIZ 24: aracı)',
      'queue' => 'Asenkron kuyruk + geri basınç (TRIZ 1: bölümlendirme)',
      'incremental' => 'Küçük değişiklikler + geri bildirim (TRIZ 23: geri besleme)',
      'profile' => 'Ölçüm ve hedefli optimizasyon (TRIZ 23: geri besleme)'
    }.freeze
    # Eğitim amaçlı yazılım uyarlaması; klasik 39x39 matris olduğu iddia edilmez.
    MATRIX = {
      'latency' => {
        'memory' => %w[cache profile parallel], 'complexity' => %w[profile cache queue],
        'quality' => %w[staged cache incremental], 'dependency' => %w[profile abstraction cache],
        'cost' => %w[cache profile queue]
      },
      'review' => {
        'memory' => %w[staged queue incremental], 'complexity' => %w[incremental staged abstraction],
        'quality' => %w[staged incremental parallel], 'dependency' => %w[staged abstraction incremental],
        'cost' => %w[staged incremental queue]
      },
      'duplication' => {
        'memory' => %w[profile abstraction incremental], 'complexity' => %w[abstraction incremental staged],
        'quality' => %w[staged abstraction incremental], 'dependency' => %w[abstraction incremental staged],
        'cost' => %w[incremental abstraction profile]
      },
      'reliability' => {
        'memory' => %w[staged profile queue], 'complexity' => %w[incremental staged abstraction],
        'quality' => %w[staged incremental profile], 'dependency' => %w[abstraction staged incremental],
        'cost' => %w[staged profile incremental]
      },
      'delivery' => {
        'memory' => %w[queue parallel profile], 'complexity' => %w[incremental abstraction staged],
        'quality' => %w[staged incremental parallel], 'dependency' => %w[abstraction incremental staged],
        'cost' => %w[incremental queue staged]
      }
    }.freeze

    def self.solutions(problem, impact)
      ids = MATRIX.dig(problem, impact)
      raise Error, 'Çelişki matriste yok; problem yeniden tanımlanmalı.' unless ids

      ids.to_h { |id| [id, SOLUTIONS.fetch(id)] }.merge(OTHER)
    end
  end
end
