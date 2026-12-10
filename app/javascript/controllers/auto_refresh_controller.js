import { Controller } from "@hotwired/stimulus"

// Silently reloads the page every minute with a Turbo morph refresh
// (no flash, scroll kept: see the turbo-refresh meta tags in the layout).
// Skipped while the tab is hidden, a modal is open, the mobile menu is open
// or the user is typing; an overdue refresh runs when the tab becomes visible.
// Connects to data-controller="auto-refresh" (enabled per page with content_for :auto_refresh).
export default class extends Controller {
  static values = { interval: { type: Number, default: 60_000 } }

  connect() {
    this.lastRefresh = Date.now()
    this.timer = setInterval(() => this.tick(), this.intervalValue)

    this.onVisibilityChange = () => this.tick()
    document.addEventListener("visibilitychange", this.onVisibilityChange)
  }

  disconnect() {
    clearInterval(this.timer)
    document.removeEventListener("visibilitychange", this.onVisibilityChange)
  }

  tick() {
    if (Date.now() - this.lastRefresh < this.intervalValue - 1000) return
    if (!this.canRefresh()) return

    this.lastRefresh = Date.now()
    Turbo.visit(window.location.href, { action: "replace" })
  }

  canRefresh() {
    if (document.hidden) return false
    if (document.documentElement.classList.contains("modal-is-open")) return false
    if (document.querySelector(".sidebar.is-open")) return false

    const active = document.activeElement
    if (active?.matches("input:not([type=radio]):not([type=checkbox]), textarea, select, [contenteditable]")) return false

    return true
  }
}
