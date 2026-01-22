module NWS
  class Error < StandardError; end

  class APIError < Error
    attr_reader :status_code, :response_body

    def initialize(message, status_code: nil, response_body: nil)
      @status_code = status_code
      @response_body = response_body
      super(message)
    end
  end

  class NotFoundError < APIError; end
  class RateLimitError < APIError; end
  class ServerError < APIError; end
  class InvalidCoordinatesError < Error; end
end
