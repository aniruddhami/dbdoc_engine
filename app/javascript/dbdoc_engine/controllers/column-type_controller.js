import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [ 
    "dataType", 
    "length", 
    "lengthSuggestion", 
    "decimalPrecision",  // New target for decimal precision field
    "decimalPrecisionContainer", // Container to show/hide
    "columnNameInput", 
    "destroyInput", 
    "columnFields", 
    "removeButton" 
  ]
  
  // Flag to track if length has been manually set
  manualLengthSet = false

  // Types that need decimal precision
  decimalTypes = ['real', 'double precision', 'numeric', 'decimal']

  // PostgreSQL default lengths for specific data types
  dataTypeLengths = {
    'smallint': { default: 16, description: 'Suggested: 16-bit integer' },
    'integer': { default: 32, description: 'Suggested: 32-bit integer' },
    'bigint': { default: 64, description: 'Suggested: 64-bit integer' },
    'numeric': { default: 10, description: 'Suggested: Default precision' },
    'real': { default: 32, description: 'Suggested: 32-bit floating point' },
    'double precision': { default: 64, description: 'Suggested: 64-bit floating point' },
    'varchar': { default: 255, description: 'Suggested: Max length 255' },
    'character': { default: 1, description: 'Suggested: Single character' },
    'char': { default: 1, description: 'Suggested: Single character' },
    'timestamp': { default: 6, description: 'Suggested: Timestamp precision' },
    'timestamptz': { default: 6, description: 'Suggested: Timestamp with timezone precision' },
    'time': { default: 6, description: 'Suggested: Time precision' },
    'timetz': { default: 6, description: 'Suggested: Time with timezone precision' }
  }

  // Default decimal precisions
  defaultDecimalPrecisions = {
    'real': 6,
    'double precision': 15,
    'numeric': 2,
    'decimal': 2
  }

  connect() {
    // Only set the default length if this is a new field or the length is empty
    if (!this.lengthTarget.value) {
      this.updateLength()
    }
    
    // Add event listener for data type changes
    this.dataTypeTarget.addEventListener('change', this.handleDataTypeChange.bind(this))
    
    // Add event listener for manual length changes
    this.lengthTarget.addEventListener('input', this.handleManualLengthChange.bind(this))
    
    // Initialize decimal precision field visibility
    this.toggleDecimalPrecisionField()
  }
  
  disconnect() {
    // Remove event listeners when controller disconnects
    this.dataTypeTarget.removeEventListener('change', this.handleDataTypeChange.bind(this))
    this.lengthTarget.removeEventListener('input', this.handleManualLengthChange.bind(this))
  }

  handleDataTypeChange() {
    // Only update length automatically if it hasn't been manually set
    // or if the field is empty
    if (!this.manualLengthSet || !this.lengthTarget.value) {
      this.updateLength()
    } else {
      // Just update the suggestion text based on the data type
      this.updateSuggestionOnly()
    }
    
    // Toggle decimal precision field visibility
    this.toggleDecimalPrecisionField()
  }
  
  handleManualLengthChange() {
    // If user typed something, mark as manually set
    if (this.lengthTarget.value !== '') {
      this.manualLengthSet = true
      this.clearSuggestion()
    } else {
      // If field was cleared, reset the flag
      this.manualLengthSet = false
    }
  }

  updateLength() {
    const selectedType = this.dataTypeTarget.value
    
    // Reset suggested length text
    this.lengthSuggestionTarget.textContent = ''

    // If the selected type has a default length
    if (this.dataTypeLengths.hasOwnProperty(selectedType)) {
      // Set a default value and show suggested length
      this.lengthTarget.value = this.dataTypeLengths[selectedType].default
      this.lengthSuggestionTarget.textContent = this.dataTypeLengths[selectedType].description
    } else {
      // Clear the value for types without specific length
      this.lengthTarget.value = ''
    }
    
    // Reset the manual flag when automatically setting length
    this.manualLengthSet = false
  }
  
  updateSuggestionOnly() {
    const selectedType = this.dataTypeTarget.value
    
    // Only update the suggestion text, not the value
    if (this.dataTypeLengths.hasOwnProperty(selectedType)) {
      this.lengthSuggestionTarget.textContent = this.dataTypeLengths[selectedType].description
    } else {
      this.lengthSuggestionTarget.textContent = ''
    }
  }

  clearSuggestion() {
    this.lengthSuggestionTarget.textContent = ''
  }
  
  toggleDecimalPrecisionField() {
    const selectedType = this.dataTypeTarget.value
    
    // Check if this data type needs decimal precision
    if (this.decimalTypes.includes(selectedType)) {
      // Show the decimal precision field
      this.decimalPrecisionContainerTarget.classList.remove('d-none')
      
      // Set default value if empty
      if (!this.decimalPrecisionTarget.value && this.defaultDecimalPrecisions[selectedType]) {
        this.decimalPrecisionTarget.value = this.defaultDecimalPrecisions[selectedType]
      }
    } else {
      // Hide the decimal precision field
      this.decimalPrecisionContainerTarget.classList.add('d-none')
      
      // Clear the value when not needed
      this.decimalPrecisionTarget.value = ''
    }
  }
}