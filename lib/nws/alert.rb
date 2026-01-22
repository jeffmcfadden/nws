module NWS
  class Alert
    attr_reader :id, :area_desc, :sent, :effective, :onset, :expires, :ends,
                :status, :message_type, :severity, :certainty, :urgency,
                :event, :sender_name, :headline, :description, :instruction,
                :response, :affected_zones, :raw_data

    def initialize(data)
      @raw_data = data
      parse_data(data)
    end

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

    def self.types(client: NWS.client)
      data = client.get("/alerts/types")
      data["eventTypes"] || []
    end

    def active?
      return false unless @expires
      Time.now < @expires
    end

    def severe?
      %w[Extreme Severe].include?(@severity)
    end

    def warning?
      @event&.downcase&.include?("warning")
    end

    def watch?
      @event&.downcase&.include?("watch")
    end

    def advisory?
      @event&.downcase&.include?("advisory")
    end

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

    def parse_time(str)
      return nil unless str
      Time.parse(str)
    rescue ArgumentError
      nil
    end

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
