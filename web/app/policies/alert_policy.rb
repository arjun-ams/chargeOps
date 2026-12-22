# Everyone reads alerts and clears their own unread count; admins and operators acknowledge.
class AlertPolicy < ApplicationPolicy
  def seen? = index?
  def acknowledge? = !!(user&.admin? || user&.operator?)
end
