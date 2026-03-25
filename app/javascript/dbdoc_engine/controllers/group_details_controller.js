import { Controller } from '@hotwired/stimulus';

export default class extends Controller {
  static targets = ['groupContent', 'viewButton'];

  connect() {
    // Initialize clickable rows when the controller connects
    this.initializeClickableRows();
  }

  /**
   * Toggles the visibility of the group content when the view button is clicked.
   * @param {Event} event - The click event triggered by the user.
   */
  toggleGroupContent(event) {
    // Get the button that was clicked
    const viewButton = event.currentTarget;
    
    // Find the closest group section to the clicked button
    const groupSection = viewButton.closest('.group-section');
    
    // Find the associated group content using the Stimulus target
    const groupContent = groupSection.querySelector('[data-group-details-target="groupContent"]');
    
    // Toggle the 'active' class on the view button
    viewButton.classList.toggle('active');
    
    // Toggle the visibility of the group content based on the button state
    if (viewButton.classList.contains('active')) {
      groupContent.classList.add('active');
    } else {
      groupContent.classList.remove('active');
    }
    
    // Prevent the event from bubbling up to the header
    event.stopPropagation();
  }
  
  /**
   * Toggles the group content when the header is clicked
   * @param {Event} event - The click event triggered by the user.
   */
  toggleGroupContentHeader(event) {
    // Find the closest group section to the clicked header
    const groupSection = event.currentTarget.closest('.group-section');
    
    // Find the view button and group content
    const viewButton = groupSection.querySelector('[data-group-details-target="viewButton"]');
    const groupContent = groupSection.querySelector('[data-group-details-target="groupContent"]');
    
    // Toggle the 'active' class on the view button
    viewButton.classList.toggle('active');
    
    // Toggle the visibility of the group content based on the button state
    if (viewButton.classList.contains('active')) {
      groupContent.classList.add('active');
    } else {
      groupContent.classList.remove('active');
    }
  }
  
  /**
   * Initialize clickable table rows
   */
  initializeClickableRows() {
    document.addEventListener('click', (event) => {
      // Find the closest table row to the clicked element
      const row = event.target.closest('.group-table-row');
      
      // If a row was found and the click wasn't on an existing link
      if (row && !event.target.closest('.table-link')) {
        // Find the link within the row
        const link = row.querySelector('.table-link');
        if (link) {
          // Navigate to the link's href
          window.location.href = link.getAttribute('href');
        }
      }
    });
  }

  /**
   * Navigates the user to the ecommerce homepage.
   */
  navigateToEcommerce() {
    window.location.href = '/dbdoc/';
  }
}
