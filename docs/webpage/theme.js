(function () {
  var toggle = document.getElementById("themeToggle");
  if (!toggle) return;

  function currentTheme() {
    var stored = document.documentElement.dataset.theme;
    if (stored === "light" || stored === "dark") return stored;
    return window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
  }

  function apply(theme) {
    document.documentElement.dataset.theme = theme;
    try { localStorage.setItem("theme", theme); } catch (e) {}
    toggle.setAttribute("aria-pressed", theme === "dark" ? "true" : "false");
    toggle.setAttribute("aria-label", theme === "dark" ? "Switch to light theme" : "Switch to dark theme");
  }

  apply(currentTheme());

  toggle.addEventListener("click", function () {
    apply(currentTheme() === "dark" ? "light" : "dark");
  });
})();
