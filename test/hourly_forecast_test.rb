require_relative "test_helper"

class HourlyForecastTest < NWSTestCase
  def setup
    @hourly_data = json_fixture("hourly_forecast.json")
    @forecast = NWS::HourlyForecast.new(@hourly_data)
  end

  def test_parses_update_time
    assert_instance_of Time, @forecast.updated_at
  end

  def test_parses_periods
    assert_equal 2, @forecast.periods.length
    assert_instance_of NWS::HourlyPeriod, @forecast.periods.first
  end

  def test_next_hours_returns_limited_periods
    hours = @forecast.next_hours(1)
    assert_equal 1, hours.length
  end

  def test_by_day_groups_periods
    grouped = @forecast.by_day
    assert grouped.is_a?(Hash)
    assert grouped.keys.first.match?(/\d{4}-\d{2}-\d{2}/)
  end

  def test_to_s_returns_formatted_string
    output = @forecast.to_s
    assert_match(/Hourly Forecast/, output)
  end
end

class HourlyPeriodTest < NWSTestCase
  def setup
    @hourly_data = json_fixture("hourly_forecast.json")
    @period = NWS::HourlyPeriod.new(@hourly_data["properties"]["periods"].first)
  end

  def test_parses_start_time
    assert_instance_of Time, @period.start_time
  end

  def test_parses_temperature
    assert_equal 50, @period.temperature
    assert_equal "F", @period.temperature_unit
  end

  def test_parses_short_forecast
    assert_equal "Partly Cloudy", @period.short_forecast
  end

  def test_daytime_returns_boolean
    assert @period.daytime?
  end

  def test_to_s_returns_formatted_string
    output = @period.to_s
    assert_match(/50/, output)
    assert_match(/Partly Cloudy/, output)
  end
end
