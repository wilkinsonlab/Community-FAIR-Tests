# frozen_string_literal: false

require 'swagger/blocks'
require 'sinatra'
require 'sinatra/base'
require 'json'
require 'erb'
require 'require_all'
require 'jsonpath'
# gem 'multi_json', '= 1.19.1'
# require 'multi_json'
require 'dotenv/load' unless ENV['RACK_ENV'] == 'production'
require 'triple_easy'
require 'fair_champion_harvester'
require 'ftr_ruby'
require 'yaml'
require 'rack/timeout/base'

require_rel './routes.rb'
require_rel '../models'
require_rel '../views'
require_rel '../tests'
require_rel '../lib'

# rack-timeout logs every request's state changes at INFO; keep only timeouts.
# (The limit itself is set on ApplicationController below.)
Rack::Timeout::Logger.level = ::Logger::WARN

class JSON::Ext::Generator::State
  # monkey patch due to incompatibilities between linkeddata gem and json-ld
  def except(*keys)
    # Convert to real Hash, drop keys, then reconstruct (safe since to_h exists)
    to_h.except(*keys)
  end
end

class ApplicationController < Sinatra::Application
  include Swagger::Blocks

  # A hard limit on how long any one request may run. The server has only a
  # few request slots, and a request that never finishes holds its slot
  # forever, so a few of them used to wedge the whole server until it was
  # restarted. (This was written before, at top level inside
  # `if defined?(Rack::Timeout)`, but the gem was never installed, so it never
  # ran.) Registered on this class, the app that is served. Override with
  # RACK_TIMEOUT_SERVICE_TIMEOUT.
  use Rack::Timeout, service_timeout: Integer(ENV.fetch('RACK_TIMEOUT_SERVICE_TIMEOUT', 180))

  set :bind, '0.0.0.0'
  before do
    response.headers['Access-Control-Allow-Origin'] = '*'
  end

  configure do
    set :public_folder, 'public'
    set :views, 'app/views'
    enable :cross_origin
  end

  options '*' do
    response.headers['Allow'] = 'GET, PUT, POST, DELETE, OPTIONS'
    response.headers['Access-Control-Allow-Headers'] = 'Authorization, Content-Type, Accept, X-User-Email, X-Auth-Token'
    response.headers['Access-Control-Allow-Origin'] = '*'
    200
  end

  swagger_root do
    key :swagger, '2.0'
    info do
      key :version, '1.0.0'
      key :title, 'FAIR Core Tests'
      key :description, 'The core set of FAIR tests used by the FAIR Champion evaluation platform'
      key :termsOfService, 'https://example.org'
      contact do
        key :name, 'Mark D. Wilkinson'
      end
      license do
        key :name, 'MIT'
      end
    end
    key :schemes, [ENV.fetch('TEST_PROTOCOL', 'http')]
    key :host, ENV.fetch('TEST_HOST', 'localhost')
    key :basePath, ENV.fetch('TEST_PATH', '/tests/')
  end

  SWAGGERED_CLASSES = [ErrorModel, self].freeze

  set_routes(classes: SWAGGERED_CLASSES)
end
