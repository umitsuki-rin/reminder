import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["snoozeFlag", "snoozeTime"];

  connect() {
    console.log("RemindsController connected");
    this.toggleSnoozeTime();
  }

  toggleSnoozeTime() {
    if (this.snoozeFlagTarget.checked) {
      this.snoozeTimeTarget.disabled = false;
    } else {
      this.snoozeTimeTarget.value = "";
      this.snoozeTimeTarget.disabled = true;
    }
  }
}
