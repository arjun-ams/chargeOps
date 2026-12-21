# Operators look after customers and cards as well as admins.
class CustomerPolicy < ApplicationPolicy
  def create? = !!(user&.admin? || user&.operator?)
end
