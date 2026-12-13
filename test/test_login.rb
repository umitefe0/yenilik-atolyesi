# frozen_string_literal: true

require 'minitest/autorun'
require 'stringio'
require_relative '../lib/login'

class LoginTest < Minitest::Test
  class FakeModel
    attr_reader :states
    def initialize(result)
      @result, @states = result, []
    end
    def decide(state:, **)
      @states << state
      @result
    end
  end

  def decision(choice, probability: 0.85, confidence: 0.7)
    probabilities = Giris::OPTIONS.keys.to_h { |k| [k, k == choice ? probability : (1 - probability) / 3] }
    Yenilik::Decision.new(probabilities:, choice:, confidence:, elapsed_ms: 10.0, model: 'test-only')
  end

  def event(attack: false, otp_pass: true)
    { 'id' => 'test', 'signals' => { 'known_device' => true }, 'truth' => { 'attack' => attack, 'otp_pass' => otp_pass } }
  end

  def test_conditional_policy
    assert_equal :allow, Giris::Policy.action(decision('normal'))
    assert_equal :otp, Giris::Policy.action(decision('new_device'))
    assert_equal :block, Giris::Policy.action(decision('suspicious'))
    assert_equal :review, Giris::Policy.action(decision('other'))
    assert_equal :review, Giris::Policy.action(decision('normal', probability: 0.69))
    assert_equal :review, Giris::Policy.action(decision('normal', confidence: 0.19))
    assert_equal :allow, Giris::Policy.action(decision('normal', probability: 0.70, confidence: 0.20))
  end

  def test_otp_is_actually_applied
    result = Giris::Policy.apply(:otp, event(otp_pass: false).fetch('truth'))
    assert_equal :blocked, result.status
    assert_equal 2, result.steps
    assert_equal :allowed, Giris::Policy.apply(:otp, event.fetch('truth')).status
  end

  def test_unknown_never_becomes_a_success_or_caught_attack
    rows = Giris::Simulator.new(client: FakeModel.new(decision('other')), output: StringIO.new).run([event(attack: true)])
    m = Giris::Metrics.calculate(rows, :after)
    assert_equal 0, m[:caught]
    assert_equal 0, m[:missed]
    assert_equal 1, m[:pending_attacks]
    assert_equal :pending, rows.first[:after].status
  end

  def test_labels_and_otp_result_never_reach_model
    fake = FakeModel.new(decision('normal'))
    rows = Giris::Simulator.new(client: fake, output: StringIO.new).run([event(attack: true, otp_pass: false)])
    assert_equal [{ 'known_device' => true }], fake.states
    assert_equal :blocked, rows.first[:before].status
    assert_equal :allowed, rows.first[:after].status
    assert_equal 1, Giris::Metrics.calculate(rows, :after)[:missed]
  end

  def test_false_blocks_and_pending_are_reported
    a = event
    rows = [
      { truth: a['truth'], after: Giris::Policy.apply(:block, a['truth']) },
      { truth: a['truth'], after: Giris::Policy.apply(:review, a['truth']) },
      { truth: a['truth'], after: Giris::Policy.apply(:otp, a['truth']) }
    ]
    m = Giris::Metrics.calculate(rows, :after)
    assert_equal 1, m[:false_blocks]
    assert_equal 1, m[:pending_legitimate]
    assert_equal 1, m[:completed]
    assert_in_delta 4.0 / 3, m[:steps_per_legitimate]
    assert_equal 2.0, m[:steps_per_completed_login]
    assert_nil m[:catch_pct]
  end

  def test_no_events_has_no_division_by_zero
    m = Giris::Metrics.calculate([], :after)
    assert_nil m[:steps_per_legitimate]
    assert_nil m[:completion_pct]
    assert_nil m[:catch_pct]
  end

  def test_interactive_input_and_eof
    output = StringIO.new
    rows = Giris::Simulator.new(client: FakeModel.new(decision('normal')), output:).run([event], interactive: true, input: StringIO.new("bad\n1\n"))
    assert_equal 0, rows.first[:penalty]
    assert_includes output.string, '1-4 arasında'
    rows = Giris::Simulator.new(client: FakeModel.new(decision('other')), output:).run([event], interactive: true, input: StringIO.new(''))
    assert_nil rows.first[:penalty]
  end

  def test_both_provider_payloads_and_other_parsing_without_network
    %i[decider jev].each do |provider|
      payload = nil
      d = decision('other')
      body = { model: 'test-only', answers: { decision: { type: 'choice', choice: d.choice, confidence: d.confidence, probabilities: d.probabilities } } }
      transport = ->(request) { payload = JSON.parse(request); [200, JSON.generate(body)] }
      client = Yenilik::Client.new(key: 'unit-test-placeholder', provider:, transport:)
      result = client.decide(state: {}, question: '?', options: Giris::OPTIONS)
      assert_equal 'other', result.choice
      assert_equal(provider == :jev ? 'jev-1.14.0' : Yenilik::Client::MODEL, payload['model'])
      assert_equal Giris::OPTIONS, payload.dig('questions', 'decision', 'criteria')
    end
  end

  def test_all_five_datasets_have_matched_pairs_and_challenging_examples
    runs = JSON.parse(File.read(File.join(Giris::ROOT, 'data/login_events.json')))
    assert_equal 5, runs.size
    runs.each do |run|
      events = run.fetch('events')
      assert_equal 8, events.size
      assert_equal 3, events.count { |e| e['truth']['attack'] }
      assert events.any? { |e| e['truth']['attack'] && e['truth']['otp_pass'] }
      assert events.any? { |e| e['signals']['known_device'].nil? }
    end
  end

  def test_model_error_stops_run_without_fabrication
    fake = Object.new
    def fake.decide(**) = raise(Yenilik::Error, 'test failure')
    assert_raises(Yenilik::Error) { Giris::Simulator.new(client: fake, output: StringIO.new).run([event]) }
  end
end
