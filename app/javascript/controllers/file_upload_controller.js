import { Controller } from "@hotwired/stimulus"

// Shows the names of files the user picked (client-side) before submit.
export default class extends Controller {
  static targets = ["input", "pendingHint"]

  updateNames() {
    if (!this.hasInputTarget || !this.hasPendingHintTarget) return

    const files = this.inputTarget.files
    if (!files?.length) {
      this.pendingHintTarget.textContent = ""
      this.pendingHintTarget.classList.add("hidden")
      return
    }

    const names = Array.from(files).map((f) => f.name).join(", ")
    this.pendingHintTarget.textContent = `Selected: ${names}`
    this.pendingHintTarget.classList.remove("hidden")
  }
}
