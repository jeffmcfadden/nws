module NWS
  class HourlyForecast
    attr_reader :point, :updated_at, :periods, :raw_data

    def initialize(data, point: nil)
      @point = point
      @raw_data = data
      parse_data(data)
    end

    def next_hours(count = 24)
      @periods.first(count)
    end

    def by_day
      @periods.group_by { |p| p.start_time.strftime("%Y-%m-%d") }
    end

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

    def parse_data(data)
      props = data["properties"] || {}
      @updated_at = parse_time(props["updateTime"])

      raw_periods = props["periods"] || []
      @periods = raw_periods.map { |p| HourlyPeriod.new(p) }
    end

    def parse_time(str)
      return nil unless str
      Time.parse(str)
    rescue ArgumentError
      nil
    end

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

  class HourlyPeriod
    attr_reader :number, :start_time, :end_time, :is_daytime,
                :temperature, :temperature_unit, :temperature_trend,
                :probability_of_precipitation, :wind_speed, :wind_direction,
                :short_forecast, :icon, :raw_data

    def initialize(data)
      @raw_data = data
      parse_data(data)
    end

    def daytime?
      @is_daytime
    end

    def to_s
      time_str = @start_time.strftime("%-l%P")
      "#{time_str}: #{@temperature}°#{@temperature_unit} - #{@short_forecast}"
    end

    private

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

    def parse_time(str)
      return nil unless str
      Time.parse(str)
    rescue ArgumentError
      nil
    end
  end
end
