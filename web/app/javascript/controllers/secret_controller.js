import { Controller } from "@hotwired/stimulus"

// Wipes a one-time secret as soon as the page is left.
export default class extends Controller {
  connect() {
    this.clear = () => { this.element.textContent = "No longer shown" }
    window.addEventListener("pagehide", this.clear)
    document.addEventListener("turbo:before-cache", this.clear)
    document.addEventListener("turbo:before-visit", this.clear)
  }

  disconnect() {
    window.removeEventListener("pagehide", this.clear)
    document.removeEventListener("turbo:before-cache", this.clear)
    document.removeEventListener("turbo:before-visit", this.clear)
  }
}
