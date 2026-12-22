import { Controller } from "@hotwired/stimulus"

// Types example questions into the empty box, unless less motion was asked for.
export default class extends Controller {
  static targets = ["input"]
  static values = { examples: Array }

  connect() {
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) return
    this.example = 0
    this.length = 0
    this.type()
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  type() {
    const words = this.examplesValue[this.example]
    this.length += 1
    this.inputTarget.placeholder = words.slice(0, this.length)
    const done = this.length >= words.length
    if (done) {
      this.example = (this.example + 1) % this.examplesValue.length
      this.length = 0
    }
    this.timer = setTimeout(() => this.type(), done ? 2000 : 60)
  }
}
