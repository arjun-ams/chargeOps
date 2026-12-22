require "rails_helper"

RSpec.describe "Loading, empty and error screens" do
  include ActiveSupport::Testing::TimeHelpers

  it "gives every button waiting words, on the button itself" do
    files = Dir[Rails.root.join("app/{views,components}/**/*.{erb,rb}")]
    buttons = files.flat_map do |file|
      File.readlines(file).grep(/button_to "|\.submit "|submit_tag "|button_to session_path/).map { |line| [ File.basename(file), line.strip ] }
    end

    expect(buttons.size).to be > 10
    expect(buttons.reject { |_, line| line.match?(/turbo_submits_with|busy_words_value/) }).to be_empty
    expect(files.map { |file| File.read(file) }.join).not_to include("form: { data: { turbo_submits_with")
  end

  it "has its own error pages with a way home" do
    %w[ 400 404 406-unsupported-browser 422 500 ].each do |name|
      expect(Rails.public_path.join("#{name}.html").read).to include("ChargeOps", 'href="/"', "prefers-color-scheme")
    end
  end

  it "says when the briefing is coming, only before 08:00" do
    component = -> { ApplicationController.render(BriefingCardComponent.new(nil), layout: false) }

    travel_to(Time.zone.local(2026, 12, 23, 7, 0)) { expect(component.call).to include("arrives at 08:00") }
    travel_to(Time.zone.local(2026, 12, 23, 9, 0)) { expect(component.call).not_to include("arrives at 08:00") }
  end
end
