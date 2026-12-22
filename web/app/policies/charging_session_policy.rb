# Everyone signed in may watch a session; admins and operators mark one as checked.
class ChargingSessionPolicy < ApplicationPolicy
  def review? = !!(user&.admin? || user&.operator?)
end
