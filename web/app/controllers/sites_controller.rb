class SitesController < ApplicationController
  def index
    authorize Site
    @sites = Site.includes(:tariff, :chargers).order(:name)
  end

  def show
    @site = authorize Site.includes(:tariff, chargers: :connectors).find(params[:id])
  end

  def new
    @site = authorize Site.new
    @site.build_tariff
  end

  def create
    @site = authorize Site.new(site_params)

    if Records::Save.call(@site, action: "site.created", also: -> { @site.tariff })
      redirect_to @site, notice: "#{@site.name} added."
    else
      @site.build_tariff unless @site.tariff
      render :new, status: :unprocessable_content
    end
  end

  def edit
    @site = authorize Site.includes(:tariff).find(params[:id])
  end

  def update
    @site = authorize Site.includes(:tariff).find(params[:id])
    @site.assign_attributes(site_params)

    if Records::Save.call(@site, action: "site.updated", also: -> { @site.tariff })
      redirect_to @site, notice: "Saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def site_params
    params.expect(site: [ :name, :address, { tariff_attributes: %i[ rate_rupees session_fee_rupees ] } ])
  end
end
