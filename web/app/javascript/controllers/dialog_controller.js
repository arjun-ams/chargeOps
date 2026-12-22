import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["box"]

  open() {
    this.boxTarget.showModal()
  }

  close() {
    this.boxTarget.close()
  }

  // A live update must not close or reset a box someone is filling in.
  keep(event) {
    if (this.boxTarget.open && event.target === this.boxTarget) event.preventDefault()
  }
}
