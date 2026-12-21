module AuthHelpers
  def sign_in(user)
    post session_path, params: { email_address: user.email_address, password: user.password }
    user
  end
end

RSpec.configure do |config|
  config.include FactoryBot::Syntax::Methods
  config.include AuthHelpers, type: :request
end
