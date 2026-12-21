class PagesController < ApplicationController
  def home
    authorize :page, :home?
    @counts = { "Sites" => Site.count, "Chargers" => Charger.count, "Customers" => Customer.count }
  end
end
