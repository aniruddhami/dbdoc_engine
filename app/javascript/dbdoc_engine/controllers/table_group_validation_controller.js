import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["groupName", "groupColor", "createdBy", "updatedBy"]
  
  // Optional: array to store existing group names for uniqueness check
  existingGroupNames = []

  connect() {
    // Fetch existing group names when the controller connects
    // this.fetchExistingGroupNames()
    
    // If creating a new record (both targets exist), set up the event listener to copy values
    if (this.hasCreatedByTarget && this.hasUpdatedByTarget) {
      this.createdByTarget.addEventListener('input', this.copyCreatedByToUpdatedBy.bind(this))
    }
  }
  
  // Copy the created_by value to updated_by field
  copyCreatedByToUpdatedBy() {
    this.updatedByTarget.value = this.createdByTarget.value
  }

  // Fetch existing group names from the server
  async fetchExistingGroupNames() {
    try {
      const tableGroupId = this.element.dataset.tableGroupId || ""; // Get the group ID (empty if creating)
      const response = await fetch(`/admin/db_design_table_groups/existing_names?id=${tableGroupId}`);
  
      if (response.ok) {
        this.existingGroupNames = await response.json();
      }
    } catch (error) {
      console.error("Error fetching existing group names:", error);
    }
  }
  
  async validate(event) {
    event.preventDefault(); // Prevent submission unless valid
  
    let isValid = true;
    this.clearErrors(); // Reset previous errors
  
    // Ensure we have the latest existing group names before validation
    await this.fetchExistingGroupNames();
  
    // Validate group name
    const groupName = this.groupNameTarget.value.trim();
    if (!groupName) {
      this.showError(this.groupNameTarget, "group_name_required");
      isValid = false;
    } else if (this.isGroupNameTaken(groupName)) {
      this.showError(this.groupNameTarget, "group_name_unique");
      isValid = false;
    }
    
    // For new records: validate created_by and automatically copy to updated_by
    if (this.hasCreatedByTarget) {
      const createdBy = this.createdByTarget.value.trim();
      if (!createdBy) {
        this.showError(this.createdByTarget, "created_by_required");
        isValid = false;
      } else if (this.hasUpdatedByTarget) {
        // Ensure updated_by has the same value as created_by before submitting
        this.updatedByTarget.value = createdBy;
      }
    }
    
    // For editing existing records: validate updated_by
    if (this.hasUpdatedByTarget && !this.hasCreatedByTarget) {
      const updatedBy = this.updatedByTarget.value.trim();
      if (!updatedBy) {
        this.showError(this.updatedByTarget, "updated_by_required");
        isValid = false;
      }
    }

    // Validate group color
    const groupColor = this.groupColorTarget.value.trim();
    if (!groupColor) {
      this.showError(this.groupColorTarget, "group_color_required");
      isValid = false;
    }
  
    if (isValid) {
      event.target.submit(); // Only submit if valid
    }
  }

  // Check if group name already exists
  isGroupNameTaken(name) {
    // Get the current table group ID (if editing)
    const currentId = this.element.dataset.tableGroupId;
    
    // If we're editing an existing record and the name hasn't changed,
    // it's not considered "taken"
    if (currentId) {
      const currentName = this.element.dataset.originalGroupName;
      if (currentName && currentName.toLowerCase() === name.toLowerCase()) {
        return false;
      }
    }
    
    return this.existingGroupNames.some(
      existingName => existingName.toLowerCase() === name.toLowerCase()
    );
  }

  showError(element, messageKey) {
    if (!element) return;

    // Add 'is-invalid' class to input field
    element.classList.add('is-invalid');

    // Get translated message from the hidden translations div
    const translatedMessage = this.getTranslation(messageKey);

    // Check if error message already exists
    let errorElement = element.nextElementSibling;
    if (!errorElement || !errorElement.classList.contains('invalid-feedback')) {
      errorElement = document.createElement('div');
      errorElement.classList.add('invalid-feedback', 'd-block');
      element.parentNode.appendChild(errorElement);
    }

    // Set error message
    errorElement.textContent = translatedMessage;
  }

  getTranslation(key) {
    // Use the global Translations object
    if (window.Translations && window.Translations[key]) {
      return window.Translations[key];
    }
    return key;
  }

  clearErrors() {
    // Remove 'is-invalid' class and error messages
    this.element.querySelectorAll('.is-invalid').forEach(el => {
      el.classList.remove('is-invalid');
      const errorEl = el.nextElementSibling;
      if (errorEl && errorEl.classList.contains('invalid-feedback')) {
        errorEl.remove();
      }
    });
  }
}