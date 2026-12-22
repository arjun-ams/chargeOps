import { Controller } from "@hotwired/stimulus"

// Opening the bell marks messages as read. Escape or a click elsewhere closes it.
export default class extends Controller {
  static values = { url: String }

  async opened() {
    if (!this.element.open) return

    const response = await fetch(this.urlValue, {
      method: "POST",
      headers: { "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content, "Accept": "text/vnd.turbo-stream.html" }
    })
    if (response.ok) window.Turbo.renderStreamMessage(await response.text())
  }

  outside(event) {
    if (!this.element.contains(event.target)) this.element.open = false
  }

  close() {
    this.element.open = false
  }
}
