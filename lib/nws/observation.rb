# frozen_string_literal: true

module NWS
  # Represents a weather observation from a station
  class Observation
    # @return [Station, nil] The station this observation is from
    attr_reader :station

    # @return [Time, nil] Timestamp of the observation
    attr_reader :timestamp

    # @return [String, nil] Text description of conditions (e.g., "Partly Cloudy")
    attr_reader :text_description

    # @return [Hash] Raw API response data
    attr_reader :raw_data

    # @return [Float, nil] Temperature in Celsius
    attr_reader :temperature_c

    # @return [Float, nil] Dewpoint in Celsius
    attr_reader :dewpoint_c

    # @return [Float, nil] Relative humidity percentage
    attr_reader :relative_humidity

    # @return [Float, nil] Wind speed in km/h
    attr_reader :wind_speed_kmh

    # @return [Integer, nil] Wind direction in degrees
    attr_reader :wind_direction

    # @return [Float, nil] Wind gust speed in km/h
    attr_reader :wind_gust_kmh

    # @return [Float, nil] Barometric pressure in Pascals
    attr_reader :barometric_pressure

    # @return [Float, nil] Visibility in meters
    attr_reader :visibility_m

    # @return [Float, nil] Heat index in Celsius
    attr_reader :heat_index_c

    # @return [Float, nil] Wind chill in Celsius
    attr_reader :wind_chill_c

    # Initialize an Observation from API response data
    #
    # @param data [Hash] Parsed JSON response from the observations API
    # @param station [Station, nil] The station this observation is from
    def initialize(data, station: nil)
      @station = station
      @raw_data = data
      parse_data(data)
    end

    # Get temperature in Fahrenheit
    #
    # @return [Float, nil] Temperature in Fahrenheit
    def temperature_f
      celsius_to_fahrenheit(@temperature_c)
    end

    # Get dewpoint in Fahrenheit
    #
    # @return [Float, nil] Dewpoint in Fahrenheit
    def dewpoint_f
      celsius_to_fahrenheit(@dewpoint_c)
    end

    # Get heat index in Fahrenheit
    #
    # @return [Float, nil] Heat index in Fahrenheit
    def heat_index_f
      celsius_to_fahrenheit(@heat_index_c)
    end

    # Get wind chill in Fahrenheit
    #
    # @return [Float, nil] Wind chill in Fahrenheit
    def wind_chill_f
      celsius_to_fahrenheit(@wind_chill_c)
    end

    # Get wind speed in mph
    #
    # @return [Float, nil] Wind speed in mph
    def wind_speed_mph
      kmh_to_mph(@wind_speed_kmh)
    end

    # Get wind gust speed in mph
    #
    # @return [Float, nil] Wind gust speed in mph
    def wind_gust_mph
      kmh_to_mph(@wind_gust_kmh)
    end

    # Get visibility in miles
    #
    # @return [Float, nil] Visibility in miles
    def visibility_miles
      return nil unless @visibility_m
      (@visibility_m / 1609.34).round(2)
    end

    # Get barometric pressure in inches of mercury
    #
    # @return [Float, nil] Pressure in inHg
    def barometric_pressure_inhg
      return nil unless @barometric_pressure
      (@barometric_pressure / 3386.39).round(2)
    end

    # Get a brief summary of current conditions
    #
    # @return [String] Summary string (e.g., "72°F, Partly Cloudy")
    def summary
      parts = []
      parts << "#{temperature_f.round(0)}°F" if temperature_f
      parts << text_description if text_description
      parts.join(", ")
    end

    # Get a formatted string representation of the observation
    #
    # @return [String] Multi-line formatted string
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

    # Parse API response data into instance variables
    #
    # @param data [Hash] Parsed JSON response
    # @return [void]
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

    # Extract the value from a measurement object
    #
    # @param measurement [Hash, nil] Measurement object with "value" key
    # @return [Float, nil] The extracted value
    def extract_value(measurement)
      return nil unless measurement.is_a?(Hash)
      measurement["value"]
    end

    # Parse an ISO8601 time string
    #
    # @param str [String, nil] Time string
    # @return [Time, nil] Parsed time or nil
    def parse_time(str)
      return nil unless str
      Time.parse(str)
    rescue ArgumentError
      nil
    end

    # Convert Celsius to Fahrenheit
    #
    # @param c [Float, nil] Temperature in Celsius
    # @return [Float, nil] Temperature in Fahrenheit
    def celsius_to_fahrenheit(c)
      return nil unless c
      (c * 9.0 / 5.0) + 32
    end

    # Convert km/h to mph
    #
    # @param kmh [Float, nil] Speed in km/h
    # @return [Float, nil] Speed in mph
    def kmh_to_mph(kmh)
      return nil unless kmh
      kmh * 0.621371
    end
  end
end
