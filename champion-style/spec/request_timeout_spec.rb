# frozen_string_literal: true

require_relative 'spec_helper'

# Requests that never finish used to wedge the server (few Puma slots, and
# Puma's worker_timeout does not free a single stuck thread). The limit was
# written before, but behind `if defined?(Rack::Timeout)` with the gem never
# installed, so it silently never applied. This makes sure it does.
RSpec.describe 'Per-request time limit' do
  it 'is part of the application middleware, with the configured service timeout' do
    entry = ApplicationController.middleware.find { |klass, *| klass == Rack::Timeout }
    expect(entry).not_to be_nil

    options = Array(entry[1]).flatten.find { |arg| arg.is_a?(Hash) } || {}
    expect(options[:service_timeout]).to eq(Integer(ENV.fetch('RACK_TIMEOUT_SERVICE_TIMEOUT', 180)))
  end
end
