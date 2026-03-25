import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["dropZone", "fileInput", "schemaDropZone", "schemaFileInput"];
  static values = { basePath: String };

  get adminPath() {
    return `${this.basePathValue.split("?")[0].replace(/\/+$/, "")}/admin`;
  }

  export(event) {
    event.preventDefault();
    fetch(`${this.adminPath}/export_data.json`)
      .then(r => r.json())
      .then(data => {
        const blob = new Blob([JSON.stringify(data, null, 2)], { type: "application/json" });
        const url = URL.createObjectURL(blob);
        const a = document.createElement("a");
        a.href = url;
        a.download = "dbdoc_engine_export.json";
        document.body.appendChild(a);
        a.click();
        document.body.removeChild(a);
      })
      .catch(() => this.showError("Export failed!"));
  }

  showImport(event) {
    event.preventDefault();
    if (!this.hasDropZoneTarget) return;
    this.dropZoneTarget.style.display = "block";
    document.addEventListener("click", this.handleDocumentClick);
  }

  handleDocumentClick = (e) => {
    if (this.hasDropZoneTarget && this.dropZoneTarget.contains(e.target)) return;
    if (e.target.closest('[data-action="click->import-export#showImport"]')) return;
    if (this.hasDropZoneTarget) this.dropZoneTarget.style.display = "none";
    document.removeEventListener("click", this.handleDocumentClick);
  }

  handleFileChange(event) {
    if (event.target.files.length) this.handleImportFile(event.target.files[0]);
  }

  handleDrop(event) {
    event.preventDefault();
    if (this.hasDropZoneTarget) this.dropZoneTarget.style.borderColor = "#ccc";
    if (event.dataTransfer.files.length) this.handleImportFile(event.dataTransfer.files[0]);
  }

  handleDragOver(event) {
    event.preventDefault();
    const zone = event.currentTarget;
    zone.style.borderColor = "#0d6efd";
  }

  handleDragLeave(event) {
    event.preventDefault();
    const zone = event.currentTarget;
    zone.style.borderColor = "#ccc";
  }

  handleImportFile(file) {
    if (!file.name.endsWith(".json")) {
      this.showWarning("Please select a valid JSON file.");
      return;
    }
    const reader = new FileReader();
    reader.onload = (e) => {
      fetch(`${this.adminPath}/import_data`, {
        method: "POST",
        headers: { "Content-Type": "application/json", "X-CSRF-Token": this.csrfToken },
        body: e.target.result
      })
      .then(r => r.json())
      .then(data => {
        if (data.status === "ok") {
          this.showSuccess("Import successful!").then(() => window.location.reload());
        } else {
          this.showError("Import failed: " + (data.error || "Unknown error"));
        }
      })
      .catch(() => this.showError("Import failed!"));
    };
    reader.readAsText(file);
  }

  async importProjectSchema(event) {
    event.preventDefault();

    const confirmed = await this.showConfirm(
      "Import Project Schema",
      "This will replace all existing documentation with tables from this project's schema.rb. Continue?"
    );
    if (!confirmed) return;

    fetch(`${this.adminPath}/import_schema?source=project`, {
      method: "POST",
      headers: { "Content-Type": "application/json", "X-CSRF-Token": this.csrfToken }
    })
    .then(r => r.json())
    .then(data => {
      if (data.status === "ok") {
        this.showSuccess(`Schema import successful! ${data.tables_count} tables imported.`)
          .then(() => window.location.reload());
      } else {
        this.showError("Schema import failed: " + (data.error || "Unknown error"));
      }
    })
    .catch(() => this.showError("Schema import failed!"));
  }

  showSchemaUpload(event) {
    event.preventDefault();
    if (!this.hasSchemaDropZoneTarget) return;
    this.schemaDropZoneTarget.style.display = "block";
    document.addEventListener("click", this.handleSchemaDocumentClick);
  }

  handleSchemaDocumentClick = (e) => {
    if (this.hasSchemaDropZoneTarget && this.schemaDropZoneTarget.contains(e.target)) return;
    if (e.target.closest('[data-action="click->import-export#showSchemaUpload"]')) return;
    if (this.hasSchemaDropZoneTarget) this.schemaDropZoneTarget.style.display = "none";
    document.removeEventListener("click", this.handleSchemaDocumentClick);
  }

  handleSchemaFileChange(event) {
    if (event.target.files.length) this.handleSchemaImportFile(event.target.files[0]);
  }

  handleSchemaDrop(event) {
    event.preventDefault();
    if (this.hasSchemaDropZoneTarget) this.schemaDropZoneTarget.style.borderColor = "#ccc";
    if (event.dataTransfer.files.length) this.handleSchemaImportFile(event.dataTransfer.files[0]);
  }

  async handleSchemaImportFile(file) {
    if (!file.name.endsWith(".rb")) {
      this.showWarning("Please select a valid Ruby schema file (.rb).");
      return;
    }

    const confirmed = await this.showConfirm(
      "Import Schema File",
      "This will replace all existing documentation with tables from the uploaded schema.rb. Continue?"
    );
    if (!confirmed) return;

    const reader = new FileReader();
    reader.onload = (e) => {
      fetch(`${this.adminPath}/import_schema`, {
        method: "POST",
        headers: { "Content-Type": "text/plain", "X-CSRF-Token": this.csrfToken },
        body: e.target.result
      })
      .then(r => r.json())
      .then(data => {
        if (data.status === "ok") {
          this.showSuccess(`Schema import successful! ${data.tables_count} tables imported.`)
            .then(() => window.location.reload());
        } else {
          this.showError("Schema import failed: " + (data.error || "Unknown error"));
        }
      })
      .catch(() => this.showError("Schema import failed!"));
    };
    reader.readAsText(file);
  }

  get csrfToken() {
    const meta = document.querySelector('meta[name="csrf-token"]');
    return meta ? meta.content : "";
  }

  showSuccess(message) {
    return Swal.fire({ icon: "success", title: "Success", text: message, confirmButtonColor: "#364380" });
  }

  showError(message) {
    return Swal.fire({ icon: "error", title: "Error", text: message, confirmButtonColor: "#364380" });
  }

  showWarning(message) {
    return Swal.fire({ icon: "warning", title: "Warning", text: message, confirmButtonColor: "#364380" });
  }

  showConfirm(title, text) {
    return Swal.fire({
      icon: "warning",
      title: title,
      text: text,
      showCancelButton: true,
      confirmButtonColor: "#364380",
      cancelButtonColor: "#6c757d",
      confirmButtonText: "Yes, proceed",
      cancelButtonText: "Cancel"
    }).then(result => result.isConfirmed);
  }
}
