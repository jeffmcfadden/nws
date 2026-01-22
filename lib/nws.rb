# frozen_string_literal: true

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

# Ruby client library for the National Weather Service API
#
# Provides access to weather forecasts, current conditions, and alerts
# for locations within the United States.
#
# @example Basic usage
#   # Get forecast for a location
#   forecast = NWS.forecast(39.7456, -97.0892)
#   puts forecast.today
#
#   # Get current conditions
#   conditions = NWS.current_conditions(39.7456, -97.0892)
#   puts conditions.summary
#
#   # Get active alerts for a state
#   alerts = NWS.alerts(state: "KS")
#   alerts.each { |alert| puts alert.headline }
module NWS
  class << self
    # @return [Client, nil] The default client instance
    attr_accessor :default_client

    # Get the default client, creating one if necessary
    #
    # @return [Client] The default NWS API client
    def client
      @default_client ||= Client.new
    end

    # Configure the NWS module
    #
    # @yield [self] Yields the module for configuration
    # @return [void]
    # @example
    #   NWS.configure do |config|
    #     config.default_client = NWS::Client.new(user_agent: "MyApp/1.0")
    #   end
    def configure
      yield self
    end

    # Fetch point data for given coordinates
    #
    # @param lat [Float] Latitude
    # @param lon [Float] Longitude
    # @return [Point] Point instance with location data
    # @raise [InvalidCoordinatesError] if coordinates are invalid or outside US coverage
    def point(lat, lon)
      Point.fetch(lat, lon, client: client)
    end

    # Get the 7-day forecast for a location
    #
    # @param lat [Float] Latitude
    # @param lon [Float] Longitude
    # @return [Forecast] Forecast data for the location
    # @raise [InvalidCoordinatesError] if coordinates are invalid or outside US coverage
    def forecast(lat, lon)
      point(lat, lon).forecast
    end

    # Get the hourly forecast for a location
    #
    # @param lat [Float] Latitude
    # @param lon [Float] Longitude
    # @return [HourlyForecast] Hourly forecast data for the location
    # @raise [InvalidCoordinatesError] if coordinates are invalid or outside US coverage
    def hourly_forecast(lat, lon)
      point(lat, lon).hourly_forecast
    end

    # Get current weather conditions for a location
    #
    # @param lat [Float] Latitude
    # @param lon [Float] Longitude
    # @return [Observation] Current weather observation
    # @raise [InvalidCoordinatesError] if coordinates are invalid or outside US coverage
    # @raise [NotFoundError] if no observation stations found nearby
    def current_conditions(lat, lon)
      point(lat, lon).current_conditions
    end

    # Fetch weather alerts
    #
    # @param state [String, nil] Two-letter state code to filter alerts
    # @param point [Array<Float>, nil] Latitude and longitude pair [lat, lon]
    # @param zone [String, nil] NWS zone identifier
    # @param active [Boolean] Whether to fetch only active alerts
    # @return [Array<Alert>] Array of Alert objects
    def alerts(state: nil, point: nil, zone: nil, active: true)
      Alert.fetch(state: state, point: point, zone: zone, active: active, client: client)
    end
  end
end
