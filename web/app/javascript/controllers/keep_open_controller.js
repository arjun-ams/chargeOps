import { Controller } from "@hotwired/stimulus"

// A live update must not close something the reader has opened.
export default class extends Controller {
  keep(event) {
    if (event.target === this.element && event.detail.attributeName === "open") event.preventDefault()
  }
}
