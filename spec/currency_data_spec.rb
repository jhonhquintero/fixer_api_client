# frozen_string_literal: true

require 'fixer_api_client'

RSpec.describe FixerApiClient::CurrencyData do
  let(:client) { double('connection') }
  let(:now) { Time.at(1_800_000_000) }
  let(:body) { %({"success":true,"base":"EUR","timestamp":#{Time.now.to_i},"rates":{"EUR":1,"USD":1.25}}) }
  let(:response) { double('response', status: 200, body: body) }

  around do |example|
    old_mode = ENV['fixer_api_client_tests']
    old_key = ENV['FIXER_IO_API_KEY']
    ENV.delete('fixer_api_client_tests')
    ENV['FIXER_IO_API_KEY'] = 'test-key'
    %i[@rates_data @retry_after @test_rates].each do |name|
      described_class.remove_instance_variable(name) if described_class.instance_variable_defined?(name)
    end
    example.run
  ensure
    ENV['fixer_api_client_tests'] = old_mode
    ENV['FIXER_IO_API_KEY'] = old_key
    %i[@rates_data @retry_after @test_rates].each do |name|
      described_class.remove_instance_variable(name) if described_class.instance_variable_defined?(name)
    end
  end

  before do
    allow(Time).to receive(:now).and_return(now)
    allow(FixerApiClient::Connection).to receive(:connection).and_return(client)
    allow(client).to receive(:get).with('/latest', access_key: 'test-key').and_return(response)
  end

  it 'loads symbols without requesting the API' do
    expect(client).not_to receive(:get)
    expect(described_class.symbols.fetch('USD')).to be_a(String)
  end

  it 'shares decimal rates across callers and instances' do
    expect(client).to receive(:get).once.and_return(response)
    expect(described_class.rates.fetch('USD')).to eq(BigDecimal('1.25'))
    expect(described_class.new.rates).to equal(described_class.rates)
  end

  it 'refreshes expired rates' do
    described_class.rates
    allow(Time).to receive(:now).and_return(now + 86_400)
    updated = double('response', status: 200, body: %({"success":true,"base":"EUR","timestamp":#{Time.now.to_i},"rates":{"EUR":1,"USD":2.5}}))
    expect(client).to receive(:get).once.and_return(updated)
    expect(described_class.rates.fetch('USD')).to eq(BigDecimal('2.5'))
  end

  it 'keeps valid stale rates after a timeout' do
    original = described_class.rates
    allow(Time).to receive(:now).and_return(now + 86_400)
    expect(client).to receive(:get).once.and_raise(Faraday::TimeoutError)
    expect(described_class.rates).to equal(original)
    expect(described_class.rates).to equal(original)
  end

  it 'raises if the initial request fails' do
    allow(client).to receive(:get).and_raise(Faraday::ConnectionFailed)
    expect { described_class.rates }.to raise_error(described_class::FetchError)
  end

  it 'rejects malformed JSON' do
    allow(response).to receive(:body).and_return('{')
    expect { described_class.rates }.to raise_error(described_class::FetchError)
  end

  it 'rejects a response with the wrong base currency' do
    allow(response).to receive(:body).and_return(body.sub('EUR','USD'))
    expect { described_class.rates }.to raise_error(described_class::FetchError)
  end

  it 'does not use rates older than the maximum stale age' do
    described_class.rates
    allow(Time).to receive(:now).and_return(now + 7 * 86_400 + 1)
    allow(client).to receive(:get).and_raise(Faraday::TimeoutError)
    expect { described_class.rates }.to raise_error(described_class::FetchError)
  end

  it 'uses bundled test fixtures without contacting the API' do
    ENV['fixer_api_client_tests'] = 'true'
    expect(client).not_to receive(:get)
    expect(described_class.rates).to have_key('USD')
  end
end
