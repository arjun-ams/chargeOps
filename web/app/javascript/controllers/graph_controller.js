import { Controller } from "@hotwired/stimulus"

// Shows the reading nearest the pointer. Each point is [left %, top %, words].
export default class extends Controller {
  static targets = ["cross", "dot", "tip"]
  static values = { points: Array }

  move(event) {
    const box = this.element.getBoundingClientRect()
    const at = ((event.clientX - box.left) / box.width) * 100
    const [x, y, words] = this.pointsValue.reduce((best, point) => Math.abs(point[0] - at) < Math.abs(best[0] - at) ? point : best)

    this.crossTarget.style.left = this.dotTarget.style.left = `${x}%`
    this.dotTarget.style.top = `${y}%`
    this.tipTarget.textContent = words
    this.tipTarget.style.left = `${x}%`
    this.tipTarget.style.transform = `translateX(-${x}%)`
    this.show(true)
  }

  leave() {
    this.show(false)
  }

  show(visible) {
    for (const target of [this.crossTarget, this.dotTarget, this.tipTarget]) target.hidden = !visible
  }
}
