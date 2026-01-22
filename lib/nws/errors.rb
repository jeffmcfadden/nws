# frozen_string_literal: true

module NWS
  # Base error class for all NWS errors
  class Error < StandardError; end

  # Error raised when the NWS API returns an error response
  class APIError < Error
    # @return [Integer, nil] HTTP status code from the API response
    attr_reader :status_code

    # @return [String, nil] Raw response body from the API
    attr_reader :response_body

    # @param message [String] Error message
    # @param status_code [Integer, nil] HTTP status code
    # @param response_body [String, nil] Raw response body
    def initialize(message, status_code: nil, response_body: nil)
      @status_code = status_code
      @response_body = response_body
      super(message)
    end
  end

  # Error raised when a requested resource is not found (404)
  class NotFoundError < APIError; end

  # Error raised when rate limit is exceeded (429)
  class RateLimitError < APIError; end

  # Error raised when the server returns a 5xx error
  class ServerError < APIError; end

  # Error raised when invalid coordinates are provided
  class InvalidCoordinatesError < Error; end
end
