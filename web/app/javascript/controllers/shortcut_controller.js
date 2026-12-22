import { Controller } from "@hotwired/stimulus"

// Ctrl K (or Cmd K) opens the Ask page from anywhere.
export default class extends Controller {
  static values = { url: String }

  open(event) {
    if (!(event.ctrlKey || event.metaKey) || event.key.toLowerCase() !== "k") return
    event.preventDefault()
    const box = document.querySelector("#question, #ask-bar")
    if (box) box.focus()
    else window.Turbo.visit(this.urlValue)
  }
}
