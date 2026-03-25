import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["sidebar"];

  openSidebar() {
    this.sidebarTarget.classList.add("open");
    document.body.classList.add("notification-sidebar-open");
  }

  closeSidebar() {
    this.sidebarTarget.classList.remove("open");
    document.body.classList.remove("notification-sidebar-open");
  }
}
