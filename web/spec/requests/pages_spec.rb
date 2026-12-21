require "rails_helper"

RSpec.describe "Pages", type: :request do
  it "shows the home page" do
    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("ChargeOps")
  end

  it "reports healthy" do
    get rails_health_check_path

    expect(response).to have_http_status(:ok)
  end
end
