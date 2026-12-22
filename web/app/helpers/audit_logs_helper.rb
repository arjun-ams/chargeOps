# Turns stored audit rows into sentences people can read.
module AuditLogsHelper
  ACTIONS = {
    "site.created" => "Added site", "site.updated" => "Changed site",
    "charger.created" => "Added charger", "charger.updated" => "Changed charger",
    "charger.password_reset" => "Made a new password for charger", "connector.created" => "Added connector",
    "customer.created" => "Added customer", "customer.updated" => "Changed customer",
    "id_tag.created" => "Added card", "id_tag.blocked" => "Blocked card", "id_tag.unblocked" => "Unblocked card",
    "alert.acknowledged" => "Acknowledged the alert:",
    "command.sent" => "Sent the command:",
    "session.reviewed" => "Checked session",
    "tool.used" => "AI used",
    "action.approved" => "Approved the AI's restart request", "action.declined" => "Declined the AI's restart request",
    "action.expired" => "Nobody answered the AI's restart request",
    "briefing.written" => "Wrote the morning briefing for",
    "api_token.created" => "Made an AI access token:", "api_token.revoked" => "Revoked the AI access token:"
  }.freeze

  FIELDS = {
    "rate_paise_per_kwh" => "Price per kWh", "session_fee_paise" => "Session fee",
    "max_power_w" => "Maximum power", "identity" => "Charger ID", "number" => "Connector number"
  }.freeze

  INTERNAL = %w[ id site_id customer_id charger_id ].freeze

  def audit_title(log)
    "#{ACTIONS.fetch(log.action) { log.action.humanize }} #{log.details["name"] || "##{log.subject_id}"}"
  end

  def audit_changes(log)
    return [ log.details["inputs"].presence, "Answer: #{log.details["result"].to_s.truncate(200)}" ].compact if log.action == "tool.used"

    log.details.values.grep(Hash).flat_map do |changes|
      changes.except(*INTERNAL).map do |field, (before, after)|
        values = [ before, after ].map { |value| audit_value(field, value) }
        values.shift if before.nil?
        "#{FIELDS.fetch(field) { field.humanize }}: #{values.join(" → ")}"
      end
    end
  end

  private

  def audit_value(field, value)
    return "none" if value.nil? || value == ""
    return rupees(value) if field.end_with?("_paise") || field == "rate_paise_per_kwh"
    return "#{number_with_precision(value / 1000.0, precision: 1, strip_insignificant_zeros: true)} kW" if field == "max_power_w"

    value.to_s
  end
end
