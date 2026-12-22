# One thing the AI may do. The MCP server and Morbis both call these classes.
# Every call checks the role and the inputs, and is written to the audit log.
class BaseTool
  # Raised for anything the caller can be told about.
  class Refused < StandardError; end

  Input = Data.define(:name, :required, :help, :values)

  class_attribute :description, instance_writer: false
  class_attribute :roles, instance_writer: false, default: User::ROLES
  class_attribute :inputs, instance_writer: false, default: [].freeze

  def self.input(name, help, required: false, values: nil)
    self.inputs += [ Input.new(name: name.to_s, required: required, help: help, values: values) ]
  end

  def self.tool_name = name.delete_suffix("Tool").underscore

  def self.call(user:, inputs: {})
    new(user, inputs).call
  end

  def initialize(user, given)
    @user = user
    @given = given.to_h.to_h { |key, value| [ key.to_s, value.to_s.strip ] }.reject { |_, value| value.empty? }
  end

  def call
    result = run
    record(result)
    result
  end

  private

  attr_reader :user

  def run
    raise Refused, "Your role is not allowed to use #{self.class.tool_name}." unless roles.include?(user&.role)

    check_inputs
    perform
  rescue Refused => error
    { error: error.message }
  end

  def check_inputs
    unknown = @given.keys - inputs.map(&:name)
    raise Refused, "Unknown input: #{unknown.join(', ')}." if unknown.any?

    inputs.each do |input|
      value = @given[input.name]
      raise Refused, "#{input.name} is needed." if value.nil? && input.required
      next unless value && input.values

      match = input.values.find { |allowed| allowed.casecmp?(value) }
      raise Refused, "#{input.name} must be one of: #{input.values.join(', ')}." unless match

      @given[input.name] = match
    end
  end

  def [](name) = @given[name.to_s]

  def record(result)
    AuditLog.create!(user: user, source: "ai", action: "tool.used", details: {
      "name" => self.class.tool_name,
      "inputs" => @given.map { |key, value| "#{key}: #{value}" }.join(", ").truncate(500),
      "result" => result.to_json.truncate(1000)
    })
  end

  def find_charger(includes = [ :site, :connectors ])
    Charger.includes(includes).find_by(identity: self[:charger].upcase) or raise Refused, "Charger #{self[:charger]} was not found."
  end

  def find_site
    Site.where("lower(name) = ?", self[:site].downcase).first or raise Refused, "Site #{self[:site]} was not found."
  end

  def date(name)
    Date.iso8601(self[name])
  rescue ArgumentError
    raise Refused, "#{name} must be a date such as 2026-12-22."
  end

  def time(name, default)
    return default unless self[name]

    Time.zone.iso8601(self[name])
  rescue ArgumentError
    raise Refused, "#{name} must be a time such as 2026-12-22T18:00."
  end

  def stamp(time) = time&.in_time_zone&.iso8601
  def kwh(wh) = (wh / 1000.0).round(2)
  def rupees(paise) = "₹#{Money.rupees(paise)}"
end
