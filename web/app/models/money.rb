# Money is stored in paise; people type and read rupees.
module Money
  def self.paise(rupees)
    return if rupees.blank?

    (BigDecimal(rupees.to_s) * 100).round
  rescue ArgumentError
    nil
  end

  def self.rupees(paise)
    format("%.2f", BigDecimal(paise) / 100) if paise
  end
end
