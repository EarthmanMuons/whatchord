// Follows the system's light or dark setting until the visitor picks the other
// one. Loaded in the head so a saved choice applies before the first paint.
(function () {
  "use strict";

  // Controls that need scripts stay hidden without this.
  document.documentElement.classList.add("js");

  var STORAGE_KEY = "whatchord.theme";
  var root = document.documentElement;
  var systemDark = window.matchMedia("(prefers-color-scheme: dark)");

  function saved() {
    try {
      var theme = localStorage.getItem(STORAGE_KEY);
      return theme === "light" || theme === "dark" ? theme : null;
    } catch {
      return null;
    }
  }

  function save(theme) {
    try {
      if (theme) localStorage.setItem(STORAGE_KEY, theme);
      else localStorage.removeItem(STORAGE_KEY);
    } catch {
      // Storage can be unavailable; the choice then lasts for this page.
    }
  }

  function isDark() {
    return root.dataset.theme
      ? root.dataset.theme === "dark"
      : systemDark.matches;
  }

  function apply(theme) {
    if (theme) root.dataset.theme = theme;
    else delete root.dataset.theme;
  }

  apply(saved());

  document.addEventListener("DOMContentLoaded", function () {
    var toggle = document.querySelector("[data-theme-toggle]");
    if (!toggle) return;

    function sync() {
      toggle.setAttribute("aria-pressed", String(isDark()));
    }

    toggle.addEventListener("click", function () {
      var dark = !isDark();
      // Choosing what the system already uses goes back to following it.
      var theme = dark === systemDark.matches ? null : dark ? "dark" : "light";
      apply(theme);
      save(theme);
      sync();
    });
    systemDark.addEventListener("change", sync);
    toggle.hidden = false;
    sync();
  });
})();
