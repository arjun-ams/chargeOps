module ApplicationHelper
  ICONS = {
    home: "M3 11l9-8 9 8M5 10v10h14V10",
    site: "M4 21V5l8-2v18M12 9l8 2v10M2 21h20",
    charger: "M9 3v5M15 3v5M6 8h12v4a6 6 0 0 1-12 0zM12 18v3",
    customer: "M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4 21a8 8 0 0 1 16 0",
    session: "M13 2L4 14h6l-1 8 9-12h-6z",
    log: "M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01",
    ask: "M4 5h16v11H9l-5 4z",
    bell: "M6 16V11a6 6 0 0 1 12 0v5l2 2H4zM10 21h4",
    theme: "M12 3a9 9 0 1 0 0 18zM12 3a9 9 0 0 1 0 18",
    logout: "M15 4h4v16h-4M10 8l-4 4 4 4M6 12h10"
  }.freeze

  def icon(name)
    tag.svg(tag.path(d: ICONS.fetch(name)), viewBox: "0 0 24 24", fill: "none", stroke: "currentColor",
      "stroke-width": 2, "stroke-linecap": "round", "stroke-linejoin": "round", "aria-hidden": true)
  end

  def nav_link(label, path, icon_name)
    current = path == root_path ? request.path == path : request.path.start_with?(path)
    link_to path, class: "nav-link", "aria-current": ("page" if current) do
      icon(icon_name) + tag.span(label)
    end
  end

  def rupees(paise)
    "₹#{Money.rupees(paise)}"
  end
end
