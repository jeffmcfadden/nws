require "time"

require_relative "nws/version"
require_relative "nws/errors"
require_relative "nws/client"
require_relative "nws/point"
require_relative "nws/station"
require_relative "nws/observation"
require_relative "nws/forecast"
require_relative "nws/hourly_forecast"
require_relative "nws/alert"
require_relative "nws/geocoder"

module NWS
  class << self
    attr_accessor :default_client

    def client
      @default_client ||= Client.new
    end

    def configure
      yield self
    end

    def point(lat, lon)
      Point.fetch(lat, lon, client: client)
    end

    def forecast(lat, lon)
      point(lat, lon).forecast
    end

    def hourly_forecast(lat, lon)
      point(lat, lon).hourly_forecast
    end

    def current_conditions(lat, lon)
      point(lat, lon).current_conditions
    end

    def alerts(state: nil, point: nil, zone: nil, active: true)
      Alert.fetch(state: state, point: point, zone: zone, active: active, client: client)
    end
  end
end
