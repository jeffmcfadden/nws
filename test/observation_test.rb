require_relative "test_helper"

class ObservationTest < NWSTestCase
  def setup
    @observation_data = json_fixture("observation.json")
    @observation = NWS::Observation.new(@observation_data)
  end

  def test_parses_timestamp
    assert_instance_of Time, @observation.timestamp
  end

  def test_parses_text_description
    assert_equal "Partly Cloudy", @observation.text_description
  end

  def test_parses_temperature_celsius
    assert_equal 10.0, @observation.temperature_c
  end

  def test_parses_dewpoint_celsius
    assert_equal 2.0, @observation.dewpoint_c
  end

  def test_parses_relative_humidity
    assert_equal 50.0, @observation.relative_humidity
  end

  def test_parses_wind_speed
    assert_equal 16.1, @observation.wind_speed_kmh
  end

  def test_parses_wind_direction
    assert_equal 270, @observation.wind_direction
  end

  def test_parses_barometric_pressure
    assert_equal 101320, @observation.barometric_pressure
  end

  def test_parses_visibility
    assert_equal 16093, @observation.visibility_m
  end

  def test_parses_wind_chill
    assert_equal 8.0, @observation.wind_chill_c
  end

  def test_converts_temperature_to_fahrenheit
    assert_in_delta 50.0, @observation.temperature_f, 0.1
  end

  def test_converts_dewpoint_to_fahrenheit
    assert_in_delta 35.6, @observation.dewpoint_f, 0.1
  end

  def test_converts_wind_chill_to_fahrenheit
    assert_in_delta 46.4, @observation.wind_chill_f, 0.1
  end

  def test_converts_wind_speed_to_mph
    assert_in_delta 10.0, @observation.wind_speed_mph, 0.1
  end

  def test_converts_visibility_to_miles
    assert_in_delta 10.0, @observation.visibility_miles, 0.1
  end

  def test_converts_pressure_to_inhg
    assert_in_delta 29.92, @observation.barometric_pressure_inhg, 0.1
  end

  def test_summary_includes_temperature_and_description
    summary = @observation.summary
    assert_match(/50/, summary)
    assert_match(/Partly Cloudy/, summary)
  end

  def test_to_s_returns_formatted_string
    output = @observation.to_s
    assert_match(/Current Conditions/, output)
    assert_match(/Temperature/, output)
    assert_match(/Humidity/, output)
  end

  def test_handles_nil_values
    empty_observation = NWS::Observation.new({ "properties" => {} })
    assert_nil empty_observation.temperature_f
    assert_nil empty_observation.wind_speed_mph
  end
end
