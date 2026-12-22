class ChargersController < ApplicationController
  def index
    authorize Charger
    @chargers = Charger.includes(:site, :connectors).order(:identity)
  end

  def show
    @charger = authorize Charger.includes(:site, :connectors).find(params[:id])
    @details = Network::ChargerDetails.load(@charger.id)
  end

  def new
    @site = Site.find(params[:site_id])
    @charger = authorize Charger.new(site: @site, max_power_w: 60_000)
  end

  def create
    authorize Charger
    @site = Site.find(params[:site_id])
    result = Network::AddCharger.call(site: @site, attributes: charger_params, connector_count: params[:connector_count])
    @charger = result.charger

    if @charger.persisted?
      # Rendered straight away, so the password is never stored anywhere.
      @password = result.password
      render "chargers/password"
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    @charger = authorize Charger.includes(:site).find(params[:id])
  end

  def update
    @charger = authorize Charger.includes(:site).find(params[:id])
    @charger.assign_attributes(charger_params)

    if Records::Save.call(@charger, action: "charger.updated")
      redirect_to @charger, notice: "Saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def charger_params
    params.expect(charger: %i[ identity max_power_kw ])
  end
end
