# frozen_string_literal: true

module NWS
  # Represents a weather observation station
  class Station
    # @return [String] Station identifier (e.g., "KDCA")
    attr_reader :station_id

    # @return [String] Station name
    attr_reader :name

    # @return [Float] Latitude of the station
    attr_reader :latitude

    # @return [Float] Longitude of the station
    attr_reader :longitude

    # @return [Float] Elevation in meters
    attr_reader :elevation

    # @return [String] Time zone identifier
    attr_reader :time_zone

    # @return [Hash] Raw API response data
    attr_reader :raw_data

    # Initialize a Station from API response data
    #
    # @param data [Hash] Parsed JSON response from the stations API
    # @param client [Client] NWS API client instance
    def initialize(data, client:)
      @client = client
      @raw_data = data
      parse_data(data)
    end

    # Fetch a station by its identifier
    #
    # @param station_id [String] Station identifier (e.g., "KDCA")
    # @param client [Client] NWS API client instance
    # @return [Station] Station instance
    def self.fetch(station_id, client: NWS.client)
      data = client.get("/stations/#{station_id}")
      new(data, client: client)
    end

    # Get the latest weather observation from this station
    #
    # @return [Observation] Most recent observation
    def latest_observation
      data = @client.get("/stations/#{@station_id}/observations/latest")
      Observation.new(data, station: self)
    end

    # Get recent weather observations from this station
    #
    # @param limit [Integer] Maximum number of observations to return
    # @return [Array<Observation>] Array of recent observations
    def observations(limit: 10)
      data = @client.get("/stations/#{@station_id}/observations", params: { limit: limit })
      features = data["features"] || []
      features.map { |f| Observation.new(f, station: self) }
    end

    private

    # Parse API response data into instance variables
    #
    # @param data [Hash] Parsed JSON response
    # @return [void]
    def parse_data(data)
      props = data["properties"] || {}
      geometry = data["geometry"] || {}
      coords = geometry["coordinates"] || []

      @station_id = props["stationIdentifier"]
      @name = props["name"]
      @longitude = coords[0]
      @latitude = coords[1]
      @elevation = props.dig("elevation", "value")
      @time_zone = props["timeZone"]
    end
  end
end
