require_relative "test_helper"

class AlertTest < NWSTestCase
  def setup
    @alerts_data = json_fixture("alerts.json")
    @alert = NWS::Alert.new(@alerts_data["features"].first)
    @client = NWS::Client.new
  end

  def test_parses_event
    assert_equal "Winter Weather Advisory", @alert.event
  end

  def test_parses_severity
    assert_equal "Moderate", @alert.severity
  end

  def test_parses_urgency
    assert_equal "Expected", @alert.urgency
  end

  def test_parses_certainty
    assert_equal "Likely", @alert.certainty
  end

  def test_parses_area_desc
    assert_equal "Washington, DC; Arlington, VA", @alert.area_desc
  end

  def test_parses_headline
    assert_match(/Winter Weather Advisory/, @alert.headline)
  end

  def test_parses_description
    assert_match(/Snow expected/, @alert.description)
  end

  def test_parses_instruction
    assert_match(/Slow down/, @alert.instruction)
  end

  def test_parses_effective_time
    assert_instance_of Time, @alert.effective
  end

  def test_parses_expires_time
    assert_instance_of Time, @alert.expires
  end

  def test_warning_returns_true_for_warnings
    refute @alert.warning?
  end

  def test_watch_returns_false_for_non_watches
    refute @alert.watch?
  end

  def test_advisory_returns_true_for_advisories
    assert @alert.advisory?
  end

  def test_severe_returns_false_for_moderate
    refute @alert.severe?
  end

  def test_to_s_returns_formatted_string
    output = @alert.to_s
    assert_match(/Winter Weather Advisory/, output)
    assert_match(/Moderate/, output)
  end

  def test_detailed_returns_detailed_output
    output = @alert.detailed
    assert_match(/Winter Weather Advisory/, output)
    assert_match(/Snow expected/, output)
    assert_match(/Slow down/, output)
  end

  def test_fetch_by_state
    stub_request(:get, "https://api.weather.gov/alerts/active")
      .with(query: { status: "actual", area: "DC" })
      .to_return(status: 200, body: @alerts_data.to_json, headers: { "Content-Type" => "application/json" })

    alerts = NWS::Alert.fetch(state: "dc", client: @client)
    assert_equal 1, alerts.length
    assert_instance_of NWS::Alert, alerts.first
  end

  def test_fetch_by_point
    stub_request(:get, "https://api.weather.gov/alerts/active")
      .with(query: { status: "actual", point: "38.8977,-77.0365" })
      .to_return(status: 200, body: @alerts_data.to_json, headers: { "Content-Type" => "application/json" })

    alerts = NWS::Alert.fetch(point: [38.8977, -77.0365], client: @client)
    assert_equal 1, alerts.length
  end
end
