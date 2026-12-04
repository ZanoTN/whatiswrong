import { Controller } from "@hotwired/stimulus"

// Shows only the panel matching the checked radio (its value is the panel's index).
// Connects to data-controller="tabs"; radios use data-action="change->tabs#select".
export default class extends Controller {
  static targets = [ "panel" ]

  select(event) {
    const index = Number(event.target.value)
    this.panelTargets.forEach((panel, i) => { panel.hidden = i !== index })
  }
}
