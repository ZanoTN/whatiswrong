import { Controller } from "@hotwired/stimulus"

// Mobile navbar: the toggle button shows/hides the menu under the top bar.
// Connects to data-controller="navbar" on the sidebar.
export default class extends Controller {
  static targets = [ "toggle" ]
  static classes = [ "open" ]

  connect() {
    // Never cache the page with the menu open (Turbo back/forward)
    this.beforeCache = () => this.close()
    document.addEventListener("turbo:before-cache", this.beforeCache)
  }

  disconnect() {
    document.removeEventListener("turbo:before-cache", this.beforeCache)
  }

  toggle() {
    this.#set(!this.element.classList.contains(this.openClass))
  }

  close() {
    this.#set(false)
  }

  #set(open) {
    this.element.classList.toggle(this.openClass, open)
    this.toggleTarget.setAttribute("aria-expanded", open)
  }
}
