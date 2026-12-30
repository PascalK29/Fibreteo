const API_BASE = "/api/v1";

let mapInstance = null;
let mapZonesLayer = null;
let speedChartInstance = null;
let preventedChartInstance = null;

let cachedOverview = null;
let cachedWeather = null;
let cachedAlerts = [];
let cachedTechs = [];
let currentFeaturedAlertId = null;

const WEATHER_STYLE = {
  GREEN:  { color: "#16a34a", fill: "#22c55e", label: "Zone stable" },
  ORANGE: { color: "#d97706", fill: "#f59e0b", label: "Zone dégradée" },
  RED:    { color: "#dc2626", fill: "#ef4444", label: "Zone en panne" },
};

// Polygones realistes des 14 communes du Grand Abidjan pour un rendu cartographique fidele a la maquette
const ZONE_POLYGONS = {
  abobo:        [[5.452, -4.052], [5.456, -3.988], [5.394, -3.984], [5.388, -4.042]],
  anyama:       [[5.525, -4.085], [5.525, -4.012], [5.468, -4.012], [5.468, -4.085]],
  yopougon:     [[5.378, -4.128], [5.376, -4.046], [5.302, -4.048], [5.305, -4.128]],
  songon:       [[5.352, -4.285], [5.352, -4.198], [5.286, -4.198], [5.286, -4.285]],
  adjame:       [[5.372, -4.040], [5.372, -4.006], [5.334, -4.006], [5.334, -4.040]],
  attecoube:    [[5.362, -4.054], [5.362, -4.032], [5.320, -4.032], [5.320, -4.054]],
  cocody:       [[5.398, -4.010], [5.398, -3.938], [5.326, -3.942], [5.330, -4.008]],
  bingerville:  [[5.390, -3.928], [5.390, -3.845], [5.324, -3.845], [5.324, -3.928]],
  plateau:      [[5.336, -4.034], [5.336, -4.008], [5.311, -4.008], [5.311, -4.034]],
  treichville:  [[5.312, -4.022], [5.312, -3.992], [5.284, -3.992], [5.284, -4.022]],
  marcory:      [[5.315, -3.992], [5.315, -3.964], [5.286, -3.964], [5.286, -3.992]],
  koumassi:     [[5.312, -3.964], [5.312, -3.930], [5.282, -3.930], [5.282, -3.964]],
  "port-bouet": [[5.278, -3.972], [5.276, -3.880], [5.242, -3.880], [5.244, -3.972]],
  "grand-bassam": [[5.242, -3.790], [5.242, -3.695], [5.188, -3.695], [5.188, -3.790]],
};

function initialsOf(name) {
  return (name || "MO")
    .split(" ")
    .filter(Boolean)
    .slice(0, 2)
    .map((p) => p[0].toUpperCase())
    .join("");
}

function updateLiveClock() {
  const now = new Date();
  const formatted = now.toLocaleDateString("fr-FR", {
    weekday: "long",
    day: "numeric",
    month: "long",
    year: "numeric",
  });
  const time = now.toLocaleTimeString("fr-FR", { hour: "2-digit", minute: "2-digit" });
  const cap = formatted.charAt(0).toUpperCase() + formatted.slice(1);
  document.getElementById("live-datetime").textContent =
    `Vue d'ensemble du réseau Moov Fibre · Abidjan | ${cap} · ${time}`;
}

function statusPill(status) {
  if (status === "EN_SECOURS") return `<span class="pill-green">● En secours</span>`;
  if (status === "BASCULEMENT") return `<span class="pill-orange">Basculement...</span>`;
  if (status === "EN_LIGNE") return `<span class="pill-blue">● En ligne</span>`;
  if (status === "GREEN" || status === "DISPONIBLE") return `<span class="pill-green">● ${status === "GREEN" ? "Stable" : "Disponible"}</span>`;
  if (status === "ORANGE" || status === "ASSIGNED" || status === "EN_INTERVENTION") return `<span class="pill-orange">● ${status.replace("_", " ")}</span>`;
  if (status === "RED" || status === "CRITIQUE" || status === "OPEN") return `<span class="pill-red">● ${status === "RED" ? "En panne" : status}</span>`;
  return `<span class="pill-blue">${status}</span>`;
}

function bvCodeClass(status) {
  if (status === "EN_SECOURS") return "bv-code bv-green";
  if (status === "BASCULEMENT") return "bv-code bv-amber";
  return "bv-code bv-blue";
}

function showSection(sectionId) {
  const normalized = sectionId === "map" || sectionId === "vbox" ? "overview" : sectionId;
  document.querySelectorAll(".section-view").forEach((sec) => {
    sec.classList.toggle("hidden", sec.id !== `section-${normalized}`);
  });
  document.querySelectorAll(".nav-item").forEach((btn) => {
    btn.classList.toggle("active", btn.dataset.section === sectionId);
  });
  if (normalized === "overview" && mapInstance) {
    setTimeout(() => mapInstance.invalidateSize(), 120);
  }
}

function initUI() {
  updateLiveClock();
  setInterval(updateLiveClock, 30000);

  document.querySelectorAll(".nav-item").forEach((btn) => {
    btn.addEventListener("click", () => {
      const sec = btn.dataset.section;
      if (sec === "map") {
        showSection("map");
        document.querySelector(".map-card").scrollIntoView({ behavior: "smooth" });
      } else if (sec === "vbox") {
        showSection("vbox");
        document.getElementById("vbox-clients-body").scrollIntoView({ behavior: "smooth" });
      } else {
        showSection(sec);
      }
    });
  });

  document.getElementById("btn-see-network").addEventListener("click", () => {
    showSection("overview");
    document.querySelector(".map-card").scrollIntoView({ behavior: "smooth" });
  });
  document.getElementById("btn-bell").addEventListener("click", () => showSection("alerts"));
  document.getElementById("btn-view-full-analysis").addEventListener("click", () => showSection("alerts"));
  document.getElementById("btn-all-clients").addEventListener("click", () => showSection("clients"));
  document.getElementById("btn-all-techs").addEventListener("click", () => showSection("technicians"));
  document.getElementById("btn-sim-tick").addEventListener("click", runSimulationTick);
  document.getElementById("btn-notify-clients").addEventListener("click", notifyFeaturedClients);
  document.getElementById("alerts-severity-filter").addEventListener("change", renderAllAlertsTable);

  document.getElementById("btn-expand-map").addEventListener("click", () => {
    const frame = document.querySelector(".map-frame");
    frame.classList.toggle("expanded");
    setTimeout(() => mapInstance && mapInstance.invalidateSize(), 180);
  });

  document.getElementById("vbox-master-switch").addEventListener("change", (e) => {
    document.getElementById("vbox-master-label").textContent = e.target.checked ? "Actif" : "En pause";
  });

  document.getElementById("global-search").addEventListener("input", (e) => {
    renderVboxClients(e.target.value);
  });

  // Modal Nouvelle intervention
  const modal = document.getElementById("intervention-modal");
  document.getElementById("btn-open-modal").addEventListener("click", () => {
    populateModalSelects();
    modal.classList.remove("hidden");
  });
  document.getElementById("btn-close-modal").addEventListener("click", () => modal.classList.add("hidden"));
  document.getElementById("btn-cancel-modal").addEventListener("click", () => modal.classList.add("hidden"));
  document.getElementById("btn-confirm-modal").addEventListener("click", async () => {
    const alertId = Number(document.getElementById("modal-alert-select").value);
    const techId = Number(document.getElementById("modal-tech-select").value);
    if (alertId) {
      await assignTechnician(alertId, techId || null);
      modal.classList.add("hidden");
    }
  });
}

function populateModalSelects() {
  const alertSel = document.getElementById("modal-alert-select");
  alertSel.innerHTML = cachedAlerts
    .map((a) => `<option value="${a.id}">${a.priority_code} · ${a.zone_name} : ${a.title}</option>`)
    .join("");
  const techSel = document.getElementById("modal-tech-select");
  techSel.innerHTML = cachedTechs
    .map((t) => `<option value="${t.id}">${t.full_name} (${t.team_name} · ${t.availability_status})</option>`)
    .join("");
}

function initMap() {
  if (mapInstance) return;
  mapInstance = L.map("abidjan-map", { zoomControl: false }).setView([5.338, -3.998], 11);
  L.tileLayer("https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png", {
    attribution: "&copy; OpenStreetMap &copy; CARTO",
    subdomains: "abcd",
    maxZoom: 18,
  }).addTo(mapInstance);
  mapZonesLayer = L.layerGroup().addTo(mapInstance);
}

function renderMapZones(weatherData) {
  initMap();
  mapZonesLayer.clearLayers();

  document.getElementById("map-nodes-pill").textContent =
    `${weatherData.total_nodes} noeuds · ${weatherData.online_ratio_pct}% en ligne`;
  document.getElementById("sidebar-coverage").textContent =
    `Couverture ${weatherData.online_ratio_pct}% · ${weatherData.total_zones} communes`;

  weatherData.zones.forEach((z) => {
    const st = WEATHER_STYLE[z.current_weather] || WEATHER_STYLE.GREEN;
    const coords = ZONE_POLYGONS[z.slug];
    let shape;

    if (coords) {
      shape = L.polygon(coords, {
        color: st.color,
        fillColor: st.fill,
        fillOpacity: z.current_weather === "RED" ? 0.44 : 0.32,
        weight: 1.6,
      });
    } else {
      shape = L.circle([z.latitude, z.longitude], {
        color: st.color,
        fillColor: st.fill,
        fillOpacity: 0.34,
        weight: 1.6,
        radius: 1500,
      });
    }

    const marker = L.circleMarker([z.latitude, z.longitude], {
      radius: z.current_weather === "RED" ? 6.5 : 4.5,
      color: "#ffffff",
      weight: 2,
      fillColor: st.color,
      fillOpacity: 1,
    });

    marker.bindTooltip(z.name, {
      permanent: ["abobo", "yopougon", "cocody", "plateau", "treichville", "marcory", "koumassi", "port-bouet", "anyama"].includes(z.slug),
      direction: "right",
      offset: [6, 0],
      className: "zone-pill-label",
    });

    const onSelect = () => {
      document.getElementById("selected-zone-bar").innerHTML = `
        <div><strong>${z.name}</strong> ${statusPill(z.current_weather)}</div>
        <div>Débit : <strong>${z.current_download_mbps} Mbps</strong> · Latence : <strong>${z.current_latency_ms} ms</strong> · Saturation : <strong>${z.current_saturation_pct}%</strong> · Abonnés : <strong>${z.subscriber_count.toLocaleString("fr-FR")}</strong></div>
      `;
    };

    shape.on("click", onSelect);
    marker.on("click", onSelect);
    shape.addTo(mapZonesLayer);
    marker.addTo(mapZonesLayer);
  });
}

function renderOverview(data) {
  cachedOverview = data;
  const k = data.kpis;

  document.getElementById("kpi-speed").textContent = Math.round(k.average_download_mbps);
  document.getElementById("kpi-speed-delta").textContent = `+${String(k.download_delta_pct).replace(".", ",")}%`;
  document.getElementById("kpi-prevented").textContent = k.prevented_outages_month;
  document.getElementById("kpi-backup").textContent = k.backup_clients_count.toLocaleString("fr-FR");
  document.getElementById("kpi-outages").textContent = k.active_outages_count;
  document.getElementById("nav-alerts-count").textContent = k.active_outages_count;
  document.getElementById("bell-count").textContent = Math.min(9, k.active_outages_count);
  document.getElementById("nav-clients-count").textContent = k.total_subscribers.toLocaleString("fr-FR");
  document.getElementById("btn-all-clients").textContent = `Voir tous les clients (${k.total_subscribers.toLocaleString("fr-FR")}) ›`;
  document.getElementById("prevented-chart-badge").textContent = `● ${k.prevented_outages_month} ce mois-ci`;

  // Panneau alerte panne prevue
  const fa = data.featured_alert;
  if (fa) {
    currentFeaturedAlertId = fa.id;
    const prob = Math.round(fa.failure_probability_pct);
    document.getElementById("fa-title").textContent = fa.title;
    document.getElementById("fa-sub").textContent = `Secteur ${fa.zone_name} · Noeud ${fa.node_code}`;
    document.getElementById("fa-desc").textContent = fa.description;
    document.getElementById("fa-prob").textContent = `${prob}%`;
    document.getElementById("fa-horizon").textContent = `${fa.horizon_hours}h`;
    document.getElementById("fa-impact").textContent = `${fa.estimated_impacted} clients`;

    const circumference = 94.2;
    const offset = circumference - (circumference * prob) / 100;
    document.getElementById("fa-donut-arc").setAttribute("stroke-dashoffset", offset.toFixed(1));
  }

  renderVboxClients("");
  renderDispatchQueue(data.dispatch_queue);
  renderCharts(data.daily_speed_trend, data.weekly_prevented);
}

function renderVboxClients(query) {
  if (!cachedOverview) return;
  const q = (query || "").trim().toLowerCase();
  const rows = cachedOverview.vbox_clients.filter(
    (c) => !q || c.full_name.toLowerCase().includes(q) || c.zone_name.toLowerCase().includes(q) || c.virtual_box_code.toLowerCase().includes(q)
  );

  document.getElementById("vbox-clients-body").innerHTML = rows
    .slice(0, 5)
    .map(
      (c, i) => `
      <tr>
        <td>
          <div class="client-cell">
            <span class="mini-avatar av-${i % 5}">${initialsOf(c.full_name)}</span>
            <strong>${c.full_name}</strong>
          </div>
        </td>
        <td>${c.zone_name} · ${c.plan_name}</td>
        <td><span class="${bvCodeClass(c.status)}">${c.virtual_box_code}</span></td>
        <td>${statusPill(c.status)}</td>
      </tr>`
    )
    .join("");

  document.getElementById("full-clients-body").innerHTML = cachedOverview.vbox_clients
    .map(
      (c, i) => `
      <tr>
        <td>
          <div class="client-cell">
            <span class="mini-avatar av-${i % 5}">${initialsOf(c.full_name)}</span>
            <strong>${c.full_name}</strong>
          </div>
        </td>
        <td>${c.zone_name} · ${c.plan_name}</td>
        <td><span class="${bvCodeClass(c.status)}">${c.virtual_box_code}</span></td>
        <td>${c.consumed_gb} / ${c.backup_quota_gb} Go</td>
        <td>${statusPill(c.status)}</td>
      </tr>`
    )
    .join("");
}

function renderDispatchQueue(items) {
  document.getElementById("dispatch-list").innerHTML = items
    .map((item) => {
      const prio = item.priority_code || "P3";
      return `
        <div class="dispatch-row">
          <div class="dispatch-left">
            <span class="prio-square prio-${prio}">${prio}</span>
            <div class="tech-avatar">${initialsOf(item.full_name)}</div>
            <div class="tech-info">
              <div class="tech-name">${item.full_name}</div>
              <div class="tech-team">${item.team_name} · ${item.base_zone_name}</div>
              <span class="tech-issue-pill issue-${prio}">${item.issue_summary || ""}</span>
            </div>
          </div>
          <div class="dispatch-right">
            <div class="tech-dist">${item.distance_km != null ? String(item.distance_km).replace(".", ",") : "--"} km</div>
            <button class="btn-assign" onclick="assignTechnician(${item.recommended_alert_id}, ${item.technician_id})">Assigner</button>
          </div>
        </div>`;
    })
    .join("");
}

function renderCharts(speedPoints, preventedPoints) {
  const speedCtx = document.getElementById("speedChart").getContext("2d");
  if (speedChartInstance) speedChartInstance.destroy();
  const grad = speedCtx.createLinearGradient(0, 0, 0, 120);
  grad.addColorStop(0, "rgba(14, 99, 224, 0.28)");
  grad.addColorStop(1, "rgba(14, 99, 224, 0.02)");

  speedChartInstance = new Chart(speedCtx, {
    type: "line",
    data: {
      labels: speedPoints.map((p) => p.date_label),
      datasets: [
        {
          data: speedPoints.map((p) => p.avg_download_mbps),
          borderColor: "#0e63e0",
          backgroundColor: grad,
          borderWidth: 2,
          fill: true,
          tension: 0.35,
          pointRadius: 2.5,
          pointBackgroundColor: "#0e63e0",
        },
      ],
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: { legend: { display: false } },
      scales: {
        x: { grid: { display: false }, ticks: { font: { size: 10 }, color: "#94a3b8" } },
        y: { beginAtZero: true, grid: { color: "#f1f5f9" }, ticks: { font: { size: 10 }, color: "#94a3b8", maxTicksLimit: 4 } },
      },
    },
  });

  const prevCtx = document.getElementById("preventedChart").getContext("2d");
  if (preventedChartInstance) preventedChartInstance.destroy();
  preventedChartInstance = new Chart(prevCtx, {
    type: "bar",
    data: {
      labels: preventedPoints.map((p) => p.week_label),
      datasets: [
        {
          data: preventedPoints.map((p) => p.count),
          backgroundColor: ["#2563eb", "#2563eb", "#2563eb", "#f97316"],
          borderRadius: 6,
          barThickness: 20,
        },
      ],
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: { legend: { display: false } },
      scales: {
        x: { grid: { display: false }, ticks: { font: { size: 10 }, color: "#94a3b8" } },
        y: { beginAtZero: true, grid: { color: "#f1f5f9" }, ticks: { font: { size: 10 }, color: "#94a3b8", maxTicksLimit: 4 } },
      },
    },
  });
}

function renderAllAlertsTable() {
  const filter = document.getElementById("alerts-severity-filter").value;
  const rows = cachedAlerts.filter((a) => filter === "ALL" || a.severity === filter);
  document.getElementById("all-alerts-body").innerHTML = rows
    .map(
      (a) => `
      <tr>
        <td><span class="prio-square prio-${a.priority_code}" style="width:auto;padding:0 8px;">${a.priority_code} · ${Math.round(a.priority_score)}</span></td>
        <td><strong>${a.zone_name}</strong><br/><span class="tech-team">${a.node_code}</span></td>
        <td><strong>${a.title}</strong><br/><span class="tech-team">${a.description}</span></td>
        <td>${a.estimated_impacted} abonnés</td>
        <td>${a.recommended_technician_name || "--"} (${a.recommended_distance_km ?? "--"} km)</td>
        <td>${statusPill(a.status)}</td>
        <td>
          ${
            a.assigned_technician_name
              ? `<span class="pill-green">${a.assigned_technician_name}</span>`
              : `<button class="btn-assign" onclick="assignTechnician(${a.id}, ${a.recommended_technician_id})">Assigner</button>`
          }
        </td>
      </tr>`
    )
    .join("");
}

function renderTechniciansTable(techs) {
  cachedTechs = techs;
  document.getElementById("technicians-body").innerHTML = techs
    .map(
      (t) => `
      <tr>
        <td>
          <div class="client-cell">
            <span class="mini-avatar av-0">${initialsOf(t.full_name)}</span>
            <strong>${t.full_name}</strong>
          </div>
        </td>
        <td>${t.team_name}</td>
        <td>${t.base_zone_name}</td>
        <td>${t.specialty}</td>
        <td>${t.active_interventions}</td>
        <td>${statusPill(t.availability_status)}</td>
      </tr>`
    )
    .join("");
}

function renderZoneStatsTable(stats) {
  document.getElementById("zone-stats-body").innerHTML = stats
    .map(
      (s) => `
      <tr>
        <td><strong>${s.name}</strong></td>
        <td>${s.profile_type}</td>
        <td>${statusPill(s.current_weather)}</td>
        <td><strong>${s.avg_download_24h_mbps} Mbps</strong></td>
        <td>${s.avg_latency_24h_ms} ms</td>
        <td>${s.avg_saturation_24h_pct}%</td>
        <td>${s.availability_7d_pct}%</td>
        <td>${s.subscriber_count.toLocaleString("fr-FR")}</td>
        <td>${s.incidents_count}</td>
      </tr>`
    )
    .join("");
}

async function assignTechnician(alertId, technicianId) {
  const res = await fetch(`${API_BASE}/admin/interventions/assign`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ alert_id: alertId, technician_id: technicianId }),
  });
  if (res.ok) {
    await loadAllData();
  }
}

async function notifyFeaturedClients() {
  if (!currentFeaturedAlertId) return;
  const res = await fetch(`${API_BASE}/alerts/${currentFeaturedAlertId}/notify-clients`, { method: "POST" });
  if (res.ok) {
    const data = await res.json();
    document.getElementById("notify-feedback").textContent = data.message;
  }
}

async function runSimulationTick() {
  const lbl = document.getElementById("last-update-label");
  lbl.textContent = "Actualisation...";
  await fetch(`${API_BASE}/admin/simulate/tick`, { method: "POST" });
  await loadAllData();
  lbl.textContent = "Mise à jour à l'instant";
}

async function loadAllData() {
  const [overviewRes, weatherRes, alertsRes, techsRes, statsRes] = await Promise.all([
    fetch(`${API_BASE}/admin/overview`),
    fetch(`${API_BASE}/zones/weather`),
    fetch(`${API_BASE}/alerts`),
    fetch(`${API_BASE}/admin/technicians`),
    fetch(`${API_BASE}/admin/stats/zones`),
  ]);

  const overview = await overviewRes.json();
  cachedWeather = await weatherRes.json();
  cachedAlerts = await alertsRes.json();
  const techs = await techsRes.json();
  const stats = await statsRes.json();

  renderOverview(overview);
  renderMapZones(cachedWeather);
  renderAllAlertsTable();
  renderTechniciansTable(techs);
  renderZoneStatsTable(stats);
}

initUI();
loadAllData();
