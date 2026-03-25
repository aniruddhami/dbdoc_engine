import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    // Store all table rows for quick access
    this.tableRows = document.querySelectorAll('table tbody tr');
  }
  
  filter() {
    const query = this.element.value.toLowerCase().trim();
    
    // If search is empty, show all rows
    if (!query) {
      this.tableRows.forEach(row => {
        row.style.display = '';
      });
      return;
    }
    
    // Filter rows based on search query
    this.tableRows.forEach(row => {
      const columnName = row.querySelector('td:nth-child(2)').textContent.toLowerCase();
      const physicalName = row.querySelector('td:nth-child(3)').textContent.toLowerCase();
      const dataType = row.querySelector('td:nth-child(4)').textContent.toLowerCase();
      const constraints = row.querySelector('td:nth-child(5)').textContent.toLowerCase();
      const defaultValue = row.querySelector('td:nth-child(6)').textContent.toLowerCase();
      const description = row.querySelector('td:nth-child(7)').textContent.toLowerCase();
      
      // Show row if any field contains the query
      if (columnName.includes(query) || 
          physicalName.includes(query) || 
          dataType.includes(query) ||
          constraints.includes(query) ||
          defaultValue.includes(query) ||
          description.includes(query)) {
        row.style.display = '';
      } else {
        row.style.display = 'none';
      }
    });
  }
}