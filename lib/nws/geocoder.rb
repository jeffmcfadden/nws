require "net/http"
require "json"
require "uri"
require "fileutils"

module NWS
  class Geocoder
    NOMINATIM_URL = "https://nominatim.openstreetmap.org/search"
    MIN_REQUEST_INTERVAL = 1.0 # seconds between requests (Nominatim policy)
    CACHE_TTL = 86400 * 7 # 7 days in seconds
    ATTRIBUTION = "Geocoding data © OpenStreetMap contributors (ODbL)".freeze

    @last_request_time = nil
    @cache = {}

    class << self
      attr_accessor :last_request_time, :cache

      def rate_limit!
        if last_request_time
          elapsed = Time.now - last_request_time
          if elapsed < MIN_REQUEST_INTERVAL
            sleep(MIN_REQUEST_INTERVAL - elapsed)
          end
        end
        self.last_request_time = Time.now
      end

      def cache_dir
        @cache_dir ||= File.join(Dir.home, ".cache", "nws")
      end

      def cache_dir=(dir)
        @cache_dir = dir
      end

      def ensure_cache_dir
        FileUtils.mkdir_p(cache_dir) unless File.directory?(cache_dir)
      end

      def cache_path(query)
        safe_name = query.downcase.gsub(/[^a-z0-9]+/, "_")[0..50]
        File.join(cache_dir, "geocode_#{safe_name}.json")
      end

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

      def attribution
        ATTRIBUTION
      end
    end

    def initialize(user_agent: nil)
      @user_agent = user_agent || "(nws-ruby-gem, #{NWS::VERSION})"
    end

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

  class GeocodingResult
    attr_reader :latitude, :longitude, :display_name, :place_type, :from_cache

    ATTRIBUTION = Geocoder::ATTRIBUTION

    def initialize(latitude:, longitude:, display_name:, place_type:, from_cache: false)
      @latitude = latitude
      @longitude = longitude
      @display_name = display_name
      @place_type = place_type
      @from_cache = from_cache
    end

    def from_cache?
      @from_cache
    end

    def to_a
      [latitude, longitude]
    end

    def to_s
      "#{latitude}, #{longitude} (#{display_name})"
    end

    def attribution
      ATTRIBUTION
    end
  end
end
