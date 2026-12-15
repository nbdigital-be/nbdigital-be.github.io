/* NB Digital - toestemming voor statistieken (Google Analytics 4).
   Niets van Google wordt geladen en er wordt geen cookie geplaatst
   zolang de bezoeker niet op "Accepteren" klikt. De keuze zelf staat in
   localStorage (geen cookie) en wordt na 6 maanden opnieuw gevraagd.
   Elke knop met het attribuut data-nb-consent opent de keuze opnieuw. */
(function () {
  var GA_ID = 'G-D0KBC5R3E8';
  var KEY = 'nb-consent';
  var MAX_AGE = 1000 * 60 * 60 * 24 * 182; // ~6 maanden
  var gaLoaded = false;

  function readChoice() {
    try {
      var c = JSON.parse(localStorage.getItem(KEY) || 'null');
      if (c && (c.v === 'granted' || c.v === 'denied') && Date.now() - c.t < MAX_AGE) return c.v;
    } catch (e) {}
    return null;
  }
  function saveChoice(v) {
    try { localStorage.setItem(KEY, JSON.stringify({ v: v, t: Date.now() })); } catch (e) {}
  }

  function loadGA() {
    if (gaLoaded) return;
    gaLoaded = true;
    window.dataLayer = window.dataLayer || [];
    window.gtag = function () { window.dataLayer.push(arguments); };
    window.gtag('consent', 'default', {
      analytics_storage: 'granted',
      ad_storage: 'denied',
      ad_user_data: 'denied',
      ad_personalization: 'denied'
    });
    window.gtag('js', new Date());
    window.gtag('config', GA_ID, {
      allow_google_signals: false,
      allow_ad_personalization_signals: false
    });
    var s = document.createElement('script');
    s.async = true;
    s.src = 'https://www.googletagmanager.com/gtag/js?id=' + GA_ID;
    document.head.appendChild(s);
  }

  function removeGACookies() {
    var host = location.hostname.replace(/^www\./, '');
    var domains = ['', host, '.' + host];
    document.cookie.split(';').forEach(function (c) {
      var name = c.split('=')[0].trim();
      if (name === '_ga' || name.indexOf('_ga_') === 0 || name === '_gid') {
        domains.forEach(function (d) {
          document.cookie = name + '=; Max-Age=0; path=/' + (d ? '; domain=' + d : '');
        });
      }
    });
  }

  function css() {
    var st = document.createElement('style');
    st.textContent =
      '.nbc{position:fixed;left:16px;right:16px;bottom:16px;z-index:9999;max-width:440px;background:#fff;color:#222;' +
      'border:1px solid #E4E4E0;border-radius:14px;box-shadow:0 18px 50px rgba(0,0,0,.18);padding:22px;' +
      'font-family:Inter,system-ui,sans-serif;font-size:15px;line-height:1.55}' +
      '.nbc h2{font-family:"Space Grotesk",system-ui,sans-serif;font-size:18px;margin:0 0 6px;color:#111}' +
      '.nbc p{margin:0 0 16px;color:#444}.nbc a{color:#111}' +
      '.nbc .r{display:flex;gap:10px}.nbc button{flex:1;font:inherit;font-weight:600;padding:12px 14px;border-radius:10px;' +
      'cursor:pointer;background:#111;color:#fff;border:1.5px solid #111}' +
      '.nbc button:hover{background:#333}.nbc button:focus-visible{outline:3px solid #2F5BFF;outline-offset:2px}' +
      '[data-nb-consent]{background:none;border:0;padding:0;font:inherit;color:inherit;text-decoration:underline;cursor:pointer}';
    document.head.appendChild(st);
  }

  var box = null;
  function show() {
    if (box) { box.querySelector('button').focus(); return; }
    box = document.createElement('div');
    box.className = 'nbc';
    box.setAttribute('role', 'dialog');
    box.setAttribute('aria-labelledby', 'nbc-t');
    box.innerHTML =
      '<h2 id="nbc-t">Mag ik bezoeken tellen?</h2>' +
      '<p>Met Google Analytics zie ik welke pagina\'s bezocht worden, zodat ik de site kan verbeteren. ' +
      'Daarvoor zijn cookies nodig. Niet voor reclame. Meer in de <a href="/privacy.html#cookies">privacyverklaring</a>.</p>' +
      '<div class="r"><button type="button" data-v="denied">Weigeren</button>' +
      '<button type="button" data-v="granted">Accepteren</button></div>';
    box.addEventListener('click', function (e) {
      var v = e.target && e.target.getAttribute && e.target.getAttribute('data-v');
      if (!v) return;
      var before = readChoice();
      saveChoice(v);
      box.remove(); box = null;
      if (v === 'granted') loadGA();
      else {
        removeGACookies();
        if (before === 'granted' || gaLoaded) location.reload(); // stopt een al geladen GA
      }
    });
    document.body.appendChild(box);
  }

  function init() {
    css();
    document.addEventListener('click', function (e) {
      var t = e.target && e.target.closest && e.target.closest('[data-nb-consent]');
      if (t) { e.preventDefault(); show(); }
    });
    var c = readChoice();
    if (c === 'granted') loadGA();
    else if (c === null) show();
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init);
  else init();
})();
