# frozen_string_literal: true

module NWS
  # Represents a weather alert from the NWS
  class Alert
    # @return [String, nil] Alert identifier
    attr_reader :id

    # @return [String, nil] Description of affected areas
    attr_reader :area_desc

    # @return [Time, nil] When the alert was sent
    attr_reader :sent

    # @return [Time, nil] When the alert becomes effective
    attr_reader :effective

    # @return [Time, nil] When the alert conditions begin
    attr_reader :onset

    # @return [Time, nil] When the alert expires
    attr_reader :expires

    # @return [Time, nil] When the alert conditions end
    attr_reader :ends

    # @return [String, nil] Alert status (e.g., "Actual", "Test")
    attr_reader :status

    # @return [String, nil] Message type (e.g., "Alert", "Update", "Cancel")
    attr_reader :message_type

    # @return [String, nil] Severity level (e.g., "Extreme", "Severe", "Moderate", "Minor")
    attr_reader :severity

    # @return [String, nil] Certainty level (e.g., "Observed", "Likely", "Possible")
    attr_reader :certainty

    # @return [String, nil] Urgency level (e.g., "Immediate", "Expected", "Future")
    attr_reader :urgency

    # @return [String, nil] Event type (e.g., "Tornado Warning", "Winter Storm Watch")
    attr_reader :event

    # @return [String, nil] Name of the sending organization
    attr_reader :sender_name

    # @return [String, nil] Alert headline
    attr_reader :headline

    # @return [String, nil] Detailed description of the alert
    attr_reader :description

    # @return [String, nil] Instructions for the public
    attr_reader :instruction

    # @return [String, nil] Recommended response type
    attr_reader :response

    # @return [Array<String>] URLs of affected forecast zones
    attr_reader :affected_zones

    # @return [Hash] Raw API response data
    attr_reader :raw_data

    # Initialize an Alert from API response data
    #
    # @param data [Hash] Parsed JSON response from the alerts API
    def initialize(data)
      @raw_data = data
      parse_data(data)
    end

    # Fetch alerts from the NWS API
    #
    # @param state [String, nil] Two-letter state code to filter alerts
    # @param point [Array<Float>, nil] Latitude and longitude pair [lat, lon]
    # @param zone [String, nil] NWS zone identifier
    # @param active [Boolean] Whether to fetch only active alerts
    # @param client [Client] NWS API client instance
    # @return [Array<Alert>] Array of Alert objects
    def self.fetch(state: nil, point: nil, zone: nil, active: true, client: NWS.client)
      params = {}
      params[:status] = "actual" if active

      path = if state
               params[:area] = state.upcase
               "/alerts/active"
             elsif point
               params[:point] = "#{point[0]},#{point[1]}"
               "/alerts/active"
             elsif zone
               "/alerts/active/zone/#{zone}"
             else
               "/alerts/active"
             end

      data = client.get(path, params: params)
      features = data["features"] || []
      features.map { |f| new(f) }
    end

    # Fetch all available alert types
    #
    # @param client [Client] NWS API client instance
    # @return [Array<String>] Array of alert event type names
    def self.types(client: NWS.client)
      data = client.get("/alerts/types")
      data["eventTypes"] || []
    end

    # Check if the alert is currently active
    #
    # @return [Boolean] True if the alert has not yet expired
    def active?
      return false unless @expires
      Time.now < @expires
    end

    # Check if this is a severe alert
    #
    # @return [Boolean] True if severity is "Extreme" or "Severe"
    def severe?
      %w[Extreme Severe].include?(@severity)
    end

    # Check if this is a warning
    #
    # @return [Boolean] True if the event name contains "warning"
    def warning?
      !!@event&.downcase&.include?("warning")
    end

    # Check if this is a watch
    #
    # @return [Boolean] True if the event name contains "watch"
    def watch?
      !!@event&.downcase&.include?("watch")
    end

    # Check if this is an advisory
    #
    # @return [Boolean] True if the event name contains "advisory"
    def advisory?
      !!@event&.downcase&.include?("advisory")
    end

    # Get a formatted string representation of the alert
    #
    # @return [String] Multi-line formatted alert summary
    def to_s
      lines = []
      lines << "#{@event}"
      lines << "  Severity: #{@severity} | Urgency: #{@urgency} | Certainty: #{@certainty}"
      lines << "  Areas: #{@area_desc}"
      lines << "  Effective: #{@effective&.strftime('%Y-%m-%d %I:%M %p')}"
      lines << "  Expires: #{@expires&.strftime('%Y-%m-%d %I:%M %p')}"
      lines << ""
      lines << "  #{@headline}"
      lines.join("\n")
    end

    # Get a detailed formatted string representation of the alert
    #
    # @return [String] Multi-line detailed alert with description and instructions
    def detailed
      lines = []
      lines << "#{@event}"
      lines << "=" * @event.length
      lines << ""
      lines << "Severity: #{@severity}"
      lines << "Urgency: #{@urgency}"
      lines << "Certainty: #{@certainty}"
      lines << ""
      lines << "Areas Affected:"
      lines << "  #{@area_desc}"
      lines << ""
      lines << "Timing:"
      lines << "  Effective: #{@effective&.strftime('%Y-%m-%d %I:%M %p')}"
      lines << "  Expires: #{@expires&.strftime('%Y-%m-%d %I:%M %p')}"
      lines << ""
      lines << "Headline:"
      lines << "  #{@headline}"
      lines << ""
      lines << "Description:"
      wrap_text(@description, 80).each { |line| lines << "  #{line}" }
      if @instruction
        lines << ""
        lines << "Instructions:"
        wrap_text(@instruction, 80).each { |line| lines << "  #{line}" }
      end
      lines.join("\n")
    end

    private

    # Parse API response data into instance variables
    #
    # @param data [Hash] Parsed JSON response
    # @return [void]
    def parse_data(data)
      props = data["properties"] || {}

      @id = props["id"]
      @area_desc = props["areaDesc"]
      @sent = parse_time(props["sent"])
      @effective = parse_time(props["effective"])
      @onset = parse_time(props["onset"])
      @expires = parse_time(props["expires"])
      @ends = parse_time(props["ends"])
      @status = props["status"]
      @message_type = props["messageType"]
      @severity = props["severity"]
      @certainty = props["certainty"]
      @urgency = props["urgency"]
      @event = props["event"]
      @sender_name = props["senderName"]
      @headline = props["headline"]
      @description = props["description"]
      @instruction = props["instruction"]
      @response = props["response"]
      @affected_zones = props["affectedZones"] || []
    end

    # Parse an ISO8601 time string
    #
    # @param str [String, nil] Time string
    # @return [Time, nil] Parsed time or nil
    def parse_time(str)
      return nil unless str
      Time.parse(str)
    rescue ArgumentError
      nil
    end

    # Wrap text to a specified width
    #
    # @param text [String, nil] Text to wrap
    # @param width [Integer] Maximum line width
    # @return [Array<String>] Array of wrapped lines
    def wrap_text(text, width)
      return [] unless text
      text.split("\n").flat_map do |paragraph|
        if paragraph.strip.empty?
          [""]
        else
          words = paragraph.split
          lines = []
          current_line = ""

          words.each do |word|
            if current_line.empty?
              current_line = word
            elsif (current_line.length + word.length + 1) <= width
              current_line += " #{word}"
            else
              lines << current_line
              current_line = word
            end
          end
          lines << current_line unless current_line.empty?
          lines
        end
      end
    end
  end
end
