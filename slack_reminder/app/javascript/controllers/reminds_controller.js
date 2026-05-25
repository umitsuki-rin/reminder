import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = [
    "snoozeFlag", "snoozeTime", "snoozeTimeSection",
    "recurrenceType",
    "weeklySection",
    "monthlySection", "weekOfMonth", "monthlyDateSection", "monthlyNthSection",
    "recurrenceEndSection",
    "startAtDateLabel"
  ];

  connect() {
    this.toggleSnoozeTime();
    this.toggleRecurrence();
  }

  // ── スヌーズセクションの表示切り替え ──────────────
  toggleSnoozeTime() {
    const on = this.snoozeFlagTarget.checked;
    if (this.hasSnoozeTimeSectionTarget) {
      this._show(this.snoozeTimeSectionTarget, on);
    }
    if (this.hasSnoozeTimeTarget) {
      this.snoozeTimeTarget.disabled = !on;
      if (on) {
        this.snoozeTimeTarget.value = this.snoozeFlagTarget.dataset.defaultSnoozeTime;
      } else {
        this.snoozeTimeTarget.value = "";
      }
    }
  }

  // ── 繰り返しタイプに応じたセクション表示切り替え ──
  toggleRecurrence() {
    const type = this.recurrenceTypeTarget.value;

    this._show(this.weeklySectionTarget,        type === "weekly");
    this._show(this.monthlySectionTarget,       type === "monthly");
    this._show(this.recurrenceEndSectionTarget, type !== "none");

    // 終了日フィールドの必須属性
    const endDateField = this.recurrenceEndSectionTarget.querySelector("input");
    if (endDateField) endDateField.required = (type !== "none");

    if (type === "monthly") this.toggleMonthlyMode();

    this.startAtDateLabelTarget.textContent = type === "none" ? "予定開始日" : "繰り返し開始日";
  }

  // ── 毎月サブモード（日付 / 第N曜日）の表示切り替え ──
  toggleMonthlyMode() {
    const byDate = parseInt(this.weekOfMonthTarget.value) === 0;
    this._show(this.monthlyDateSectionTarget,  byDate);
    this._show(this.monthlyNthSectionTarget,  !byDate);
  }

  // ── 表示/非表示ヘルパー ──
  _show(el, visible) {
    el.classList.toggle("hidden", !visible);
  }
}
