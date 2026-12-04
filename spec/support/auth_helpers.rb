module AuthHelpers
  def sign_in(user)
    post session_path, params: { email_address: user.email_address, password: user.password }
  end
end

RSpec.configure do |config|
  config.include AuthHelpers, type: :request
end
