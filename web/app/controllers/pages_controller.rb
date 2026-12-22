class PagesController < ApplicationController
  def home
    authorize :page, :home?
    @snapshot = Network::Snapshot.load
  end
end
