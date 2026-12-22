# The amount for one finished charge. Money in paise, energy in Wh.
class Bill < ApplicationRecord
  belongs_to :charging_session, inverse_of: :bill
  belongs_to :customer
end
