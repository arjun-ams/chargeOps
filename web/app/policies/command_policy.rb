# Only admins and operators send commands to chargers.
class CommandPolicy < ApplicationPolicy
  def create? = !!(user&.admin? || user&.operator?)
end
