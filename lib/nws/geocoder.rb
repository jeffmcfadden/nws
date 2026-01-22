# frozen_string_literal: true

require "net/http"
require "json"
require "uri"
require "fileutils"

module NWS
  # Geocoder for converting location names to coordinates using OpenStreetMap Nominatim
  #
  # Implements rate limiting (1 request/second) and caching (7-day TTL) to comply
  # with Nominatim usage policy.
  #
  # @example
  #   geocoder = NWS::Geocoder.new
  #   result = geocoder.geocode("Denver, CO")
  #   puts result.latitude  # => 39.7392
  #   puts result.longitude # => -104.9903
  class Geocoder
    # @return [String] Nominatim API endpoint URL
    NOMINATIM_URL = "https://nominatim.openstreetmap.org/search"

    # @return [Float] Minimum seconds between API requests
    MIN_REQUEST_INTERVAL = 1.0

    # @return [Integer] Cache time-to-live in seconds (7 days)
    CACHE_TTL = 86400 * 7

    # @return [String] Attribution text required by ODbL license
    ATTRIBUTION = "Geocoding data © OpenStreetMap contributors (ODbL)".freeze

    @last_request_time = nil
    @cache = {}

    class << self
      # @return [Time, nil] Timestamp of the last API request
      attr_accessor :last_request_time

      # @return [Hash] In-memory cache storage
      attr_accessor :cache

      # Enforce rate limiting by sleeping if necessary
      #
      # Ensures at least MIN_REQUEST_INTERVAL seconds between API requests
      # to comply with Nominatim usage policy.
      #
      # @return [void]
      def rate_limit!
        if last_request_time
          elapsed = Time.now - last_request_time
          if elapsed < MIN_REQUEST_INTERVAL
            sleep(MIN_REQUEST_INTERVAL - elapsed)
          end
        end
        self.last_request_time = Time.now
      end

      # Get the cache directory path
      #
      # @return [String] Path to the cache directory (~/.cache/nws by default)
      def cache_dir
        @cache_dir ||= File.join(Dir.home, ".cache", "nws")
      end

      # Set the cache directory path
      #
      # @param dir [String] New cache directory path
      # @return [String] The new cache directory path
      def cache_dir=(dir)
        @cache_dir = dir
      end

      # Ensure the cache directory exists
      #
      # @return [void]
      def ensure_cache_dir
        FileUtils.mkdir_p(cache_dir) unless File.directory?(cache_dir)
      end

      # Generate the cache file path for a query
      #
      # @param query [String] The geocoding query
      # @return [String] Path to the cache file for this query
      def cache_path(query)
        safe_name = query.downcase.gsub(/[^a-z0-9]+/, "_")[0..50]
        File.join(cache_dir, "geocode_#{safe_name}.json")
      end

      # Read a cached geocoding result
      #
      # @param query [String] The geocoding query
      # @return [Hash, nil] Cached result data or nil if not found or expired
      def read_cache(query)
        path = cache_path(query)
        return nil unless File.exist?(path)

        data = JSON.parse(File.read(path))
        cached_at = Time.parse(data["cached_at"])

        if Time.now - cached_at > CACHE_TTL
          File.delete(path) rescue nil
          return nil
        end

        data["result"]
      rescue JSON::ParserError, ArgumentError
        File.delete(path) rescue nil
        nil
      end

      # Write a geocoding result to the cache
      #
      # @param query [String] The geocoding query
      # @param result [GeocodingResult] The result to cache
      # @return [void]
      def write_cache(query, result)
        ensure_cache_dir
        path = cache_path(query)
        data = {
          "cached_at" => Time.now.iso8601,
          "query" => query,
          "result" => {
            "latitude" => result.latitude,
            "longitude" => result.longitude,
            "display_name" => result.display_name,
            "place_type" => result.place_type
          }
        }
        File.write(path, JSON.pretty_generate(data))
      rescue StandardError
        # Ignore cache write failures
      end

      # Get the required attribution text
      #
      # @return [String] Attribution text for OpenStreetMap/ODbL
      def attribution
        ATTRIBUTION
      end
    end

    # Initialize a new Geocoder instance
    #
    # @param user_agent [String, nil] User-Agent header for API requests
    def initialize(user_agent: nil)
      @user_agent = user_agent || "(nws-ruby-gem, #{NWS::VERSION})"
    end

    # Geocode a location query to coordinates
    #
    # @param query [String] Location name or address to geocode
    # @return [GeocodingResult] Result containing coordinates and metadata
    # @raise [APIError] if the API request fails
    # @raise [NotFoundError] if no results are found for the query
    def geocode(query)
      # Check cache first
      if (cached = self.class.read_cache(query))
        return GeocodingResult.new(
          latitude: cached["latitude"],
          longitude: cached["longitude"],
          display_name: cached["display_name"],
          place_type: cached["place_type"],
          from_cache: true
        )
      end

      # Rate limit before making request
      self.class.rate_limit!

      uri = URI.parse(NOMINATIM_URL)
      uri.query = URI.encode_www_form(format: "json", q: query, limit: 1)

      request = Net::HTTP::Get.new(uri)
      request["User-Agent"] = @user_agent
      request["Accept"] = "application/json"

      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true
      http.open_timeout = 10
      http.read_timeout = 30

      response = http.request(request)

      unless response.code.to_i == 200
        raise APIError.new("Geocoding failed: #{response.code}", status_code: response.code.to_i)
      end

      results = JSON.parse(response.body)

      if results.empty?
        raise NotFoundError.new("Location not found: #{query}")
      end

      result_data = results.first
      lat = result_data["lat"].to_f.round(4)
      lon = result_data["lon"].to_f.round(4)

      result = GeocodingResult.new(
        latitude: lat,
        longitude: lon,
        display_name: result_data["display_name"],
        place_type: result_data["type"],
        from_cache: false
      )

      # Cache the result
      self.class.write_cache(query, result)

      result
    end
  end

  # Represents a geocoding result with coordinates and metadata
  class GeocodingResult
    # @return [Float] Latitude of the location
    attr_reader :latitude

    # @return [Float] Longitude of the location
    attr_reader :longitude

    # @return [String] Full display name of the location
    attr_reader :display_name

    # @return [String] Type of place (e.g., "city", "administrative")
    attr_reader :place_type

    # @return [Boolean] Whether this result was retrieved from cache
    attr_reader :from_cache

    # @return [String] Attribution text required by ODbL license
    ATTRIBUTION = Geocoder::ATTRIBUTION

    # Initialize a new GeocodingResult
    #
    # @param latitude [Float] Latitude of the location
    # @param longitude [Float] Longitude of the location
    # @param display_name [String] Full display name of the location
    # @param place_type [String] Type of place
    # @param from_cache [Boolean] Whether this result was retrieved from cache
    def initialize(latitude:, longitude:, display_name:, place_type:, from_cache: false)
      @latitude = latitude
      @longitude = longitude
      @display_name = display_name
      @place_type = place_type
      @from_cache = from_cache
    end

    # Check if this result was retrieved from cache
    #
    # @return [Boolean] True if from cache
    def from_cache?
      @from_cache
    end

    # Convert to array of [latitude, longitude]
    #
    # @return [Array<Float>] Coordinate pair as [latitude, longitude]
    def to_a
      [latitude, longitude]
    end

    # Get a formatted string representation
    #
    # @return [String] Coordinates and display name
    def to_s
      "#{latitude}, #{longitude} (#{display_name})"
    end

    # Get the required attribution text
    #
    # @return [String] Attribution text for OpenStreetMap/ODbL
    def attribution
      ATTRIBUTION
    end
  end
end
