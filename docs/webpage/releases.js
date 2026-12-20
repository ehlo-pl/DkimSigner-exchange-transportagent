(function () {
  var API = "https://api.github.com/repos/ehlo-pl/DkimSigner-exchange-transportagent/releases?per_page=5";
  var statusEl = document.getElementById("releases-status");
  var liveEl = document.getElementById("releases-live");
  var fallbackEl = document.getElementById("releases-fallback");
  var errorEl = document.getElementById("releases-error");

  function parseVersion(tag) {
    var match = String(tag || "").replace(/^v/i, "").match(/^(\d+)\.(\d+)\.(\d+)/);
    if (!match) return null;
    return [Number(match[1]), Number(match[2]), Number(match[3])];
  }

  function isSupportedRelease(release) {
    if (!release || release.draft) return false;
    var version = parseVersion(release.tag_name);
    if (!version) return false;
    if (version[0] !== 3) return version[0] > 3;
    if (version[1] !== 5) return version[1] > 5;
    return version[2] >= 0;
  }

  function formatDate(iso) {
    if (!iso) return "";
    var date = new Date(iso);
    if (isNaN(date.getTime())) return "";
    return date.toLocaleDateString("en-GB", { year: "numeric", month: "short", day: "numeric" });
  }

  function zipAsset(release) {
    var assets = release.assets || [];
    for (var i = 0; i < assets.length; i++) {
      var name = assets[i] && assets[i].name ? assets[i].name : "";
      if (/\.zip$/i.test(name)) return assets[i];
    }
    return null;
  }

  function show(el, visible) {
    if (!el) return;
    el.hidden = !visible;
  }

  function setStatus(text) {
    if (statusEl) statusEl.textContent = text || "";
  }

  function renderRelease(release) {
    var card = document.createElement("article");
    card.className = "card release-card";

    var meta = document.createElement("div");
    meta.className = "release-meta";

    var title = document.createElement("h3");
    title.textContent = release.tag_name || release.name || "Release";
    meta.appendChild(title);

    if (release.prerelease) {
      var badge = document.createElement("span");
      badge.className = "badge badge-warn";
      badge.textContent = "Pre-release";
      meta.appendChild(badge);
    }

    var date = document.createElement("span");
    date.className = "release-date";
    date.textContent = formatDate(release.published_at);
    meta.appendChild(date);

    var actions = document.createElement("div");
    actions.className = "release-actions";

    var notes = document.createElement("a");
    notes.className = "btn btn-outline btn-sm";
    notes.href = release.html_url;
    notes.textContent = "Release notes";
    actions.appendChild(notes);

    var zip = zipAsset(release);
    if (zip && zip.browser_download_url) {
      var download = document.createElement("a");
      download.className = "btn btn-accent btn-sm";
      download.href = zip.browser_download_url;
      download.textContent = "Download " + zip.name;
      actions.appendChild(download);
    }

    card.appendChild(meta);
    card.appendChild(actions);
    return card;
  }

  function showFallback() {
    show(liveEl, false);
    show(errorEl, false);
    show(fallbackEl, true);
    show(statusEl, false);
    setStatus("");
  }

  function showError() {
    show(liveEl, false);
    show(fallbackEl, false);
    show(errorEl, true);
    show(statusEl, false);
    setStatus("");
  }

  function showReleases(releases) {
    liveEl.replaceChildren();
    releases.forEach(function (release) {
      liveEl.appendChild(renderRelease(release));
    });
    show(fallbackEl, false);
    show(errorEl, false);
    show(liveEl, true);
    setStatus(releases.length === 1 ? "1 published release" : releases.length + " published releases");
  }

  setStatus("Checking GitHub Releases…");
  show(statusEl, true);

  fetch(API, { headers: { Accept: "application/vnd.github+json" } })
    .then(function (response) {
      if (!response.ok) throw new Error("HTTP " + response.status);
      return response.json();
    })
    .then(function (payload) {
      var releases = Array.isArray(payload) ? payload.filter(isSupportedRelease) : [];
      if (!releases.length) {
        showFallback();
        return;
      }
      showReleases(releases);
    })
    .catch(function () {
      showError();
    });
})();
