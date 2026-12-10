import { Controller } from "@hotwired/stimulus";

// Connects to data-controller="modal-form"
export default class extends Controller {
  static targets = ["form"];

  connect() {
    document.addEventListener("turbo:frame-missing", (event) => {
      if (event.target.id === "modal") {
        const response = event.detail.response;
        event.preventDefault();

        if (response.ok && response.status < 400) {
          event.detail.visit(response.url, { action: "replace" });
        } else {
          event.target.innerHTML = `
            <div class="modal small" data-controller="modal">
              <div class="modal-backdrop"></div>
              <section class="card" role="alertdialog" aria-modal="true">
                <div class="card-body"><p class="alert error"></p></div>
                <div class="card-footer"><button type="button" class="btn primary" data-action="modal#close">OK</button></div>
              </section>
            </div>`;
          event.target.querySelector(".alert").textContent = event.target.dataset.loadError;
        }
      }
    });
  }
}
