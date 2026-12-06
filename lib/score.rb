# frozen_string_literal: true

require_relative 'client'

module Yenilik
  module Score
    def self.blocked?(decision, selected)
      selected == 'other' || decision.choice == 'other' ||
        decision.probabilities.fetch(decision.choice) < 0.55 || decision.confidence < 0.20
    end

    def self.penalty(decision, selected)
      return nil if blocked?(decision, selected)

      ((decision.probabilities.fetch(decision.choice) - decision.probabilities.fetch(selected)) * 10).round
    end

    def self.badge(total)
      return 'Çelişki Ustası' if total <= 3
      return 'Dikkatli Mühendis' if total <= 10

      'Keşif Çırağı'
    end
  end
end
