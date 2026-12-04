import { Controller } from "@hotwired/stimulus"

// Submits the form as soon as a filter changes (search is debounced).
// Connects to data-controller="auto-submit"
export default class extends Controller {
  static values = { delay: { type: Number, default: 300 } }

  connect() {
    this.lastQuery = this.query()
  }

  disconnect() {
    clearTimeout(this.timeout)
  }

  debounced() {
    clearTimeout(this.timeout)
    this.timeout = setTimeout(() => this.submit(), this.delayValue)
  }

  submit() {
    clearTimeout(this.timeout)

    // Skip duplicate submits (e.g. "change" fired on blur after "input")
    const query = this.query()
    if (query === this.lastQuery) return

    this.lastQuery = query
    this.element.requestSubmit()
  }

  query() {
    return new URLSearchParams(new FormData(this.element)).toString()
  }
}
