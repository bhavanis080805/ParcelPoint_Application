"use strict";

const {
  capacities,
  initialParcels,
  summarize,
  zoneOccupancy,
  filterParcels,
  registerParcel,
  toggleCollection
} = ParcelPoint;

const el = id => document.getElementById(id);
const key = "parcelpoint-parcels-v1";

let parcels = initialParcels();

try {
  const raw = localStorage.getItem(key);

  if (raw) {
    const x = JSON.parse(raw);

    if (
      Array.isArray(x) &&
      x.every(p =>
        p &&
        ["id", "label", "zone", "type", "status"]
          .every(k => typeof p[k] === "string") &&
        Object.hasOwn(capacities, p.zone) &&
        ["Awaiting", "Collected"].includes(p.status) &&
        ["Box", "Envelope", "Other"].includes(p.type)
      ) &&
      Object.entries(capacities).every(([z, c]) =>
        x.filter(p => p.zone === z && p.status === "Awaiting").length <= c
      )
    ) {
      parcels = x;
    }
  }
} catch {}

function save() {
  try {
    localStorage.setItem(key, JSON.stringify(parcels));
  } catch {
    el("message").textContent =
      "Storage unavailable; changes last until reload.";
  }
}

function make(tag, cls, value) {
  const n = document.createElement(tag);

  if (cls) n.className = cls;
  if (value !== undefined) n.textContent = value;

  return n;
}

function renderOccupancy() {
  const container = el("occupancy");
  container.replaceChildren();

  for (const zone of zoneOccupancy(parcels)) {
    const card = make(
      "article",
      "occupancy-card " + zone.status.toLowerCase()
    );

    const heading = make("div", "occupancy-heading");

    heading.append(
      make("h3", "", zone.zone),
      make(
        "span",
        "occupancy-status " + zone.status.toLowerCase(),
        zone.status
      )
    );

    const meter = make("div", "occupancy-meter");
    meter.setAttribute("role", "progressbar");
    meter.setAttribute("aria-label", zone.zone + " utilization");
    meter.setAttribute("aria-valuemin", "0");
    meter.setAttribute("aria-valuemax", "100");
    meter.setAttribute(
      "aria-valuenow",
      String(Math.round(zone.utilization))
    );

    const fill = make("div", "occupancy-meter-fill");
    fill.style.width = Math.min(zone.utilization, 100) + "%";
    meter.append(fill);

    card.append(
      heading,
      make(
        "p",
        "occupancy-count",
        zone.occupied + " / " + zone.capacity + " occupied"
      ),
      meter,
      make(
        "p",
        "occupancy-meta",
        zone.available + " spaces available · " +
        zone.utilization.toFixed(1) + "% utilized"
      )
    );

    container.append(card);
  }
}

function render() {
  const totals = summarize(parcels);

  for (const k of ["total", "awaiting", "collected"]) {
    el(k).textContent = totals[k];
  }

  // Occupancy always uses all parcels, not the filtered list.
  renderOccupancy();

  const visible = filterParcels(
    parcels,
    el("zone").value,
    el("search").value,
    el("awaiting-only").checked
  );

  el("visible-count").textContent =
    "Showing " + visible.length + " of " + parcels.length + " parcels";

  el("parcels").replaceChildren();

  if (!visible.length) {
    el("parcels").append(
      make("p", "muted", "No matching parcels.")
    );
  }

  for (const p of visible) {
    const card = make("article", "parcel");
    const details = make("div");
    const tags = make("div", "tags");

    tags.append(
      make("span", "tag", p.zone),
      make("span", "tag", p.type),
      make(
        "span",
        "tag " + p.status.toLowerCase(),
        p.status === "Awaiting" ? "Awaiting pickup" : "Collected"
      )
    );

    details.append(
      tags,
      make("h3", "", p.label),
      make("p", "", p.id)
    );

    const action = make(
      "button",
      p.status === "Collected" ? "secondary" : "",
      p.status === "Awaiting" ? "Mark collected" : "Undo collection"
    );

    action.type = "button";
    action.setAttribute(
      "aria-label",
      action.textContent + " " + p.id
    );

    action.addEventListener("click", () => {
      try {
        parcels = toggleCollection(parcels, p.id);
        el("message").textContent = p.id + " updated.";
        save();
        render();
      } catch (e) {
        el("message").textContent = e.message;
      }
    });

    card.append(details, action);
    el("parcels").append(card);
  }
}

el("arrival").addEventListener("submit", e => {
  e.preventDefault();

  try {
    parcels = registerParcel(parcels, {
      label: el("label").value,
      zone: el("new-zone").value,
      type: el("type").value
    });

    el("message").textContent =
      "Parcel " + parcels.at(-1).id + " registered.";

    el("arrival").reset();
    save();
    render();
  } catch (err) {
    el("message").textContent = err.message;
  }
});

el("zone").addEventListener("change", render);
el("search").addEventListener("input", render);
el("awaiting-only").addEventListener("change", render);

el("reset").addEventListener("click", () => {
  parcels = initialParcels();

  el("zone").value = "";
  el("search").value = "";
  el("awaiting-only").checked = false;
  el("arrival").reset();
  el("message").textContent = "Demo reset.";

  save();
  render();
});

// Display application version and deployment release number.
fetch("version.json", {cache: "no-store"})
  .then(r => {
    if (!r.ok) throw Error("Version information unavailable");
    return r.json();
  })
  .then(v => {
    el("version").textContent =
      "Version " + (v.version || "—");

    const match = (v.build || "").match(/^v(\d+)-/);
    const release = match ? match[1] : "—";

    el("release").textContent = "Release " + release;
  })
  .catch(() => {
    el("version").textContent = "Version unavailable";
    el("release").textContent = "Release unavailable";
  });

render();
