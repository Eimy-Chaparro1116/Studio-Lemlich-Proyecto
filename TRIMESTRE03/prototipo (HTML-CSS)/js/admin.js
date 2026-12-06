const $ = (selector) => document.querySelector(selector);
const ESTADOS = { nueva: "Nueva", en_proceso: "En proceso", cerrada: "Cerrada" };
const ROLES = { cliente: "Cliente", admin: "Administrador" };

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
    const datos = await r.json().catch(() => ({}));
    return { ok: r.ok, ...datos };
  } catch {
    return { ok: false, error: "No se pudo conectar con el servidor." };
  }
}

// Crea elementos con textContent (nunca innerHTML), así un nombre malicioso no puede inyectar código.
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

const fecha = (iso) => new Date(iso.replace(" ", "T") + "Z").toLocaleString("es-CO", { dateStyle: "medium", timeStyle: "short" });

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

function pintarResumen(r) {
  const datos = [["Usuarios", r.usuarios], ["Administradores", r.admins], ["Cotizaciones", r.cotizaciones], ["Cotizaciones nuevas", r.nuevas]];
  $("#resumen").replaceChildren(
    ...datos.map(([titulo, valor]) =>
      el("li", { className: "col" }, el("p", { className: "bg-white border-top border-3 border-dark p-3 mb-0" },
        el("strong", { className: "serif d-block fs-2 fw-medium", textContent: valor }),
        el("span", { className: "small text-secondary", textContent: titulo })))
    )
  );
}

function filaVacia(columnas, texto) {
  return el("tr", {}, el("td", { colSpan: columnas, className: "text-center text-secondary py-4", textContent: texto }));
}

function pintarCotizaciones(lista) {
  $("#tabla-cotizaciones").replaceChildren(
    ...(lista.length ? lista.map((c) =>
      el("tr", {},
        el("td", { className: "small text-nowrap", textContent: fecha(c.creado) }),
        el("td", { textContent: c.nombre }),
        el("td", { textContent: c.prenda }),
        el("td", { textContent: c.cantidad }),
        el("td", { className: "small", textContent: c.correo || "—" }),
        el("td", {}, selector(ESTADOS, c.estado, (estado) => accion(`/api/admin/cotizaciones/${c.id}`, "PATCH", { estado }))),
        el("td", { className: "text-end" }, botonBorrar("¿Borrar esta cotización?", () => accion(`/api/admin/cotizaciones/${c.id}`, "DELETE")))
      )
    ) : [filaVacia(7, "Aún no hay cotizaciones.")])
  );
}

function pintarUsuarios(lista) {
  $("#tabla-usuarios").replaceChildren(
    ...lista.map((u) =>
      el("tr", {},
        el("td", {}, u.nombre, u.yo ? el("span", { className: "badge text-bg-dark ms-2", textContent: "Tú" }) : ""),
        el("td", { textContent: u.correo }),
        el("td", { className: "small text-nowrap", textContent: fecha(u.creado) }),
        el("td", {}, selector(ROLES, u.rol, (rol) => {
          if (confirm(`¿Cambiar el rol de ${u.nombre} a ${ROLES[rol]}?`)) accion(`/api/admin/usuarios/${u.id}`, "PATCH", { rol });
          else cargar();
        }, u.yo)),
        el("td", { className: "text-end" }, botonBorrar(`¿Borrar la cuenta de ${u.nombre}? No se puede deshacer.`, () => accion(`/api/admin/usuarios/${u.id}`, "DELETE"), u.yo))
      )
    )
  );
}

async function cargar() {
  const [resumen, cotizaciones, usuarios] = await Promise.all([
    api("/api/admin/resumen"), api("/api/admin/cotizaciones"), api("/api/admin/usuarios"),
  ]);
  if (!resumen.ok || !cotizaciones.ok || !usuarios.ok) return avisar(resumen.error || cotizaciones.error || usuarios.error);
  pintarResumen(resumen);
  pintarCotizaciones(cotizaciones.cotizaciones);
  pintarUsuarios(usuarios.usuarios);
}

$("#salir").addEventListener("click", async () => {
  await api("/api/logout", "POST", {});
  location.href = "index.html";
});

cargar();