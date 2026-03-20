import { Controller } from "@hotwired/stimulus"

// Shows partner-only fields when Tier 3 (partner) is selected on the review step.
export default class extends Controller {
  static targets = ["partnerFields"]

  connect() {
    this.toggle()
  }

  change() {
    this.toggle()
  }

  toggle() {
    const checked = this.element.querySelector('input[name="listing[tier]"]:checked')
    const show = checked?.value === "partner"
    this.partnerFieldsTarget.classList.toggle("hidden", !show)
  }
}
