import { Controller } from "@hotwired/stimulus";

// Connects to data-controller="notification-service"
export default class extends Controller {
  static targets = ["serviceFormInput"];

  connect() {
    this.toggleServiceForm();

    this.serviceFormInputTarget.addEventListener("change", () => {
      this.toggleServiceForm();
    });
  }

  toggleServiceForm() {
    const selectedService = this.serviceFormInputTarget.value;

    // Show only the fields of the selected service (blocks with class "<service>-fields")
    this.element.querySelectorAll("[class$='-fields']").forEach((field) => {
      field.hidden = !field.classList.contains(`${selectedService}-fields`);
    });
  }
}
