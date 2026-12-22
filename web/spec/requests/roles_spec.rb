require "rails_helper"

# Walks every route in the app, so a new page or action cannot skip its role check.
RSpec.describe "Role checks", type: :request do
  # mcp has no cookie login: a token on every request, tested in mcp_spec.
  public_controllers = %w[ sessions rails/health mcp ]
  routes = Rails.application.routes.routes.filter_map do |route|
    controller, action = route.defaults.values_at(:controller, :action)
    next if controller.nil? || public_controllers.include?(controller)
    next unless Rails.root.join("app/controllers/#{controller}_controller.rb").exist?

    [ route.verb, route.path.spec.to_s.delete_suffix("(.:format)"), "#{controller}##{action}" ]
  end

  let!(:charger) { create(:charger) }
  let!(:api_token) { ApiTokens::Issue.call(create(:user), name: "Someone else's").record }
  let!(:id_tag) { create(:id_tag) }
  let!(:charging_session) { create(:charging_session) }
  let!(:pending_action) { PendingAction.create!(charger: charger, requested_by: create(:user), reason: "stuck", payload: { "type" => "Soft" }, expires_at: 5.minutes.from_now) }
  let!(:alert) { Alerts::Open.call(kind: "offline", charger: charger) }

  def url_for_route(path, name)
    ids = { "sites" => charger.site_id, "chargers" => charger.id, "customers" => id_tag.customer_id, "id_tags" => id_tag.id, "alerts" => alert.id, "charging_sessions" => charging_session.id, "api_tokens" => api_token.id }
    path.sub(":alert_id", alert.id.to_s)
      .sub(":pending_action_id", pending_action.id.to_s)
      .sub(":charging_session_id", charging_session.id.to_s)
      .sub(":site_id", charger.site_id.to_s)
      .sub(":charger_id", charger.id.to_s)
      .sub(":customer_id", id_tag.customer_id.to_s)
      .sub(":id") { ids.fetch(name.split("#").first).to_s }
  end

  def snapshot
    [ Site, Tariff, Charger, Connector, Customer, IdTag, User, AuditLog, Alert, Command, ChargingSession, ApiToken, PendingAction ].map { |model| model.order(:id).map(&:attributes) }
  end

  it "finds routes to check" do
    expect(routes.size).to be > 15
  end

  routes.each do |verb, path, name|
    it "#{name}: an admin passes its policy" do
      sign_in create(:user, :admin)

      # A missing authorize call raises Pundit::AuthorizationNotPerformedError here.
      public_send(verb.downcase, url_for_route(path, name), params: {
        site: { name: "" }, charger: { identity: "" }, customer: { name: "" }, id_tag: { code: "", status: "active" }, api_token: { name: "" }
      })

      expect(response.status).to be < 500
    end

    it "#{name}: visitors are sent to sign in" do
      public_send(verb.downcase, url_for_route(path, name))

      expect(response).to redirect_to(new_session_path)
    end

    # Marking your own notifications as read is open to everyone; alerts_spec covers it.
    # So is making a token for yourself; mcp_spec shows it acts with your own role.
    next if verb == "GET" || name == "alert_reads#create" || name == "api_tokens#create"

    it "#{name}: a viewer cannot change anything" do
      sign_in create(:user)
      before = snapshot

      public_send(verb.downcase, url_for_route(path, name), params: {
        site: { name: "Changed", address: "Changed" }, charger: { identity: "NEW-1", max_power_kw: 10 },
        customer: { name: "Changed" }, id_tag: { code: "NEW", status: "blocked" }
      })

      expect(response).to have_http_status(:see_other)
      expect(snapshot).to eq(before)
    end
  end

  it "keeps the audit log from viewers" do
    sign_in create(:user)

    get audit_logs_path

    expect(response).to be_redirect
  end
end
