import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["snoozeFlag", "snoozeTime"];

  connect() {
    this.toggleSnoozeTime();
  }

  toggleSnoozeTime() {
    if (this.snoozeFlagTarget.checked) {
      this.snoozeTimeTarget.disabled = false;
      this.snoozeTimeTarget.value = this.snoozeFlagTarget.dataset.defaultSnoozeTime;
    } else {
      this.snoozeTimeTarget.value = "";
      this.snoozeTimeTarget.disabled = true;
    }
  }
}
