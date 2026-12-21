require "rails_helper"

RSpec.describe "Pages", type: :request do
  it "shows the home page to signed-in staff" do
    sign_in create(:user)

    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("ChargeOps")
  end

  it "sends visitors to the login page" do
    get root_path

    expect(response).to redirect_to(new_session_path)
  end

  it "reports healthy" do
    get rails_health_check_path

    expect(response).to have_http_status(:ok)
  end
end
