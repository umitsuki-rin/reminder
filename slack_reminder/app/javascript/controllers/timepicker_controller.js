import { Controller } from "@hotwired/stimulus";

const ITEM_H  = 44;
const VISIBLE = 5;
const PAD     = ITEM_H * Math.floor(VISIBLE / 2);

export default class extends Controller {
  static targets = ["display", "value", "sheet", "hoursCol", "minutesCol"];

  connect() {
    this._buildColumns();
    this._initValue();
    this._setupScrollListeners();
    this._setupDirectInput();
  }

  open() {
    this.sheetTarget.classList.remove("hidden");
    this._scrollToValue();
  }

  close() {
    this._commitValue();
    this.sheetTarget.classList.add("hidden");
  }

  _buildColumns() {
    this._buildCol(this.hoursColTarget,   24, i => String(i).padStart(2, "0"));
    this._buildCol(this.minutesColTarget, 12, i => String(i * 5).padStart(2, "0"));
  }

  _buildCol(col, count, labelFn) {
    const spacer = (h) => {
      const d = document.createElement("div");
      d.style.cssText = `height:${h}px;flex-shrink:0;`;
      return d;
    };
    col.appendChild(spacer(PAD));
    for (let i = 0; i < count; i++) {
      const item = document.createElement("div");
      item.className   = "drum-item";
      item.textContent = labelFn(i);
      item.addEventListener("click", () => {
        col.scrollTo({ top: i * ITEM_H, behavior: "smooth" });
      });
      col.appendChild(item);
    }
    col.appendChild(spacer(PAD));
  }

  _initValue() {
    setTimeout(() => this._scrollToValue(), 0);
  }

  _scrollToValue() {
    const val = this.valueTarget.value;
    if (!val) return;
    const [hStr, mStr] = val.split(":");
    const h = parseInt(hStr, 10) || 0;
    const m = parseInt(mStr,  10) || 0;
    this.hoursColTarget.scrollTop   = h * ITEM_H;
    this.minutesColTarget.scrollTop = Math.round(m / 5) * ITEM_H;
  }

  _setupScrollListeners() {
    const cols = [
      [this.hoursColTarget,   "_hTimer", 23],
      [this.minutesColTarget, "_mTimer", 11],
    ];
    cols.forEach(([col, key, maxIdx]) => {
      col.addEventListener("scroll", () => {
        clearTimeout(this[key]);
        this[key] = setTimeout(() => this._commitValue(), 80);
      }, { passive: true });

      col.addEventListener("wheel", (e) => {
        e.preventDefault();
        e.stopPropagation();
        const dir  = e.deltaY > 0 ? 1 : -1;
        const cur  = Math.round(col.scrollTop / ITEM_H);
        const next = Math.max(0, Math.min(maxIdx, cur + dir));
        col.scrollTo({ top: next * ITEM_H, behavior: "smooth" });
      }, { passive: false });
    });
  }

  // 直接入力対応
  _setupDirectInput() {
    const display = this.displayTarget;
    display.removeAttribute("readonly");

    display.addEventListener("input", () => {
      const raw = display.value.replace(/[^0-9:]/g, "");
      // HH:MM 形式が揃ったらドラムも更新
      const match = raw.match(/^(\d{1,2}):(\d{2})$/);
      if (match) {
        const h = Math.min(parseInt(match[1], 10), 23);
        const m = Math.round(Math.min(parseInt(match[2], 10), 59) / 5) * 5;
        const time = `${String(h).padStart(2,"0")}:${String(m).padStart(2,"0")}`;
        this.valueTarget.value = time;
        this.hoursColTarget.scrollTo({ top: h * ITEM_H, behavior: "smooth" });
        this.minutesColTarget.scrollTo({ top: Math.round(m / 5) * ITEM_H, behavior: "smooth" });
      } else {
        // 途中入力は hidden にもそのまま反映（submit時に再検証）
        this.valueTarget.value = raw;
      }
    });

    display.addEventListener("blur", () => {
      // blur時に HH:MM 形式に正規化
      const raw = display.value;
      const match = raw.match(/^(\d{1,2}):?(\d{2})?$/);
      if (match) {
        const h = Math.min(parseInt(match[1] || "0", 10), 23);
        const m = Math.round(Math.min(parseInt(match[2] || "0", 10), 59) / 5) * 5;
        const time = `${String(h).padStart(2,"0")}:${String(m).padStart(2,"0")}`;
        display.value = time;
        this.valueTarget.value = time;
        this.hoursColTarget.scrollTo({ top: h * ITEM_H, behavior: "smooth" });
        this.minutesColTarget.scrollTo({ top: Math.round(m / 5) * ITEM_H, behavior: "smooth" });
      }
    });
  }

  _commitValue() {
    const h      = Math.min(Math.max(Math.round(this.hoursColTarget.scrollTop   / ITEM_H), 0), 23);
    const mIndex = Math.min(Math.max(Math.round(this.minutesColTarget.scrollTop / ITEM_H), 0), 11);
    const time   = `${String(h).padStart(2,"0")}:${String(mIndex * 5).padStart(2,"0")}`;
    this.valueTarget.value   = time;
    this.displayTarget.value = time;
  }
}
