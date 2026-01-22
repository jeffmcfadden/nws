# frozen_string_literal: true

module NWS
  # Represents a 7-day weather forecast with 12-hour periods
  class Forecast
    # @return [Point, nil] The point this forecast is for
    attr_reader :point

    # @return [Time, nil] When the forecast was last updated
    attr_reader :updated_at

    # @return [Array<ForecastPeriod>] Forecast periods (typically 14, covering 7 days)
    attr_reader :periods

    # @return [Hash] Raw API response data
    attr_reader :raw_data

    # Initialize a Forecast from API response data
    #
    # @param data [Hash] Parsed JSON response from the forecast API
    # @param point [Point, nil] The point this forecast is for
    def initialize(data, point: nil)
      @point = point
      @raw_data = data
      parse_data(data)
    end

    # Get today's forecast period
    #
    # @return [ForecastPeriod] First forecast period (typically today)
    def today
      @periods.first
    end

    # Get tonight's forecast period
    #
    # @return [ForecastPeriod, nil] Tonight's forecast period or nil if not found
    def tonight
      @periods.find { |p| p.name.downcase.include?("tonight") || p.name.downcase.include?("night") }
    end

    # Get a formatted string representation of the forecast
    #
    # @return [String] Multi-line formatted forecast
    def to_s
      lines = []
      lines << "Forecast for #{point&.location_string || 'Unknown Location'}"
      lines << "Updated: #{updated_at&.strftime('%Y-%m-%d %I:%M %p')}"
      lines << ""

      @periods.each do |period|
        lines << "#{period.name}: #{period.temperature}°#{period.temperature_unit}"
        lines << "  #{period.short_forecast}"
        lines << ""
      end

      lines.join("\n")
    end

    # Get a detailed formatted string representation of the forecast
    #
    # @return [String] Multi-line detailed forecast
    def detailed
      lines = []
      lines << "Forecast for #{point&.location_string || 'Unknown Location'}"
      lines << "Updated: #{updated_at&.strftime('%Y-%m-%d %I:%M %p')}"
      lines << ""

      @periods.each do |period|
        lines << "#{period.name}:"
        lines << "  #{period.detailed_forecast}"
        lines << ""
      end

      lines.join("\n")
    end

    private

    # Parse API response data into instance variables
    #
    # @param data [Hash] Parsed JSON response
    # @return [void]
    def parse_data(data)
      props = data["properties"] || {}
      @updated_at = parse_time(props["updateTime"])

      raw_periods = props["periods"] || []
      @periods = raw_periods.map { |p| ForecastPeriod.new(p) }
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
  end

  # Represents a single forecast period (typically 12 hours)
  class ForecastPeriod
    # @return [Integer] Period number
    attr_reader :number

    # @return [String] Period name (e.g., "Today", "Tonight", "Friday")
    attr_reader :name

    # @return [Time, nil] Start time of the period
    attr_reader :start_time

    # @return [Time, nil] End time of the period
    attr_reader :end_time

    # @return [Boolean] Whether this is a daytime period
    attr_reader :is_daytime

    # @return [Integer] Temperature value
    attr_reader :temperature

    # @return [String] Temperature unit (e.g., "F")
    attr_reader :temperature_unit

    # @return [String, nil] Temperature trend
    attr_reader :temperature_trend

    # @return [Integer, nil] Probability of precipitation (0-100)
    attr_reader :probability_of_precipitation

    # @return [String] Wind speed (e.g., "10 mph")
    attr_reader :wind_speed

    # @return [String] Wind direction (e.g., "NW")
    attr_reader :wind_direction

    # @return [String] Short forecast description
    attr_reader :short_forecast

    # @return [String] Detailed forecast description
    attr_reader :detailed_forecast

    # @return [String] URL to forecast icon
    attr_reader :icon

    # @return [Hash] Raw API response data
    attr_reader :raw_data

    # Initialize a ForecastPeriod from API response data
    #
    # @param data [Hash] Parsed JSON period data
    def initialize(data)
      @raw_data = data
      parse_data(data)
    end

    # Check if this is a daytime period
    #
    # @return [Boolean] True if daytime period
    def daytime?
      @is_daytime
    end

    # Get a formatted string representation of the period
    #
    # @return [String] Formatted period string
    def to_s
      "#{@name}: #{@temperature}°#{@temperature_unit} - #{@short_forecast}"
    end

    private

    # Parse API response data into instance variables
    #
    # @param data [Hash] Parsed JSON period data
    # @return [void]
    def parse_data(data)
      @number = data["number"]
      @name = data["name"]
      @start_time = parse_time(data["startTime"])
      @end_time = parse_time(data["endTime"])
      @is_daytime = data["isDaytime"]
      @temperature = data["temperature"]
      @temperature_unit = data["temperatureUnit"]
      @temperature_trend = data["temperatureTrend"]
      @probability_of_precipitation = data.dig("probabilityOfPrecipitation", "value")
      @wind_speed = data["windSpeed"]
      @wind_direction = data["windDirection"]
      @short_forecast = data["shortForecast"]
      @detailed_forecast = data["detailedForecast"]
      @icon = data["icon"]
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
  end
end
