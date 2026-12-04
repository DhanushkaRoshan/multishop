class Shop < ApplicationRecord
  has_many :users, dependent: :destroy
  has_many :products, dependent: :destroy
  has_many :orders, dependent: :destroy

  before_validation :set_slug, on: :create

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: true, format: { with: /\A[a-z0-9]+(-[a-z0-9]+)*\z/, message: "can only contain lowercase letters, numbers and dashes" }

  private

  def set_slug
    return if slug.present? || name.blank?

    self.slug = name.parameterize
    self.slug = "#{slug}-#{SecureRandom.hex(3)}" if Shop.exists?(slug: slug)
  end
end
