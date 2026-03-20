class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :listings, dependent: :destroy
  has_many :votes, dependent: :destroy
  has_many :comments, dependent: :destroy

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  def display_label
    display_name.presence || email_address.to_s.split("@").first.to_s.titleize
  end

  def profile_initials
    parts = display_label.split(/\s+/)
    if parts.size >= 2
      "#{parts[0][0]}#{parts[1][0]}".upcase
    else
      display_label[0, 2].to_s.upcase
    end
  end
end
