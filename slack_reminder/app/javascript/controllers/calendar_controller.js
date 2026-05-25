import { Controller } from "@hotwired/stimulus";

const DAYS   = ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"];
const MONTHS = ["January","February","March","April","May","June",
                "July","August","September","October","November","December"];

export default class extends Controller {
  static targets = ["strip", "remindList", "monthLabel", "scroll", "sentinel"];

  connect() {
    this.reminders    = {};
    this.selectedDate = this._fmt(new Date());
    this._loadingMore = false;

    const today = new Date();
    today.setHours(0, 0, 0, 0);
    const end = new Date(today.getFullYear(), today.getMonth() + 2, 0);
    end.setHours(0, 0, 0, 0);

    this._renderRange(today, end);
    this._fetchReminders(today, end);
    this.lastLoadedDate = end;

    this._updateMonthLabel(this.selectedDate);
    this._setupScrollEvents();
    this._setupInfiniteScroll();
    this._createTooltip();

    setTimeout(() => this._scrollToCell(this.selectedDate, "auto"), 50);
  }

  disconnect() {
    this._observer?.disconnect();
    this._tooltip?.remove();
  }

  selectDate(event) {
    const d = event.currentTarget.dataset.date;
    this.selectedDate = this.selectedDate === d ? null : d;
    this._refreshHighlight();
    this._filterReminds();
    if (this.selectedDate) {
      this._updateMonthLabel(this.selectedDate);
      this._scrollToCell(this.selectedDate, "smooth");
    }
  }

  loadNextMonth() {
    const next = new Date(this.lastLoadedDate);
    next.setDate(next.getDate() + 1);
    next.setHours(0, 0, 0, 0);

    const start = new Date(next.getFullYear(), next.getMonth(), next.getDate());
    const end   = new Date(next.getFullYear(), next.getMonth() + 1, 0);
    end.setHours(0, 0, 0, 0);

    this._renderRange(start, end);
    this._fetchReminders(start, end);
    this.lastLoadedDate = end;
  }

  _renderRange(from, to) {
    const cur = new Date(from);
    const ref = this.hasSentinelTarget ? this.sentinelTarget : null;
    while (cur <= to) {
      this.stripTarget.insertBefore(this._buildCell(new Date(cur)), ref);
      cur.setDate(cur.getDate() + 1);
    }
  }

  _buildCell(date) {
    const ds         = this._fmt(date);
    const today      = this._fmt(new Date());
    const isToday    = ds === today;
    const isSelected = ds === this.selectedDate;
    const isPast     = date < new Date(today + "T00:00:00");
    const showMonth  = date.getDate() === 1 || isToday || isSelected;

    const el = document.createElement("div");
    el.className             = this._cellCls(isPast);
    el.style.scrollSnapAlign = "start";
    el.dataset.date          = ds;
    el.dataset.action        = "click->calendar#selectDate";
    el.innerHTML = `
      <span class="${isSelected ? "text-purple-400" : "text-purple-500"} text-[10px] font-semibold h-4 mb-1 flex items-center justify-center">
        ${showMonth ? MONTHS[date.getMonth()] : ""}
      </span>
      <div class="${this._circleCls(isSelected, isToday)}">
        <span class="${isSelected ? "text-white" : isPast ? "text-gray-400" : "text-gray-800"} text-xl font-bold leading-none">
          ${date.getDate()}
        </span>
        <span class="${isSelected ? "text-purple-200" : "text-gray-400"} text-[9px] mt-0.5">
          ${DAYS[date.getDay()]}
        </span>
      </div>
      <div class="mt-1 w-full flex flex-col gap-0.5 items-center" data-badges="${ds}"></div>
    `;

    // ホバーで1秒後にポップアップ表示
    el.addEventListener("mouseenter", () => this._scheduleTooltip(el, ds));
    el.addEventListener("mouseleave", () => this._cancelTooltip());

    return el;
  }

  _cellCls(isPast) {
    return [
      "flex-shrink-0 w-[72px] flex flex-col items-center py-2 px-1 rounded-2xl cursor-pointer transition-all duration-200 select-none",
      isPast ? "opacity-40 hover:opacity-60" : "hover:bg-purple-50",
    ].join(" ");
  }

  _circleCls(isSelected, isToday) {
    const base = "w-14 h-14 rounded-full flex flex-col items-center justify-center transition-all duration-200";
    if (isSelected) return `${base} bg-purple-600 shadow-lg`;
    if (isToday)    return `${base} ring-2 ring-purple-400`;
    return base;
  }

  _refreshHighlight() {
    const today = this._fmt(new Date());
    this.stripTarget.querySelectorAll("[data-date]").forEach(cell => {
      const ds         = cell.dataset.date;
      const d          = new Date(ds + "T00:00:00");
      const isPast     = d < new Date(today + "T00:00:00");
      const isSelected = ds === this.selectedDate;
      const isToday    = ds === today;
      const showMonth  = d.getDate() === 1 || isToday || isSelected;

      cell.className = this._cellCls(isPast);

      const spans  = cell.querySelectorAll("span");
      const circle = cell.querySelector("div.rounded-full");

      if (spans[0]) {
        spans[0].className   = `${isSelected ? "text-purple-400" : "text-purple-500"} text-[10px] font-semibold h-4 mb-1 flex items-center justify-center`;
        spans[0].textContent = showMonth ? MONTHS[d.getMonth()] : "";
      }
      if (circle) circle.className = this._circleCls(isSelected, isToday);
      if (spans[1]) spans[1].className = `${isSelected ? "text-white" : isPast ? "text-gray-400" : "text-gray-800"} text-xl font-bold leading-none`;
      if (spans[2]) spans[2].className = `${isSelected ? "text-purple-200" : "text-gray-400"} text-[9px] mt-0.5`;
    });
  }

  _filterReminds() {
    if (!this.hasRemindListTarget) return;
    this.remindListTarget.querySelectorAll("[data-remind-date]").forEach(card => {
      card.style.display =
        !this.selectedDate || card.dataset.remindDate === this.selectedDate ? "" : "none";
    });
  }

  async _fetchReminders(from, to) {
    const url = `/reminds/calendar?from=${this._fmt(from)}&to=${this._fmt(to)}`;
    try {
      const res  = await fetch(url, { headers: { Accept: "application/json" } });
      if (!res.ok) return;
      const data = await res.json();
      Object.assign(this.reminders, data);
      this._updateBadges(data);
    } catch { /* ignore */ }
  }

  _updateBadges(data) {
    Object.entries(data).forEach(([ds, items]) => {
      const el = this.stripTarget.querySelector(`[data-badges="${ds}"]`);
      if (!el) return;
      el.innerHTML =
        items.slice(0, 2).map(r =>
          `<span class="w-full text-center text-[9px] bg-purple-100 text-purple-700 px-1 py-0.5 rounded-full truncate block leading-tight" title="${r.title}">${r.title}</span>`
        ).join("") +
        (items.length > 2 ? `<span class="text-[9px] text-purple-400">+${items.length - 2}</span>` : "");
    });
  }

  _updateMonthLabel(ds) {
    if (!this.hasMonthLabelTarget) return;
    const d     = new Date(ds + "T00:00:00");
    const year  = String(d.getFullYear());
    const month = d.getMonth() + 1;
    this.monthLabelTarget.innerHTML = `
      <span style="font-size:1.1rem;font-weight:100;color:#374151;line-height:1;">${year}-${month}</span>
    `;
  }

  // ── ツールチップ ──────────────────────────────────

  _createTooltip() {
    this._tooltip = document.createElement("div");
    this._tooltip.style.cssText = [
      "position:fixed",
      "z-index:9999",
      "background:white",
      "border:1px solid #e5e7eb",
      "border-radius:12px",
      "box-shadow:0 8px 24px rgba(0,0,0,0.12)",
      "padding:10px 12px",
      "min-width:160px",
      "max-width:260px",
      "pointer-events:none",
      "opacity:0",
      "transform:translateY(4px)",
      "transition:opacity 0.15s ease, transform 0.15s ease",
    ].join(";");
    document.body.appendChild(this._tooltip);
  }

  _scheduleTooltip(cell, ds) {
    this._cancelTooltip();
    this._showTooltip(cell, ds);
  }

  _cancelTooltip() {
    clearTimeout(this._hoverTimer);
    if (this._tooltip) {
      this._tooltip.style.opacity = "0";
      this._tooltip.style.transform = "translateY(4px)";
    }
  }

  _showTooltip(cell, ds) {
    const items = this.reminders[ds] || [];
    const d = new Date(ds + "T00:00:00");
    const label = `${d.getMonth() + 1}/${d.getDate()}(${DAYS[d.getDay()]})`;

    if (items.length === 0) {
      this._tooltip.innerHTML = `
        <div style="font-size:11px;font-weight:600;color:#6b7280;margin-bottom:6px;">${label}</div>
        <div style="font-size:11px;color:#9ca3af;">予定なし</div>
      `;
    } else {
      const rows = items.map(r =>
        `<div style="font-size:12px;color:#374151;padding:3px 0;border-bottom:1px solid #f3f4f6;line-height:1.4;">${r.title}</div>`
      ).join("");
      this._tooltip.innerHTML = `
        <div style="font-size:11px;font-weight:600;color:#6b7280;margin-bottom:6px;">${label} · ${items.length}件</div>
        ${rows}
      `;
    }

    // セルの位置を元に表示位置を計算（セルの下に出す）
    const rect = cell.getBoundingClientRect();
    const tooltipW = 200;
    let left = rect.left + rect.width / 2 - tooltipW / 2;
    left = Math.max(8, Math.min(left, window.innerWidth - tooltipW - 8));
    const top = rect.bottom + 6;

    this._tooltip.style.left   = `${left}px`;
    this._tooltip.style.top    = `${top}px`;
    this._tooltip.style.width  = `${tooltipW}px`;
    this._tooltip.style.opacity = "1";
    this._tooltip.style.transform = "translateY(0)";
  }

  // ── スクロール・無限スクロール ───────────────────

  _scrollToCell(ds, behavior = "smooth") {
    if (!this.hasScrollTarget) return;
    const cell = this.stripTarget.querySelector(`[data-date="${ds}"]`);
    if (!cell) return;
    const scrollEl   = this.scrollTarget;
    const delta      = cell.getBoundingClientRect().left - scrollEl.getBoundingClientRect().left;
    scrollEl.scrollTo({ left: scrollEl.scrollLeft + delta, behavior });
  }

  _setupScrollEvents() {
    if (!this.hasScrollTarget) return;
    const el = this.scrollTarget;

    el.addEventListener("wheel", e => {
      if (Math.abs(e.deltaY) > Math.abs(e.deltaX)) {
        e.preventDefault();
        el.scrollBy({ left: Math.sign(e.deltaY) * 80, behavior: "smooth" });
      }
    }, { passive: false });

    el.addEventListener("scroll", () => {
      clearTimeout(this._scrollTimer);
      this._scrollTimer = setTimeout(() => this._updateLabelFromScroll(), 120);
    }, { passive: true });
  }

  _updateLabelFromScroll() {
    if (!this.hasScrollTarget) return;
    const containerLeft = this.scrollTarget.getBoundingClientRect().left;
    const cells = this.stripTarget.querySelectorAll("[data-date]");
    for (const cell of cells) {
      if (cell.getBoundingClientRect().right > containerLeft + 4) {
        const date = cell.dataset.date;
        this._updateMonthLabel(date);
        if (date !== this.selectedDate) {
          this.selectedDate = date;
          this._refreshHighlight();
          this._filterReminds();
        }
        break;
      }
    }
  }

  _setupInfiniteScroll() {
    if (!this.hasSentinelTarget || !this.hasScrollTarget) return;
    this._observer = new IntersectionObserver(entries => {
      if (entries[0].isIntersecting && !this._loadingMore) {
        this._loadingMore = true;
        this.loadNextMonth();
        setTimeout(() => { this._loadingMore = false; }, 1500);
      }
    }, { root: this.scrollTarget, threshold: 0.1 });
    this._observer.observe(this.sentinelTarget);
  }

  _fmt(d) {
    return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
  }
}
