// Ikon (gaya garis 24x24) dan jembatan event ke MATLAB untuk komponen uihtml.
var H = null;   // htmlComponent dari MATLAB (diisi di setup)

var ICONS = {
  laplace: '<text x="12" y="18" text-anchor="middle" font-size="20" font-style="italic" font-family="Cambria Math,Cambria,Times New Roman,serif" fill="currentColor" stroke="none">&#8466;</text>',
  rlocus: '<path d="M2 12h20M16 2v20" opacity=".35"/><path d="M5 12h6"/><path d="M19 3c-5 3-8 6-8 9s3 6 8 9"/><path d="M3.5 10.5l3 3M6.5 10.5l-3 3"/>',
  pid: '<path d="M4 21v-7M4 10V3M12 21v-9M12 8V3M20 21v-5M20 12V3M1 14h6M9 8h6M17 16h6"/>',
  blackbox: '<path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"/><path d="M3.3 7L12 12l8.7-5M12 22V12"/>',
  profile: '<path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/>',
  exit: '<path d="M18.36 6.64a9 9 0 1 1-12.73 0"/><path d="M12 2v10"/>',
  logout: '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="M16 17l5-5-5-5M21 12H9"/>',
  back: '<path d="M19 12H5M12 19l-7-7 7-7"/>',
  home: '<path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><path d="M9 22V12h6v10"/>',
  logo: '<path d="M22 12h-4l-3 9L9 3l-3 9H2"/>',
  user: '<path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/>',
  lock: '<rect x="3" y="11" width="18" height="11" rx="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/>',
  eye: '<path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/>',
  arrow: '<path d="M5 12h14M12 5l7 7-7 7"/>',
  id: '<rect x="2" y="5" width="20" height="14" rx="2"/><circle cx="8" cy="12" r="2.5"/><path d="M14 10h4M14 14h4"/>',
  school: '<path d="M22 10L12 5 2 10l10 5 10-5z"/><path d="M6 12v5c3 2 9 2 12 0v-5"/>',
  calendar: '<rect x="3" y="4" width="18" height="18" rx="2"/><path d="M16 2v4M8 2v4M3 10h18"/>',
  quote: '<path d="M3 21c3 0 7-1 7-8V5H3v7h4c0 4-1 6-4 6zM14 21c3 0 7-1 7-8V5h-7v7h4c0 4-1 6-4 6z"/>',
  code: '<path d="M16 18l6-6-6-6M8 6l-6 6 6 6"/>'
};

function icon(name, cls) {
  return '<svg viewBox="0 0 24 24" class="' + (cls || 'icon') + '">' + (ICONS[name] || '') + '</svg>';
}

function send(name, data) {
  if (H) { H.sendEventToMATLAB(name, data === undefined ? '' : data); }
  else { console.log('[preview] event', name, data); }
}

// <span data-icon="nama"></span> -> ikon SVG
function fillIcons(root) {
  (root || document).querySelectorAll('[data-icon]').forEach(function (el) {
    el.outerHTML = icon(el.getAttribute('data-icon'), el.getAttribute('class'));
  });
}
document.addEventListener('DOMContentLoaded', function () { fillIcons(); });
