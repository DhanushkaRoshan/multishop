class Product < ApplicationRecord
  IMAGE_TYPES = %w[image/png image/jpeg image/webp image/gif].freeze

  belongs_to :shop
  has_many :order_items, dependent: :restrict_with_error
  has_one_attached :image

  attribute :remove_image, :boolean, default: false
  after_save :purge_image, if: :remove_image

  scope :in_stock, -> { where("stock > 0") }

  validates :title, :sku, presence: true
  validates :sku, uniqueness: { scope: :shop_id }
  validates :price_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :stock, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate :image_is_valid

  def price
    format("%.2f", price_cents / 100.0) if price_cents
  end

  # Forms send the price in dollars, we keep it in cents.
  def price=(value)
    amount = BigDecimal(value.to_s, exception: false)
    self.price_cents = amount && (amount * 100).round
  end

  private

  def image_is_valid
    return unless image.attached?

    errors.add(:image, "must be a PNG, JPEG, WebP or GIF") unless image.content_type.in?(IMAGE_TYPES)
    errors.add(:image, "must be smaller than 5 MB") if image.byte_size > 5.megabytes
  end

  def purge_image
    image.purge unless attachment_changes.key?("image")
    self.remove_image = false
  end
end
