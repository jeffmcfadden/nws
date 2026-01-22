module NWS
  class Observation
    attr_reader :station, :timestamp, :text_description, :raw_data,
                :temperature_c, :dewpoint_c, :relative_humidity,
                :wind_speed_kmh, :wind_direction, :wind_gust_kmh,
                :barometric_pressure, :visibility_m, :heat_index_c,
                :wind_chill_c

    def initialize(data, station: nil)
      @station = station
      @raw_data = data
      parse_data(data)
    end

    def temperature_f
      celsius_to_fahrenheit(@temperature_c)
    end

    def dewpoint_f
      celsius_to_fahrenheit(@dewpoint_c)
    end

    def heat_index_f
      celsius_to_fahrenheit(@heat_index_c)
    end

    def wind_chill_f
      celsius_to_fahrenheit(@wind_chill_c)
    end

    def wind_speed_mph
      kmh_to_mph(@wind_speed_kmh)
    end

    def wind_gust_mph
      kmh_to_mph(@wind_gust_kmh)
    end

    def visibility_miles
      return nil unless @visibility_m
      (@visibility_m / 1609.34).round(2)
    end

    def barometric_pressure_inhg
      return nil unless @barometric_pressure
      (@barometric_pressure / 3386.39).round(2)
    end

    def summary
      parts = []
      parts << "#{temperature_f.round(0)}°F" if temperature_f
      parts << text_description if text_description
      parts.join(", ")
    end

    def to_s
      lines = []
      lines << "Current Conditions (#{timestamp&.strftime('%Y-%m-%d %I:%M %p')})"
      lines << "  Temperature: #{temperature_f&.round(1)}°F" if temperature_f
      lines << "  Conditions: #{text_description}" if text_description
      lines << "  Humidity: #{relative_humidity&.round(0)}%" if relative_humidity
      lines << "  Dewpoint: #{dewpoint_f&.round(1)}°F" if dewpoint_f
      lines << "  Wind: #{wind_direction}° at #{wind_speed_mph&.round(1)} mph" if wind_speed_mph
      lines << "  Wind Gusts: #{wind_gust_mph&.round(1)} mph" if wind_gust_mph
      lines << "  Visibility: #{visibility_miles} miles" if visibility_miles
      lines << "  Pressure: #{barometric_pressure_inhg} inHg" if barometric_pressure_inhg
      lines.join("\n")
    end

    private

    def parse_data(data)
      props = data["properties"] || {}

      @timestamp = parse_time(props["timestamp"])
      @text_description = props["textDescription"]
      @temperature_c = extract_value(props["temperature"])
      @dewpoint_c = extract_value(props["dewpoint"])
      @relative_humidity = extract_value(props["relativeHumidity"])
      @wind_speed_kmh = extract_value(props["windSpeed"])
      @wind_direction = extract_value(props["windDirection"])
      @wind_gust_kmh = extract_value(props["windGust"])
      @barometric_pressure = extract_value(props["barometricPressure"])
      @visibility_m = extract_value(props["visibility"])
      @heat_index_c = extract_value(props["heatIndex"])
      @wind_chill_c = extract_value(props["windChill"])
    end

    def extract_value(measurement)
      return nil unless measurement.is_a?(Hash)
      measurement["value"]
    end

    def parse_time(str)
      return nil unless str
      Time.parse(str)
    rescue ArgumentError
      nil
    end

    def celsius_to_fahrenheit(c)
      return nil unless c
      (c * 9.0 / 5.0) + 32
    end

    def kmh_to_mph(kmh)
      return nil unless kmh
      kmh * 0.621371
    end
  end
end
