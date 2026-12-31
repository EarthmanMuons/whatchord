// Shared behavior for the static site.
(function () {
  "use strict";

  if (/android/i.test(navigator.userAgent)) {
    document.querySelectorAll(".btn-get-app").forEach(function (element) {
      element.href =
        "https://play.google.com/store/apps/details?id=com.earthmanmuons.whatchord";
    });
  }

  // Give section headings GitHub-style anchor links. Astro generates ids for
  // Markdown headings; headings authored directly in Astro supply their ids.
  document
    .querySelectorAll(".article-body, .articles-index")
    .forEach(function (scope) {
      scope.querySelectorAll("h2").forEach(function (heading) {
        // Leave the call-to-action and related-articles headings alone.
        if (heading.closest(".article-cta, .article-related")) return;
        if (!heading.id) return;

        var anchor = document.createElement("a");
        anchor.className = "heading-anchor";
        anchor.href = "#" + heading.id;
        var text = heading.textContent.trim();
        // Keeps the link's own name out of the heading's.
        heading.setAttribute("aria-label", text);
        anchor.setAttribute("aria-label", "Link to " + text);
        anchor.innerHTML =
          '<svg viewBox="0 0 24 24" aria-hidden="true" focusable="false">' +
          '<path fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.1" d="M10.6 13.4a4 4 0 0 1 0-5.7l2.8-2.8a4 4 0 0 1 5.7 5.7l-1.5 1.5"/>' +
          '<path fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.1" d="M13.4 10.6a4 4 0 0 1 0 5.7l-2.8 2.8a4 4 0 0 1-5.7-5.7l1.5-1.5"/>' +
          "</svg>";
        heading.appendChild(anchor);
      });
    });

  // CSS can print an href attribute, but it cannot resolve relative links to
  // their deployed absolute URLs. Populate print-only URL attributes so local
  // previews and production prints match.
  if (
    document.body.classList.contains("article-page") ||
    document.body.classList.contains("articles-index-page") ||
    document.body.classList.contains("try-page")
  ) {
    var siteOrigin = "https://whatchord.earthmanmuons.com";
    var canonicalLink = document.querySelector('link[rel="canonical"]');
    var ogUrl = document.querySelector('meta[property="og:url"]');

    function resolvedPageUrl() {
      var pageUrl =
        (canonicalLink && canonicalLink.href) || (ogUrl && ogUrl.content) || "";

      if (/^https?:$/.test(window.location.protocol)) {
        return window.location.href;
      }

      var sitePath = window.location.pathname;
      var siteMarker = "/docs/site/";
      var siteIndex = sitePath.indexOf(siteMarker);
      if (siteIndex !== -1) {
        sitePath = "/" + sitePath.slice(siteIndex + siteMarker.length);
      }
      var localUrl = siteOrigin + sitePath + window.location.search;
      return pageUrl && !window.location.search ? pageUrl : localUrl;
    }

    function syncPrintPageUrl() {
      var pageUrl = resolvedPageUrl();
      document.body.dataset.printPageUrl = pageUrl;
      var footerCopy = document.querySelector(".footer-copy");
      if (footerCopy) {
        footerCopy.dataset.printPageUrl = pageUrl;
      }
    }

    function syncPrintLinkUrls() {
      var pageUrl = resolvedPageUrl();
      document
        .querySelectorAll(
          ".article-body a[href], .articles-index a[href], .try-others a[href]",
        )
        .forEach(function (link) {
          var href = link.getAttribute("href");
          if (!href || href.charAt(0) === "#") return;

          try {
            link.dataset.printUrl = new URL(href, pageUrl).href;
          } catch (_) {
            link.dataset.printUrl = href;
          }
        });
    }

    function syncPrintUrls() {
      syncPrintPageUrl();
      syncPrintLinkUrls();
    }

    syncPrintUrls();
    window.addEventListener("beforeprint", syncPrintUrls);
  }
})();
