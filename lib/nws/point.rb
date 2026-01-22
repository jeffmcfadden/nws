# frozen_string_literal: true

module NWS
  # Represents a geographic point and provides access to weather data for that location
  class Point
    # @return [Float] Latitude of the point
    attr_reader :latitude

    # @return [Float] Longitude of the point
    attr_reader :longitude

    # @return [String] NWS grid identifier (e.g., "LWX")
    attr_reader :grid_id

    # @return [Integer] X coordinate on the NWS grid
    attr_reader :grid_x

    # @return [Integer] Y coordinate on the NWS grid
    attr_reader :grid_y

    # @return [String] URL for the forecast endpoint
    attr_reader :forecast_url

    # @return [String] URL for the hourly forecast endpoint
    attr_reader :forecast_hourly_url

    # @return [String] URL for the forecast grid data endpoint
    attr_reader :forecast_grid_data_url

    # @return [String] URL for the observation stations endpoint
    attr_reader :observation_stations_url

    # @return [String] City name for the point
    attr_reader :city

    # @return [String] State abbreviation for the point
    attr_reader :state

    # @return [String] Time zone identifier (e.g., "America/New_York")
    attr_reader :time_zone

    # @return [Hash] Raw API response data
    attr_reader :raw_data

    # Initialize a Point from API response data
    #
    # @param data [Hash] Parsed JSON response from the points API
    # @param client [Client] NWS API client instance
    def initialize(data, client:)
      @client = client
      @raw_data = data
      parse_data(data)
    end

    # Fetch point data for given coordinates
    #
    # @param lat [Float] Latitude
    # @param lon [Float] Longitude
    # @param client [Client] NWS API client instance
    # @return [Point] Point instance with location data
    # @raise [InvalidCoordinatesError] if coordinates are invalid or outside US coverage
    def self.fetch(lat, lon, client: NWS.client)
      validate_coordinates(lat, lon)
      lat_rounded = lat.round(4)
      lon_rounded = lon.round(4)

      data = client.get("/points/#{lat_rounded},#{lon_rounded}")
      new(data, client: client)
    end

    # Get the 7-day forecast for this point
    #
    # @return [Forecast] Forecast data for this location
    def forecast
      data = @client.get_url(@forecast_url)
      Forecast.new(data, point: self)
    end

    # Get the hourly forecast for this point
    #
    # @return [HourlyForecast] Hourly forecast data for this location
    def hourly_forecast
      data = @client.get_url(@forecast_hourly_url)
      HourlyForecast.new(data, point: self)
    end

    # Get observation stations near this point
    #
    # @return [Array<Station>] Array of nearby weather stations, ordered by proximity
    def observation_stations
      data = @client.get_url(@observation_stations_url)
      features = data["features"] || []
      features.map { |f| Station.new(f, client: @client) }
    end

    # Get the nearest observation station to this point
    #
    # @return [Station, nil] Nearest station or nil if none found
    def nearest_station
      observation_stations.first
    end

    # Get current weather conditions for this point
    #
    # @return [Observation] Current weather observation
    # @raise [NotFoundError] if no observation stations found
    def current_conditions
      station = nearest_station
      raise NotFoundError.new("No observation stations found for this location") unless station
      station.latest_observation
    end

    # Get a human-readable location string
    #
    # @return [String] Location in "City, State" format
    def location_string
      [city, state].compact.join(", ")
    end

    private

    # Validate that coordinates are valid and within US coverage area
    #
    # @param lat [Float] Latitude
    # @param lon [Float] Longitude
    # @raise [InvalidCoordinatesError] if coordinates are invalid
    def self.validate_coordinates(lat, lon)
      lat = lat.to_f
      lon = lon.to_f

      unless lat.between?(-90, 90)
        raise InvalidCoordinatesError, "Latitude must be between -90 and 90"
      end

      unless lon.between?(-180, 180)
        raise InvalidCoordinatesError, "Longitude must be between -180 and 180"
      end

      # NWS API only covers US territories
      unless lat.between?(18, 72) && lon.between?(-180, -65)
        raise InvalidCoordinatesError, "Coordinates must be within US coverage area"
      end
    end

    # Parse API response data into instance variables
    #
    # @param data [Hash] Parsed JSON response
    # @return [void]
    def parse_data(data)
      props = data["properties"] || {}

      @latitude = props.dig("relativeLocation", "geometry", "coordinates", 1)
      @longitude = props.dig("relativeLocation", "geometry", "coordinates", 0)
      @grid_id = props["gridId"]
      @grid_x = props["gridX"]
      @grid_y = props["gridY"]
      @forecast_url = props["forecast"]
      @forecast_hourly_url = props["forecastHourly"]
      @forecast_grid_data_url = props["forecastGridData"]
      @observation_stations_url = props["observationStations"]
      @city = props.dig("relativeLocation", "properties", "city")
      @state = props.dig("relativeLocation", "properties", "state")
      @time_zone = props["timeZone"]
    end
  end
end
