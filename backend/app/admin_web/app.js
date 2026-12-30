const API_BASE = "/api/v1";

let mapInstance = null;
let mapMarkersLayer = null;
let speedChartInstance = null;
let preventedChartInstance = null;

let cachedOverview = null;
let cachedWeather = null;
let cachedAlerts = [];
let currentFeaturedAlertId = null;

const WEATHER_COLOR = {
  GREEN: "#16a34a",
  ORANGE: "#f59e0b",
  RED: "#dc2626",
};

const WEATHER_LABEL = {
  GREEN: "Stable",
  ORANGE: "Dégradée",
  RED: "En panne",
};

function statusBadgeHtml(status) {
  if (status === "GREEN" || status === "EN_LIGNE" || status === "DISPONIBLE") {
    return `<span class="pill-green">${status.replace("_", " ")}</span>`;
  }
  if (status === "EN_SECOURS") {
    return `<span class="pill-green">En secours</span>`;
  }
  if (status === "ORANGE" || status === "BASCULEMENT" || status === "EN_INTERVENTION" || status === "ASSIGNED") {
    return `<span class="pill-orange">${status.replace("_", " ")}</span>`;
  }
  if (status === "RED" || status === "CRITIQUE" || status === "OPEN") {
    return `<span class="pill-red">${status.replace("_", " ")}</span>`;
  }
  return `<span class="pill-blue">${status}</span>`;
}

function initNavigation() {
  document.querySelectorAll(".nav-item").forEach((btn) => {
    btn.addEventListener("click", () => {
      const target = btn.dataset.section;
      document.querySelectorAll(".nav-item").forEach((b) => b.classList.remove("active"));
      btn.classList.add("active");
      document.querySelectorAll(".section-view").forEach((sec) => {
        sec.classList.toggle("hidden", sec.id !== `section-${target}`);
      });
      if (target === "overview" && mapInstance) {
        setTimeout(() => mapInstance.invalidateSize(), 120);
      }
    });
  });

  document.getElementById("btn-refresh-all").addEventListener("click", loadAllData);
  document.getElementById("btn-sim-tick").addEventListener("click", runSimulationTick);
  document.getElementById("btn-notify-clients").addEventListener("click", notifyFeaturedClients);
  document.getElementById("alerts-severity-filter").addEventListener("change", renderAllAlertsTable);
  document.getElementById("global-search").addEventListener("input", (e) => {
    renderVboxClients(e.target.value);
  });
}

function initMap() {
  if (mapInstance) return;
  mapInstance = L.map("abidjan-map").setView([5.336, -4.005], 11);
  L.tileLayer("https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png", {
    attribution: "&copy; OpenStreetMap",
    maxZoom: 17,
  }).addTo(mapInstance);
  mapMarkersLayer = L.layerGroup().addTo(mapInstance);
}

function renderMapZones(weatherData) {
  initMap();
  mapMarkersLayer.clearLayers();

  document.getElementById("map-nodes-pill").textContent =
    `${weatherData.total_nodes} noeuds | ${weatherData.online_ratio_pct}% en ligne`;
  document.getElementById("sidebar-coverage").textContent =
    `Couverture ${weatherData.online_ratio_pct}% | ${weatherData.total_zones} communes`;

  weatherData.zones.forEach((z) => {
    const color = WEATHER_COLOR[z.current_weather] || "#16a34a";
    const circle = L.circle([z.latitude, z.longitude], {
      color,
      fillColor: color,
      fillOpacity: 0.32,
      weight: 2,
      radius: z.slug === "yopougon" || z.slug === "cocody" || z.slug === "abobo" ? 2100 : 1450,
    });

    circle.bindTooltip(
      `<strong>${z.name}</strong><br/>${WEATHER_LABEL[z.current_weather]} | ${z.current_download_mbps} Mbps`,
      { direction: "top" }
    );

    circle.on("click", () => {
      const bar = document.getElementById("selected-zone-bar");
      bar.innerHTML = `
        <div><strong>${z.name}</strong> ${statusBadgeHtml(z.current_weather)}</div>
        <div>Débit : <strong>${z.current_download_mbps} Mbps</strong> | Latence : <strong>${z.current_latency_ms} ms</strong> | Saturation : <strong>${z.current_saturation_pct}%</strong> | Abonnés : <strong>${z.subscriber_count}</strong></div>
      `;
    });

    circle.addTo(mapMarkersLayer);
  });
}

function renderOverview(data) {
  cachedOverview = data;
  const k = data.kpis;

  document.getElementById("kpi-speed").textContent = Math.round(k.average_download_mbps);
  document.getElementById("kpi-speed-delta").textContent = `+${k.download_delta_pct}%`;
  document.getElementById("kpi-prevented").textContent = k.prevented_outages_month;
  document.getElementById("kpi-backup").textContent = k.backup_clients_count.toLocaleString("fr-FR");
  document.getElementById("kpi-outages").textContent = k.active_outages_count;
  document.getElementById("nav-alerts-count").textContent = k.active_outages_count;
  document.getElementById("prevented-chart-badge").textContent = `${k.prevented_outages_month} ce mois`;

  // Featured alert
  const fa = data.featured_alert;
  if (fa) {
    currentFeaturedAlertId = fa.id;
    document.getElementById("fa-title").textContent = fa.title;
    document.getElementById("fa-sub").textContent = `Secteur ${fa.zone_name} | Noeud ${fa.node_code}`;
    document.getElementById("fa-desc").textContent = fa.description;
    document.getElementById("fa-prob").textContent = `${Math.round(fa.failure_probability_pct)}%`;
    document.getElementById("fa-horizon").textContent = `${fa.horizon_hours}h`;
    document.getElementById("fa-impact").textContent = `${fa.estimated_impacted} clients`;
  }

  renderVboxClients("");
  renderDispatchQueue(data.dispatch_queue);
  renderCharts(data.daily_speed_trend, data.weekly_prevented);
}

function renderVboxClients(query) {
  if (!cachedOverview) return;
  const q = (query || "").trim().toLowerCase();
  const rows = cachedOverview.vbox_clients.filter(
    (c) => !q || c.full_name.toLowerCase().includes(q) || c.zone_name.toLowerCase().includes(q)
  );
  const tbody = document.getElementById("vbox-clients-body");
  tbody.innerHTML = rows
    .map(
      (c) => `
      <tr>
        <td><strong>${c.full_name}</strong></td>
        <td>${c.zone_name} | ${c.plan_name}</td>
        <td><code>${c.virtual_box_code}</code></td>
        <td>${statusBadgeHtml(c.status)}</td>
      </tr>`
    )
    .join("");
}

function renderDispatchQueue(items) {
  const container = document.getElementById("dispatch-list");
  container.innerHTML = items
    .map(
      (item) => `
      <div class="dispatch-item">
        <div class="dispatch-left">
          <span class="prio-badge prio-${item.priority_code || "P3"}">${item.priority_code || "P3"}</span>
          <div>
            <div class="dispatch-name">${item.full_name}</div>
            <div class="dispatch-meta">${item.team_name} | ${item.base_zone_name}</div>
            <div class="dispatch-meta">${item.issue_summary || ""}</div>
          </div>
        </div>
        <div class="dispatch-right">
          <div class="dispatch-dist">${item.distance_km ?? "--"} km</div>
          <button class="btn-assign" onclick="assignTechnician(${item.recommended_alert_id}, ${item.technician_id})">
            Assigner
          </button>
        </div>
      </div>`
    )
    .join("");
}

function renderCharts(speedPoints, preventedPoints) {
  const speedCtx = document.getElementById("speedChart").getContext("2d");
  if (speedChartInstance) speedChartInstance.destroy();
  speedChartInstance = new Chart(speedCtx, {
    type: "line",
    data: {
      labels: speedPoints.map((p) => p.date_label),
      datasets: [
        {
          label: "Débit moyen (Mbps)",
          data: speedPoints.map((p) => p.avg_download_mbps),
          borderColor: "#0062d1",
          backgroundColor: "rgba(0, 98, 209, 0.14)",
          fill: true,
          tension: 0.35,
          pointRadius: 3,
        },
      ],
    },
    options: {
      plugins: { legend: { display: false } },
      scales: { y: { beginAtZero: true } },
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
          label: "Pannes évitées",
          data: preventedPoints.map((p) => p.count),
          backgroundColor: ["#2563eb", "#2563eb", "#2563eb", "#ff6b00"],
          borderRadius: 6,
        },
      ],
    },
    options: {
      plugins: { legend: { display: false } },
      scales: { y: { beginAtZero: true } },
    },
  });
}

function renderAllAlertsTable() {
  const filter = document.getElementById("alerts-severity-filter").value;
  const rows = cachedAlerts.filter((a) => filter === "ALL" || a.severity === filter);
  const tbody = document.getElementById("all-alerts-body");
  tbody.innerHTML = rows
    .map(
      (a) => `
      <tr>
        <td><span class="prio-badge prio-${a.priority_code}">${a.priority_code} (${Math.round(a.priority_score)})</span></td>
        <td><strong>${a.zone_name}</strong><br/><span class="dispatch-meta">${a.node_code}</span></td>
        <td><strong>${a.title}</strong><br/><span class="dispatch-meta">${a.description}</span></td>
        <td>${a.estimated_impacted} abonnés</td>
        <td>${a.recommended_technician_name || "--"} (${a.recommended_distance_km ?? "--"} km)</td>
        <td>${statusBadgeHtml(a.status)}</td>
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
  document.getElementById("technicians-body").innerHTML = techs
    .map(
      (t) => `
      <tr>
        <td><strong>${t.full_name}</strong></td>
        <td>${t.team_name}</td>
        <td>${t.base_zone_name}</td>
        <td>${t.specialty}</td>
        <td>${t.active_interventions}</td>
        <td>${statusBadgeHtml(t.availability_status)}</td>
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
        <td>${statusBadgeHtml(s.current_weather)}</td>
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
  const res = await fetch(`${API_BASE}/alerts/${currentFeaturedAlertId}/notify-clients`, {
    method: "POST",
  });
  if (res.ok) {
    const data = await res.json();
    document.getElementById("notify-feedback").textContent = data.message;
  }
}

async function runSimulationTick() {
  const btn = document.getElementById("btn-sim-tick");
  btn.textContent = "Mise à jour...";
  await fetch(`${API_BASE}/admin/simulate/tick`, { method: "POST" });
  await loadAllData();
  btn.textContent = "Actualiser télémétrie";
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

initNavigation();
loadAllData();
