class AuditLogPolicy < ApplicationPolicy
  def index? = !!(user&.admin? || user&.operator?)
  def show? = false
  def create? = false
end
