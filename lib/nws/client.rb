require "net/http"
require "json"
require "uri"

module NWS
  class Client
    BASE_URL = "https://api.weather.gov"

    attr_reader :user_agent

    def initialize(user_agent: nil)
      @user_agent = user_agent || default_user_agent
    end

    def get(path, params: {})
      uri = build_uri(path, params)
      request = Net::HTTP::Get.new(uri)
      request["User-Agent"] = user_agent
      request["Accept"] = "application/geo+json"

      response = execute_request(uri, request)
      handle_response(response)
    end

    def get_url(url)
      uri = URI.parse(url)
      request = Net::HTTP::Get.new(uri)
      request["User-Agent"] = user_agent
      request["Accept"] = "application/geo+json"

      response = execute_request(uri, request)
      handle_response(response)
    end

    private

    def build_uri(path, params)
      uri = URI.parse("#{BASE_URL}#{path}")
      uri.query = URI.encode_www_form(params) unless params.empty?
      uri
    end

    def execute_request(uri, request)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = (uri.scheme == "https")
      http.open_timeout = 10
      http.read_timeout = 30
      http.request(request)
    end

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

    def default_user_agent
      "(nws-ruby-gem, #{NWS::VERSION})"
    end
  end
end
