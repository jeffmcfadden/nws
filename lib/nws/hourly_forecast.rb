# frozen_string_literal: true

module NWS
  # Represents an hourly weather forecast
  class HourlyForecast
    # @return [Point, nil] The point this forecast is for
    attr_reader :point

    # @return [Time, nil] When the forecast was last updated
    attr_reader :updated_at

    # @return [Array<HourlyPeriod>] Hourly forecast periods
    attr_reader :periods

    # @return [Hash] Raw API response data
    attr_reader :raw_data

    # Initialize an HourlyForecast from API response data
    #
    # @param data [Hash] Parsed JSON response from the hourly forecast API
    # @param point [Point, nil] The point this forecast is for
    def initialize(data, point: nil)
      @point = point
      @raw_data = data
      parse_data(data)
    end

    # Get the next N hours of forecast data
    #
    # @param count [Integer] Number of hours to return (default: 24)
    # @return [Array<HourlyPeriod>] Array of hourly periods
    def next_hours(count = 24)
      @periods.first(count)
    end

    # Group forecast periods by day
    #
    # @return [Hash{String => Array<HourlyPeriod>}] Periods grouped by date (YYYY-MM-DD)
    def by_day
      @periods.group_by { |p| p.start_time.strftime("%Y-%m-%d") }
    end

    # Get a formatted string representation of the hourly forecast
    #
    # @param hours [Integer] Number of hours to display (default: 24)
    # @return [String] Multi-line formatted hourly forecast
    def to_s(hours: 24)
      lines = []
      lines << "Hourly Forecast for #{point&.location_string || 'Unknown Location'}"
      lines << "Updated: #{updated_at&.strftime('%Y-%m-%d %I:%M %p')}"
      lines << ""

      by_day.each do |date, periods|
        lines << date_label(periods.first.start_time)

        periods.first(hours).each do |period|
          time_str = period.start_time.strftime("%-l%P")
          lines << "  #{time_str.rjust(4)}: #{period.temperature}°#{period.temperature_unit} - #{period.short_forecast}"
          hours -= 1
          break if hours <= 0
        end

        lines << ""
        break if hours <= 0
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
      @periods = raw_periods.map { |p| HourlyPeriod.new(p) }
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

    # Get a human-readable label for a date
    #
    # @param time [Time] Time to generate label for
    # @return [String] Date label (e.g., "Today", "Tomorrow", "Friday, January 24")
    def date_label(time)
      today = Date.today
      date = time.to_date

      if date == today
        "Today"
      elsif date == today + 1
        "Tomorrow"
      else
        time.strftime("%A, %B %-d")
      end
    end
  end

  # Represents a single hourly forecast period
  class HourlyPeriod
    # @return [Integer] Period number
    attr_reader :number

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

    # @return [String] URL to forecast icon
    attr_reader :icon

    # @return [Hash] Raw API response data
    attr_reader :raw_data

    # Initialize an HourlyPeriod from API response data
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
      time_str = @start_time.strftime("%-l%P")
      "#{time_str}: #{@temperature}°#{@temperature_unit} - #{@short_forecast}"
    end

    private

    # Parse API response data into instance variables
    #
    # @param data [Hash] Parsed JSON period data
    # @return [void]
    def parse_data(data)
      @number = data["number"]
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
