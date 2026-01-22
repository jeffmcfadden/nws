module NWS
  class Forecast
    attr_reader :point, :updated_at, :periods, :raw_data

    def initialize(data, point: nil)
      @point = point
      @raw_data = data
      parse_data(data)
    end

    def today
      @periods.first
    end

    def tonight
      @periods.find { |p| p.name.downcase.include?("tonight") || p.name.downcase.include?("night") }
    end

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

    def parse_data(data)
      props = data["properties"] || {}
      @updated_at = parse_time(props["updateTime"])

      raw_periods = props["periods"] || []
      @periods = raw_periods.map { |p| ForecastPeriod.new(p) }
    end

    def parse_time(str)
      return nil unless str
      Time.parse(str)
    rescue ArgumentError
      nil
    end
  end

  class ForecastPeriod
    attr_reader :number, :name, :start_time, :end_time, :is_daytime,
                :temperature, :temperature_unit, :temperature_trend,
                :probability_of_precipitation, :wind_speed, :wind_direction,
                :short_forecast, :detailed_forecast, :icon, :raw_data

    def initialize(data)
      @raw_data = data
      parse_data(data)
    end

    def daytime?
      @is_daytime
    end

    def to_s
      "#{@name}: #{@temperature}°#{@temperature_unit} - #{@short_forecast}"
    end

    private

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

    def parse_time(str)
      return nil unless str
      Time.parse(str)
    rescue ArgumentError
      nil
    end
  end
end
