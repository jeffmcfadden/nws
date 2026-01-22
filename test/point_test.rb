require_relative "test_helper"

class PointTest < NWSTestCase
  def setup
    @client = NWS::Client.new
    @point_data = json_fixture("point.json")
    @stations_data = json_fixture("stations.json")
    @forecast_data = json_fixture("forecast.json")
    @hourly_data = json_fixture("hourly_forecast.json")
    @observation_data = json_fixture("observation.json")
  end

  def test_fetch_returns_point
    stub_request(:get, "https://api.weather.gov/points/38.8977,-77.0365")
      .to_return(status: 200, body: @point_data.to_json, headers: { "Content-Type" => "application/json" })

    point = NWS::Point.fetch(38.8977, -77.0365, client: @client)
    assert_equal "LWX", point.grid_id
  end

  def test_fetch_rounds_coordinates
    stub_request(:get, "https://api.weather.gov/points/38.8977,-77.0365")
      .to_return(status: 200, body: @point_data.to_json, headers: { "Content-Type" => "application/json" })

    NWS::Point.fetch(38.89769999, -77.03649999, client: @client)
    assert_requested :get, "https://api.weather.gov/points/38.8977,-77.0365"
  end

  def test_fetch_raises_error_for_invalid_latitude
    assert_raises(NWS::InvalidCoordinatesError) do
      NWS::Point.fetch(91, -77, client: @client)
    end
  end

  def test_fetch_raises_error_for_invalid_longitude
    assert_raises(NWS::InvalidCoordinatesError) do
      NWS::Point.fetch(38, -181, client: @client)
    end
  end

  def test_fetch_raises_error_for_coordinates_outside_us
    assert_raises(NWS::InvalidCoordinatesError) do
      NWS::Point.fetch(51.5074, -0.1278, client: @client)
    end
  end

  def test_parses_grid_information
    point = NWS::Point.new(@point_data, client: @client)
    assert_equal "LWX", point.grid_id
    assert_equal 97, point.grid_x
    assert_equal 71, point.grid_y
  end

  def test_parses_location_information
    point = NWS::Point.new(@point_data, client: @client)
    assert_equal "Washington", point.city
    assert_equal "DC", point.state
    assert_equal "America/New_York", point.time_zone
  end

  def test_parses_forecast_urls
    point = NWS::Point.new(@point_data, client: @client)
    assert_match(/forecast$/, point.forecast_url)
    assert_match(/hourly$/, point.forecast_hourly_url)
  end

  def test_location_string
    point = NWS::Point.new(@point_data, client: @client)
    assert_equal "Washington, DC", point.location_string
  end

  def test_forecast_returns_forecast_object
    point = NWS::Point.new(@point_data, client: @client)

    stub_request(:get, @point_data["properties"]["forecast"])
      .to_return(status: 200, body: @forecast_data.to_json, headers: { "Content-Type" => "application/json" })

    forecast = point.forecast
    assert_instance_of NWS::Forecast, forecast
    assert_equal 2, forecast.periods.length
  end

  def test_hourly_forecast_returns_hourly_forecast_object
    point = NWS::Point.new(@point_data, client: @client)

    stub_request(:get, @point_data["properties"]["forecastHourly"])
      .to_return(status: 200, body: @hourly_data.to_json, headers: { "Content-Type" => "application/json" })

    forecast = point.hourly_forecast
    assert_instance_of NWS::HourlyForecast, forecast
  end

  def test_observation_stations_returns_array_of_stations
    point = NWS::Point.new(@point_data, client: @client)

    stub_request(:get, @point_data["properties"]["observationStations"])
      .to_return(status: 200, body: @stations_data.to_json, headers: { "Content-Type" => "application/json" })

    stations = point.observation_stations
    assert_equal 2, stations.length
    assert_instance_of NWS::Station, stations.first
  end

  def test_current_conditions_returns_observation
    point = NWS::Point.new(@point_data, client: @client)

    stub_request(:get, @point_data["properties"]["observationStations"])
      .to_return(status: 200, body: @stations_data.to_json, headers: { "Content-Type" => "application/json" })
    stub_request(:get, "https://api.weather.gov/stations/KDCA/observations/latest")
      .to_return(status: 200, body: @observation_data.to_json, headers: { "Content-Type" => "application/json" })

    conditions = point.current_conditions
    assert_instance_of NWS::Observation, conditions
    assert_in_delta 50.0, conditions.temperature_f, 0.1
  end
end
