import { Controller } from "@hotwired/stimulus";
import Datepicker from "flowbite-datepicker/Datepicker";

// Japanese locale (inlined because package exports don't expose locale paths)
Datepicker.locales.ja = {
  days: ["日曜", "月曜", "火曜", "水曜", "木曜", "金曜", "土曜"],
  daysShort: ["日", "月", "火", "水", "木", "金", "土"],
  daysMin: ["日", "月", "火", "水", "木", "金", "土"],
  months: ["1月", "2月", "3月", "4月", "5月", "6月", "7月", "8月", "9月", "10月", "11月", "12月"],
  monthsShort: ["1月", "2月", "3月", "4月", "5月", "6月", "7月", "8月", "9月", "10月", "11月", "12月"],
  today: "今日",
  format: "yyyy/mm/dd",
  titleFormat: "y年mm月",
  clear: "クリア"
};

// holidays キャッシュ（ページ内共有）
let cachedHolidays = null;

export default class extends Controller {
  connect() {
    this._init();
  }

  disconnect() {
    if (this._dp) {
      this._dp.destroy();
      this._dp = null;
    }
  }

  async _init() {
    const holidays = await this._loadHolidays();
    this._dp = new Datepicker(this.element, {
      format: "yyyy/mm/dd",
      language: "ja",
      autohide: true,
      todayHighlight: true,
      clearButton: true,
      beforeShowDay: (date) => this._dayConfig(date, holidays),
    });
  }

  _dayConfig(date, holidays) {
    const key = this._fmt(date);
    if (holidays[key]) {
      return { classes: "dp-holiday", tooltip: holidays[key] };
    }
    const dow = date.getDay();
    if (dow === 0) return { classes: "dp-sunday" };
    if (dow === 6) return { classes: "dp-saturday" };
    return {};
  }

  async _loadHolidays() {
    if (cachedHolidays) return cachedHolidays;
    try {
      const res = await fetch("/holidays.json", { headers: { Accept: "application/json" } });
      cachedHolidays = await res.json();
    } catch {
      cachedHolidays = {};
    }
    return cachedHolidays;
  }

  _fmt(date) {
    const y = date.getFullYear();
    const m = String(date.getMonth() + 1).padStart(2, "0");
    const d = String(date.getDate()).padStart(2, "0");
    return `${y}-${m}-${d}`;
  }
}
