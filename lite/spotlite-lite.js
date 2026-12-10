// Spotlite: local visual-only Spicetify extension. No network or playback hooks.
(function () {
  "use strict";
  const id = "spotlite-reduced-motion-v1";
  if (document.getElementById(id)) return;
  const style = document.createElement("style");
  style.id = id;
  style.textContent = `
    /* Limit changes to common interactive decorations. Keep loading indicators intact. */
    button, a, [role="button"] {
      transition-duration: 0s !important;
      scroll-behavior: auto !important;
    }
    /* Hide only optional navigation links, not content, advertising or playback. */
    nav a[href="/genre/podcasts"], nav a[href="/genre/audiobooks"],
    nav a[href="/genre/podcasts-web"], nav a[href="/genre/audiobooks-web"] {
      display: none !important;
    }
  `;
  (document.head || document.documentElement).appendChild(style);
})();
