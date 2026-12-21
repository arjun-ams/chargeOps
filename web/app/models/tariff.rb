class Tariff < ApplicationRecord
  belongs_to :site, inverse_of: :tariff

  validates :rate_paise_per_kwh, numericality: { only_integer: true, greater_than: 0 }
  validates :session_fee_paise, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  def rate_rupees = Money.rupees(rate_paise_per_kwh)

  def rate_rupees=(value)
    self.rate_paise_per_kwh = Money.paise(value)
  end

  def session_fee_rupees = Money.rupees(session_fee_paise)

  def session_fee_rupees=(value)
    self.session_fee_paise = value.blank? ? 0 : Money.paise(value)
  end
end
