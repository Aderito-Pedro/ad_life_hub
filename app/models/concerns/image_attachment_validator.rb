module ImageAttachmentValidator
  extend ActiveSupport::Concern

  ALLOWED_IMAGE_TYPES = %w[image/jpeg image/png image/webp].freeze
  MAX_IMAGE_SIZE = 5.megabytes

  included do
    class_attribute :image_attachment_name, default: :image
    validate :validate_image_attachment
  end

  private

  # Sem isto, o upload de imagem aceitaria qualquer tipo de ficheiro (ex.: um
  # executável disfarçado de .jpg) e qualquer tamanho — risco OWASP de
  # "unrestricted file upload". Partilhado por Product#image e User#avatar.
  def validate_image_attachment
    attachment = public_send(image_attachment_name)
    return unless attachment.attached?

    unless attachment.blob.content_type.in?(ALLOWED_IMAGE_TYPES)
      errors.add(image_attachment_name, "deve ser um ficheiro JPEG, PNG ou WEBP")
    end

    if attachment.blob.byte_size > MAX_IMAGE_SIZE
      errors.add(image_attachment_name, "não pode exceder 5MB")
    end
  end
end
