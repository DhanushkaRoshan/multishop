class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  belongs_to :shop

  enum :role, { admin: "admin", manager: "manager", staff: "staff" }, validate: true

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :name, presence: true
  validates :email_address, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, allow_nil: true
  validate :shop_keeps_an_admin, on: :update

  def can_manage_catalog?
    admin? || manager?
  end

  private

  def shop_keeps_an_admin
    return unless role_changed?(from: "admin")

    errors.add(:role, "can't be changed, the shop needs at least one admin") unless shop.users.admin.where.not(id: id).exists?
  end
end
