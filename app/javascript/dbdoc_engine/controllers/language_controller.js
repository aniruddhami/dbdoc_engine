// app/javascript/controllers/language_controller.js
import { Controller } from '@hotwired/stimulus';

export default class extends Controller {
  static targets = ['button'];

  connect() {
    this.updateButtonDisplay();
    this.checkActiveButton();
  }

  toggleLanguage(event) {
    event.preventDefault();
    
    // Get current locale from HTML lang attribute or body data attribute
    const currentLocale = document.documentElement.lang || 
                          document.body.dataset.locale ||
                          'en';
    
    // Toggle between English and Japanese
    const newLocale = currentLocale === 'ja' ? 'en' : 'ja';
    
    // Add locale to URL and redirect
    const url = new URL(window.location.href);
    url.searchParams.set('locale', newLocale);
    
    // Store in localStorage for immediate visual feedback before page reloads
    localStorage.setItem('userLocale', newLocale);
    
    // Navigate to the new URL
    window.location.href = url.toString();
  }

  /**
   * Updates the language button display based on the current locale.
   */
  updateButtonDisplay() {
    if (!this.hasButtonTarget) return;
  
    const currentLocale = document.documentElement.lang ||
                          document.body.dataset.locale ||
                          localStorage.getItem('userLocale') ||
                          'en';
  
    // Set the flag image based on the current locale
    if (currentLocale === 'ja') {
      this.buttonTarget.innerHTML = '<img src="/dbdoc_engine_assets/images/japan_circle.png" alt="日本語" class="language-japan-flag">';
      this.buttonTarget.title = '日本語'; 
    } else {
      this.buttonTarget.innerHTML = '<img src="/dbdoc_engine_assets/images/uk_circle_transparent.png" alt="English" class="language-flag">';
      this.buttonTarget.title = 'English';
    }
  }

  checkActiveButton() {
    const navButtons = document.querySelectorAll('.nav-button');
    
    // Remove 'active' class from all navigation buttons
    navButtons.forEach(button => {
      button.classList.remove('active');
    });
  
    // Get the current page path (without query parameters)
    const currentPath = window.location.pathname;
    
    // Find the navigation buttons
    const wikiButton = document.querySelector('.wiki-button');
    const changelogButton = document.querySelector('.changelog-button');
    const diagramButton = document.querySelector('.diagram-button');
    
    // Define routes where each button should be active
    const wikiActiveRoutes = ['/dbdoc/', '/dbdoc/group_details', '/dbdoc/table_details'];
    const changelogRoutes = ['/dbdoc/changelogs'];
    const diagramRoutes = ['/dbdoc/schema_diagram'];
    
    // Check if the current path matches diagram routes first (highest priority)
    const isDiagramActivePath = diagramRoutes.some(route => 
      currentPath === route || currentPath.startsWith(route + '/')
    );
    
    // Check if the current path matches changelog routes
    const isChangelogActivePath = changelogRoutes.some(route => 
      currentPath === route || currentPath.startsWith(route + '/')
    );
    
    // Check if the current path matches wiki routes
    const isWikiActivePath = wikiActiveRoutes.some(route => 
      currentPath === route || currentPath.startsWith(route + '/')
    );
    
    // Set active class based on path, with proper prioritization
    if (isDiagramActivePath && diagramButton) {
      diagramButton.classList.add('active');
    } else if (isChangelogActivePath && changelogButton) {
      changelogButton.classList.add('active');
    } else if (isWikiActivePath && wikiButton) {
      wikiButton.classList.add('active');
    }
  }
}