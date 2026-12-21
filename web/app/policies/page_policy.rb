class PagePolicy < ApplicationPolicy
  def home? = index?
end
