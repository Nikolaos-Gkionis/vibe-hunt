import { Controller } from "@hotwired/stimulus"

// Shows the free-text field when stack_build "Other (specify)" is selected.
export default class extends Controller {
  static targets = ["select", "otherWrapper", "otherInput"]

  connect() {
    this.toggle()
  }

  toggle() {
    const on = this.selectTarget.value === "ai_other"
    this.otherWrapperTarget.classList.toggle("hidden", !on)
    if (this.hasOtherInputTarget) {
      this.otherInputTarget.required = on
    }
  }
}
