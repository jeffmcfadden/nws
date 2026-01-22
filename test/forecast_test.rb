require_relative "test_helper"

class ForecastTest < NWSTestCase
  def setup
    @forecast_data = json_fixture("forecast.json")
    @forecast = NWS::Forecast.new(@forecast_data)
  end

  def test_parses_update_time
    assert_instance_of Time, @forecast.updated_at
  end

  def test_parses_periods
    assert_equal 2, @forecast.periods.length
    assert_instance_of NWS::ForecastPeriod, @forecast.periods.first
  end

  def test_today_returns_first_period
    today = @forecast.today
    assert_equal "Today", today.name
  end

  def test_tonight_returns_night_period
    tonight = @forecast.tonight
    assert_equal "Tonight", tonight.name
  end

  def test_to_s_returns_formatted_string
    output = @forecast.to_s
    assert_match(/Forecast/, output)
    assert_match(/Today/, output)
  end

  def test_detailed_returns_detailed_output
    output = @forecast.detailed
    assert_match(/Forecast/, output)
    assert_match(/Partly sunny/, output)
  end
end

class ForecastPeriodTest < NWSTestCase
  def setup
    @forecast_data = json_fixture("forecast.json")
    @period = NWS::ForecastPeriod.new(@forecast_data["properties"]["periods"].first)
  end

  def test_parses_name
    assert_equal "Today", @period.name
  end

  def test_parses_temperature
    assert_equal 52, @period.temperature
    assert_equal "F", @period.temperature_unit
  end

  def test_parses_wind
    assert_equal "10 mph", @period.wind_speed
    assert_equal "W", @period.wind_direction
  end

  def test_parses_short_forecast
    assert_equal "Partly Sunny", @period.short_forecast
  end

  def test_parses_detailed_forecast
    assert_match(/Partly sunny/, @period.detailed_forecast)
  end

  def test_daytime_returns_boolean
    assert @period.daytime?
  end

  def test_to_s_returns_formatted_string
    output = @period.to_s
    assert_match(/Today/, output)
    assert_match(/52/, output)
  end
end
