import { Controller } from "@hotwired/stimulus"

// Copies the source target (an input's value, or an element's text) and briefly confirms on the button.
// With several sources (e.g. tabs), copies the first one not inside a hidden element.
// Connects to data-controller="clipboard"
export default class extends Controller {
  static targets = [ "source", "button" ]
  static values = { copiedLabel: String }

  async copy() {
    try {
      const source = this.sourceTargets.find((target) => !target.closest("[hidden]")) ?? this.sourceTarget
      await navigator.clipboard.writeText("value" in source ? source.value : source.textContent)
    } catch (error) {
      console.error("Failed to copy text: ", error)
      return
    }

    const label = this.buttonTarget.textContent
    this.buttonTarget.textContent = this.copiedLabelValue
    clearTimeout(this.timeout)
    this.timeout = setTimeout(() => { this.buttonTarget.textContent = label }, 1500)
  }

  disconnect() {
    clearTimeout(this.timeout)
  }
}
