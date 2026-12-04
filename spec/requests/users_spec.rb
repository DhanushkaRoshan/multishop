require "rails_helper"

RSpec.describe "Team management" do
  let(:shop) { create(:shop) }
  let(:admin) { create(:user, :admin, shop: shop) }
  let(:new_member) { { user: { name: "Sam", email_address: "sam@example.com", role: "manager", password: "password123", password_confirmation: "password123" } } }

  context "as an admin" do
    before { sign_in(admin) }

    it "adds a team member" do
      post users_path, params: new_member

      expect(response).to redirect_to(users_path)
      expect(shop.users.find_by!(email_address: "sam@example.com")).to be_manager
    end

    it "updates a member without changing their password" do
      member = create(:user, shop: shop)

      patch user_path(member), params: { user: { role: "manager", password: "" } }

      expect(member.reload).to be_manager
      expect(member.authenticate("password123")).to be_truthy
    end

    it "cannot remove themselves" do
      expect { delete user_path(admin) }.not_to change(User, :count)
      expect(response).to redirect_to(root_path)
    end

    it "cannot demote the only admin" do
      patch user_path(admin), params: { user: { role: "staff" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(admin.reload).to be_admin
    end

    it "cannot edit users of another shop" do
      get edit_user_path(create(:user))

      expect(response).to have_http_status(:not_found)
    end

    it "renames the shop" do
      patch shop_path, params: { shop: { name: "Renamed" } }

      expect(shop.reload.name).to eq("Renamed")
    end
  end

  context "as a manager" do
    before { sign_in(create(:user, :manager, shop: shop)) }

    it "cannot see the team page" do
      get users_path

      expect(response).to redirect_to(root_path)
    end

    it "cannot add members or change shop settings" do
      expect { post users_path, params: new_member }.not_to change(User, :count)

      patch shop_path, params: { shop: { name: "Hacked" } }
      expect(shop.reload.name).not_to eq("Hacked")
    end
  end

  it "lets any user edit their own profile" do
    staff = create(:user, shop: shop)
    sign_in(staff)

    patch profile_path, params: { user: { name: "New Name", password: "" } }

    expect(staff.reload.name).to eq("New Name")
  end
end
