import { Controller } from "@hotwired/stimulus"

// If no answer has come by a set time, says so instead of "Thinking…" for ever.
export default class extends Controller {
  static targets = ["waiting", "lost"]
  static values = { ends: String }

  connect() {
    this.timer = setTimeout(() => this.giveUp(), Math.max(0, new Date(this.endsValue) - Date.now()))
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  giveUp() {
    this.waitingTarget.hidden = true
    this.lostTarget.hidden = false
  }
}
