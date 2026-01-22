module NWS
  class Station
    attr_reader :station_id, :name, :latitude, :longitude, :elevation,
                :time_zone, :raw_data

    def initialize(data, client:)
      @client = client
      @raw_data = data
      parse_data(data)
    end

    def self.fetch(station_id, client: NWS.client)
      data = client.get("/stations/#{station_id}")
      new(data, client: client)
    end

    def latest_observation
      data = @client.get("/stations/#{@station_id}/observations/latest")
      Observation.new(data, station: self)
    end

    def observations(limit: 10)
      data = @client.get("/stations/#{@station_id}/observations", params: { limit: limit })
      features = data["features"] || []
      features.map { |f| Observation.new(f, station: self) }
    end

    private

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
