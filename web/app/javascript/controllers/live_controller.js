import { Controller } from "@hotwired/stimulus"

// Says when live updates stop, and reloads the page's data when they come back.
export default class extends Controller {
  static targets = ["source", "note"]

  connect() {
    this.observer = new MutationObserver(() => this.check())
    this.observer.observe(this.sourceTarget, { attributeFilter: ["connected"] })
    this.check()
  }

  disconnect() {
    this.observer.disconnect()
  }

  check() {
    const connected = this.sourceTarget.hasAttribute("connected")

    if (connected) {
      this.noteTarget.hidden = true
      if (this.dropped) window.Turbo.visit(window.location.href, { action: "replace" })
      this.dropped = false
      this.wasConnected = true
    } else if (this.wasConnected) {
      this.dropped = true
      this.noteTarget.hidden = false
    }
  }
}
