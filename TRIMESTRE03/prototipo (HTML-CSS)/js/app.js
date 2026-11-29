const WHATSAPP = "573000000000"; // con el 57 y sin espacios

/* ---------- localStorage ---------- */
const CLAVE_USUARIOS = "lemlich_usuarios"; // lista de usuarios registrados
const CLAVE_SESION = "lemlich_sesion";     // usuario que inició sesión

const leer = (clave, defecto) => {
  try { return JSON.parse(localStorage.getItem(clave) ?? sessionStorage.getItem(clave)) ?? defecto; }
  catch { return defecto; }
};
const usuarios = () => leer(CLAVE_USUARIOS, []);
const guardarUsuarios = (lista) => localStorage.setItem(CLAVE_USUARIOS, JSON.stringify(lista));
const sesion = () => leer(CLAVE_SESION, null);

function iniciarSesion(usuario, recordar) {
  const datos = JSON.stringify({ nombre: usuario.nombre, correo: usuario.correo });
  (recordar ? localStorage : sessionStorage).setItem(CLAVE_SESION, datos);
}
function cerrarSesion() {
  localStorage.removeItem(CLAVE_SESION);
  sessionStorage.removeItem(CLAVE_SESION);
}

// La contraseña no se guarda en texto plano: se guarda su huella (SHA-256).
async function huella(texto) {
  if (!window.crypto?.subtle) return texto; // respaldo si el navegador no lo permite
  const bytes = new TextEncoder().encode(texto);
  const hash = await crypto.subtle.digest("SHA-256", bytes);
  return [...new Uint8Array(hash)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

function mostrar(form, selector, texto) {
  const el = form.querySelector(selector);
  if (!el) return;
  el.textContent = texto;
  el.classList.remove("d-none");
}

async function registrar(form) {
  const f = form.elements;
  const correo = f.correo.value.trim().toLowerCase();
  const lista = usuarios();
  if (lista.some((u) => u.correo === correo)) {
    return mostrar(form, "[data-error]", "Ese correo ya está registrado. Inicia sesión.");
  }
  const nuevo = { nombre: f.nombre.value.trim(), correo, clave: await huella(f.clave.value), creado: new Date().toISOString() };
  lista.push(nuevo);
  guardarUsuarios(lista);
  iniciarSesion(nuevo, true);
  mostrar(form, "[data-ok]", "¡Cuenta creada! Entrando…");
  setTimeout(() => (location.href = "index.html"), 900);
}

async function entrar(form) {
  const f = form.elements;
  const correo = f.correo.value.trim().toLowerCase();
  const usuario = usuarios().find((u) => u.correo === correo);
  if (!usuario || usuario.clave !== (await huella(f.clave.value))) {
    return mostrar(form, "[data-error]", "Correo o contraseña incorrectos.");
  }
  iniciarSesion(usuario, f.recordar.checked);
  mostrar(form, "[data-ok]", "¡Bienvenida, " + usuario.nombre.split(" ")[0] + "!");
  setTimeout(() => (location.href = "index.html"), 700);
}

// Barra de navegación: muestra "Hola, nombre" y "Salir" si hay sesión
const zona = document.querySelector("[data-sesion]");
const activa = sesion();
if (zona && activa) {
  zona.innerHTML = `<span class="small me-2">Hola, <strong>${activa.nombre.split(" ")[0].replace(/[<>&"]/g, "")}</strong></span>
    <button class="btn btn-outline-dark btn-sm" type="button" id="salir">Salir</button>`;
  document.getElementById("salir").addEventListener("click", () => { cerrarSesion(); location.reload(); });
}

/* ---------- Formularios ---------- */
document.querySelectorAll(".needs-validation").forEach((form) => {
  const igual = form.querySelector("[data-igual]");
  const revisarIgual = () => {
    if (!igual) return;
    const otro = form.querySelector(igual.dataset.igual);
    igual.setCustomValidity(igual.value === otro.value ? "" : "No coinciden");
  };
  form.addEventListener("input", revisarIgual);

  form.addEventListener("submit", (e) => {
    e.preventDefault();
    revisarIgual();
    form.classList.add("was-validated");
    form.querySelectorAll("[data-error], [data-ok]").forEach((el) => el.classList.add("d-none"));
    if (!form.checkValidity()) return;

    if (form.hasAttribute("data-cotizar")) {
      const f = form.elements;
      const texto = `Hola Lemlich, soy ${f.nombre.value.trim()}. Quiero cotizar ${f.cantidad.value} unidades de: ${f.prenda.value}.`;
      window.open(`https://wa.me/${WHATSAPP}?text=${encodeURIComponent(texto)}`, "_blank");
    } else if (form.dataset.accion === "registro") {
      registrar(form);
    } else if (form.dataset.accion === "login") {
      entrar(form);
    }
  });
});

document.querySelectorAll("[data-ver]").forEach((boton) => {
  boton.addEventListener("click", () => {
    const campos = document.querySelectorAll(boton.dataset.ver);
    const oculto = campos[0].type === "password";
    campos.forEach((c) => (c.type = oculto ? "text" : "password"));
    boton.textContent = oculto ? "Ocultar" : "Mostrar";
  });
});
