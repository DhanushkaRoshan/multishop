module ApplicationHelper
  def money(cents)
    number_to_currency(cents.to_i / 100.0)
  end

  def status_badge(status)
    tag.span(status.to_s.humanize, class: "badge badge-#{status}")
  end

  def product_image(product, size: nil)
    css = [ "product-art", ("product-art-#{size}" if size) ]

    if product.image.attached? && product.image.attachment.persisted?
      image_tag product.image, alt: product.title, class: css
    else
      tag.div(product.title.first&.upcase, class: css)
    end
  end

  def nav_link(label, path)
    active = path == root_path ? current_page?(path) : request.path.start_with?(path)
    link_to label, path, class: ("active" if active)
  end
end
