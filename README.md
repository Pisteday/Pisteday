# Pisteday

*Formerly SkiRouter. The repository, the GitHub Pages address and the keys the app keeps on the phone (`skirouter:…`, `skiplanner:…`) keep the old name, so nothing is lost.*

Route planner for ski areas: pick a lift station, pick a destination, get the lifts and pistes to take.
Works on phone, tablet and laptop, and offline on the mountain once it has been opened.

The planner is a static site: no server, no build step, no dependencies.
It fetches the list of ski areas and plans routes entirely in the browser.

## How development works

All work happens on GitHub; nothing needs to run on a local machine.

1. Make changes in a Claude Code cloud session (claude.ai/code) on this repository,
   or edit directly on github.com.
2. Changes go on a branch and into a pull request.
3. Merging into `main` publishes the site via `.github/workflows/pages.yml`.

A push to `main` goes live immediately, so work on a branch and merge when it is ready.

Every pull request (and push to `main`) runs **Check** (`.github/workflows/check.yml`): every
script parses, every JSON file is valid, and every file the service worker caches on install
exists (`tools/check-shell.mjs`; one missing file would stop the app from updating).

## Published site (GitHub Pages)

Only the planner files go online: `index.html`, `config.js`, `account.js`, `icons.js`, `liftmatch.js`, `map.js`, `dayplan.js`,
`app.js`, `styles.css`, `sw.js`, `manifest.webmanifest`, `privacy.html`, `terms.html`, `legal.css`, `icons/`, `vendor/`, `about/` and `data/`.

**The landing page** is `about/` (on the site: `…/about/`). The app's own scope (`manifest.webmanifest`:
`scope` and `start_url` `./index.html`, `id` `./` so installed apps stay the same app) covers only
`index.html`, so from the installed app the landing page, terms and privacy open in the
browser, in a tab of their own (`target="_blank"`), and the app stays open where it was. It has what Pisteday does, screenshots,
free versus the season pass, how to put it on the home screen (iPhone, Android, laptop — the
steps for the device you visit with open first), and questions. The app links to it from the
area picker and Settings.

The screenshots in `about/img/` are of the app itself;
make new ones when the look changes.

The typefaces (Bebas Neue and DM Sans, SIL Open Font License, `vendor/fonts/OFL.txt`) are
served from the site itself (`vendor/fonts/`, from Fontsource), not from Google Fonts, so
opening the app sends nobody's IP address to Google; the service worker keeps them offline.

Pages must be set to **Settings → Pages → Build and deployment → Source: GitHub Actions**.
The site is at `https://<owner>.github.io/<repository>/`; a repository named `<owner>.github.io` is served at the
root, `https://<owner>.github.io/`. Pisteday's repository `Pisteday/Pisteday` is at
`https://pisteday.github.io/Pisteday/`; renamed to `pisteday.github.io` it moves to the root. All of
the app's paths are relative (manifest, service worker, data), so either works unchanged.

**On your phone:** open the site, then
- iPhone (Safari): Share → **Add to Home Screen**
- Android (Chrome): menu → **Install app** / **Add to Home screen**

Open it once with a connection; after that the planner and all ski areas work without a signal.

## Adding, updating or removing a ski area

Every European ski area in OpenSkiData is built automatically on each deploy (see below), KitzSki
included; fixes for one area (a bus link, a name) go in `overrides/<id>.json`.
Only for an area that is not in the map data: upload a photo of the piste map and Claude converts it
with the `skimap-reader` skill into `data/<id>.json`, registered in `data/areas.json`.
To remove an area, delete its file and its entry in `data/areas.json`.

Each entry in `data/areas.json` points to its data file via `file`; the service worker
pre-caches every file listed there. Phones pick up new data the next time they open
the app with a connection.

If you change the list of app files the planner needs offline, bump `CACHE_VERSION` in `sw.js`.

### Building areas from OpenSkiData (format 2)

Areas are moving to a build step, so that every European ski area can be added without
hand work. `tools/build-areas.mjs` reads [OpenSkiData](https://openskidata.org) (OpenStreetMap ski data with
elevation, lifts and runs already grouped per ski area) and compiles each area into
**format 2**:

- `liften`: as before (number, name, type, ride time, stations and their positions).
- `pistes`: every run's number, name, colour and length.
- `afdalingen`: every way down from the top of one lift to the bottom of another, as the
  runs on the way with their metres (`{ "van": "A1", "naar": "B2", "delen": [["21", 800], ["21a", 300]] }`).
  These are worked out from the run network itself — runs oriented downhill by elevation
  and joined where they meet — once per difficulty ceiling and once per run leaving the top.
  Small pieces fold into the piste around them, so a step is a piste you would name: pieces
  under 60 m, unnamed connectors and unnumbered stretches (mapped under a lift's name) under
  300 m next to a numbered piste, and a stretch under 200 m between two parts of one piste
  where it crosses another (A1 → C1 is one step "37", not 37 – Kapellenabfahrt – 19 – 37).
  A folded piece that is harder keeps its colour for the difficulty filter.
  A way shared by several pistes (mapped with all their numbers, "16a;28a;38") belongs to each
  of them: on a route it is the piste you are on already, or the one that goes on furthest, so
  C1 → D5 is 28a then 28, not "Streiteck" twice first.
- `overstappen`: stations next to each other (within 150 m, about level) — a short walk.
- `pisteLijnen`, `verbindingen`, `restaurants`: as before.

The app plans directly on these descents; it no longer needs the hand-made "which lifts
does this run reach" lists of format 1, which it still reads for areas not yet moved.
Lifts that link two summits (long, under 150 m of climb, like the 3S Bahn) get a return
lift of their own (`D9r`).

Every area is built the same way, KitzSki included: the config only gives it the id `kitzski`
and its name, and `overrides/kitzski.json` adds the ski bus through Kitzbühel. (Until October 2026
KitzSki was a hand-made format-1 file whose "lifts a piste reaches" lists, with one length for all,
made a route over several pistes look like one short piste, and had some lifts in the wrong place.)

Which areas are built: `tools/build-areas.config.json`. Hand-made additions per area —
bus links, display names, lift number fixes, dropping a bad descent — go in
`overrides/<id>.json` and are applied on every build. The build also writes
`report.json`: per area the share of lift stations that can all reach each other, lifts
without a way down, and lifts you cannot ski to, from which an area gets the label
`automatisch` (complete network) or `onvolledig` (gaps).

The build runs in GitHub Actions (`.github/workflows/build-areas.yml`, by hand or on a
push to a branch that changes the build) and commits the result to `data/build/` on that
branch for review. With scope `europe` it builds every European ski area and commits only
the index and the report.

### Every European ski area in the app

Each deploy (`.github/workflows/pages.yml`) builds every European ski area into
`data/europe/` on the site: `index.json` for the area picker and one file per area under
`areas/`. These files are not in the repository. The OpenSkiData download is cached for a
day; if the Europe build fails, the site still goes out with the hand-made areas only.

Which areas are listed: at least 5 lifts and 10 km of pistes, and at least half of the
lifts in one connected network. Areas with 50–75 % connected are shown with "Not all lifts
are connected". Ski passes made of several separate domains (Dolomiti Superski, Ski
amadé, …) are left out; their parts (Alta Badia, Kronplatz, …) are listed on their own.
Hand-made areas in `data/areas.json` (from a piste map photo) are not listed twice.

Some valleys have no ski area of their own in OpenSkiData, only the pass they are part of. Val
Gardena, for example, is only in "Dolomiti Superski", which is hidden as a pass of separate
domains. So every part of such a hidden pass with at least 10 lifts is built as an area of its
own, with the runs in and around it. A part is skipped when 80 % of its lifts are in one area
that is listed already (Kronplatz, Megève, …). Its name and search words come from the listed
areas it overlaps. For a few parts they are set under `splits` in
`tools/build-areas.config.json`, such as "Sella Ronda – Val Gardena, Alta Badia, Arabba, Val
di Fassa", which can be found by searching Val Gardena, Gröden, Selva, Ortisei and so on. The build
report lists every part and what became of it.

**Home screen first.** On a phone or tablet in the browser, Pisteday first shows a screen asking
to put it on the home screen (`showInstallScreen`), before signing in: full screen, and offline
on the mountain. A web page cannot install itself, so it shows what works on that device:
Android (Chrome, Edge, Samsung Internet) gets an **Install Pisteday** button that opens the
browser's own install dialog (`beforeinstallprompt`), or the menu steps where the browser offers
none; iPhone and iPad get the Share → Add to Home Screen steps (Safari, or Chrome on iOS 16.4 and
later); a page opened inside another app (Instagram, Facebook, Gmail…) is asked to open in Safari
or Chrome first, with a button to copy the link. **Use it in the browser for now** goes on until
the page is opened again in a new browser session (`sessionStorage`). In the installed app
(`display-mode: standalone`, `navigator.standalone`) and on a computer it never shows. Opened as
the folder (`…/Pisteday/`), the address becomes `…/Pisteday/index.html`, the manifest's scope,
so the browser offers to install it. On a phone in the browser the tour waits for the installed
app (Settings → Tour runs it anyway).

The first time the app opens (after signing in, when accounts are on) a **tour** demonstrates the
app with an example route; you only tap Next. The tour does everything itself: it shows the area
picker, plans a route (it opens the station list, lights up its Map button, switches it to the map and taps a lift there, so
its card shows with Start here, fills in a start and destination it picked so the route has a
few steps, and calculates it), ticks off a step in the list and one above the map,
shows Whole day and its fields, closes the route to show recent and saved routes, and ends in
Settings. Nothing in the app responds to a tap meanwhile, and when the tour ends or is skipped
everything is put back as it was (`tourBegin`/`tourRestore`: the stations, the planned route and
its ticks, the route shown, the screen). Without an area yet it opens an example area
(`TOUR_EXAMPLE_AREA`) and closes it again at the end, so you choose your own. The light and the
note follow the screen every frame; the note goes above or below the part where it fits, and the
area picker and the station list leave room at the top for it. **Settings → Tour** runs it
again (`INTRO_STEPS`, `showIntro`, `placeTour`; seen once, kept as `skirouter:intro-seen`). The area picker is a **pop-up** over the app (`showAreaPicker`). Before an area is open it is
all there is: the tab bar shows behind it, dimmed, and its buttons cannot be used yet. Once an area
is open the pop-up opens from the area's name in the header (shown on the Plan tab only; Settings
has it under Ski area) and closes with ✕, a tap beside it or
Escape, leaving the screen you were on as it was (`closeAreaPicker`). The app starts on the area picker, with the area used last on top (*Your last ski area*); that
area opens as it was left. Opening another area clears what was chosen in it before (the route
being followed, the day's start, end and stops; `clearAreaSelections` in `app.js`); saved routes,
preferences and avoided lifts stay.

The area picker searches names, villages, regions and countries (with a few local names:
Tirol, Wallis, Südtirol, …), finds ski areas near you, keeps your favourites (tap ☆) on top
and lists every area per country (KitzSki under Austria). An area is downloaded when you open it and then stays
available offline. Areas without known mountain restaurants plan a day without the lunch
box. Lifts without a number in the map data show their name only.

### Mountain restaurants for every area

`tools/fetch-pois.mjs` takes the restaurants, cafés, bars and huts around every built area
from our own OpenStreetMap extract (see *Our own OpenStreetMap extract* below) and keeps the ones within 100 m of a run or 130 m of a top
station in `data/pois/europe.json`. The build links them to the area with the same rules
as the OSM enrichment below (80 m of a piste, huts 100 m, 130 m of a top station;
within 130 m of a station it is linked to that station, else to its run).

`.github/workflows/pois.yml` runs daily and does every area each time (the extract is on
disk, so that takes seconds); it commits the file when it changed, after which it redeploys
the site. Start it by hand from **Actions → Fetch mountain restaurants → Run workflow**.

### Our own OpenStreetMap extract

The public Overpass API asks commercial users to run their own server, so Pisteday does not
use it. `tools/osm-extract.sh` makes an extract instead:
- `tools/osm-regions.mjs` picks, from Geofabrik's region list, the smallest regions that hold
  the ski areas (Tirol rather than Austria), so as little as possible is downloaded;
- each region is downloaded from Geofabrik, cut down with `osmium tags-filter` to what the
  app uses (places to eat, huts, peaks, villages, viewpoints, snow parks, lifts, pistes and
  bus stops) and exported as GeoJSON, one feature per line, one region on disk at a time;
- `tools/lib/osm-local.mjs` reads that back as Overpass-style elements for
  `tools/fetch-pois.mjs` and `tools/osm-enrich.mjs` (`--osm <file>`).

`pois.yml` makes the extract once a week and keeps it in the Actions cache in between, so
Geofabrik is asked once a week. Locally: `tools/osm-extract.sh build/osm.geojsonseq` (needs
`osmium-tool`).

In big areas the day planner tries at most 16 lunch stops when no restaurant is chosen:
ones you can reach by lunchtime and get back from, the same sample for the same inputs.

Map data © OpenStreetMap contributors (ODbL), via OpenSkiMap / OpenSkiData; the picker
says so.

## Navigation and look

**Tab bar.** At the bottom, as in a native app and within reach of a thumb (with gloves on):
- **Plan** — what to plan, with a switch at the top: **To a destination** (A to B) or **Whole
  day** (with a season pass; a ticket mark shows it). A route to a destination opens in Route as
  soon as it is calculated. A day shows its options right there (Option 1, 2, 3, under
  **Choose your day**), with **Save this route** and **Show the steps**.
- **Route** — the route being followed, step by step: ticking off, replan from here, the late
  warning. The route bar at the top: **My routes** (☰, with how many routes there are), the route's
  name, ☆/★ and ✕. **My routes** (`showRouteMenu`, the same list as the Route tab with no route
  open, `renderEmptySaved`; both from `routeList`) has the route open now, the recent routes and
  every saved route, with **⋯** beside each saved one (rename, save as a copy, change, delete), and
  **New route**. ☆ saves the route on screen; a saved route has a filled ★, which opens its ⋯ menu
  (`routeStarClicked`). Deleting takes effect at once with **Undo** for six seconds; only then is
  it deleted from the account (`deleteSavedDay`, `commitPendingDelete`; leaving the app finishes
  it). **✕** beside the route's name closes it and shows My routes (`closeRoute`; kept closed per
  area as `skirouter:active:<area>` = `none`, until another route is opened).
- **Map** — the same route on the map, following the step you are at; without a route the whole
  area with its km, lifts and altitude, drawn as a piste map. With the whole area in view it shows
  the lifts (by their code), the pistes' lines in their colours, peaks and villages. Zoomed in a little (`LIFT_NAMES_ZOOM` and
  `DETAIL_ZOOM` in `map.js`) the lifts get their names, and the pistes' numbers (or names, for one
  without), mountain restaurants, viewpoints, snow parks and hamlets
  appear. Labels that would overlap, or sit under the map's
  buttons, are hidden until you zoom in. With a route, only the route stands out, as before.
- **Settings** — a menu, each part on a screen of its own with **‹ Settings** at its top:
  your **account** first (with accounts on: email, season pass, saved routes); **Planning**:
  **Route preferences** (colours, pace, drag lifts, ski bus, avoided lifts and pistes; the
  **Route preferences** line in the Plan tab opens the same screen, with **Back to planning**)
  and **Ski area**; **App**: **App settings** (appearance, terms, privacy, credits), **Tour** and
  **About Pisteday** (the landing page, in the browser). Each line says what is set, e.g. "Blue, Red · sporty pace".

Route and Map always show the same route, the active one. The bar at their top says which, and
opens a menu: **Recent** (the last route to a destination and the last day, so a quick detour
does not lose the day being followed) and **Saved routes**, plus planning a new route. A saved
route that is opened goes by its own name at the top (`shownSavedDay` in `account.js`). Opening a saved
route while a day plan that is not saved is on screen keeps that plan under Recent ("Day plan ·
not saved", `keepUnsavedDay`): the planner holds one day at a time, so it is planned again from
its settings when picked, with its option and ticks; planning a new day takes its place. A route to
a destination can be saved too (★ in Route and Map): it keeps its start and destination (in
`inputs`, with `kind: 'quick'`, so no new database column) and is planned again with today's lift
status when opened (`openSavedQuick`); its ⋯ menu offers Rename, Change plan, Save as a copy and Delete. A day
plan that is not saved yet has **★** beside its name in Route and Map: it asks for a name and
saves it there (`saveRouteFromTab`), the same as **Save this route** in the Plan tab. The active
route is kept per area (`skirouter:active:<area>`); saved routes are kept on the phone too
(`skirouter:saved-days`), so they open without a signal.

**Header.** One slim line: the logo and the open ski area (tap it to choose another), with its
lift status underneath.

**Look.** Card titles in Bebas Neue; everything else, buttons included, in DM Sans, without
capitals. Every screen has one solid main button (Calculate route, Plan my day, Sign in); the
others are quieter.

**Appearance** (Settings → App settings): **Auto** (the phone's light or dark), **Light**, **Dark**, or
**Sun** — white, black and heavier lines, for reading in bright snow. It is kept with the other
preferences (`prefs.theme`, also with the account) and set in `index.html` before the first
paint, so the page never flashes light first. `styles.css` has every colour as a variable per
role (`--bg-*` backgrounds, `--fg-*` text, `--bd-*` borders) with a light, dark and sun value.

## Icons

All pictograms come from one set in `icons.js`: lifts (gondola, cable car, funicular, chairlift,
drag lift, practice lift), connections (transfer, ski bus, walk), places (restaurant, viewpoint,
snow park, village, hamlet, peak) and the route's start pin and finish flag. They are drawn alike
(24 × 24, round strokes, `currentColor`), so the steps, the lists and the map look the same on every
phone instead of mixing the phone's emoji with drawings of our own. The tile or class around an
icon sets its colour (`styles.css`, `.ico-<kind>` and `.icon-<name>`).

Buttons, tabs and notes use line icons from [Lucide](https://lucide.dev) (ISC licence,
`vendor/LUCIDE-LICENSE.txt`), also in `icons.js` (`UI_ICONS`): `ui('map')` gives the SVG, and in
the HTML an empty `<i data-i="map"></i>` is filled in at start. No emoji anywhere in the app.

## Picking a lift station

The station picker lists each lift once with its status: by lift number where the area has them (A1, A2, A10,
B1, …), then the lifts without one A to Z by name. The keyboard opens
with it for searching; the first swipe on the list (or Go) puts it away. The sheet keeps one
size whether the keyboard is open or not (the keyboard just covers its bottom), because an
iPhone stutters when a list resizes under the finger. Picking a lift chooses its bottom
station. The chosen field then has a **⬇ Bottom / ⬆ Top** switch; tap **Top** to start or end at
the top station instead.

### Places: points of interest, villages and peaks

At the top of the picker, **Lifts | Food & spots | Towns & peaks** (three equal segments, an icon over
each name) chooses what it lists; it opens on Lifts every time. Food & spots are the mountain
restaurants and huts, viewpoints and snow parks; Towns & peaks are the area's towns, villages and
peaks (`plaatsen`). A place is not on the lift network itself: it goes
by the nearest lift station of the area's main network (a village by the nearest bottom
station; a practice lift on its own in a village does not count), and the route says how far
that is ("350 m from bottom of E2 Schatzerlift"). Places further than 1.5 km from any lift are
left out. Viewpoints and snow parks (`plekken`) come with the landmarks fetch
(`tools/lib/landmarks.mjs`: within 300 m of a lift or a run, named ones first).

### Picking on the map

**Map** at the top of the picker shows the area instead of the list (**List** goes back;
the picker remembers which one you used last until the app is closed). Every lift is a line
with its code. A tap never picks straight away: it first shows what was tapped (for a lift its
type, ride time and opening hours; for a place what it is, its height and the lift it goes by)
with one button to confirm (**Start here**, **Go here**, **Add as stop**). A lift is always
picked by its bottom station; the **⬇ Bottom / ⬆ Top** switch on the chosen field changes that
afterwards. With Food & spots or Towns & peaks chosen, those places are on the map too as bigger
icons (the lifts lighter and not tappable); a tap close to an icon counts as well. The map
keeps its zoom and spot when you switch between Lifts, Food & spots and Towns & peaks, and shows the
same orientation in all three: the pistes, every lift with its code, and the names of villages and
peaks (under their icon while those are what you pick). A chosen place
shows its name with where it is underneath. Same plain
map as the route map, north up unless the compass on a route map turned it. Search works in the list only: typing goes back to it.

### Stops and lunch in the day plan

Under **Stops & lunch** (folded by default, with a summary such as "1 stop · lunch 13:00") the day plan takes places to pass: a lift to ride (its top
station), or any place from the picker. **Lunch** is one of the stops, the only one with a time
(and its length, and where: best fit or one restaurant); it is there by default in areas with
mountain restaurants, and **+ Add lunch** brings it back. ✕ removes a stop. The order they were
added in does not matter: the plan passes them in the order that is quickest to get past them
all (every order is tried for up to seven stops; with more, the nearest next and then pairs
swapped while it helps). The day is planned in legs, start → stop → … → end: each leg gets the
quickest time between its ends plus a share of the time left (longer legs a bigger share), and
the same share of the distance. Lunch goes in the leg that is under way around its time, where
the stops before and after it fit; the time before it is shared out over the stops before it,
the time after over the rest. Its leg is planned like a lunch day of its own. Legs are
planned one after another, each knowing what was skied already, and the three options avoid
each other leg by leg. A stop shows as a waypoint between the steps (not one to tick) and on
the map; **Replan from here** keeps only the stops still ahead.

## Route map

A quick route and a day plan can each be shown as a list or, with the **Map** tab, as a map. The
map is drawn the way a paper piste map is, but flat and plain: no map tiles, just the area's own
data on a light background, so it works offline and is easy to read.
- **Valley down, mountain up.** The map is turned so the lifts, on average, go up the screen,
  as on a piste map seen from the valley. Where lifts go every which way (around a valley), it
  stays north up. Every map opens north up; tap the compass to turn it like a piste map (until
  the app is closed), and again for north up.
- **The route on top of a faint area.** Pistes are thick lines in their colour, lifts thin dark
  lines with a dot at each station, and arrows show which way you go. The lifts and pistes of the
  route carry their number, as on a piste map: a lift's code in a dark box, a piste's number in a
  circle of its colour (runs without a number go by their name). A piste mapped in OpenStreetMap
  as several ways (a fork, a later stretch, ways that stop a few metres apart) is followed over
  all of them, so it is drawn the whole way down to the lift. A step's course is found over every
  piste line of the area at once, downhill, as much as possible on its own piste (a stretch shared
  with another piste, or folded into the step at build time, is drawn too), and where a piste
  touches the next one twice (a shortcut) its known length picks the right place (`stepCourse` in
  `map.js`). It starts at the piste nearest the lift. Where the next mapped course still starts
  away from where the last one ended (the data has no piste there), a dotted line keeps the route
  in one piece.
- **One piste as long as you can.** Of the ways down from one lift to another, the app drops those
  that only switch piste more often for about the same distance: another way with fewer pistes,
  at most 300 m or 10 % longer and no harder, wins (`simplerDescents` in `app.js`). That also
  drops a way that first skis a short stretch of another piste to reach one starting at the same
  lift: there are signs at the lift, so the route starts on that piste itself. Lift tops a
  transfer apart (like the tops of A1, A6 and A7) count as one place here (`transferGroups`), and
  a first stretch under 300 m before a piste that passes within 150 m of the lift top is counted
  as that piste (`startOnPisteAtLift`). A stretch with no number and no name in the map data
  ("Black run", kept as `~n`) has no sign on the mountain, so it counts towards the piste before
  it, or at the very start the one after it (`foldUnnamedParts`).
- **Only the step you are at stands out.** Its line is thick and drawn on top of the others; the
  next three steps are thinner, later steps thin and faint, done steps grey (`styleRoute`).
- **Tick off from the map.** Above the map the step you are at is named (number, kind, lift or
  piste); the round tick (as in the list) ticks it and the map moves on to the next step, **↺** takes the last tick
  back. The same ticks as in the list (`renderMapStep`).
- **It follows you.** The map opens on the step you are at (its label yellow) and the next three,
  in full colour; the rest of the route is lighter and the steps done are grey. Tick a step and
  the map moves on. **⤢ Whole route** shows all of it, **◎ My step** goes back.
- **Places to find your way.** Towns, villages, hamlets at a lift and named peaks (with their
  height) come from OpenStreetMap (`plaatsen`, see below). Start and finish are named. In a day
  plan, lunch is a 🍽 at the restaurant and counts as a step.
- Labels that would overlap are hidden, the least important first (the step you are at, lunch,
  the next steps, start and finish, towns, the rest of the route, villages, peaks, steps done,
  hamlets); zooming in brings them back.
- The full screen button shows the map full screen (also on iPhone), the location button shows and follows your position, and a tap on a
  line or label gives its name.

The map uses Leaflet (`vendor/leaflet`, BSD-2-Clause), loaded the first time the map is opened
and kept offline by the service worker. The code is in `map.js`.

**Landmarks.** `node tools/fetch-pois.mjs --kind landmarks` asks OpenStreetMap for named peaks,
towns, villages and hamlets in and around every area (about 1.5 km) into
`data/pois/landmarks.json`; it runs daily with the restaurants (`.github/workflows/pois.yml`,
each area every 30 days, with the time the restaurants leave). The area build gives each area its own (`plaatsen`: up to 25 peaks, those at a lift or a run first, then the highest around; up to 20 towns and villages,
and hamlets only near a lift; `tools/lib/landmarks.mjs`).
The hand-curated areas in `data/areas.json` are not built, so the fetch writes theirs into
their file.

## Which way off the lift

On the lift step you are at (the first one not ticked yet), the planners say which way to go when you get off: "↱ Off the lift,
turn right to piste 21", left, straight on or turn around. The direction you ride is the
line from the station you board to the one you leave. The next piste is followed for about
80 m down from where it is closest to the exit station. When it only starts further away
(up to 500 m, at the end of a connecting path), its nearest point is used instead. When the
route goes on with another lift, the hint points to that lift's bottom station. Both
directions come from the map data (`coordOnder`/`coordBoven`, `pisteLijnen`). There is no
hint when the piste is further away, or when the data has no course for it: nearly all
lift–piste pairs in the areas built from OpenSkiData get one.

## Riding a lift down

Some valley stations have no piste down to them, such as G8 Panoramabahn in Hollersbach. Both
planners then route you down by lift ("ride down ↓"). That only happens with gondolas, cable cars
and funiculars, never with chairlifts, drag lifts or carpets, and only when no piste gets you
there: the planners count riding down as an extra hour of cost, while showing the real ride time.

## Bus and walking connections

Some lift stations are only linked through the valley, such as Hahnenkammbahn (A1) and Hornbahn
(H1) in Kitzbühel. These links go in `overrides/<id>.json` (the build adds them to the area) as `verbindingen`, by hand:

```json
"verbindingen": [
  { "van": "A1-onder", "naar": "H1-onder", "soort": "bus", "tijd": 15,
    "naam": "Ski bus Kitzbühel", "info": "Ski bus through town, or about 15 min on foot." }
]
```

- `van` / `naar`: station ids (`<liftNr>-onder` for a bottom station, `-boven` for a top station).
- `soort`: `bus` or `lopen` (walk). `tijd`: minutes door to door. Both directions unless
  `"beideRichtingen": false`.
- Both planners use them, with a 🚌 / 🚶 step; skiing wins when it is about as quick.
- When an area has a ski bus link, both planners show a **🚌 Ski bus** switch; switched off,
  routes and day plans use lifts and pistes only.

Areas built from OpenSkiData get walks generated between stations up to 500 m apart on the same
level, but only where skiing does not already get you there: between two bottom stations (valley
stations in one village), and from a top station to the bottom of a lift that no run from that
top reaches (one way). Never to a top station: its lift, or a run past it, gets you there. The
app applies the same rule when it loads an area, also to data built before it. The day planner
treats a walk as a last resort: it hardly ever picks one while lifts and runs are on offer, and
never two in a row (on the way back to the end station a walk is still taken when it is the
quickest).

The OSM enrichment stores every station's coordinates (`coordOnder` / `coordBoven`) and the
nearest named bus stop (`bushalte`), which help to work out a sensible `tijd`.

## Lift status and opening hours

Per lift whether it is open and, where the source says, today's operating hours: from the area's
lift status provider, every 30 minutes (below). The app shows "open 08:30–17:00" or "closed" in
the station picker and at every lift step, warns about closed lifts on a route or day plan, and the
day planner uses today's hours as lift windows. The app fetches the status again every 5 minutes
while it is on screen and keeps the latest on the phone, so it is there offline too.

### Live lift status for European ski areas

Many European areas publish their lift status through a few providers. The planner reads
four of them:
- **Intermaps:** the interactive piste maps of many Austrian, German, Swiss and Italian areas.
  Every map has a JSON feed at `<map>/data`.
- **Infosnow:** Switzerland.
- **Lumiplan:** French snow bulletins, with opening hours.
- **Micado:** SkiWelt and KitzSki.

The parsers are in `tools/lib/liftstatus-providers.mjs`.

- **Which areas** (weekly, `.github/workflows/liftstatus-sources.yml`):
  `tools/liftstatus-sources.mjs` finds candidate sources in four ways: on each area's website
  (from OpenSkiData), by guessing map and station names from area and village names, by
  trying every Infosnow page, and from the Micado sites. Each source belongs to the area
  whose lift names it matches best. An area gets live status when its sources cover at least
  75 % of its named lifts. The result goes into `data/liftstatus/sources.json` and
  `report.md`; the deploy then marks those areas in the area list.
- **The status** (every 30 minutes from 06:00 to 19:00, `.github/workflows/liftstatus-europe.yml`):
  `tools/liftstatus-europe.mjs` writes one file per area with the provider's own lift names,
  open or closed and, where known, the hours. The files are published as the single commit of
  the `liftstatus` branch, replaced on every run, so main and the site are not touched. When
  a source cannot be read, the area keeps its previous file and time. An area made of several
  provider projects that overlap (Ischgl and Samnaun both list the whole Silvretta Arena) keeps
  each lift once: a lift an earlier source already gave is left out; two lifts of one source
  with the same name both stay. GitHub's own schedule started the workflow only once or twice a
  day, hours late, so a run keeps going for almost six hours, fetching every 30 minutes from
  05:00 to 18:00 UTC, and then starts the next run itself (`workflow_dispatch` with its own
  token); a newer run cancels an older one, and a schedule every 3 hours restarts the chain if
  it ever stops. A push to another branch that changes the script or workflow fetches once.
- **On the map:** a lift that today's status says is closed has its code on muted red and its
  line grey and dashed (standing still; red would read as a red piste), on the area map, along a
  route and on the station list's map (`liftClosedNow`, `liftLineStyle` in `map.js`). It takes
  no room, and changes as soon as a newer status comes in (`restyleClosedLifts`). A status from
  an earlier day marks nothing.
- **In the app:** the app reads the file from `raw.githubusercontent.com` (the repository is
  public). It matches the names to the area's lifts with `liftmatch.js`, refreshes every 5
  minutes, and keeps the last status on the phone for offline use. Names are compared without
  accents, type words ("TSD", "8EUB", "Sesselbahn") or map codes ("A", "C3"), with Roman
  numerals as digits; two lifts whose numbers differ are never matched. In the area picker
  every area says "● Live lift status" or "○ No live lift status". Once an area is open, the
  same line sits under its facts at the top, with the time of the last update. From there,
  everything works the same in every area: status in the station picker, warnings, avoiding and the day planner's lift
  hours.

## Avoiding lifts and pistes

Any lift can be skipped by hand, open or closed: **⊘ Avoid lift** in the step menu (below)
adds it to a list (per ski area, kept on the phone) and plans the route again without it; a day being followed is
replanned from the next step. The closed-lifts warning has **Avoid these** for all closed lifts on
the route at once. In both planners the **Route preferences** line then turns red and says how many
("⊘ 2 avoided"), so it is not missed when planning; the list itself, with ✕ to take one off it, is in
Route preferences, with **Clear all** to take them all off at once when there are two or more. If no route is left, the message says so.

**Swipe a step left, or hold it** (the phone gives a short tick when the hold opens the menu;
on an iPhone that needs iOS 18, as Safari has no vibration API), for a short menu: **↻ Replan from here** (day plan: the
steps before it count as done and the rest of the day is planned again from there),
**⊘ Avoid lift** on a lift step and **⊘ Avoid piste** on a piste step (a descent through
several pistes avoids all of them). Avoided pistes are kept per area next to the lifts
(`skiplanner:avoidpiste:<area>`). A tap still ticks a step; scrolling up and down is untouched.

## Accounts and the season pass

Everyone signs in: email address, password, date of birth (16 and over, GDPR art. 8) and
country. The preferences (`skirouter:prefs`, favourite areas, avoided lifts and pistes) go
with the account, so they follow you to another phone. A free account plans quick routes;
the **season pass** (one payment per winter, valid until 30 June; bought from May on it is
for the coming season) adds the **day planner** and **saving days** in the account. **Settings →
Account settings** shows the account: email, date of birth, country, season pass, sign out and
delete account. Saved routes are not listed there: they are in My routes. In the app the paid
account is called **Premium** (bought as a season pass). While payments are on, creating an
account asks **Free or Premium** and lists what each gives; with Premium chosen the app goes to
Account settings right after the account is made, where it is paid (`offerPremiumAfterSignUp`).
Without Premium the **Whole day** tab carries a Premium mark and shows **Premium account needed**:
why, what Premium gives, the price and the button to get it.

How it fits together:

- **Supabase** (auth + Postgres + Edge Functions). `supabase/migrations/` makes the tables
  `profiles`, `payments` and `routes`, with row level security: everyone reads and changes
  only their own rows; the season pass (`profiles.paid_until`) and payments are written by
  the functions alone; saving a day needs a valid pass (checked in the database, not only in
  the app). Signing up creates the profile in the same step and fails under 16.
- **Mollie** (`supabase/functions/checkout`): makes a payment for the signed-in user and sends
  them to Mollie's checkout. Mollie then calls `mollie-webhook`, which fetches the payment from
  Mollie itself (never trusting the call) and, once it is paid, sets `paid_until`. Back in the
  app (`?paid=1`) the app asks for the profile until the pass is there.
- **Right of withdrawal**: the pass starts at once, so before buying the buyer ticks a box
  saying they want that and give up the 14-day right of withdrawal (digital content); the buy
  button only works once it is ticked. The checkout function refuses a payment without it
  (`waiveWithdrawal`) and keeps the moment in `payments.withdrawal_waived_at` and in the Mollie
  payment's metadata, as proof (migration `20261114000000_withdrawal_consent.sql`).
- **Deleting an account** (`supabase/functions/delete-account`, Settings → Account settings →
  Delete my account): deletes the auth user, and with it the profile and saved routes (on delete
  cascade). Payments stay, as Dutch tax law requires keeping financial records for 7 years, but
  without the link to the person: `payments.user_id` becomes null (on delete set null, migration
  `20261128000000_keep_payments.sql`). Such rows are seen by nobody but the service role (the
  policy is `auth.uid() = user_id`). `mollie-webhook` still updates their status (a refund, say)
  but grants no pass. Delete them by hand once they are older than 7 years.
- **Stops on the way** (a route to a destination): **+ Add a stop on the way** under start and
  destination adds a lift to ride or a place to pass (a hut, a viewpoint), up to five, in the
  order added (`quickVia`, `addQuickVia`). The route goes through each in turn, one stretch
  after another (`planQuickPath`); a lift is ridden, from its bottom station to the top. They
  are kept with a saved or recent route (`inputs.via`).
- **Recent routes**: every route to a destination that is planned is kept on the phone, per area,
  the last 8, each once (`pisteday:recent-routes:<area>`, `rememberRecentRoute`); they are under
  Recent in My routes, and the last one comes back when the app is opened again, even with
  nothing ticked (`restoreQuickRoute`). Before, the app kept only the route on screen, and
  brought it back only once a step was ticked.
- **✎ Change** on a route's progress line, saved or not (`changeOpenRoute`): back to the planner
  it was made with, filled in; a saved route opens as "Changing <name>" with Update this route.
- **Searching lifts and places** ignores case, accents and umlauts, typed either way (Hög = Hog =
  Hoeg, ß = ss), and finds the words in any order ("hog alm" finds "Seealm Hög"; `searchHit`).
- **Changing a saved route**: the ⋯ beside a saved route in My routes, or its filled ★ while it is open, opens its own
  menu: **Rename**, **Change plan**, **Save as a copy** (of the route on screen) and **Delete this
  route**. **Change plan** opens it in the Plan tab, in the planner it was made with. A **route to a
  destination** (`editSavedQuick`) opens under *To a destination* with its start and destination and
  "Changing <name>" above them; the Calculate button reads **Update this route** meanwhile
  (`updateEditedQuick`): it plans the route and stores it in the same saved route, under the same
  name, then follows it in Route, with Undo for a moment; **Stop changing** leaves it as it was. A
  **day** plans the day
  again in the Plan tab with its saved settings and shows "Changing <name>": plan it again as you
  like, then **Update this route** (stores the new settings, option and summary in the same saved
  day; migration `20261101000000_change_saved_days.sql` lets users update those columns) or
  **Save as a new route**. Works the same for days kept on the phone without an account.
- **The app** (`account.js`, `config.js`, `vendor/supabase/` = supabase-js 2.118.0, MIT): the
  sign-in screen before anything else, the account screen, the day planner behind the pass.
  The day planner itself still runs in the browser, so the pass is checked by the app; saved
  days are checked by the database. The signed-in account is kept on the phone, so the app
  opens offline on the mountain; preference changes made offline are sent once online.
- With `config.js` left empty, accounts are off and the app works as before, all free. **Save
  this day** then keeps the day on the phone only (`skirouter:local-days`), in the route menu's
  Saved routes and on the empty Route tab. Once accounts are on, the
  first sign-in moves these days into the account.

**Test phase** (now): accounts are on, payments are not. `payments: false` in `config.js`
and `app_settings.payments_on = false` in the database (migration `20261031000000_test_phase.sql`)
mean: everyone signs in, and every signed-in account has what the season pass gives (day
planner, saving days), checked in the database too. No paywall, no buy button; Settings →
Account says "Test phase", and the checkout function refuses to start a payment. To start
charging once Mollie is set up (step 4 below): `update public.app_settings set payments_on = true;`
in the Supabase SQL editor **and** `payments: true` in `config.js`. Season passes already paid
for are not affected either way.

**Setting it up** (once), all from the browser:

1. Create a project at [supabase.com](https://supabase.com), an **EU region** (Pisteday's: West EU, Ireland, `eu-west-1`; named in `privacy.html`), and note
   the database password you choose. Sign the data processing agreement (Settings → Legal).
2. In GitHub, Settings → Secrets and variables → Actions, add three repository secrets:
   `SUPABASE_ACCESS_TOKEN` (supabase.com → Account → Access tokens), `SUPABASE_PROJECT_REF`
   (the `<ref>` in `https://<ref>.supabase.co`) and `SUPABASE_DB_PASSWORD`.
3. Run **Actions → Supabase → Run workflow** (`.github/workflows/supabase.yml`): it makes the
   tables (`supabase db push`), sets `APP_URL` (the repository's GitHub Pages address, e.g.
   `https://pisteday.github.io`; a repository variable `APP_URL` overrides it, for a custom
   domain) and deploys the three Edge Functions. Run it
   again whenever something under `supabase/` changes. (With the
   [Supabase CLI](https://supabase.com/docs/guides/cli) installed locally, the same steps by hand:
   `supabase link --project-ref <ref>`, `supabase db push`, `supabase functions deploy …`.)
4. Mollie (not needed in the test phase): make an account at [mollie.com](https://www.mollie.com) and copy the API key (test
   key `test_…` first, live key `live_…` once Mollie has approved you). Then:
   add `MOLLIE_API_KEY=test_…` and `SEASON_PRICE=9.99` under Supabase → Edge Functions → Secrets
   (or `supabase secrets set …`), then switch the test phase off (above).
5. Supabase → Authentication → URL Configuration: **Site URL** = the app's address
   (`https://pisteday.github.io/Pisteday/`, or `https://pisteday.github.io` once the repository
   is named `pisteday.github.io`), and under Redirect URLs `https://pisteday.github.io/**` (the
   links in the confirmation and password emails go back to the page they were asked from,
   `location.origin + location.pathname`). After a move, remove the old address there.
   Authentication → Emails: set up your own SMTP sender (Supabase's own is for testing only,
   a few emails an hour) and the email texts. For a small test group without your own SMTP:
   Authentication → Sign In / Providers → Email → turn off **Confirm email**; sign-up then signs
   you in straight away (Supabase's own sender only mails the project's team members).
6. Fill in `config.js`: the project URL and the anon key (Settings → API). Both are public by
   design; what they can do is limited by the row level security.
7. Fill in the `[brackets]` in `privacy.html` and `terms.html` and have them checked.

Testing payments: with the `test_` key Mollie's checkout lets you choose the outcome (paid,
failed, …); the pass appears within seconds after "paid".

## Preferences

Personal preferences are on a screen of their own (**Settings → Route preferences**, or the
**Route preferences** line in either planner): piste colours, pace (for the day plan's
times), drag lifts and ski bus, and the lifts avoided in this area. The appearance is under
**Settings → App settings**. They are kept
on the phone for every ski area (`skirouter:prefs`), and with the account when accounts are on, and both planners use them. Back to planning (or ‹ Settings) leaves it; a quick route on screen is planned again with the new preferences.

Under the **Pace** switch only the chosen pace says what it means (tap another to see its own):
**Relaxed** about 7 km/h down the runs (piste times ×1.7) and ~7 min queueing per lift,
**Normal** about 9 km/h (×1.3) and ~5 min, **Sporty** about 12 km/h and ~3 min. The text is
worked out from `DAY_PACES` in `dayplan.js`, so it follows any change there.

### Difficulty and drag lifts

The colours picked under **Difficulty** and the **Drag lifts** switch are preferences, not hard
limits. A piste in another colour, or a
drag lift while the switch is off, costs an extra 120 minutes in the route search
(`UNWANTED_PENALTY`), so a route only takes one when there is no other way. It then says so
above the steps ("Not possible with only your choices, so this uses piste 21a (black)"). The day
planner only skis what you picked, but may use the rest on the way back when nothing else gets
you there, with the same warning. Lifts avoided by hand (above) stay a hard limit.

**Green** runs (OSM `novice`, used in France, Spain, Scandinavia, …) have their own colour; the
Green button only shows in areas that have them. North American double black diamonds do not
come up: the app covers European areas, where `expert` runs are black.

## Where am I (GPS)

In the station picker for a starting point, **Use my location** starts the route where you are:
a short walk to any lift station within 300 m, or — when you are within 80 m of a piste — the rest
of that run to wherever it ends (counted as half the run). Further away, the route starts at the
nearest lift station and says how far it is; more than 5 km away, the app says you are not in the
ski area. Station positions and piste courses come from the OSM enrichment (`coordOnder`,
`coordBoven`, `pisteLijnen`). The browser asks for permission the first time.

## Day planner

The **Day plan** tab plans a whole day: a start station and time, roughly how many
kilometres, and when (and where) to be back. It tries many routes through the lift and
piste network, prefers pistes not skied yet that day, and offers up to three options
with a time for every step. Start, back-by time and kilometres sit on one line under
**🕘 Time & km**, folded to a summary ("09:00–16:00 · 25 km"). The options are only there when
their routes really differ (less than 60% of their pistes shared); one too much like another is
left out, and the line above them says what sets them apart: the route, and with lunch at
*best fit on my route* also a lunch spot of its own. Choosing one keeps them all in view;
**Fold ▴** puts them in one line with the chosen one, tap it to see them again. Above the steps there is
only one message, when the kilometres do not fit the time; closed lifts, lift hours, lunch and
the stops show at the steps themselves. Variety counts per marked piste: a descent through several runs
("31, 52") counts for each of them, so the same slope reached a slightly different way is not
"new" again, and runs without a number go by their name. Laps on one lift get less likely with
every ride, and more than three on the same lift cost the day's score. Times are a guideline: lift ride plus a queue that depends on the chosen pace,
and piste times stretched for short stops. The code is in `dayplan.js`.

With **Lunch** among the stops (and no other stops), the day becomes start → restaurant (around
the chosen time) → end. The planner tries every restaurant on the mountain that fits, or only the one picked
under *Where*, and says which one lies right on the route. It also lists other huts you pass
around lunchtime. Restaurants come from the OpenStreetMap enrichment below; places in the
villages are left out, as are places whose mapped opening hours do not cover your arrival.

### Following a route

In both planners you tap a step once you have done it. A tap also ticks every step before
it, so you can catch up after forgetting. Tap a ticked step to untick it and everything after
it. The quick route shows how many minutes are left. The day plan compares the clock with the
plan and shows whether you are on schedule, ahead or behind. **Replan from here** (hold a step
or swipe it left) plans the rest of the day again from that step, from now, with the km still
to go.
While you scroll through the steps, a bar stays at the top of the screen with the progress: steps done, km and time still to go (and, in the day
plan, ahead or behind, or before starting when you are back; **↻ Replan from here** is in the step menu, see below). There is
no title or separate totals above it: the bar opens the card, to keep it compact.
The Route and Map tabs show no Pisteday header (logo, ski area, live lift status): the route bar is at the top of the screen, so the route gets all the room; closed lifts on the route still show in the route itself. They always open at the top of the page. The map (Map tab) then takes the height from where it starts down to the
tab bar, whatever the size of the phone, so the whole map is in view without scrolling (also after turning the phone). The step you
are at is marked in the list; ticking one still brings the next into view.
Progress is stored on the phone, so a route being followed comes back when the app is
reopened. **Calculate route** and **Plan my day** start afresh with nothing ticked, also when
it is the same route as before.

When the delay carried through to the end of the day means getting back more than 10 minutes
after **Back by**, the day plan warns automatically (once a step is ticked, or within 90 minutes
of the first step; a plan looked at later without ticking anything is not being followed) (checked against the clock every minute, also
without tapping): a red bar in the sticky header and a warning above the steps, both with
**Replan from here**. The phone vibrates once when the warning first appears.

## OpenStreetMap enrichment

`tools/osm-enrich.mjs` adds restaurants and huts and lift opening hours, where mapped, to every
hand-made dataset in `data/areas.json` (built areas get theirs from the build). Only places on the piste are kept: within 80 m of a piste's course
(huts 100 m) or 130 m of a top station. A place within 130 m of a lift station is linked to that
station, otherwise to its piste. Piste ways more than 1.5 km from every lift belong to a
neighbouring area and are ignored.
It reads our own OpenStreetMap extract (`--osm`, see above), placed by the area's lift
stations and runs, and runs in GitHub Actions (`.github/workflows/osm-enrich.yml`) because
cloud sessions cannot reach Geofabrik: start it from **Actions → Enrich ski areas from OSM → Run
workflow**, or push a change to the script on a branch. The workflow commits the
updated data back to that branch.

## Previewing a change

Any static file server works, for example `npx serve .` or `python -m http.server`
inside a cloud session. Service workers need `http://localhost` or HTTPS.
