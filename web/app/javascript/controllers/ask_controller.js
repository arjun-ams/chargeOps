import { Controller } from "@hotwired/stimulus"

// Keeps the newest words in view, and sends a question that came from the Home bar
// once the page is listening for the answer.
export default class extends Controller {
  static targets = ["log", "messages"]
  static values = { send: Boolean }

  connect() {
    this.following = true
    this.watcher = new MutationObserver((changes) => {
      // A new question always comes into view, even after scrolling up.
      if (changes.some((change) => change.target === this.messagesTarget && change.addedNodes.length)) this.following = true
      this.toEnd()
    })
    this.watcher.observe(this.logTarget, { childList: true, subtree: true, characterData: true })
    this.toEnd()
    if (this.sendValue) this.waitThenSend()
  }

  disconnect() {
    this.watcher.disconnect()
    clearTimeout(this.timer)
  }

  // Someone reading older answers is not pulled back down.
  scrolled() {
    const log = this.logTarget
    this.following = log.scrollHeight - log.scrollTop - log.clientHeight < 40
  }

  waitThenSend(tries = 0) {
    const listening = this.element.querySelector("turbo-cable-stream-source[connected]")
    if (!listening && tries < 50) {
      this.timer = setTimeout(() => this.waitThenSend(tries + 1), 100)
      return
    }
    this.sendValue = false
    history.replaceState(history.state, "", location.pathname)
    this.element.querySelector("#composer").requestSubmit()
  }

  toEnd() {
    if (this.following && this.messagesTarget.childElementCount) this.logTarget.scrollTop = this.logTarget.scrollHeight
  }
}
