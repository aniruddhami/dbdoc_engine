import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.boundShow = this.show.bind(this);
    this.boundHide = this.hide.bind(this);

    document.addEventListener("turbo:before-visit", this.boundShow);
    document.addEventListener("turbo:before-fetch-request", this.boundShow);
    document.addEventListener("turbo:load", this.boundHide);
    document.addEventListener("turbo:frame-load", this.boundHide);
    document.addEventListener("turbo:fetch-request-error", this.boundHide);

    if (document.readyState !== "complete") {
      this.show();
      window.addEventListener("load", this.boundHide, { once: true });
    }
  }

  disconnect() {
    document.removeEventListener("turbo:before-visit", this.boundShow);
    document.removeEventListener("turbo:before-fetch-request", this.boundShow);
    document.removeEventListener("turbo:load", this.boundHide);
    document.removeEventListener("turbo:frame-load", this.boundHide);
    document.removeEventListener("turbo:fetch-request-error", this.boundHide);
    window.removeEventListener("load", this.boundHide);
    this.clearSafetyTimeout();
  }

  show() {
    this.clearSafetyTimeout();
    this.element.setAttribute("data-loading-spinner-visible", "true");

    this.safetyTimeout = setTimeout(() => this.hide(), 8000);
  }

  hide() {
    this.clearSafetyTimeout();
    this.element.setAttribute("data-loading-spinner-visible", "false");
  }

  clearSafetyTimeout() {
    if (this.safetyTimeout) {
      clearTimeout(this.safetyTimeout);
      this.safetyTimeout = null;
    }
  }
}
