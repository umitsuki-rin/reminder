import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["wrapper", "panel", "overlay", "frame", "title"];

  connect() {
    this._submitHandler = this._onSubmitEnd.bind(this);
    document.addEventListener("turbo:submit-end", this._submitHandler);

    this.frameTarget.addEventListener("turbo:frame-load", () => {
      if (this.frameTarget.children.length > 0) {
        // フレーム内の data-drawer-title があればヘッダーを更新
        const t = this.frameTarget.querySelector("[data-drawer-title]");
        if (t && this.hasTitleTarget) this.titleTarget.textContent = t.dataset.drawerTitle;
        this.open();
      }
    });
  }

  disconnect() {
    document.removeEventListener("turbo:submit-end", this._submitHandler);
  }

  navigate(event) {
    event.preventDefault();
    const url = event.currentTarget.dataset.url;
    this.frameTarget.src = url;
  }

  // アクションボタンのクリックを親行に伝播させない
  stopPropagation(event) {
    event.stopPropagation();
  }

  open() {
    this.wrapperTarget.classList.remove("hidden");
    void this.panelTarget.getBoundingClientRect(); // force reflow
    this.panelTarget.classList.add("open");
    this.overlayTarget.classList.add("opacity-100");
  }

  close() {
    this.panelTarget.classList.remove("open");
    this.overlayTarget.classList.remove("opacity-100");
    setTimeout(() => {
      this.wrapperTarget.classList.add("hidden");
      this.frameTarget.innerHTML = "";
      this.frameTarget.src = "";
    }, 300);
  }

  _onSubmitEnd(event) {
    if (!event.detail.success) return;
    const form = event.detail.formSubmission?.formElement;
    if (form && this.panelTarget.contains(form)) {
      this.close();
      setTimeout(() => Turbo.visit(window.location.href, { action: "replace" }), 350);
    }
  }
}
