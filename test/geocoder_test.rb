require_relative "test_helper"
require "tmpdir"

class GeocoderTest < NWSTestCase
  def setup
    @geocoder = NWS::Geocoder.new
    @geocode_response = load_fixture("geocode.json")
    # Use a temp directory for cache during tests
    @original_cache_dir = NWS::Geocoder.cache_dir
    @test_cache_dir = Dir.mktmpdir("nws_test_cache")
    NWS::Geocoder.cache_dir = @test_cache_dir
    # Reset rate limiter
    NWS::Geocoder.last_request_time = nil
  end

  def teardown
    # Restore original cache dir
    NWS::Geocoder.cache_dir = @original_cache_dir
    # Clean up test cache
    FileUtils.rm_rf(@test_cache_dir) if @test_cache_dir && File.directory?(@test_cache_dir)
  end

  def test_geocode_returns_result
    stub_request(:get, /nominatim\.openstreetmap\.org\/search/)
      .with(query: hash_including(q: "Washington, DC"))
      .to_return(status: 200, body: @geocode_response, headers: { "Content-Type" => "application/json" })

    result = @geocoder.geocode("Washington, DC")

    assert_instance_of NWS::GeocodingResult, result
    assert_in_delta 38.8950, result.latitude, 0.001
    assert_in_delta(-77.0365, result.longitude, 0.001)
  end

  def test_geocode_includes_display_name
    stub_request(:get, /nominatim\.openstreetmap\.org\/search/)
      .to_return(status: 200, body: @geocode_response, headers: { "Content-Type" => "application/json" })

    result = @geocoder.geocode("Washington, DC")

    assert_match(/Washington/, result.display_name)
  end

  def test_geocode_raises_not_found_for_empty_results
    stub_request(:get, /nominatim\.openstreetmap\.org\/search/)
      .to_return(status: 200, body: "[]", headers: { "Content-Type" => "application/json" })

    assert_raises(NWS::NotFoundError) do
      @geocoder.geocode("xyznonexistentplace123")
    end
  end

  def test_geocode_raises_api_error_on_failure
    stub_request(:get, /nominatim\.openstreetmap\.org\/search/)
      .to_return(status: 500, body: "Server error")

    assert_raises(NWS::APIError) do
      @geocoder.geocode("Washington, DC")
    end
  end

  def test_geocode_rounds_coordinates
    stub_request(:get, /nominatim\.openstreetmap\.org\/search/)
      .to_return(status: 200, body: @geocode_response, headers: { "Content-Type" => "application/json" })

    result = @geocoder.geocode("Washington, DC")

    # Should be rounded to 4 decimal places
    assert_equal 38.895, result.latitude
    assert_equal(-77.0365, result.longitude)
  end

  def test_geocode_caches_results
    WebMock.reset!
    stub = stub_request(:get, "https://nominatim.openstreetmap.org/search")
      .with(query: { format: "json", q: "Cache Test City", limit: "1" })
      .to_return(status: 200, body: @geocode_response, headers: { "Content-Type" => "application/json" })

    # First call hits API
    result1 = @geocoder.geocode("Cache Test City")
    refute result1.from_cache?

    # Second call should use cache
    result2 = @geocoder.geocode("Cache Test City")
    assert result2.from_cache?

    # API should only be called once
    assert_requested stub, times: 1
  end

  def test_geocode_result_from_cache_has_same_data
    stub_request(:get, /nominatim\.openstreetmap\.org\/search/)
      .to_return(status: 200, body: @geocode_response, headers: { "Content-Type" => "application/json" })

    result1 = @geocoder.geocode("Washington, DC")
    result2 = @geocoder.geocode("Washington, DC")

    assert_equal result1.latitude, result2.latitude
    assert_equal result1.longitude, result2.longitude
    assert_equal result1.display_name, result2.display_name
  end

  def test_attribution_constant
    assert_match(/OpenStreetMap/, NWS::Geocoder.attribution)
    assert_match(/ODbL/, NWS::Geocoder.attribution)
  end
end

class GeocodingResultTest < NWSTestCase
  def setup
    @result = NWS::GeocodingResult.new(
      latitude: 38.8950,
      longitude: -77.0365,
      display_name: "Washington, District of Columbia, United States",
      place_type: "administrative"
    )
  end

  def test_to_a_returns_coordinates
    coords = @result.to_a
    assert_equal [38.8950, -77.0365], coords
  end

  def test_to_s_includes_coordinates_and_name
    str = @result.to_s
    assert_match(/38.895/, str)
    assert_match(/-77.0365/, str)
    assert_match(/Washington/, str)
  end

  def test_from_cache_defaults_to_false
    refute @result.from_cache?
  end

  def test_from_cache_can_be_true
    cached_result = NWS::GeocodingResult.new(
      latitude: 38.8950,
      longitude: -77.0365,
      display_name: "Washington, District of Columbia, United States",
      place_type: "administrative",
      from_cache: true
    )
    assert cached_result.from_cache?
  end

  def test_attribution_matches_geocoder
    assert_equal NWS::Geocoder::ATTRIBUTION, @result.attribution
  end
end
