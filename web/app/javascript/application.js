// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"

// The bar at the top shows almost at once, so a click never seems ignored.
window.Turbo.config.drive.progressBarDelay = 100
