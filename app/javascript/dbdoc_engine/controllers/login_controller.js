import { Controller } from "@hotwired/stimulus" // Import the Stimulus Controller base class

export default class extends Controller {
  static targets = ["username", "password"] // Define the form fields that we want to target

  connect() {
    // Initialize the controller when it connects to the DOM
    this.clearErrors() // Clear any existing error messages when the controller connects
  }

  validate(event) {
    event.preventDefault() // Stop the form from submitting normally so we can validate first

    let isValid = true // Assume the form is valid until we find errors
    this.clearErrors() // Remove any previous error messages

    // Validate username
    const username = this.usernameTarget.value.trim() // Get the trimmed username value
    if (!username) {
      this.showError(this.usernameTarget, "username_required") // Display username error message
      isValid = false // Mark the form as invalid
    }

    // Validate password
    const password = this.passwordTarget.value.trim() // Get the trimmed password value
    if (!password) {
      this.showError(this.passwordTarget, "password_required") // Display password error message
      isValid = false // Mark the form as invalid
    }

    if (isValid) {
      event.target.submit() // Submit the form if all validations pass
    }
  }

  showError(element, messageKey) {
    if (!element) return // Guard clause if element is undefined

    // Add 'is-invalid' class to highlight the input field in red
    element.classList.add('is-invalid')

    // Get translated error message from translations
    const translatedMessage = this.getTranslation(messageKey)

    // Check if error message element already exists
    let errorElement = element.nextElementSibling
    if (!errorElement || !errorElement.classList.contains('invalid-feedback')) {
      errorElement = document.createElement('div') // Create a new error message container
      errorElement.classList.add('invalid-feedback', 'd-block') // Style it as Bootstrap error message
      element.parentNode.appendChild(errorElement) // Add it after the input field
    }

    // Set the error message text
    errorElement.textContent = translatedMessage
  }

  getTranslation(key) {
    // Look for the error message in the global Translations object
    if (window.Translations && window.Translations[key]) {
      return window.Translations[key] // Return the translated message if found
    }
    return key // Fall back to the key itself if translation not found
  }

  clearErrors() {
    // Find all inputs with error styling
    this.element.querySelectorAll('.is-invalid').forEach(el => {
      el.classList.remove('is-invalid') // Remove the error styling class
      const errorEl = el.nextElementSibling // Get the error message element
      if (errorEl && errorEl.classList.contains('invalid-feedback')) {
        errorEl.remove() // Remove the error message element from the DOM
      }
    })
  }
}