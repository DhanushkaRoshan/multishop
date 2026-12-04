require "rails_helper"

RSpec.describe User do
  it "normalizes the email address" do
    user = create(:user, email_address: "  Sam@Example.COM ")

    expect(user.email_address).to eq("sam@example.com")
  end

  it "requires a password of at least 8 characters" do
    expect(build(:user, password: "short")).not_to be_valid
  end

  it "does not allow the last admin to lose the admin role" do
    admin = create(:user, :admin)

    expect(admin.update(role: "staff")).to be(false)
    expect(admin.errors[:role]).to be_present
  end

  it "allows demoting an admin when another admin remains" do
    admin = create(:user, :admin)
    create(:user, :admin, shop: admin.shop)

    expect(admin.update(role: "manager")).to be(true)
  end
end
