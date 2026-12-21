// Shared bits for the mockups only: theme, side menu, icons, status words.
const ICONS = {
  bolt: '<path d="M13 2 4 14h7l-1 8 9-12h-7z"/>',
  home: '<path d="M3 11 12 3l9 8M5 10v10h14V10"/>',
  bell: '<path d="M6 16V10a6 6 0 0 1 12 0v6l2 2H4zM10 21h4"/>',
  chat: '<path d="M4 5h16v11H9l-5 4z"/>',
  theme: '<circle cx="12" cy="12" r="8"/><path d="M12 4v16"/>',
  check: '<circle cx="12" cy="12" r="9"/><path d="m8 12 3 3 5-6"/>',
  plug: '<path d="M9 3v5M15 3v5M6 8h12v3a6 6 0 0 1-12 0zM12 17v4"/>',
  pause: '<circle cx="12" cy="12" r="9"/><path d="M10 9v6M14 9v6"/>',
  alert: '<path d="M12 3 2 20h20zM12 10v4M12 17h.01"/>',
  offline: '<circle cx="12" cy="12" r="9"/><path d="m6 6 12 12"/>',
  clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  tool: '<path d="M14 6a4 4 0 0 0 5 5l-9 9-4-4z"/>',
};
const icon = (name) => `<svg class="i" viewBox="0 0 24 24" aria-hidden="true">${ICONS[name]}</svg>`;

// Every OCPP status in plain words (plus Offline): [words, colour, icon].
const STATUS = {
  Available: ["Ready", "ok", "check"],
  Preparing: ["Plugged in, not charging yet", "warn", "plug"],
  Charging: ["Charging", "power", "bolt"],
  SuspendedEV: ["Paused by the car", "warn", "pause"],
  SuspendedEVSE: ["Paused by the charger", "warn", "pause"],
  Finishing: ["Finished, still plugged in", "warn", "plug"],
  Reserved: ["Reserved", "warn", "clock"],
  Unavailable: ["Out of service", "off", "tool"],
  Faulted: ["Fault", "bad", "alert"],
  Offline: ["Offline", "off", "offline"],
};
const badge = (key) => {
  const [words, tone, name] = STATUS[key];
  return `<span class="status ${tone}">${icon(name)}<span>${words}</span></span>`;
};

const root = document.documentElement;
const wanted = new URLSearchParams(location.search).get("theme");
root.dataset.theme = wanted || "light";

const page = document.body.dataset.page;
const nav = document.querySelector(".nav");
if (nav) {
  const link = (href, name, label) =>
    `<a href="${href}" ${page === label ? 'aria-current="page"' : ""}>${icon(name)}${label}</a>`;
  nav.innerHTML = `<div class="brand">${icon("bolt")}ChargeOps</div>` +
    link("home.html", "home", "Home") + link("charger.html", "plug", "Chargers") +
    link("session.html", "bolt", "Sessions") + link("alerts.html", "bell", "Alerts") +
    link("ask.html", "chat", "Ask") + `<span class="spacer"></span>` +
    `<button type="button" id="theme">${icon("theme")}Theme</button>`;
  document.getElementById("theme").onclick = () => {
    root.dataset.theme = root.dataset.theme === "dark" ? "light" : "dark";
  };
}
document.querySelectorAll("[data-icon]").forEach((el) => el.insertAdjacentHTML("afterbegin", icon(el.dataset.icon)));
document.querySelectorAll("[data-status]").forEach((el) => (el.innerHTML = badge(el.dataset.status)));
document.addEventListener("keydown", (event) => {
  if ((event.ctrlKey || event.metaKey) && event.key.toLowerCase() === "k") {
    event.preventDefault();
    const box = document.getElementById("q");
    if (box) box.focus();
    else location.href = "ask.html";
  }
});

// ----- Futuristic layer: live strip, pointer light, count-up, staggered panels -----
const calm = matchMedia("(prefers-reduced-motion: reduce)").matches;
const main = document.querySelector(".shell main");
if (main && page !== "Ask") {
  main.insertAdjacentHTML("afterbegin", `<div class="live"><i></i>Live · sample network<time></time></div>`);
  const clock = main.querySelector(".live time");
  const tick = () => (clock.textContent = new Date().toLocaleTimeString("en-GB"));
  tick();
  setInterval(tick, 1000);
}
document.querySelectorAll("main > *").forEach((el, i) => el.style.setProperty("--n", i));
document.addEventListener("pointermove", (event) => {
  const panel = event.target.closest?.(".card, .tile");
  if (!panel) return;
  const box = panel.getBoundingClientRect();
  panel.style.setProperty("--mx", `${event.clientX - box.left}px`);
  panel.style.setProperty("--my", `${event.clientY - box.top}px`);
});
document.querySelectorAll("[data-count]").forEach((el) => {
  const target = Number(el.dataset.count);
  const show = (v) => (el.textContent = `${el.dataset.pre || ""}${Math.round(v).toLocaleString("en-IN")}${el.dataset.post || ""}`);
  if (calm) return show(target);
  const start = performance.now();
  const step = (now) => {
    const done = Math.min(1, (now - start) / 1200);
    show(target * (1 - (1 - done) ** 3));
    if (done < 1) requestAnimationFrame(step);
  };
  requestAnimationFrame(step);
});
