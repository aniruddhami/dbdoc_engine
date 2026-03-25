// app/javascript/controllers/dbdoc_accordion_controller.js
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["button", "content"]

  connect() {
    this.ensureClosedState()
  }

  ensureClosedState() {
    // Always start closed
    this.contentTarget.classList.remove("show")
    this.buttonTarget.setAttribute("aria-expanded", "false")
    this.buttonTarget.classList.add("collapsed")
  }

  toggle(event) {
    event.preventDefault()
    event.stopPropagation()

    const isCurrentlyOpen = this.contentTarget.classList.contains("show")
    
    if (isCurrentlyOpen) {
      this.close()
    } else {
      this.open()
    }
  }

  open() {
    this.contentTarget.classList.add("show")
    this.buttonTarget.setAttribute("aria-expanded", "true")
    this.buttonTarget.classList.remove("collapsed")
  }

  close() {
    this.contentTarget.classList.remove("show")
    this.buttonTarget.setAttribute("aria-expanded", "false")
    this.buttonTarget.classList.add("collapsed")
  }
}