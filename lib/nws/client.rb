# frozen_string_literal: true

require "net/http"
require "json"
require "uri"

module NWS
  # HTTP client for making requests to the NWS API
  class Client
    # Base URL for the NWS API
    BASE_URL = "https://api.weather.gov"

    # @return [String] User-Agent string sent with requests
    attr_reader :user_agent

    # Initialize a new NWS API client
    #
    # @param user_agent [String, nil] Custom User-Agent string. If nil, uses default.
    def initialize(user_agent: nil)
      @user_agent = user_agent || default_user_agent
    end

    # Make a GET request to the NWS API
    #
    # @param path [String] API path (e.g., "/points/38.8977,-77.0365")
    # @param params [Hash] Query parameters
    # @return [Hash] Parsed JSON response
    # @raise [NotFoundError] if resource is not found (404)
    # @raise [RateLimitError] if rate limit exceeded (429)
    # @raise [ServerError] if server error (5xx)
    # @raise [APIError] for other API errors
    def get(path, params: {})
      uri = build_uri(path, params)
      request = Net::HTTP::Get.new(uri)
      request["User-Agent"] = user_agent
      request["Accept"] = "application/geo+json"

      response = execute_request(uri, request)
      handle_response(response)
    end

    # Make a GET request to a full URL
    #
    # @param url [String] Full URL to request
    # @return [Hash] Parsed JSON response
    # @raise [NotFoundError] if resource is not found (404)
    # @raise [RateLimitError] if rate limit exceeded (429)
    # @raise [ServerError] if server error (5xx)
    # @raise [APIError] for other API errors
    def get_url(url)
      uri = URI.parse(url)
      request = Net::HTTP::Get.new(uri)
      request["User-Agent"] = user_agent
      request["Accept"] = "application/geo+json"

      response = execute_request(uri, request)
      handle_response(response)
    end

    private

    # Build a URI from path and params
    #
    # @param path [String] API path
    # @param params [Hash] Query parameters
    # @return [URI] Constructed URI
    def build_uri(path, params)
      uri = URI.parse("#{BASE_URL}#{path}")
      uri.query = URI.encode_www_form(params) unless params.empty?
      uri
    end

    # Execute an HTTP request
    #
    # @param uri [URI] Request URI
    # @param request [Net::HTTP::Request] Request object
    # @return [Net::HTTPResponse] Response object
    def execute_request(uri, request)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = (uri.scheme == "https")
      http.open_timeout = 10
      http.read_timeout = 30
      http.request(request)
    end

    # Handle API response, raising errors for non-success codes
    #
    # @param response [Net::HTTPResponse] Response object
    # @return [Hash] Parsed JSON response
    # @raise [NotFoundError, RateLimitError, ServerError, APIError] for error responses
    def handle_response(response)
      case response.code.to_i
      when 200..299
        JSON.parse(response.body)
      when 404
        raise NotFoundError.new("Resource not found", status_code: 404, response_body: response.body)
      when 429
        raise RateLimitError.new("Rate limit exceeded. Retry after a few seconds.", status_code: 429, response_body: response.body)
      when 500..599
        raise ServerError.new("Server error: #{response.code}", status_code: response.code.to_i, response_body: response.body)
      else
        raise APIError.new("API error: #{response.code}", status_code: response.code.to_i, response_body: response.body)
      end
    end

    # Generate default User-Agent string
    #
    # @return [String] Default User-Agent
    def default_user_agent
      "(nws-ruby-gem, #{NWS::VERSION})"
    end
  end
end
