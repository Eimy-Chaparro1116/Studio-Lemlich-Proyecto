const $ = (selector) => document.querySelector(selector);
const ESTADOS = { nueva: "Nueva", en_proceso: "En proceso", cerrada: "Cerrada" };
const ROLES = { cliente: "Cliente", admin: "Administrador" };
const datos = { cotizaciones: [], usuarios: [] }; // lo último que llegó del servidor

/* ---------- Utilidades ---------- */
async function api(ruta, metodo = "GET", cuerpo) {
  try {
    const r = await fetch(ruta, {
      method: metodo,
      headers: cuerpo ? { "Content-Type": "application/json" } : undefined,
      body: cuerpo ? JSON.stringify(cuerpo) : undefined,
      credentials: "same-origin",
    });
    if (r.status === 401 || r.status === 403) {
      location.href = "login.html"; // sesión vencida o sin permiso
      return { ok: false, error: "Sin permiso." };
    }
    const respuesta = await r.json().catch(() => ({}));
    return { ok: r.ok, ...respuesta };
  } catch {
    return { ok: false, error: "No se pudo conectar con el servidor." };
  }
}

// Crea elementos con textContent (nunca innerHTML): un nombre malicioso no puede inyectar código.
function el(etiqueta, props = {}, ...hijos) {
  const nodo = Object.assign(document.createElement(etiqueta), props);
  nodo.append(...hijos);
  return nodo;
}

let temporizador;
function avisar(texto) {
  const aviso = $("#aviso");
  aviso.textContent = texto;
  aviso.classList.remove("d-none");
  clearTimeout(temporizador);
  temporizador = setTimeout(() => aviso.classList.add("d-none"), 5000);
}

const fecha = (iso) =>
  new Date(iso.replace(" ", "T") + "Z").toLocaleString("es-CO", { dateStyle: "medium", timeStyle: "short" });

function selector(opciones, actual, alCambiar, deshabilitado = false) {
  const s = el("select", { className: "form-select form-select-sm", disabled: deshabilitado });
  for (const [valor, texto] of Object.entries(opciones)) s.append(new Option(texto, valor, false, valor === actual));
  s.addEventListener("change", () => alCambiar(s.value));
  return s;
}

function botonBorrar(texto, alConfirmar, deshabilitado = false) {
  return el("button", {
    className: "btn btn-outline-danger btn-sm",
    type: "button",
    textContent: "Borrar",
    disabled: deshabilitado,
    onclick: () => confirm(texto) && alConfirmar(),
  });
}

async function accion(ruta, metodo, cuerpo) {
  const r = await api(ruta, metodo, cuerpo);
  if (!r.ok) avisar(r.error || "No se pudo completar la acción.");
  cargar();
}

const filaVacia = (columnas, texto) =>
  el("tr", {}, el("td", { colSpan: columnas, className: "text-center text-secondary py-4", textContent: texto }));

/* ---------- Resumen y gráficas ---------- */
function barra(porcentaje, color = "bg-dark") {
  const pct = Math.max(0, Math.min(100, Math.round(porcentaje)));
  const relleno = el("span", { className: `progress-bar ${color}`, role: "progressbar" });
  relleno.style.width = pct + "%";
  relleno.setAttribute("aria-valuenow", pct);
  return el("span", { className: "progress mb-3" }, relleno);
}

function pintarResumen(r) {
  const tarjetas = [
    ["Usuarios", r.usuarios],
    ["Administradores", r.admins],
    ["Cotizaciones", r.cotizaciones],
    ["Cotizaciones nuevas", r.nuevas],
    ["Unidades cotizadas", Number(r.unidades).toLocaleString("es-CO")],
  ];
  $("#resumen").replaceChildren(
    ...tarjetas.map(([titulo, valor]) =>
      el("li", { className: "col" }, el("p", { className: "bg-white border-top border-3 border-dark p-3 mb-0" },
        el("strong", { className: "serif d-block fs-2 fw-medium", textContent: valor }),
        el("span", { className: "small text-secondary", textContent: titulo })))
    )
  );

  const colores = { nueva: "bg-primary", en_proceso: "bg-warning", cerrada: "bg-success" };
  $("#grafica-estados").replaceChildren(
    ...Object.entries(ESTADOS).flatMap(([clave, nombre]) => {
      const total = (r.porEstado.find((e) => e.estado === clave) || { total: 0 }).total;
      return [
        el("p", { className: "d-flex justify-content-between small mb-1" }, nombre, el("strong", { textContent: total })),
        barra(r.cotizaciones ? (total / r.cotizaciones) * 100 : 0, colores[clave]),
      ];
    })
  );

  const maximo = Math.max(1, ...r.porPrenda.map((p) => p.total));
  $("#grafica-prendas").replaceChildren(
    ...(r.porPrenda.length
      ? r.porPrenda.flatMap((p) => [
          el("p", { className: "d-flex justify-content-between small mb-1" }, p.prenda,
            el("span", { className: "text-secondary", textContent: `${p.total} cot. · ${Number(p.unidades).toLocaleString("es-CO")} uds.` })),
          barra((p.total / maximo) * 100),
        ])
      : [el("p", { className: "text-secondary mb-0", textContent: "Todavía no hay cotizaciones." })])
  );
}

/* ---------- Cotizaciones: filtros, notas y exportar ---------- */
function cotizacionesFiltradas() {
  const texto = $("#q-cot").value.trim().toLowerCase();
  const estado = $("#f-estado").value;
  return datos.cotizaciones.filter(
    (c) =>
      (!estado || c.estado === estado) &&
      (!texto || [c.nombre, c.prenda, c.correo || "", c.notas || ""].join(" ").toLowerCase().includes(texto))
  );
}

function pintarCotizaciones() {
  const lista = cotizacionesFiltradas();
  $("#contador-cot").textContent = `Mostrando ${lista.length} de ${datos.cotizaciones.length}`;
  $("#tabla-cotizaciones").replaceChildren(
    ...(lista.length
      ? lista.map((c) =>
          el("tr", {},
            el("td", { className: "small text-nowrap", textContent: fecha(c.creado) }),
            el("td", { textContent: c.nombre }),
            el("td", { textContent: c.prenda }),
            el("td", { textContent: c.cantidad }),
            el("td", { className: "small", textContent: c.correo || "—" }),
            el("td", {}, selector(ESTADOS, c.estado, (estado) => accion(`/api/admin/cotizaciones/${c.id}`, "PATCH", { estado }))),
            el("td", { className: "text-end text-nowrap" },
              el("button", {
                className: "btn btn-outline-secondary btn-sm me-1",
                type: "button",
                textContent: c.notas ? "Notas ●" : "Notas",
                title: c.notas || "Añadir una nota",
                onclick: () => abrirNotas(c),
              }),
              botonBorrar("¿Borrar esta cotización?", () => accion(`/api/admin/cotizaciones/${c.id}`, "DELETE")))
          )
        )
      : [filaVacia(7, datos.cotizaciones.length ? "Ninguna cotización coincide con el filtro." : "Aún no hay cotizaciones.")])
  );
}

function abrirNotas(c) {
  $("#notas-titulo").textContent = `Notas de ${c.nombre}`;
  $("#notas-texto").value = c.notas || "";
  $("#dialogo-notas").dataset.id = c.id;
  $("#dialogo-notas").showModal();
}
$("#cancelar-notas").addEventListener("click", () => $("#dialogo-notas").close());
$("#guardar-notas").addEventListener("click", async () => {
  const dialogo = $("#dialogo-notas");
  dialogo.close();
  await accion(`/api/admin/cotizaciones/${dialogo.dataset.id}`, "PATCH", { notas: $("#notas-texto").value });
});

// Una celda que empiece con = + - @ podría ejecutarse como fórmula en Excel: se neutraliza con una comilla.
function celdaCsv(valor) {
  let texto = String(valor ?? "");
  if (/^[=+\-@\t\r]/.test(texto)) texto = "'" + texto;
  return `"${texto.replace(/"/g, '""')}"`;
}

$("#exportar").addEventListener("click", () => {
  const lista = cotizacionesFiltradas();
  if (!lista.length) return avisar("No hay cotizaciones para exportar.");
  const filas = [
    ["Fecha", "Nombre", "Prenda", "Cantidad", "Cuenta", "Estado", "Notas"],
    ...lista.map((c) => [fecha(c.creado), c.nombre, c.prenda, c.cantidad, c.correo || "", ESTADOS[c.estado] || c.estado, c.notas || ""]),
  ];
  // BOM para que Excel respete las tildes; ";" porque Excel en español separa columnas con punto y coma.
  const csv = "\uFEFF" + filas.map((f) => f.map(celdaCsv).join(";")).join("\r\n");
  const url = URL.createObjectURL(new Blob([csv], { type: "text/csv;charset=utf-8" }));
  const enlace = el("a", { href: url, download: `cotizaciones-${new Date().toISOString().slice(0, 10)}.csv` });
  document.body.append(enlace);
  enlace.click();
  enlace.remove();
  setTimeout(() => URL.revokeObjectURL(url), 2000);
});

/* ---------- Usuarios y actividad ---------- */
function pintarUsuarios() {
  const texto = $("#q-usr").value.trim().toLowerCase();
  const lista = datos.usuarios.filter((u) => !texto || `${u.nombre} ${u.correo}`.toLowerCase().includes(texto));
  $("#tabla-usuarios").replaceChildren(
    ...(lista.length
      ? lista.map((u) =>
          el("tr", {},
            el("td", {}, u.nombre, u.yo ? el("span", { className: "badge text-bg-dark ms-2", textContent: "Tú" }) : ""),
            el("td", { textContent: u.correo }),
            el("td", { className: "small text-nowrap", textContent: fecha(u.creado) }),
            el("td", {}, selector(ROLES, u.rol, (rol) => {
              if (confirm(`¿Cambiar el rol de ${u.nombre} a ${ROLES[rol]}?`)) accion(`/api/admin/usuarios/${u.id}`, "PATCH", { rol });
              else cargar();
            }, u.yo)),
            el("td", { className: "text-end" },
              botonBorrar(`¿Borrar la cuenta de ${u.nombre}? No se puede deshacer.`, () => accion(`/api/admin/usuarios/${u.id}`, "DELETE"), u.yo))
          )
        )
      : [filaVacia(5, "Ningún usuario coincide con la búsqueda.")])
  );
}

function pintarActividad(lista) {
  $("#tabla-actividad").replaceChildren(
    ...(lista.length
      ? lista.map((a) =>
          el("tr", {},
            el("td", { className: "small text-nowrap", textContent: fecha(a.creado) }),
            el("td", { textContent: a.admin }),
            el("td", { textContent: a.accion }),
            el("td", { className: "small text-secondary", textContent: a.detalle })
          )
        )
      : [filaVacia(4, "Todavía no hay actividad.")])
  );
}

/* ---------- Carga ---------- */
async function cargar() {
  const [resumen, cotizaciones, usuarios, actividad] = await Promise.all([
    api("/api/admin/resumen"), api("/api/admin/cotizaciones"), api("/api/admin/usuarios"), api("/api/admin/actividad"),
  ]);
  const fallo = [resumen, cotizaciones, usuarios, actividad].find((r) => !r.ok);
  if (fallo) return avisar(fallo.error || "No se pudieron cargar los datos.");
  datos.cotizaciones = cotizaciones.cotizaciones;
  datos.usuarios = usuarios.usuarios;
  pintarResumen(resumen);
  pintarCotizaciones();
  pintarUsuarios();
  pintarActividad(actividad.actividad);
}

$("#q-cot").addEventListener("input", pintarCotizaciones);
$("#f-estado").addEventListener("change", pintarCotizaciones);
$("#q-usr").addEventListener("input", pintarUsuarios);
$("#salir").addEventListener("click", async () => {
  await api("/api/logout", "POST", {});
  location.href = "index.html";
});

cargar();