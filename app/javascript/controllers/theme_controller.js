import { Controller } from "@hotwired/stimulus"

// Persists choice in localStorage; initial theme is set by inline script in layout (prevents flash).
export default class extends Controller {
  toggle(event) {
    event.preventDefault()
    const root = document.documentElement
    const next = root.getAttribute("data-theme") === "dark" ? "light" : "dark"
    root.setAttribute("data-theme", next)
    try {
      localStorage.setItem("vh-theme", next)
    } catch (_) {
      /* private mode */
    }
  }
}
