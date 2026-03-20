module ApplicationHelper
  # Serves the original blob URL (blob redirect), not /representations/…, so images work without
  # libvips/ImageMagick on the server. CSS constrains display size. `transform` is ignored but kept for call-site compatibility.
  def storage_blob_variant_url(blob, **_transform)
    url_for(blob)
  end

  def storage_attachment_variant_url(attachment, **_transform)
    return unless attachment.attached?

    url_for(attachment)
  end
end
