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

// La contraseña nunca se guarda en texto plano: se guarda su hash bcrypt
const MSG_LIBRERIA = "No se pudo cargar la librería de seguridad. Revisa tu conexión a internet.";
const COSTO = 10; // 2^10 rondas. Súbelo a 12 para más seguridad (tarda más).

const libreria = () => window.dcodeIO?.bcrypt;
const esBcrypt = (hash) => /^\$2[aby]\$/.test(hash);

// Devuelve algo como "$2a$10$N9qo8uLOickgx2ZMRZoMye..."
function hashear(clave) {
  return libreria().hash(clave, COSTO);
}


async function verificar(clave, usuario) {
  if (esBcrypt(usuario.clave)) return libreria().compare(clave, usuario.clave);
  if (/^[0-9a-f]{64}$/.test(usuario.clave)) return usuario.clave === (await sha256(clave));
  return false; // hash de otro algoritmo: vuelve a registrarte
}


function mostrar(form, selector, texto) {
  const el = form.querySelector(selector);
  if (!el) return;
  el.textContent = texto;
  el.classList.remove("d-none");
}

async function registrar(form) {
  if (!libreria()) return mostrar(form, "[data-error]", MSG_LIBRERIA);
  const f = form.elements;
  const correo = f.correo.value.trim().toLowerCase();
  const lista = usuarios();
  if (lista.some((u) => u.correo === correo)) {
    return mostrar(form, "[data-error]", "Ese correo ya está registrado. Inicia sesión.");
  }
  const nuevo = { nombre: f.nombre.value.trim(), correo, clave: await hashear(f.clave.value), creado: new Date().toISOString() };
  lista.push(nuevo);
  guardarUsuarios(lista);
  iniciarSesion(nuevo, true);
  mostrar(form, "[data-ok]", "¡Cuenta creada! Entrando…");
  setTimeout(() => (location.href = "index.html"), 900);
}

async function entrar(form) {
  const f = form.elements;
  const correo = f.correo.value.trim().toLowerCase();
  const lista = usuarios();
  const usuario = lista.find((u) => u.correo === correo);
  if (usuario && esBcrypt(usuario.clave) && !libreria()) {
    return mostrar(form, "[data-error]", MSG_LIBRERIA);
  }
  if (!usuario || !(await verificar(f.clave.value, usuario))) {
    return mostrar(form, "[data-error]", "Correo o contraseña incorrectos.");
  }
  if (!esBcrypt(usuario.clave) && libreria()) {
    usuario.clave = await hashear(f.clave.value); // actualiza la cuenta vieja
    guardarUsuarios(lista);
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

// caracteres clave
const inputPassword = document.getElementById('clave');
const mensajeError = document.getElementById('error-password');

// Expresión regular: Mínimo 8 caracteres, 1 mayúscula, 1 minúscula, 1 número y 1 símbolo
const regexPassword = /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&])[A-Za-z\d@$!%*?&]{8,}$/;

inputPassword.addEventListener('input', () => {
  const valor = inputPassword.value;

  if (regexPassword.test(valor)) {
    mensajeError.textContent = ''; // Borra el error si cumple
    inputPassword.setCustomValidity(''); // Permite enviar el formulario
  } else {
    mensajeError.textContent = 'Debe tener mínimo 8 caracteres, una mayúscula, una minúscula, un número y un símbolo (@$!%*?&).';
    inputPassword.setCustomValidity('Contraseña inválida'); // Bloquea el envío del form nativo
  }
});

// Mi perfil

const $ = (selector) => document.querySelector(selector);
const form = $("#form-perfil");

async function api(ruta, metodo = "GET", cuerpo, tipo = "application/json") {
  try {
    const r = await fetch(ruta, {
      method: metodo,
      headers: cuerpo ? { "Content-Type": tipo } : undefined,
      body: cuerpo ? (tipo === "application/json" ? JSON.stringify(cuerpo) : cuerpo) : undefined,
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

let temporizador;
function avisar(texto, tipo = "danger") {
  const aviso = $("#aviso");
  aviso.textContent = texto;
  aviso.className = `alert alert-${tipo}`;
  clearTimeout(temporizador);
  temporizador = setTimeout(() => aviso.classList.add("d-none"), 5000);
}

const iniciales = (nombre) =>
  nombre.split(/\s+/).filter(Boolean).slice(0, 2).map((p) => p[0].toUpperCase()).join("") || "?";

function pintarFoto(url) {
  const marco = $("#vista-foto");
  if (!url) {
    const inicial = Object.assign(document.createElement("span"), {
      className: "inicial",
      textContent: iniciales(form.elements.nombre_publico.value),
    });
    return marco.replaceChildren(inicial);
  }
  const img = Object.assign(document.createElement("img"), { src: url, alt: "Tu foto" });
  img.onerror = () => pintarFoto("");
  marco.replaceChildren(img);
}

function pintarEstado(perfil) {
  let texto = "Borrador: todavía no se muestra en el sitio.";
  let color = "text-secondary";
  if (perfil.oculta) {
    texto = "El equipo ocultó tu perfil por ahora. Escríbenos si quieres revisarlo.";
    color = "text-danger";
  } else if (perfil.publicada) {
    texto = "Tu perfil está publicado en el sitio.";
    color = "text-success";
  }
  $("#estado").textContent = texto;
  $("#estado").className = `small mb-4 ${color}`;
  const visible = perfil.publicada && !perfil.oculta;
  $("#ver-publico").classList.toggle("d-none", !visible);
  if (visible) $("#ver-publico").href = `artesana.html?id=${perfil.id}`;
}

function contar() {
  $("#contador-bio").textContent = `${form.elements.bio.value.length} / 1500`;
}

function llenar(perfil) {
  const f = form.elements;
  f.nombre_publico.value = perfil.nombre_publico;
  f.titulo.value = perfil.titulo;
  f.ciudad.value = perfil.ciudad;
  f.anios.value = perfil.anios ?? "";
  f.frase.value = perfil.frase;
  f.bio.value = perfil.bio;
  f.habilidades.value = perfil.habilidades.join(", ");
  f.publicada.checked = perfil.publicada;
  contar();
  pintarFoto(perfil.foto);
  pintarEstado(perfil);
}

// Las fotos del celular pesan varios MB: se reducen a 900 px antes de subirlas.
async function reducir(archivo, maximo = 900) {
  const imagen = await createImageBitmap(archivo);
  const escala = Math.min(1, maximo / Math.max(imagen.width, imagen.height));
  const lienzo = document.createElement("canvas");
  lienzo.width = Math.round(imagen.width * escala);
  lienzo.height = Math.round(imagen.height * escala);
  lienzo.getContext("2d").drawImage(imagen, 0, 0, lienzo.width, lienzo.height);
  return new Promise((resolver) => lienzo.toBlob(resolver, "image/jpeg", 0.85));
}

form.addEventListener("input", contar);
form.elements.nombre_publico.addEventListener("input", () => {
  if (!$("#vista-foto img")) pintarFoto(""); // actualiza las iniciales mientras escribe
});

form.addEventListener("submit", async (e) => {
  e.preventDefault();
  const f = form.elements;
  if (!f.nombre_publico.value.trim()) {
    f.nombre_publico.focus();
    return avisar("Escribe el nombre con el que quieres aparecer.");
  }
  const boton = form.querySelector("[type=submit]");
  boton.disabled = true; // evita enviar dos veces
  const r = await api("/api/mi-perfil", "PUT", {
    nombre_publico: f.nombre_publico.value,
    titulo: f.titulo.value,
    ciudad: f.ciudad.value,
    anios: f.anios.value,
    frase: f.frase.value,
    bio: f.bio.value,
    habilidades: f.habilidades.value.split(",").map((h) => h.trim()).filter(Boolean),
    publicada: f.publicada.checked,
  });
  boton.disabled = false;
  if (!r.ok) return avisar(r.error || "No se pudo guardar.");
  llenar(r.perfil);
  avisar("¡Listo! Tus cambios quedaron guardados.", "success");
});

$("#archivo-foto").addEventListener("change", async (e) => {
  const archivo = e.target.files[0];
  e.target.value = ""; // permite volver a elegir la misma foto
  if (!archivo) return;
  if (!archivo.type.startsWith("image/") || archivo.size > 20 * 1024 * 1024)
    return avisar("Elige una imagen (JPG, PNG o WebP) de menos de 20 MB.");
  let imagen;
  try {
    imagen = await reducir(archivo);
  } catch {
    return avisar("No se pudo leer esa imagen. Prueba con otra.");
  }
  const r = await api("/api/mi-perfil/foto", "POST", imagen, "image/jpeg");
  if (!r.ok) return avisar(r.error || "No se pudo subir la foto.");
  pintarFoto(r.foto);
  avisar("Foto actualizada.", "success");
});

$("#salir").addEventListener("click", async () => {
  await api("/api/logout", "POST", {});
  location.href = "index.html";
});

api("/api/mi-perfil").then((r) => (r.ok ? llenar(r.perfil) : avisar(r.error)));

//Artesanas


// Foto con respaldo: si no hay foto (o no carga) se muestran las iniciales.
function retrato(nombre, foto) {
  const marco = document.createElement("picture");
  marco.className = "foto retrato";
  const inicial = () => {
    const s = document.createElement("span");
    s.className = "inicial";
    s.textContent = iniciales(nombre);
    return s;
  };
  if (foto) {
    const img = document.createElement("img");
    img.src = foto;
    img.alt = `Foto de ${nombre}`;
    img.loading = "lazy";
    img.onerror = () => img.replaceWith(inicial());
    marco.append(img);
  } else {
    marco.append(inicial());
  }
  return marco;
}

async function pedir(ruta) {
  try {
    const r = await fetch(ruta);
    return r.ok ? await r.json() : null;
  } catch {
    return null;
  }
}

async function mostrarLista() {
  const datos = await pedir("/api/artesanas");
  if (!datos) {
    $("#vacio-artesanas").textContent = "No se pudieron cargar las artesanas. Intenta de nuevo en un momento.";
    return $("#vacio-artesanas").classList.remove("d-none");
  }
  if (!datos.artesanas.length) return $("#vacio-artesanas").classList.remove("d-none");

  $("#lista-artesanas").replaceChildren(
    ...datos.artesanas.map((a) => {
      const enlace = document.createElement("a");
      enlace.className = "artesana-card";
      enlace.href = `artesana.html?id=${a.id}`;
      const nombre = document.createElement("h3");
      nombre.className = "serif";
      nombre.textContent = a.nombre;
      const oficio = document.createElement("p");
      oficio.className = "etiqueta mb-2";
      oficio.textContent = a.titulo;
      const frase = document.createElement("p");
      frase.className = "small text-secondary fst-italic mb-0";
      frase.textContent = a.frase ? `“${a.frase}”` : "";
      enlace.append(retrato(a.nombre, a.foto), nombre, oficio, frase);
      const li = document.createElement("li");
      li.append(enlace);
      return li;
    })
  );
}

async function mostrarPerfil() {
  const id = Number(new URLSearchParams(location.search).get("id"));
  const datos = Number.isInteger(id) && id > 0 ? await pedir(`/api/artesanas/${id}`) : null;
  if (!datos) return $("#no-existe").classList.remove("d-none");

  const a = datos.artesana;
  document.title = `${a.nombre} | Studio Lemlich`;
  $("#p-retrato").replaceWith(Object.assign(retrato(a.nombre, a.foto), { id: "p-retrato" }));
  $("#p-titulo").textContent = a.titulo;
  $("#p-titulo").classList.toggle("d-none", !a.titulo);
  $("#p-nombre").textContent = a.nombre;
  const datosLinea = [a.ciudad, a.anios !== null ? `${a.anios} ${a.anios === 1 ? "año" : "años"} de experiencia` : ""].filter(Boolean);
  $("#p-datos").textContent = datosLinea.join(" · ");
  if (a.frase) {
    $("#p-frase").textContent = `“${a.frase}”`;
    $("#p-frase").classList.remove("d-none");
  }
  if (a.bio) {
    $("#p-bio").textContent = a.bio;
    $("#p-historia").classList.remove("d-none");
  }
  if (a.habilidades.length) {
    $("#p-lista").replaceChildren(...a.habilidades.map((h) => Object.assign(document.createElement("li"), { textContent: h })));
    $("#p-habilidades").classList.remove("d-none");
  }
  $("#perfil").classList.remove("d-none");
}

if ($("#lista-artesanas")) mostrarLista();
if ($("#perfil")) mostrarPerfil();