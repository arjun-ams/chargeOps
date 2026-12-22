# A personal key that lets an AI app act as one user. Only its hash is kept.
class ApiToken < ApplicationRecord
  LIFETIME = 90.days

  belongs_to :user

  validates :name, presence: true, length: { maximum: 60 }
  validates :token_digest, presence: true, uniqueness: true

  def self.digest(token) = Digest::SHA256.hexdigest(token)

  def usable? = revoked_at.nil? && (expires_at.nil? || expires_at > Time.current)
  def state = revoked_at ? "Revoked" : (usable? ? "Active" : "Expired")
  def audit_label = name
end
