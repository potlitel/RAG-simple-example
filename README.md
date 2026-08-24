# Proyecto RAG Local — 100% Open Source

Sistema de **Retrieval-Augmented Generation (RAG)** construido paso a paso, enteramente local, con herramientas open source y sin servicios en la nube. Proyecto con **fines docentes / autodidactas**: la prioridad es **entender** cada pieza antes de escalarla.

- Fecha de inicio: **11 de agosto de 2026**
- Equipo: `potlitel-HP-Laptop`
- Repositorio: `/home/potlitel/Trabajo/EICMA/RAG`

---

## Tabla de contenidos

1. [Qué es RAG (en criollo)](#1-qué-es-rag-en-criollo)
2. [Entorno de la máquina](#2-entorno-de-la-máquina)
3. [La red / proxy empresarial (el primer obstáculo)](#3-la-red--proxy-empresarial-el-primer-obstáculo)
4. [Paso 1: Instalación de Ollama](#4-paso-1-instalación-de-ollama)
5. [Paso 1b: Arranque del servidor Ollama](#5-paso-1b-arranque-del-servidor-ollama)
6. [Paso 1c: Los modelos elegidos y por qué](#6-paso-1c-los-modelos-elegidos-y-por-qué)
7. [Paso 1d: Entorno Python (venv)](#7-paso-1d-entorno-python-venv)
8. [Estado actual](#8-estado-actual)
9. [Próximos pasos](#9-próximos-pasos)
10. [Referencia rápida de comandos](#10-referencia-rápida-de-comandos)
11. [Gestión profesional de Ollama y qwen2.5:3b](#11-gestión-profesional-de-ollama-y-qwen253b)
12. [OpenCode + Ollama + qwen2.5:3b: programación agentica](#12-opencode--ollama--qwen253b-programación-agentica)

---

## 1. Qué es RAG (en criollo)

RAG = **Retrieval-Augmented Generation** (Generación Aumentada por Recuperación).

Es la técnica que resuelve el problema de "el modelo no conoce mis documentos". En vez de meter TODOS los documentos dentro del modelo (imposible: límite de contexto), RAG hace esto:

1. **Ingesta**: se convierten los PDFs en texto plano.
2. **Chunking**: el texto se corta en fragmentos pequeños (chunks).
3. **Embeddings**: cada fragmento se convierte en un *vector* (lista de números que representa su significado).
4. **Vector DB**: los vectores se guardan en una base de datos especializada en búsqueda por similitud.
5. **Consulta**: cuando el usuario pregunta algo, la pregunta también se convierte en vector y se buscan los fragmentos MÁS SIMILARES (no los que contienen las mismas palabras, sino los de significado más cercano).
6. **Generación**: esos fragmentos relevantes se le pasan al LLM junto con la pregunta, y el LLM responde basándose SOLO en esa información.

**Por qué nos importa para el proyecto:** así un chatbot puede responder sobre "500 PDFs" sin que el modelo los "conozca" de memoria.

---

## 2. Entorno de la máquina

Datos obtenidos con `lscpu`, `free -h`, `lspci`, `df -h` (11/08/2026):

| Recurso | Valor | Implicación |
|---|---|---|
| CPU | AMD Ryzen 5 7520U (4 núcleos / 8 hilos) | Inferencia por CPU, sin problema |
| RAM | **14 GB** totales (aprox. 4–8 GB disponibles) | **El cuello de botella** del sistema |
| GPU | AMD Radeon 610M **integrada** (Mendocino) | No usable para LLMs grandes → usamos CPU |
| Disco | 231 GB (186 GB libres) | Sobra espacio para modelos |
| SO | Ubuntu 24.04 (kernel 7.0.0-28-generic), x86_64 | — |
| Python | 3.12.3 | — |
| Docker | 29.7.1 (instalado pero NO necesario) | Preferimos instalar nativo |

### Decisión de hardware → stack
- **Embeddings**: modelos diminutos (cientos de MB) → sobran recursos.
- **LLM**: modelos medianos cuantizados (`qwen2.5:3b`, ~1.9 GB) → calzan en RAM.
- Nada de modelos gigantes (70B) en este equipo.

---

## 3. La red / proxy empresarial (el primer obstáculo)

### Qué pasó
Al intentar el instalador oficial `curl -fsSL https://ollama.com/install.sh | sh` recibimos **HTTP 403**.

### Diagnóstico (paso a paso)
1. `curl -sI https://ollama.com` → **timeout** (host inaccesible directo).
2. Con el proxy de la empresa (`http://proxy.agrimpex.cu:3128`) → **403** (el proxy/la CDN lo bloquea).
3. `curl -sI https://github.com` → **200** ✓ (funciona, a veces sin proxy).
4. `curl -sI https://api.github.com` → inestable (200 o 000 intermitente).
5. `curl -sI https://huggingface.co` → **200** ✓.
6. `curl -sI https://pypi.org` → **200** ✓.
7. `curl -sI https://registry.ollama.ai` → **404** ✓ (¡el host RESPONDE! 404 en la raíz = servidor vivo. Es el registro de modelos de Ollama).
8. `curl -sI https://cdn-lfs.huggingface.co` → **000** ✗ (CDN de archivos de HuggingFace BLOQUEADO).

### Conclusión del mapa de red
| Host | Estado | Uso |
|---|---|---|
| `ollama.com` | 🔒 Bloqueado (403) | Página web / script de instalación |
| `registry.ollama.ai` | ✅ OK (404 en raíz = vivo) | Descarga de modelos de Ollama |
| `github.com` + assets | ✅ OK (inestable, requiere reintentos) | Binario de Ollama |
| `pypi.org` / `files.pythonhosted.org` | ✅ OK | Paquetes Python |
| `huggingface.co` (web) | ✅ OK | Solo web |
| `cdn-lfs.huggingface.co` | 🔒 Bloqueado | CDN de descargas HF |

### Funciones de proxy del usuario (en `~/.bashrc`)
El usuario tiene funciones para activar/desactivar el proxy:
- `proxy-on` → exporta las variables `http_proxy`, `https_proxy`, etc. hacia `http://proxy.agrimpex.cu:3128` y configura git.
- `proxy-off` → desactiva todo.
- `proxy-status` → muestra el estado.

> ⚠️ **Aprendizaje clave:** detrás de un proxy corporativo, cada host debe probarse individualmente. "No puedo descargar X" no significa "no puedo descargar nada".

### 3.5 Guía práctica de descargas: CON proxy vs SIN proxy

**La regla de oro de esta red:** para **descargar cualquier cosa de internet hay que tener el proxy ACTIVADO**. Sin proxy, en el estado actual de la red, todo da error de conexión (`000`). Con proxy, casi todo responde.

#### Resultados medidos el 12/08/2026

| Host | Sin proxy | Con proxy | Veredicto |
|---|---|---|---|
| `registry.ollama.ai` (modelos) | `000` ✗ | `404` (host vivo) ✓ | `ollama pull` → **con proxy** |
| `ollama.com` (web/instalador) | `000` ✗ | `403` ✗ | **Bloqueado siempre** → instalar vía GitHub |
| `github.com` + assets (binarios) | `000` ✗ | `200` ✓ | Descarga de releases → **con proxy** |
| `pypi.org` / `files.pythonhosted.org` | `000` ✗ | `200` ✓ | `pip install` → **con proxy** |
| `huggingface.co` (web) | `000` ✗ | `200` ✓ | Solo navegación |
| `cdn-lfs.huggingface.co` (archivos) | `000` ✗ | `000` ✗ | **Bloqueado siempre** |

> **Nota histórica (por qué hay que documentar esto):** horas antes de esta medición, `github.com` y `pypi.org` respondieron SIN proxy con `200`. La red directa es **intermitente**: a veces deja pasar, a veces no. No se puede confiar en ella. El proxy es el camino estable y predecible.

#### Cómo activar el proxy (2 formas equivalentes)

```bash
# Opción A: la función del usuario (definida en ~/.bashrc, también configura git)
proxy-on

# Opción B: manual (lo que usamos en este proyecto)
export http_proxy="http://proxy.agrimpex.cu:3128"
export https_proxy="http://proxy.agrimpex.cu:3128"
export HTTP_PROXY="http://proxy.agrimpex.cu:3128"
export HTTPS_PROXY="http://proxy.agrimpex.cu:3128"
export no_proxy="localhost,127.0.0.1,::1"   # ← CRÍTICO, ver abajo
```

#### Qué funciona CON proxy (comandos reales del proyecto)

```bash
# Modelos de Ollama (registry.ollama.ai)
ollama pull qwen2.5-coder:7b

# Paquetes Python (pypi.org)
.venv/bin/pip install chromadb pymupdf streamlit

# Binarios de GitHub releases (para cuando ollama.com está bloqueado)
wget -c --tries=0 --timeout=45 --waitretry=5 \
  "https://github.com/ollama/ollama/releases/download/v0.32.9/ollama-linux-amd64.tar.zst"
```

#### Qué NO funciona ni con ni sin proxy

- **`ollama.com`** (403): la web y el script de instalación. → Solución: descargar el binario desde GitHub releases.
- **`cdn-lfs.huggingface.co`** (000): el CDN de archivos de Hugging Face. → Solución: los modelos que necesitamos están en el registro de Ollama, no en HF.

#### Efectos colaterales del proxy (las lecciones duras)

1. **Trunca descargas grandes.** Cortó el binario de Ollama a 64 MB, luego 303, 825, 860 MB... hasta que usamos descarga con **resume**:
   - `curl -C - -O <URL>` (reanuda desde donde quedó)
   - `wget -c --tries=0 --waitretry=5 <URL>` (reintenta infinito)
   - `ollama pull` ya reanuda solo ✓ (no hay que hacer nada)
2. **Estrangula la velocidad** (~0.5–1.1 MB/s). Una descarga de 4.7 GB tarda ~1.5 h. Planificar.
3. **`no_proxy` con `localhost,127.0.0.1` es OBLIGATORIO.** Si no está, hasta las llamadas al servidor local de Ollama (`127.0.0.1:11434`) intentan salir por el proxy y fallan o se ralentizan.

#### Regla de oro definitiva

| Situación | ¿Proxy? |
|---|---|
| Descargar cualquier cosa de internet | ✅ **SÍ** (`proxy-on`) |
| Llamar al servidor local de Ollama / Streamlit | ❌ **NO** (o con `no_proxy` bien puesto) |
| Trabajar offline (inferencia, RAG, agentes) | ❌ No hace falta red |

### 3.6 Cómo retomar descargas interrumpidas (cortes de red/eléctricos)

**El dato tranquilizador:** `ollama pull` **reanuda las descargas a medias desde el disco**. Los archivos parciales viven en `~/.ollama/models/blobs/` con el sufijo `-partial-N` y se conservan aunque se mate el proceso o se apague la máquina. Volver a ejecutar `ollama pull <modelo>` continúa desde ahí; **el progreso nunca se pierde**.

**Incidente real (12/08/2026):** la máquina quedó fuera de la red corporativa (datos móviles) con `qwen2.5-coder:7b` al 87% (4.1 GB de 4.7 GB). El proceso quedó atascado intentando resolver `proxy.agrimpex.cu` (DNS: `no such host`). Solución aplicada:

1. **Matar el proceso atascado** (no pierde nada): `pkill -f "ollama pull"`.
2. **Crear un script de reanudación automática** en `scripts/retomar_descarga_coder.sh`, que:
   - Activa el proxy empresarial.
   - Ejecuta `ollama pull qwen2.5-coder:7b` en bucle (reintenta cada 60 s).
   - Si el modelo ya está completo, termina al instante (es idempotente, seguro de re-ejecutar).
3. **Lanzarlo en segundo plano desacoplado:**
   ```bash
   setsid nohup ./scripts/retomar_descarga_coder.sh > /tmp/opencode/retomar.log 2>&1 < /dev/null &
   ```
   Así, cuando vuelva la red corporativa/eléctrica, **se retoma solo sin tocar nada** (si la máquina queda prendida).

**Si la máquina se apaga y volvés más tarde** (el vigilante muere con el apagado): basta con relanzar el mismo comando. Como los parciales están en disco, retomará desde donde quedó.

**Estado del vigía (12/08/2026, 11:08):** activo, reintentando cada 60 s. Descarga al 87% pendiente de completarse (faltan ~0.6 GB).

**Corrección documentada (12/08/2026, 11:53):** los 4.4 GB previos NO resultaron reanudables. Al matar el pull con `pkill` y reiniciarse la máquina, Ollama descartó el parcial y re-descargó desde 0 (en el momento de escribir esto: 30%, ETA ~47 min). **Lección:** el resume automático de `ollama pull` funciona cuando es OLLAMA quien gestiona los reintentos de red (p. ej. a través del vigilante de la sección 3.6); NO conviene matar el proceso a mano (`pkill`) en medio de una descarga si se pretende retomar después. Si es imprescindible cortarlo, mejor apagar la máquina limpio o dejar que el vigilante siga reintentando solo.

---

## 4. Paso 1: Instalación de Ollama

### Versión instalada
**Ollama v0.32.9** — gestor y servidor de modelos (LLM + embeddings). Open source.

### Por qué manual y no con el script oficial
El script oficial (`install.sh`) vive en `ollama.com`, bloqueado. El binario también se publica como *asset* de GitHub releases (host accesible).

### Descarga del binario (la odisea)
1. **URL original probada** (falló): `https://ollama.com/download/ollama-linux-amd64.tgz` → 403.
2. **Cambio de formato**: las releases nuevas ya no usan `.tgz` sino **`.tar.zst`** (comprimido con Zstandard). El nombre correcto del asset es:
   - `https://github.com/ollama/ollama/releases/download/v0.32.9/ollama-linux-amd64.tar.zst`
3. **Cómo se obtuvo la versión**: la página `https://github.com/ollama/ollama/releases/latest` devuelve 200 y de ahí se extrajo el tag `v0.32.9`.
4. **El proxy truncaba la descarga** (cortes a 64 MB, 303 MB, 825 MB, 860 MB...). Se resolvió con:
   - `curl -C -` (resume) repetido, y luego
   - `wget -c --tries=0 --timeout=45 --waitretry=5` en **segundo plano desacoplado** (`setsid nohup ... &`) con reintentos infinitos.
5. **Tamaño final**: 2.245.396.480 bytes (~2.1 GB descomprimidos). Verificación de integridad: `zstd -t archivo.tar.zst` → imprime el tamaño descomprimido = válido.

### Instalación en espacio de usuario (SIN sudo)
El instalador oficial pone los archivos en `/usr/local` y crea un servicio `systemd`. Como `sudo` pide password (no usable en modo automatizado) y para fines docentes conviene tener todo portable, instalamos en **`~/.local/opt/ollama`**:

```bash
mkdir -p ~/.local/opt/ollama
# (el tar estaba en /tmp/opencode/ollama.tar)
tar xf ollama.tar -C ~/.local/opt/ollama --no-same-owner
```

### Estructura instalada
```
~/.local/opt/ollama/
├── bin/ollama              ← ejecutable principal
└── lib/ollama/             ← librerías compartidas
    ├── libggml-*.so        ← motor de cómputo (CPU por variantes)
    ├── cuda_v12/ cuda_v13/ ← para GPUs NVIDIA (nosotros no las usamos)
    └── vulkan/             ← backend GPU Vulkan (opcional)
```

> 📝 **Para entender:** el binario `ollama` es a la vez **cliente** (comandos `pull`, `run`, `list`) y **servidor** (comando `serve` que expone la API HTTP en el puerto 11434). El motor es `llama.cpp` con variantes optimizadas por microarquitectura CPU.

### Verificación
```bash
~/.local/opt/ollama/bin/ollama --version
# Warning: could not connect to a running Ollama instance   ← normal, el server aún no corre
# Warning: client version is 0.32.9
```

### PATH (para no escribir la ruta completa)
```bash
export PATH="$HOME/.local/opt/ollama/bin:$PATH"
```
> Idealmente agregar al `~/.bashrc`.

---

## 5. Paso 1b: Arranque del servidor Ollama

```bash
export PATH="$HOME/.local/opt/ollama/bin:$PATH"
export OLLAMA_HOST=127.0.0.1:11434
setsid nohup ollama serve > /tmp/opencode/ollama-serve.log 2>&1 < /dev/null &
```

Desglose de lo anterior:
- `setsid nohup ... &` → desacopla el proceso del terminal para que **sobreviva** al cierre de la sesión.
- `OLLAMA_HOST` → dónde escucha el servidor (solo en nuestra máquina).
- Log en `/tmp/opencode/ollama-serve.log`.

### Verificación del servidor
```bash
ollama list                    # lista modelos instalados
curl -s http://127.0.0.1:11434/api/version   # responde: {"version":"0.32.9"}
```

> 📝 **Para entender:** Ollama expone una **API REST** local. Nuestro código Python le hablará por HTTP. Es la misma idea que la API de OpenAI pero sin salir de la máquina ni pagar.

---

## 6. Paso 1c: Los modelos elegidos y por qué

Se descargan con `ollama pull <modelo>`, desde `registry.ollama.ai` (que sí pasa el firewall).

| Modelo | Tamaño | Rol | Por qué |
|---|---|---|---|
| `qwen2.5:3b` | ~1.9 GB | **LLM** (genera respuestas) | Multilingüe (incl. español), 3B parámetros en Q4, corre cómodo en CPU/RAM de 14 GB |
| `bge-m3` | ~1.2 GB | **Embeddings** (convierte texto → vectores) | Multilingüe de altísima calidad, **ideal para documentos en español**, soporta búsqueda por frase completa |

> 📝 **Para entender:** los *embeddings* convierten texto en vectores de números que capturan el **significado**, no las palabras. Textos con significados parecidos quedan "cerca" en el espacio vectorial. Son la pieza clave de la recuperación (paso "buscar" de RAG).

### Comando usado (con el proxy activo)
```bash
export http_proxy="http://proxy.agrimpex.cu:3128" https_proxy="http://proxy.agrimpex.cu:3128"
setsid nohup ollama pull qwen2.5:3b > /tmp/opencode/pull-qwen.log 2>&1 < /dev/null &
```

### Dónde se guardan los modelos
```
~/.ollama/models/
└── blobs/    ← los archivos binarios de los pesos (formato sha256-<hash>)
```
El estado del proyecto de la descarga (05:00 → aún pendiente de `bge-m3`) se documenta en [Estado actual](#8-estado-actual).

---

## 7. Paso 1d: Entorno Python (venv)

### El problema (PEP 668 / Ubuntu 24.04)
`python3 -m venv` falló: **`ensurepip is not available`**. En Ubuntu 24.04 falta el paquete `python3.12-venv` (instalable solo con sudo).

### La solución
1. Crear el venv **sin pip**:
   ```bash
   python3 -m venv --without-pip .venv
   ```
2. Descargar el instalador oficial de pip desde `bootstrap.pypa.io` (accesible):
   ```bash
   curl -sL -o /tmp/opencode/get-pip.py https://bootstrap.pypa.io/get-pip.py
   ```
3. Ejecutarlo DENTRO del venv:
   ```bash
   .venv/bin/python /tmp/opencode/get-pip.py --quiet
   ```
4. Resultado: **pip 26.2.1** en `.venv/`.

### Dependencias del proyecto (instalándose)
```bash
.venv/bin/pip install chromadb pymupdf streamlit
```

| Paquete | Rol futuro en el proyecto |
|---|---|
| `chromadb` | Base de datos de vectores (la "Vector DB"). Incluye `onnxruntime` (~250 MB) |
| `pymupdf` | Extracción de texto de PDFs (Paso 2) |
| `streamlit` | Interfaz web del chatbot (Paso 6) |

> ⚠️ La instalación tarda porque baja dependencias grandes por el proxy lento. Se corre en segundo plano con `setsid nohup`.

---

## 8. Estado actual

| Componente | Estado |
|---|---|
| Ollama v0.32.9 instalado | ✅ Listo |
| Servidor Ollama corriendo en `127.0.0.1:11434` | ✅ Listo |
| venv Python (.venv, pip 26.2.1) | ✅ Listo |
| Modelo `qwen2.5:3b` | ✅ **Descargado y verificado** (responde en español, ~12 s primera carga en CPU) |
| API `/v1` (OpenAI-compatible) | ✅ **Verificada** (`/v1/models` y `/v1/chat/completions` OK) |
| Tool calling de `qwen2.5:3b` | ✅ **Verificado** (devuelve `tool_calls` correctamente) |
| Integración OpenCode + Ollama | ✅ **Config aplicada** en `~/.config/opencode/opencode.jsonc` (JSON validado). Pendiente de probar cuando termine la descarga |
| Modelo `qwen2.5-coder:7b` | ⏳ Re-descargando desde 0 tras incidente (30% al 12/08 11:53). No tocar el proceso hasta que complete |
| Modelo `bge-m3` | ⏳ Pendiente de descargar |
| Paquetes Python (chromadb, pymupdf, streamlit) | ⏳ Interrumpido por reinicio, pendiente |
| Paso 2 (lectura de PDFs) | ⏭️ No iniciado |

### Incidente: reinicio de la máquina (12/08/2026)
- La máquina se reinició durante la noche → se limpió `/tmp` (logs perdidos) y el servidor de Ollama quedó caído.
- **Los modelos sobreviven**: viven en `~/.ollama/models` (en el home). El modelo `qwen2.5:3b` quedó completo.
- **Lección**: Ollama guarda los modelos en el home, no en `/tmp`. Los logs sí son volátiles.
- **Comando útil**: `ollama pull` reanuda descargas interrumpidas automáticamente.
- **Post-reinicio**: hay que volver a levantar el servidor (`ollama serve` en background) — no hay servicio systemd por la instalación manual sin sudo.

---

## 9. Próximos pasos

1. Terminar descargas (modelos + paquetes Python).
2. **Paso 2**: leer un PDF con `pymupdf` y extraer texto (incluye OCR para escaneados).
3. **Paso 3**: chunking (partir texto en fragmentos).
4. **Paso 4**: embeddings con `bge-m3` + guardado en `chromadb`.
5. **Paso 5**: pipeline RAG completo (buscar → armar prompt → responder con `qwen2.5:3b`).
6. **Paso 6**: UI web con `streamlit`.
7. **Fase final**: citas, metadatos, evaluación, y upgrade a un LLM más grande si la RAM lo permite.

---

## 10. Referencia rápida de comandos

```bash
# --- Ollama ---
export PATH="$HOME/.local/opt/ollama/bin:$PATH"

# Arrancar servidor
export OLLAMA_HOST=127.0.0.1:11434
setsid nohup ollama serve > /tmp/opencode/ollama-serve.log 2>&1 < /dev/null &

# Estado y consultas
ollama list                                        # modelos instalados
ollama ps                                          # modelos cargados en RAM
ollama show qwen2.5:3b                             # ficha técnica del modelo
ollama run qwen2.5:3b                              # chat interactivo
ollama run qwen2.5:3b --verbose                    # chat interactivo con métricas
curl -s http://127.0.0.1:11434/api/version         # versión del servidor

# --- Proxy (usar antes de cualquier descarga) ---
export http_proxy="http://proxy.agrimpex.cu:3128"
export https_proxy="http://proxy.agrimpex.cu:3128"

# --- Python ---
.venv/bin/python -c "import chromadb; print(chromadb.__version__)"
```

---

## 11. Gestión profesional de Ollama y qwen2.5:3b

### 11.1 Los 14 comandos de `ollama` (catálogo completo)

Obtenidos con `ollama --help` en la v0.32.9. Todos se ejecutan con el PATH configurado (`export PATH="$HOME/.local/opt/ollama/bin:$PATH"`).

| Comando | Función | Ejemplo de uso |
|---|---|---|
| `serve` | Arranca el servidor (API HTTP en `:11434`) | `ollama serve` |
| `create` | Crea un modelo custom (Modelfile) | `ollama create mi_modelo -f Modelfile` |
| `show` | Inspecciona un modelo (arquitectura, contexto, capabilities, licencia) | `ollama show qwen2.5:3b` |
| `run` | Ejecuta el modelo de forma **interactiva** (chat) | `ollama run qwen2.5:3b` |
| `stop` | Detiene un modelo que está cargado en memoria | `ollama stop qwen2.5:3b` |
| `pull` | Descarga un modelo del registro (reanuda descargas interrumpidas) | `ollama pull qwen2.5:3b` |
| `push` | Sube un modelo al registro (requiere `signin`) | `ollama push usuario/modelo` |
| `signin` | Inicia sesión en ollama.com (solo para push/cloud) | `ollama signin` |
| `signout` | Cierra sesión | `ollama signout` |
| `list` | Lista los modelos descargados | `ollama list` |
| `ps` | Muestra qué modelos están **cargados en memoria** y su uso | `ollama ps` |
| `cp` | Copia un modelo (para crear variantes con `create`) | `ollama cp qwen2.5:3b qwen2.5:3b-variante` |
| `rm` | Elimina un modelo (libera disco) | `ollama rm qwen2.5:3b` |
| `launch` | Lanza la integración con otra app (OpenCode, etc.) | `ollama launch opencode` |

### 11.2 Ficha técnica del modelo `qwen2.5:3b` (resultado real de `ollama show`)

```
Model
    architecture        qwen2
    parameters          3.1B          ← 3.1 mil millones de parámetros
    context length      32768         ← 32k tokens de contexto (máx. del modelo)
    embedding length    2048          ← dimensión del embedding interno
    quantization        Q4_K_M        ← cuantizado a 4 bits (técnica K-quants)

Capabilities
    completion                        ← genera texto
    tools                             ← ¡soporta llamadas a herramientas (tool calling)!

License
    Qwen RESEARCH LICENSE             ← no comercial sin permiso de Alibaba
```

> 📝 **Para entender:** *cuantización Q4_K_M* = los pesos del modelo se guardan en 4 bits en vez de 16. Ocupa ~4x menos RAM a costa de un poco de precisión. Es lo que permite correr un modelo de 3B en laptops.

### 11.3 Modo interactivo (`ollama run`)

```bash
ollama run qwen2.5:3b
```
Entra en un chat interactivo:
- `hola` → responde.
- `/set system "Eres un asistente de RRHH"` → cambia el system prompt en vivo.
- `/?` → lista los comandos de la sesión (set, save, clear, exit...).
- `/save` → guarda la sesión con los parámetros ajustados como modelo propio.
- `/exit` o `Ctrl+D` → sale.

Con métricas de rendimiento:
```bash
ollama run qwen2.5:3b --verbose    # muestra tokens/s, tiempos de carga, etc.
```

### 11.4 Monitoreo de memoria: `ollama ps`

```bash
ollama ps
```
Muestra qué modelos están **cargados en RAM** (no todos los descargados). Si un modelo no aparece y querés respuesta rápida, tenés que "tocarlo" una vez (Ollama lo deja cargado un tiempo). El tiempo de retención se controla con `OLLAMA_KEEP_ALIVE`.

### 11.5 El mecanismo de prueba: la API HTTP local

Ollama expone 2 APIs (misma base `http://127.0.0.1:11434`):
1. **API nativa** `/api/*` (documentada en docs.ollama.com/api)
2. **API compatible OpenAI** `/v1/*` (la que usan OpenCode y miles de apps)

| Endpoint | Función |
|---|---|
| `GET /api/version` | Versión del servidor |
| `GET /api/tags` | Lista modelos (igual que `ollama list`) |
| `GET /api/ps` | Modelos cargados en RAM |
| `POST /api/generate` | Genera texto (sin historial, un prompt) |
| `POST /api/chat` | Chat con historial |
| `POST /api/embeddings` | Genera un embedding para un texto |
| `POST /api/embed` | Igual que embeddings pero con parámetros (bge-m3) |
| `GET /v1/models` | Lista modelos (formato OpenAI) |
| `POST /v1/chat/completions` | Chat (formato OpenAI — lo usa OpenCode) |
| `POST /v1/embeddings` | Embeddings (formato OpenAI) |

**Prueba rápida #1 — generación simple** (API nativa):
```bash
curl -s http://127.0.0.1:11434/api/generate \
  -d '{"model":"qwen2.5:3b","prompt":"Qué es un vector embedding?","stream":false}'
```

**Prueba rápida #2 — chat estilo OpenAI** (lo que OpenCode usa):
```bash
curl -s http://127.0.0.1:11434/v1/chat/completions \
  -d '{"model":"qwen2.5:3b","messages":[{"role":"user","content":"Hola"}],"max_tokens":50}'
```

**Prueba rápida #3 — tool calling** (clave para programación agentica):
```bash
curl -s http://127.0.0.1:11434/v1/chat/completions \
  -d '{"model":"qwen2.5:3b","messages":[{"role":"user","content":"Usa la herramienta get_time"}],"tools":[{"type":"function","function":{"name":"get_time","description":"Obtener la hora","parameters":{"type":"object","properties":{}}}}],"max_tokens":100}'
# Respuesta esperada: {"tool_calls":[{"function":{"name":"get_time",...}}]} → verificado OK ✓
```

**Medir velocidad real:**
```bash
time curl -s http://127.0.0.1:11434/api/generate -d '{"model":"qwen2.5:3b","prompt":"hola","stream":false}' -o /dev/null
```

### 11.6 Variables de entorno útiles

| Variable | Función | Valor usado aquí |
|---|---|---|
| `OLLAMA_HOST` | Dirección donde escucha el servidor | `127.0.0.1:11434` |
| `OLLAMA_MODELS` | Carpeta donde se guardan los modelos | (default `~/.ollama/models`) |
| `OLLAMA_KEEP_ALIVE` | Cuánto tiempo retener el modelo cargado en RAM | por defecto 5 min |
| `OLLAMA_NUM_PARALLEL` | Cuántas peticiones en paralelo por modelo | 1 (CPU) |
| `OLLAMA_CONTEXT_LENGTH` | Contexto por defecto (o `num_ctx` en la petición) | 4096 default; subir a 32768 para agentes |
| `OLLAMA_DEBUG` | Logs de depuración | 1 para diagnosticar |

### 11.7 Rendimiento real medido en este equipo (12/08/2026)

- **Primera respuesta** (con carga del modelo a RAM): **12.3 s**.
- Es una laptop CPU-only: esperar varios segundos por respuesta es NORMAL.
- Consejo: con la RAM que hay, tener `qwen2.5:3b` cargado + el servidor no es problema. No cargar dos LLM grandes a la vez.

---

## 12. OpenCode + Ollama + qwen2.5:3b: programación agentica

### 12.1 ¿Es posible? → **SÍ, verificado en esta máquina (12/08/2026)**

Tres hechos comprobados:
1. **OpenCode soporta Ollama** como proveedor local (documentación oficial: `docs.ollama.com/integrations/opencode` y `opencode.ai/docs/providers/#ollama`).
2. **Ollama expone API compatible OpenAI** en `http://localhost:11434/v1` → verificado con `GET /v1/models` y `POST /v1/chat/completions`.
3. **`qwen2.5:3b` tiene capability `tools`** → verificado con una llamada real: el modelo devolvió `tool_calls` con la función solicitada.

### 12.2 Cómo encaja cada pieza

| Pieza | Rol | Dirección |
|---|---|---|
| **OpenCode** | El *agente*: lee el repo, edita archivos, ejecuta comandos, decide qué herramienta usar | tu terminal |
| **Ollama** | El *servidor local* de modelos (exponer API) | `http://127.0.0.1:11434/v1` |
| **qwen2.5:3b** | El *cerebro*: razona, decide, genera código y solicita herramientas | API OpenAI-compatible |

Flujo: OpenCode recibe tu pedido → llama al LLM vía `/v1/chat/completions` → el LLM puede responder con texto **o** solicitar una llamada de herramienta (`tool_calls`, p. ej. `edit`, `bash`, `glob`) → OpenCode ejecuta la herramienta → devuelve el resultado al LLM → el LLM continúa. Ese ciclo es la **programación agentica**.

### 12.3 Configuración manual en `opencode.json`

Archivo de configuración (uno de estos, según alcance):
- **Global**: `~/.config/opencode/opencode.jsonc` (tu estado actual: solo tiene `$schema`)
- **Por proyecto**: `./opencode.json` (se crearía en la raíz de un repo)

```jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "ollama": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "Ollama (local)",
      "options": {
        "baseURL": "http://127.0.0.1:11434/v1"
      },
      "models": {
        "qwen2.5:3b": {
          "name": "Qwen 2.5 3B (local)"
        }
      }
    }
  }
}
```

> 📝 **Para entender:** `"npm": "@ai-sdk/openai-compatible"` le dice a OpenCode "conéctate a un endpoint estilo OpenAI". El `baseURL` apunta al servidor local de Ollama. Cualquier servidor compatible OpenAI sirve (Ollama, llama.cpp, LM Studio...).

### 12.3b Configuración APLICADA en esta máquina (12/08/2026)

Estado previo: `~/.config/opencode/opencode.jsonc` contenía solo `{ "$schema": "https://opencode.ai/config.json" }`.

Contenido final del archivo (editado con la herramienta de edición de OpenCode y validado con `python3 -c "import json; json.load(open(...))"`):

```jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "ollama": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "Ollama (local)",
      "options": {
        "baseURL": "http://127.0.0.1:11434/v1"
      },
      "models": {
        "qwen2.5-coder:7b": {
          "name": "Qwen 2.5 Coder 7B (local)"
        },
        "qwen2.5:3b": {
          "name": "Qwen 2.5 3B (local)"
        }
      }
    }
  }
}
```

Notas del proceso:
- Se configuraron **ambos** modelos locales (`qwen2.5-coder:7b` y `qwen2.5:3b`) para poder alternar con `/models` según la tarea (coder para programación, 3b para tareas ligeras/RAG).
- El cambio es **aditivo y reversible**: solo agrega el provider, no altera nada existente.
- **Validación**: se comprobó que el archivo es JSON válido (paso importante: un archivo roto rompería OpenCode).

> 💡 **Tip "todo local" (opcional, no aplicado):** para que OpenCode ni siquiera use un modelo externo en tareas menores (p. ej. generar el título de la sesión), se puede fijar `"small_model": "ollama/qwen2.5:3b"` en el mismo config. No lo activamos para no depender de que el servidor de Ollama esté arriba en TODA sesión.

### 12.4 Configuración automática (la vía fácil)

Ollama 0.32+ sabe configurar OpenCode solo:

```bash
ollama launch opencode            # inicia OpenCode con el modelo de Ollama seleccionado
ollama launch opencode --config   # configura OpenCode sin iniciar sesión interactiva
```

Esto **no sobreescribe** tu `opencode.jsonc` existente: aplica config inline y respeta lo demás.

### 12.5 Uso en la práctica

1. Arrancar el servidor Ollama (Sección 5) y confirmar con `ollama list`.
2. Lanzar OpenCode (`opencode`).
3. Dentro de OpenCode:
   - `/models` → seleccionar el modelo **Qwen 2.5 3B (local)**.
   - `/connect` → si pide credenciales, elegir el provider de Ollama (sin API key: es local).
4. Pedir una tarea de código, p. ej. "crea una función que lea un CSV y devuelva el promedio de una columna". OpenCode editará archivos y ejecutará comandos usando el LLM local.

### 12.6 Advertencias honestas (leer antes de frustrarse)

| Tema | Situación real |
|---|---|
| **Contexto 32k vs 64k** | La doc oficial de OpenCode **recomienda 64k+**. `qwen2.5:3b` tiene como máximo 32k (32.768). Sirve para repos chicos; en repos grandes el modelo "olvida" el inicio. Subir `num_ctx` a 32768 en el config del modelo si es necesario. |
| **Velocidad** | 3B en CPU de laptop = respuestas de segundos a decenas de segundos. Tareas agenticas con muchas llamadas de herramienta serán LENTAS. |
| **RAM** | 14 GB totales. Cargar qwen2.5:3b (~2 GB) + sistema está bien. No correr 2 LLM pesados juntos. |
| **Calidad de código** | 3B es suficiente para scripts simples, refactors cortos y aprendizaje. Para código profesional conviene un modelo *coder* (ver 12.7). |
| **Proxy/firewall** | Todo esto es **local**: no necesita red ni proxy. Funciona 100% offline. |

### 12.7 Escalado futuro (cuando quieras más)

- **Para programación (decisión tomada el 12/08/2026)**: `qwen2.5-coder:7b` (4.7 GB). Razones: existe en el registro (los `qwen3-coder:4b/8b` NO existen en ollama, solo MoE gigantes de 30B+ inasumibles para 14 GB de RAM), calza en los ~12 GB libres, y 7B da calidad de código real con tool calling.
- **Para RAG (este proyecto)**: `qwen2.5:3b` + `bge-m3`.
- La config de OpenCode solo cambia el `models` del provider; el resto queda igual.

---

*Documento vivo: se actualiza con cada paso del proyecto.*
