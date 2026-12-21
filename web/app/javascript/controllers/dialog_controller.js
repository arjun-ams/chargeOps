import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["box"]

  open() {
    this.boxTarget.showModal()
  }

  close() {
    this.boxTarget.close()
  }
}
