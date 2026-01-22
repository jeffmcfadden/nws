module NWS
  class Point
    attr_reader :latitude, :longitude, :grid_id, :grid_x, :grid_y,
                :forecast_url, :forecast_hourly_url, :forecast_grid_data_url,
                :observation_stations_url, :city, :state, :time_zone, :raw_data

    def initialize(data, client:)
      @client = client
      @raw_data = data
      parse_data(data)
    end

    def self.fetch(lat, lon, client: NWS.client)
      validate_coordinates(lat, lon)
      lat_rounded = lat.round(4)
      lon_rounded = lon.round(4)

      data = client.get("/points/#{lat_rounded},#{lon_rounded}")
      new(data, client: client)
    end

    def forecast
      data = @client.get_url(@forecast_url)
      Forecast.new(data, point: self)
    end

    def hourly_forecast
      data = @client.get_url(@forecast_hourly_url)
      HourlyForecast.new(data, point: self)
    end

    def observation_stations
      data = @client.get_url(@observation_stations_url)
      features = data["features"] || []
      features.map { |f| Station.new(f, client: @client) }
    end

    def nearest_station
      observation_stations.first
    end

    def current_conditions
      station = nearest_station
      raise NotFoundError.new("No observation stations found for this location") unless station
      station.latest_observation
    end

    def location_string
      [city, state].compact.join(", ")
    end

    private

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
