require "rails_helper"

RSpec.describe Morbis::Plain do
  it "takes formatting marks out and keeps the words" do
    text = "## Offline\n\n| Charger | Site |\n|---|:---|\n| **KR-10** | Koramangala |\n\n* *Note:* check `plug` 1\n- KR-12 is fine"

    expect(described_class.call(text)).to eq("Offline\n\nCharger · Site\nKR-10 · Koramangala\n\n• Note: check plug 1\n• KR-12 is fine")
  end

  it "leaves plain sentences alone" do
    text = "KR-12 is charging. Revenue is ₹245.00 - up from yesterday."

    expect(described_class.call(text)).to eq(text)
  end
end
