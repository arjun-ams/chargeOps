import { Controller } from "@hotwired/stimulus"

// Waiting words for the few buttons that load a whole new page.
export default class extends Controller {
  static values = { words: String }

  show() {
    if (!this.element.form.checkValidity()) return

    // After the click has sent the form, or the button would be disabled too soon.
    setTimeout(() => {
      this.element.disabled = true
      if (this.element.tagName === "INPUT") this.element.value = this.wordsValue
      else this.element.textContent = this.wordsValue
    })
  }
}
