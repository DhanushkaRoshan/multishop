require "rails_helper"

RSpec.describe "Authentication" do
  let(:user) { create(:user) }

  it "redirects signed out visitors to the sign in page" do
    get products_path

    expect(response).to redirect_to(new_session_path)
  end

  it "signs in and returns to the page that was requested" do
    get orders_path
    sign_in(user)

    expect(response).to redirect_to(orders_url)
  end

  it "rejects a wrong password" do
    post session_path, params: { email_address: user.email_address, password: "wrong-password" }

    expect(response).to redirect_to(new_session_path)
    expect(flash[:alert]).to eq("Try another email address or password.")
  end

  it "signs out" do
    sign_in(user)
    delete session_path

    get root_path
    expect(response).to redirect_to(new_session_path)
  end

  describe "registration" do
    let(:params) do
      { shop: { name: "Corner Store" }, user: { name: "Ava", email_address: "ava@example.com", password: "password123", password_confirmation: "password123" } }
    end

    it "creates a shop with its first user as admin and signs them in" do
      post registration_path, params: params

      expect(response).to redirect_to(root_path)
      user = User.find_by!(email_address: "ava@example.com")
      expect(user).to be_admin
      expect(user.shop.name).to eq("Corner Store")

      get root_path
      expect(response.body).to include("Corner Store")
    end

    it "shows errors and creates nothing when the input is invalid" do
      params[:user][:password_confirmation] = "different"

      expect { post registration_path, params: params }.not_to change(Shop, :count)
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Password confirmation doesn&#39;t match")
    end
  end
end
