require_relative "test_helper"

class ClientTest < NWSTestCase
  def setup
    @client = NWS::Client.new
  end

  def test_default_user_agent
    assert_match(/nws-ruby-gem/, @client.user_agent)
  end

  def test_custom_user_agent
    custom_client = NWS::Client.new(user_agent: "MyApp/1.0")
    assert_equal "MyApp/1.0", custom_client.user_agent
  end

  def test_get_makes_request
    stub_request(:get, "https://api.weather.gov/test")
      .to_return(status: 200, body: '{"data": "test"}', headers: { "Content-Type" => "application/json" })

    response = @client.get("/test")
    assert_equal({ "data" => "test" }, response)
  end

  def test_get_includes_user_agent_header
    stub_request(:get, "https://api.weather.gov/test")
      .with(headers: { "User-Agent" => /nws-ruby-gem/ })
      .to_return(status: 200, body: '{}', headers: { "Content-Type" => "application/json" })

    @client.get("/test")
    assert_requested :get, "https://api.weather.gov/test"
  end

  def test_get_raises_not_found_error_on_404
    stub_request(:get, "https://api.weather.gov/notfound")
      .to_return(status: 404, body: "Not found")

    assert_raises(NWS::NotFoundError) { @client.get("/notfound") }
  end

  def test_get_raises_rate_limit_error_on_429
    stub_request(:get, "https://api.weather.gov/limited")
      .to_return(status: 429, body: "Too many requests")

    assert_raises(NWS::RateLimitError) { @client.get("/limited") }
  end

  def test_get_raises_server_error_on_500
    stub_request(:get, "https://api.weather.gov/error")
      .to_return(status: 500, body: "Server error")

    assert_raises(NWS::ServerError) { @client.get("/error") }
  end

  def test_get_url_makes_request_to_full_url
    stub_request(:get, "https://api.weather.gov/full/path")
      .to_return(status: 200, body: '{"result": true}', headers: { "Content-Type" => "application/json" })

    response = @client.get_url("https://api.weather.gov/full/path")
    assert_equal({ "result" => true }, response)
  end
end
