import { Application } from "@hotwired/stimulus";

const dbdoc_engine = dbdoc_engine.start();

// Configure Stimulus development experience
dbdoc_engine.debug = false;

export { dbdoc_engine };
export default class extends Controller {
    connect() {
      document.addEventListener('turbo:load', this.updateLanguageDisplay);
    }
    
    disconnect() {
      document.removeEventListener('turbo:load', this.updateLanguageDisplay);
    }
    
    updateLanguageDisplay = () => {
      // Refresh language display after Turbo navigation
      const langController = window.Stimulus.getControllerForElementAndIdentifier(
        document.querySelector('[data-controller="language"]'),
        'language'
      );
      
      if (langController) {
        langController.updateButtonDisplay();
      }
    }
  }
