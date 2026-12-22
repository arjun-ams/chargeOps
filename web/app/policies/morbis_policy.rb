# Everyone signed in may ask. What Morbis can do then depends on their role.
class MorbisPolicy < ApplicationPolicy
  def show? = user.present?
  def create? = show?
  def destroy? = show?
end
