# Everyone reads alerts and clears their own unread count; admins and operators acknowledge.
class AlertPolicy < ApplicationPolicy
  def seen? = index?
  # Anyone may ask about a charger's alert; no tool can look at the app's own delay.
  def explain? = index? && record.charger_id.present?
  def acknowledge? = !!(user&.admin? || user&.operator?)
end
