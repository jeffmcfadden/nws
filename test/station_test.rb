require_relative "test_helper"

class StationTest < NWSTestCase
  def setup
    @client = NWS::Client.new
    @stations_data = json_fixture("stations.json")
    @station_data = @stations_data["features"].first
    @observation_data = json_fixture("observation.json")
  end

  def test_parses_station_identifier
    station = NWS::Station.new(@station_data, client: @client)
    assert_equal "KDCA", station.station_id
  end

  def test_parses_station_name
    station = NWS::Station.new(@station_data, client: @client)
    assert_equal "Washington, DC - Reagan National Airport", station.name
  end

  def test_parses_coordinates
    station = NWS::Station.new(@station_data, client: @client)
    assert_equal 38.8977, station.latitude
    assert_equal(-77.0365, station.longitude)
  end

  def test_parses_elevation
    station = NWS::Station.new(@station_data, client: @client)
    assert_equal 4.876, station.elevation
  end

  def test_parses_time_zone
    station = NWS::Station.new(@station_data, client: @client)
    assert_equal "America/New_York", station.time_zone
  end

  def test_fetch_returns_station
    stub_request(:get, "https://api.weather.gov/stations/KDCA")
      .to_return(status: 200, body: @station_data.to_json, headers: { "Content-Type" => "application/json" })

    station = NWS::Station.fetch("KDCA", client: @client)
    assert_equal "KDCA", station.station_id
  end

  def test_latest_observation_returns_observation
    station = NWS::Station.new(@station_data, client: @client)

    stub_request(:get, "https://api.weather.gov/stations/KDCA/observations/latest")
      .to_return(status: 200, body: @observation_data.to_json, headers: { "Content-Type" => "application/json" })

    observation = station.latest_observation
    assert_instance_of NWS::Observation, observation
    assert_equal "Partly Cloudy", observation.text_description
  end

  def test_observations_returns_array
    station = NWS::Station.new(@station_data, client: @client)
    observations_response = { "features" => [@observation_data, @observation_data] }

    stub_request(:get, "https://api.weather.gov/stations/KDCA/observations")
      .with(query: { limit: 10 })
      .to_return(status: 200, body: observations_response.to_json, headers: { "Content-Type" => "application/json" })

    observations = station.observations
    assert_equal 2, observations.length
    assert_instance_of NWS::Observation, observations.first
  end
end
