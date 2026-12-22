import { Controller } from "@hotwired/stimulus"

// Counts down to a time. At zero the buttons go; the server refuses a late answer anyway.
export default class extends Controller {
  static targets = ["clock", "buttons"]
  static values = { ends: String }

  connect() {
    this.tick()
    this.timer = setInterval(() => this.tick(), 1000)
  }

  disconnect() {
    clearInterval(this.timer)
  }

  tick() {
    const left = Math.max(0, Math.ceil((new Date(this.endsValue) - Date.now()) / 1000))
    this.clockTarget.textContent = left ? `Expires in ${Math.floor(left / 60)}:${String(left % 60).padStart(2, "0")}` : "Time is up. Nothing was sent."
    this.buttonsTarget.hidden = left === 0
  }
}
