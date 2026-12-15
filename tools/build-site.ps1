param([string]$SrcDir, [string]$ShotDir, [string]$OutDir, [string]$OgImage, [string]$BaseUrl = 'https://nbdigital-be.github.io/')
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)
New-Item -ItemType Directory -Force (Join-Path $OutDir 'images') | Out-Null
$accent = '#2F5BFF'

function Split-Dc([string]$path) {
  $src = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
  $helmet = [regex]::Match($src, '(?s)<helmet>(.*?)</helmet>').Groups[1].Value
  # self-hosted fonts (fonts/ folder in the site repo) instead of Google Fonts
  $helmet = [regex]::Replace($helmet, '<link rel="preconnect" href="https://fonts\.googleapis\.com">\r?\n?', '')
  $helmet = [regex]::Replace($helmet, '<link href="https://fonts\.googleapis\.com/css2[^"]*" rel="stylesheet">', '<link rel="stylesheet" href="fonts/fonts.css">')
  $body = [regex]::Match($src, '(?s)</helmet>(.*?)</x-dc>').Groups[1].Value
  return @($helmet, $body)
}

# ---------- images: PNG -> JPEG (smaller) ----------
Add-Type -AssemblyName System.Drawing
$codec = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$ep = New-Object Drawing.Imaging.EncoderParameters(1)
$ep.Param[0] = New-Object Drawing.Imaging.EncoderParameter([Drawing.Imaging.Encoder]::Quality, [long]78)
foreach ($n in 'barber-desktop','barber-mobile','bakery-desktop','bakery-mobile') {
  $img = [Drawing.Image]::FromFile((Join-Path $ShotDir "$n.png"))
  $img.Save((Join-Path $OutDir "images\$n.jpg"), $codec, $ep)
  $img.Dispose()
}

# ---------- favicon ----------
# The icon files (favicon.ico, favicon-32/48.png, apple-touch-icon.png, icon-192/512.png,
# site.webmanifest) live in the site repo; they were rendered from tools/icon.html.
$iconLinks = @'
<link rel="icon" href="/favicon.ico" sizes="48x48">
<link rel="icon" href="/favicon-32.png" type="image/png" sizes="32x32">
<link rel="apple-touch-icon" href="/apple-touch-icon.png">
<link rel="manifest" href="/site.webmanifest">
<meta name="theme-color" content="#111111">
'@

# ---------- index.html ----------
$parts = Split-Dc (Join-Path $SrcDir 'Main.dc.html')
$helmet = $parts[0]; $body = $parts[1]

$helmet = $helmet.Replace('@media (prefers-reduced-motion: reduce)', ".dev.play .dev-screen img{object-position:50% 100%}`n@media (prefers-reduced-motion: reduce)")

$body = $body.Replace('{{accent}}', $accent)
$body = $body.Replace('<span style="color: ' + $accent + '">{{typed}}</span>', '<span id="nb-typed" style="color: ' + $accent + '">kapsalon</span>')
$body = $body.Replace('font-size: clamp(38px, 5vw, 60px)', 'font-size: clamp(32px, 5vw, 60px)')
$body = $body.Replace('/_blob/d66909867998c68842872b650bc7d658', 'images/barber-desktop.jpg')
$body = $body.Replace('/_blob/cfddb79327e3470e09ec93a7b0347a29', 'images/barber-mobile.jpg')
$body = $body.Replace('/_blob/8ad037a9656ba1a7548a24bb1bd56eaa', 'images/bakery-desktop.jpg')
$body = $body.Replace('/_blob/a47cafb3ceec805552b1583ea86bb2f7', 'images/bakery-mobile.jpg')
$body = $body.Replace('href="Privacy.dc.html"', 'href="privacy.html"')
$body = $body.Replace('Beweeg erover om ze te zien scrollen, klik om ze zelf uit te proberen.', 'Ze scrollen vanzelf als je erover beweegt. Klik om ze zelf uit te proberen.')

$tally = @'
<div style="flex: 999 1 480px; min-width: 0; background: #fff; border: 1px solid #E4E4E0; border-radius: 16px; padding: 24px 32px">
<iframe data-tally-src="https://tally.so/embed/rDlzlR?alignLeft=1&amp;hideTitle=1&amp;transparentBackground=1&amp;dynamicHeight=1" loading="lazy" width="100%" height="430" frameborder="0" marginheight="0" marginwidth="0" title="Contactformulier NB Digital"></iframe>
<noscript><p>Het formulier heeft JavaScript nodig. Je kunt het ook <a href="https://tally.so/r/rDlzlR">hier invullen</a> of mailen naar <a href="mailto:info@nb-digital.be">info@nb-digital.be</a>.</p></noscript>
</div>
'@
$body = [regex]::Replace($body, '(?s)<form style.*?</form>', [Text.RegularExpressions.MatchEvaluator]{ param($m) $tally })

$scripts = @'
<script>
(function(){
  var el=document.getElementById('nb-typed');
  var still=window.matchMedia&&matchMedia('(prefers-reduced-motion: reduce)').matches;
  if(el&&!still){
    var W=['kapsalon','bakkerij','frituur','schoonheidssalon','beenhouwerij','zaak'],w=0,n=W[0].length,del=false,hold=20;
    setInterval(function(){
      if(hold>0){hold--;return}
      var word=W[w];
      if(!del){ if(n<word.length){n++} else {del=true;hold=22} }
      else { if(n>0){n--} else {del=false;w=(w+1)%W.length;hold=3} }
      el.textContent=W[w].slice(0,n);
    },95);
  }
  if('IntersectionObserver' in window && !(window.matchMedia&&matchMedia('(hover: hover)').matches)){
    var io=new IntersectionObserver(function(es){es.forEach(function(e){e.target.classList.toggle('play',e.isIntersecting)})},{threshold:.5});
    document.querySelectorAll('.dev').forEach(function(d){io.observe(d)});
  }
})();
</script>
<script>var d=document,w="https://tally.so/widgets/embed.js",v=function(){"undefined"!=typeof Tally?Tally.loadEmbeds():d.querySelectorAll("iframe[data-tally-src]:not([src])").forEach((function(e){e.src=e.dataset.tallySrc}))};if("undefined"!=typeof Tally)v();else if(d.querySelector('script[src="'+w+'"]')==null){var s=d.createElement("script");s.src=w,s.onload=v,s.onerror=v,d.body.appendChild(s);}</script>
'@

# NB: this script is read by Windows PowerShell 5.1 as ANSI, so non-ASCII text below is written as HTML entities.
$head = @'
<!doctype html>
<html lang="nl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>NB Digital &#8211; websites, IT-support &amp; automatisering | regio Roeselare</title>
<meta name="description" content="Websites, IT-support en automatisering voor zelfstandigen en kleine bedrijven in de regio Roeselare. Snel, eerlijk geprijsd en lokaal.">
<link rel="canonical" href="__BASE____PAGE__">
__ICONS__<meta property="og:type" content="website">
<meta property="og:locale" content="nl_BE">
<meta property="og:site_name" content="NB Digital">
<meta property="og:url" content="__BASE____PAGE__">
<meta property="og:title" content="NB Digital &#8211; websites, IT-support &amp; automatisering">
<meta property="og:description" content="Voor zelfstandigen en kleine bedrijven in de regio Roeselare.">
<meta property="og:image" content="__BASE__og-image.png">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:image:alt" content="nb.digital &#8211; IT &amp; websites voor jouw zaak">
<meta name="twitter:card" content="summary_large_image">
'@
$jsonld = @'
<script type="application/ld+json">
{
  "@context": "https://schema.org",
  "@type": "ProfessionalService",
  "name": "NB Digital",
  "url": "__BASE__",
  "logo": "__BASE__icon-512.png",
  "image": "__BASE__og-image.png",
  "description": "Websites, IT-support en automatisering voor zelfstandigen en kleine bedrijven in de regio Roeselare.",
  "email": "info@nb-digital.be",
  "founder": { "@type": "Person", "name": "Noah Bardoel" },
  "vatID": "BE1037087079",
  "address": {
    "@type": "PostalAddress",
    "streetAddress": "Beverenstraat 43",
    "postalCode": "8830",
    "addressLocality": "Hooglede",
    "addressCountry": "BE"
  },
  "areaServed": [
    { "@type": "City", "name": "Roeselare" },
    { "@type": "City", "name": "Hooglede" },
    { "@type": "AdministrativeArea", "name": "West-Vlaanderen" }
  ],
  "knowsAbout": ["Websites", "IT-support", "Automatisering", "Website-onderhoud"]
}
</script>
'@
$head = $head.Replace('__BASE__', $BaseUrl).Replace('__ICONS__', $iconLinks)
$jsonld = $jsonld.Replace('__BASE__', $BaseUrl)

# cookie consent + GA4 (consent.js lives in the site repo; it loads GA only after "Accepteren")
$consentTag = "<script src=`"/consent.js`" defer></script>`n"
$body = $body.Replace('>Privacyverklaring</a></p>', '>Privacyverklaring</a> &#183; <button type="button" data-nb-consent style="color: #D4D4D4">Cookie-instellingen</button></p>')
$scripts = $scripts + $consentTag

# lazy-load the demo screenshots (they sit far below the fold)
$body = $body.Replace('<img src="images/', '<img loading="lazy" decoding="async" src="images/')

# Google Search Console ownership (HTML-tag method) - keep this, or verification lapses
$gsc = "<meta name=`"google-site-verification`" content=`"6InuY9xT-zOS07Ugwtng8AJ7srb6225tJAlvofPIolA`">`n"
$html = $head.Replace('__PAGE__', '') + $gsc + $jsonld + $helmet + "</head>`n<body>`n" + $body + $scripts + "</body>`n</html>`n"
[IO.File]::WriteAllText((Join-Path $OutDir 'index.html'), $html, $utf8)

# ---------- privacy.html ----------
$parts = Split-Dc (Join-Path $SrcDir 'Privacy.dc.html')
$pbody = $parts[1].Replace('href="Main.dc.html"', 'href="index.html"')
$phead = $head.Replace('__PAGE__', 'privacy.html').Replace('<title>NB Digital &#8211; websites, IT-support &amp; automatisering | regio Roeselare</title>', '<title>Privacyverklaring &#8211; NB Digital</title>').Replace('<meta name="description" content="Websites, IT-support en automatisering voor zelfstandigen en kleine bedrijven in de regio Roeselare. Snel, eerlijk geprijsd en lokaal.">', '<meta name="description" content="Privacyverklaring van NB Digital.">')
$pbody = [regex]::Replace($pbody, '(?s)(<footer.*?)(</p>\s*</footer>)', '$1 &#183; <button type="button" data-nb-consent style="color: #D4D4D4">Cookie-instellingen</button>$2')
$phtml = $phead + $parts[0] + "</head>`n<body>`n" + $pbody + $consentTag + "</body>`n</html>`n"
[IO.File]::WriteAllText((Join-Path $OutDir 'privacy.html'), $phtml, $utf8)

# ---------- share image ----------
if ($OgImage) { Copy-Item -Force $OgImage (Join-Path $OutDir 'og-image.png') }

# ---------- robots.txt + sitemap.xml ----------
$today = (Get-Date).ToString('yyyy-MM-dd')
[IO.File]::WriteAllText((Join-Path $OutDir 'robots.txt'), "User-agent: *`nAllow: /`n`nSitemap: ${BaseUrl}sitemap.xml`n", $utf8)
$sitemap = @"
<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
  <url><loc>$BaseUrl</loc><lastmod>$today</lastmod></url>
  <url><loc>${BaseUrl}privacy.html</loc><lastmod>$today</lastmod></url>
</urlset>
"@
[IO.File]::WriteAllText((Join-Path $OutDir 'sitemap.xml'), $sitemap, $utf8)

# ---------- 404.html (root-relative paths: served for any missing URL) ----------
$p404 = @'
<!doctype html>
<html lang="nl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Pagina niet gevonden &#8211; NB Digital</title>
<meta name="robots" content="noindex">
<link rel="icon" href="/favicon.ico" sizes="48x48">
<link rel="icon" href="/favicon-32.png" type="image/png" sizes="32x32">
<link rel="apple-touch-icon" href="/apple-touch-icon.png">
<link rel="stylesheet" href="/fonts/fonts.css">
<style>
body{margin:0;min-height:100vh;display:flex;align-items:center;justify-content:center;background:#F7F7F5;font-family:Inter,system-ui,sans-serif;color:#222;padding:24px;box-sizing:border-box}
main{max-width:560px}
.logo{display:inline-flex;align-items:baseline;font-size:28px;color:#111;text-decoration:none;line-height:1;margin-bottom:48px}
.nb{font-family:'Space Grotesk',sans-serif;font-weight:700;letter-spacing:-.03em}
.d{font-family:'JetBrains Mono',monospace;font-size:24px}
.cur{display:inline-block;width:12px;height:3px;background:#2F5BFF;margin-left:2px;animation:b 1.2s steps(1) infinite}
@keyframes b{0%,55%{opacity:1}56%,100%{opacity:0}}
@media (prefers-reduced-motion: reduce){.cur{animation:none}}
code{display:block;font-family:'JetBrains Mono',monospace;color:#2F5BFF;font-size:16px}
h1{font-family:'Space Grotesk',sans-serif;font-size:44px;line-height:1.1;margin:12px 0 16px;color:#111}
p{font-size:18px;color:#555;margin:0 0 32px;line-height:1.6}
.btn{display:inline-block;background:#2F5BFF;color:#fff;font-weight:600;padding:15px 26px;border-radius:10px;text-decoration:none}
</style>
</head>
<body>
<main>
<a class="logo" href="/" aria-label="nb.digital &#8211; naar de homepage"><span class="nb">nb<span style="color:#2F5BFF">.</span></span><span class="d">digital</span><span class="cur"></span></a>
<code>error 404</code>
<h1>Deze pagina bestaat niet (meer)</h1>
<p>De link is misschien verouderd of er zit een tikfout in. Geen nood: op de homepage vind je alles terug.</p>
<a class="btn" href="/">Naar de homepage</a>
</main>
</body>
</html>
'@
[IO.File]::WriteAllText((Join-Path $OutDir '404.html'), $p404, $utf8)

# ---------- checks ----------
foreach ($f in 'index.html','privacy.html','404.html') {
  $t = [IO.File]::ReadAllText((Join-Path $OutDir $f))
  $left = [regex]::Matches($t, '\{\{|/_blob/|\.dc\.html|support\.js|<x-dc|<helmet|DCLogic')
  "$f : $($t.Length) tekens, resterende canvas-resten: $($left.Count)"
}
Get-ChildItem (Join-Path $OutDir 'images') | ForEach-Object { "$($_.Name): $([math]::Round($_.Length/1KB)) KB" }
