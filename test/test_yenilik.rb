# frozen_string_literal: true

require 'minitest/autorun'
require 'stringio'
require_relative '../lib/cli'

class YenilikTest < Minitest::Test
  def distribution(options, top = options.keys.first)
    rest = 0.2 / (options.size - 1)
    options.to_h { |id, _| [id, id == top ? 0.8 : rest] }
  end

  def decision(probabilities = { 'a' => 0.8, 'b' => 0.15, 'other' => 0.05 }, confidence: 0.7)
    Yenilik::Decision.new(probabilities: probabilities, choice: probabilities.max_by { |_, p| p }.first,
                          confidence: confidence, elapsed_ms: 123.4, model: 'test-fixture')
  end

  def response(options)
    { 'model' => 'test-fixture', 'answers' => { 'decision' => {
      'type' => 'choice', 'choice' => options.keys.first, 'confidence' => 0.7,
      'probabilities' => distribution(options)
    } } }
  end

  def test_probability_based_penalty
    assert_equal 0, Yenilik::Score.penalty(decision, 'a')
    assert_equal 7, Yenilik::Score.penalty(decision, 'b')
    assert_nil Yenilik::Score.penalty(decision, 'other')
    assert_equal 10, Yenilik::Score.penalty(decision({ 'a' => 1.0, 'b' => 0.0 }), 'b')
  end

  def test_fail_closed_for_model_other_and_uncertainty
    assert_nil Yenilik::Score.penalty(decision({ 'a' => 0.1, 'other' => 0.9 }), 'a')
    assert_nil Yenilik::Score.penalty(decision({ 'a' => 0.5, 'b' => 0.5 }), 'a')
    assert_nil Yenilik::Score.penalty(decision(confidence: 0.1), 'a')
  end

  def test_badge_boundaries
    assert_equal 'Çelişki Ustası', Yenilik::Score.badge(3)
    assert_equal 'Dikkatli Mühendis', Yenilik::Score.badge(4)
    assert_equal 'Dikkatli Mühendis', Yenilik::Score.badge(10)
    assert_equal 'Keşif Çırağı', Yenilik::Score.badge(11)
  end

  def test_matrix_covers_every_supported_contradiction
    Yenilik::Catalog::PROBLEMS.keys.reject { |k| k == 'other' }.each do |problem|
      Yenilik::Catalog::IMPACTS.keys.reject { |k| k == 'other' }.each do |impact|
        options = Yenilik::Catalog.solutions(problem, impact)
        assert_equal 4, options.size
        assert options.key?('other')
        assert options.keys.reject { |k| k == 'other' }.all? { |k| Yenilik::Catalog::SOLUTIONS.key?(k) }
      end
    end
    assert_includes Yenilik::Catalog.solutions('review', 'quality'), 'staged'
    assert_includes Yenilik::Catalog.solutions('duplication', 'dependency'), 'abstraction'
    assert_raises(Yenilik::Error) { Yenilik::Catalog.solutions('other', 'memory') }
  end

  def test_real_request_shape_with_fake_transport
    options = Yenilik::Catalog::PROBLEMS
    captured = nil
    transport = lambda do |body|
      captured = JSON.parse(body)
      ['200', JSON.generate(response(options))]
    end
    client = Yenilik::Client.new(key: 'unit-test-placeholder', transport: transport)
    result = client.decide(state: { 'intent' => 'Yavaş uygulama' }, question: 'Problem?', options: options)
    assert_equal 'choice', captured.dig('questions', 'decision', 'type')
    assert_equal 'perplexity/pplx-decider-v1.3:free', captured.fetch('model')
    assert_equal 'https://openrouter.ai/api/alpha/decisions', Yenilik::Client::ENDPOINT.to_s
    assert_equal options, captured.dig('questions', 'decision', 'criteria')
    assert_equal 'Yavaş uygulama', captured.dig('state', 'intent')
    refute captured.to_s.include?('unit-test-placeholder')
    assert_equal 'latency', result.choice
    assert_operator result.elapsed_ms, :>=, 0
  end

  def test_invalid_distributions_are_rejected
    options = { 'a' => 'A', 'b' => 'B', 'other' => 'Other' }
    [ { 'a' => 0.8 }, { 'a' => 0.8, 'b' => 0.8, 'other' => 0.1 },
      { 'a' => 1.2, 'b' => -0.2, 'other' => 0 },
      { 'a' => '0.8', 'b' => 0.1, 'other' => 0.1 } ].each do |bad|
      data = response(options)
      data['answers']['decision']['probabilities'] = bad
      client = Yenilik::Client.new(key: 'test', transport: ->(_) { [200, JSON.generate(data)] })
      assert_raises(Yenilik::Error) { client.decide(state: '', question: '', options: options) }
    end
  end

  def test_http_and_malformed_response_fail_cleanly
    [[401, 'secret server text'], [429, 'limit'], [200, 'not json'], [200, '{}'], [200, 'null']].each do |status, body|
      client = Yenilik::Client.new(key: 'test', transport: ->(_) { [status, body] })
      error = assert_raises(Yenilik::Error) { client.decide(state: '', question: '', options: {}) }
      refute_includes error.message, 'secret server text'
    end
    client = Yenilik::Client.new(key: 'test', transport: ->(_) { raise Net::ReadTimeout })
    assert_raises(Yenilik::Error) { client.decide(state: '', question: '', options: {}) }
  end

  def run_cli(input, top: nil)
    calls = []
    transport = lambda do |body|
      payload = JSON.parse(body)
      calls << payload
      options = payload.dig('questions', 'decision', 'criteria')
      data = response(options)
      if top
        data['answers']['decision']['choice'] = top
        data['answers']['decision']['probabilities'] = distribution(options, top)
      end
      [200, JSON.generate(data)]
    end
    output = StringIO.new
    client = Yenilik::Client.new(key: 'test', transport: transport)
    Yenilik::CLI.new(client: client, input: StringIO.new(input), output: output).run
    [output.string, calls]
  end

  def test_complete_round_and_invalid_input
    output, calls = run_cli("\nYavaş uygulama\n0\nx\n1\n1\n1\nh\n")
    assert_equal 3, calls.size
    assert_includes output, 'Toplam: 0/30'
    assert_includes output, 'Çelişki Ustası'
    assert_includes output, 'API:'
    assert_operator output.index('ADIM 4'), :>, output.index('Adım 3 (Çözüm)')
    refute calls.first.fetch('state').key?('improvement')
    assert_equal Yenilik::Catalog::PROBLEMS.fetch('latency'), calls[1].dig('state', 'improvement')
  end

  def test_other_stops_dependent_api_calls_and_no_badge
    output, calls = run_cli("Bambaşka problem\n6\nh\n")
    assert_equal 1, calls.size
    assert_includes output, 'FAIL-CLOSED'
    refute_includes output, 'Rozet:'
    output, calls = run_cli("Bambaşka problem\n1\nh\n", top: 'other')
    assert_equal 1, calls.size
    assert_includes output, 'FAIL-CLOSED'
  end

  def test_multiple_rounds_and_eof
    output, calls = run_cli("Yavaş\n1\n1\n1\ne\nYavaş\n1\n1\n1\nh\n")
    assert_equal 6, calls.size
    assert_equal 2, output.scan('ADIM 4').size
    output, = run_cli('')
    assert_includes output, 'oturum kapatıldı'
  end

  def test_model_runs_while_user_is_choosing
    started, user_choosing = Queue.new, Queue.new
    calls = 0
    options = Yenilik::Catalog::PROBLEMS
    transport = lambda do |_body|
      calls += 1
      started << true
      Timeout.timeout(3) { user_choosing.pop }
      [200, JSON.generate(response(options))]
    end
    input_class = Class.new(StringIO) do
      define_method(:gets) do
        if pos == "Yavaş\n".bytesize
          Timeout.timeout(3) { started.pop }
          user_choosing << true
        end
        super()
      end
    end
    output = StringIO.new
    client = Yenilik::Client.new(key: 'test', transport: transport)
    Yenilik::CLI.new(client: client, input: input_class.new("Yavaş\n6\nh\n"), output: output).run
    assert_equal 1, calls
    assert_includes output.string, 'FAIL-CLOSED'
  end
end
