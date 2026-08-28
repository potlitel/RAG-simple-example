# 🦾 DeepSeek Harness (dsh) — Guía de instalación y uso 🚀

> 📝 Documento generado a partir de la sesión de instalación/configuración realizada en el equipo (Ubuntu 24.04, x86_64, MATE).

**DeepSeek Harness (`dsh`)** es un harness de agentes open-source (MIT) desarrollado por DeepSeek AI, con arquitectura "todo es un plugin" (basado en Cordis). Incluye una **Web UI** local para interactuar con agentes que pueden leer/editar archivos, ejecutar comandos, delegar trabajo y mantener planes. 🧠💡

- 🔗 Repositorio: <https://github.com/deepseek-ai/deepseek-harness>
- 🌐 Web: <https://deepseek.com/harness>
- ⚠️ Estado: *developer preview* (puede haber cambios incompatibles entre versiones)

---

## 1. Requisitos 📋

- ✅ **Node.js 22+** (en este equipo: Node v24.19.0, npm 11.17.0)
- 🔌 Conexión a `registry.npmjs.org`

---

## 2. Instalación 📦

El paquete se ejecuta directamente con npx (no requiere instalación global): 🚀

```bash
npx @deepseek-ai/dsh web
```

💾 Paquete instalado/cacheado:

| Dato | Valor |
|---|---|
| 📦 Paquete | `@deepseek-ai/dsh` |
| 🏷️ Versión | `0.1.0-rc.7` |
| ⚙️ Binario | `dsh` |
| 📂 Ubicación caché npx | `~/.npm/_npx/1e7f6d9597241db0/` |

---

## 3. Configuración previa de npm (proxy corporativo) 🔌🌐

El equipo está detrás de un proxy corporativo (`proxy.agrimpex.cu:3128`). **Sin configurar el proxy, npm falla con error de red.** Configurar una sola vez: ⚠️

```bash
npm config set proxy http://proxy.agrimpex.cu:3128
npm config set https-proxy http://proxy.agrimpex.cu:3128
```

✅ Verificar acceso al registry:

```bash
npm ping
# npm notice PONG 1478ms  → OK
```

---

## 4. Ejecución / Lanzamiento 🚀▶️

### 4.1 Arranque (con --no-open para no abrir navegador) 🌱

```bash
npx --yes @deepseek-ai/dsh web --no-open
```

La Web UI arranca en **`http://127.0.0.1:3080`** por defecto. 🌍

### 4.2 Arranque en background (modo servidor) 🔄

```bash
setsid bash -c 'npx --yes @deepseek-ai/dsh web --no-open > /tmp/dsh_web.log 2>&1; echo "EXIT=$?" >> /tmp/dsh_web.log' </dev/null >/dev/null 2>&1 &
```

### 4.3 Verificación de que está corriendo 🔍

```bash
ss -tlnp | grep 3080        # debe aparecer LISTEN en 127.0.0.1:3080
curl -fsSL -o /dev/null -w "HTTP %{http_code}\n" http://127.0.0.1:3080   # HTTP 200
```

Salida esperada del arranque: 📤

```
dsh web: http://127.0.0.1:3080
```

---

## 5. Configuración de memoria (importante) 🧠⚡

### 5.1 Síntoma exacto 💥

El primer arranque (`npx --yes @deepseek-ai/dsh web --no-open`) muere tras ~7 minutos consumiendo memoria hasta agotar el heap por defecto de V8 (~2 GB), con **exit code 134** y `core dumped`. Salida real observada en este equipo: 🔻

```
potlitel@potlitel-HP-Laptop:~$ npx --yes @deepseek-ai/dsh web --no-open⠸
<--- Last few GCs --->

[8707:0xefd1000]   446901 ms: Scavenge (interleaved) 2045.2 (2049.5) -> 2043.3 (2049.5) MB, pooled: 0 MB, 6.05 / 0.00 ms  (average mu = 0.325, current mu = 0.267) allocation failure;
[8707:0xefd1000]   447651 ms: Mark-Compact (reduce) 2045.5 (2050.0) -> 2043.0 (2045.7) MB, pooled: 0 MB, 488.04 / 0.00 ms  (+ 170.7 ms in 34 steps since start of marking, biggest step 5.0 ms, walltime since start of marking 699 ms) (average mu = 0.294, cu
FATAL ERROR: Ineffective mark-compacts near heap limit Allocation failed - JavaScript heap out of memory
----- Native stack trace -----

 1: 0x75356c node::OOMErrorHandler(char const*, v8::OOMDetails const&) [npm exec @deepseek-ai/dsh web --no-open]
 2: 0xc52cd0  [npm exec @deepseek-ai/dsh web --no-open]
 ...
Aborted (core dumped)
```

🔑 Claves para reconocer el error:
- Las líneas `<--- Last few GCs --->` muestran consumo estancado en **~2045 MB** (= límite del heap default).
- El `FATAL ERROR: ... JavaScript heap out of memory` es de V8, **no es un bug de red ni del proxy**.
- `Aborted (core dumped)` → exit **134** (SIGABRT).

### 5.2 Causa ⚠️

V8 limita el heap viejo (old space) a ~2 GB por defecto. El bundle de la Web UI de `dsh` supera ese límite al cargar, el GC no puede liberar nada útil (*ineffective mark-compacts*) y el proceso se aborta. **No es un problema de instalación**: reintentar el mismo comando sin más fallará igual.

### 5.3 Solución exacta — cómo continuar, paso a paso ✅🛠️

**Paso 1.** Asegúrate de que no quedó ningún proceso zombi colgando:

```bash
pgrep -af "dsh web" || echo "sin procesos residuales"
# Si apareciera algo: kill <PID>
```

**Paso 2.** Relanzar aumentando el heap de V8 con `NODE_OPTIONS` (valor probado en este equipo: **6144 MB**):

```bash
NODE_OPTIONS="--max-old-space-size=6144" npx --yes @deepseek-ai/dsh web --no-open
```

> 💡 No hace falta borrar la caché de npx (`~/.npm/_npx/1e7f6d9597241db0/`); el paquete ya está instalado y se reutiliza.

**Paso 3.** Esperar la salida esperada (puede tardar un poco más que un arranque normal):

```
dsh web: http://127.0.0.1:3080
```

**Paso 4.** Dejar esa terminal abierta y verificar desde otra (o en background, sección 4.2, anteponiendo igualmente el `NODE_OPTIONS=...`):

```bash
ss -tlnp | grep 3080        # debe aparecer LISTEN en 127.0.0.1:3080
curl -fsSL -o /dev/null -w "HTTP %{http_code}\n" http://127.0.0.1:3080   # HTTP 200
```

**Paso 5.** Abrir `http://127.0.0.1:3080` en el navegador y continuar con la configuración de modelos (secciones 6/7).

### 5.4 Arranque en background con el heap ampliado 🔄

Combinando las secciones 4.2 y 5.3 (así fue como quedó operativo en este equipo):

```bash
setsid bash -c 'NODE_OPTIONS="--max-old-space-size=6144" npx --yes @deepseek-ai/dsh web --no-open > /tmp/dsh_web.log 2>&1; echo "EXIT=$?" >> /tmp/dsh_web.log' </dev/null >/dev/null 2>&1 &
tail -f /tmp/dsh_web.log    # esperar la línea: dsh web: http://127.0.0.1:3080
```

### 5.5 Hacerlo permanente (opcional) ♾️

Para no teclearlo cada vez, añadir un alias a `~/.bashrc`:

```bash
echo 'alias dsh-web='"'"'NODE_OPTIONS="--max-old-space-size=6144" npx --yes @deepseek-ai/dsh web --no-open'"'"'' >> ~/.bashrc
source ~/.bashrc
dsh-web
```

### 5.6 Elección del valor 📏

| Valor | Cuándo usarlo |
|---|---|
| `--max-old-space-size=4096` | Equipos con poca RAM libre (< 8 GB); puede no bastar |
| `--max-old-space-size=6144` | ✅ **Valor probado y suficiente en este equipo** |
| `--max-old-space-size=8192` | Si 6144 volviera a fallar con el mismo error |

⚠️ Comprobar RAM disponible antes de subir el valor: `free -h`. El heap indicado es un *límite*, no una reserva: Node solo lo usa si lo necesita.

> ❌ Lo que **NO** soluciona este error: reinstalar el paquete, limpiar la caché de npm, cambiar de proxy o repetir el comando tal cual. Es exclusivamente un límite de heap de V8.

---

## 6. Configuración de modelos ⚙️🤖

📂 Datos de configuración guardados en **`~/.dsh/`** (`$DSH_HOME`):

```
~/.dsh/
├── settings.yaml          # ajustes (provider routes, onboarding)
├── profiles/              # perfiles
├── storages/              # almacenes de sesiones
└── .credentials.yaml      # claves de API (write-only, se crea al guardar)
```

### 6.1 Desde la Web UI 🖥️

En **Settings → Models**: 🔧

- 🐋 **DeepSeek (card oficial)**: introducir el API key de <https://platform.deepseek.com/> y guardar. La ruta queda usable sin reiniciar.
- ➕ **Add provider**: seleccionar proveedor del catálogo (Anthropic, OpenAI, etc.) e introducir su API key.
- 🛠️ **Add a custom provider**: para gateways propios, Ollama, servidores self-hosted, o cualquier endpoint compatible con OpenAI.

### 6.2 API key de DeepSeek (pago por uso) 💳🔑

1. 🗝️ Crear cuenta/API key en <https://platform.deepseek.com/>.
2. 🖥️ En la UI: **Settings → Models → card DeepSeek** → pegar la key → **Save**.
3. 🔒 La key queda guardada en `~/.dsh/.credentials.yaml` (referenciada, no se vuelve a mostrar en la UI).

💰 Tarifas aproximadas (referencia): ~$0.28 / M tokens de entrada — barato pero **no es gratuito**.

---

## 7. Configuración con Ollama (100% gratuito, modelos locales) 🦙💸

Esta es la vía recomendada en este equipo porque ya se usan modelos locales de Qwen vía Ollama (mismo setup que OpenCode). 👍

### 7.1 Arrancar Ollama 🚀

```bash
setsid /home/potlitel/.local/opt/ollama/bin/ollama serve >/tmp/ollama.log 2>&1 &
```

✅ Verificar:

```bash
/home/potlitel/.local/opt/ollama/bin/ollama list
```

📦 Modelos disponibles en este equipo:

| 🏷️ Modelo | 🆔 ID | 📏 Tamaño |
|---|---|---|
| `qwen2.5-coder:7b` | dae161e27b0e | 4.7 GB |
| `qwen2.5:3b` | 357c53fb659c | 1.9 GB |
| `bge-m3:latest` | 790764642607 | 1.2 GB |

### 7.2 Añadir Ollama como custom provider (vía UI) ➕🦙

En **Settings → Models → Add a custom provider**: 🖥️

| 🔤 Campo | 💎 Valor |
|---|---|
| Provider ID | `ollama` |
| Base URL | `http://127.0.0.1:11434/v1` |
| API protocol | `openai-completions` |
| API key | cualquier texto (p. ej. `ollama`) |
| Models | `qwen2.5-coder:7b`, `qwen2.5:3b` |

### 7.3 Configuración manual vía `settings.yaml` ✍️

Equivalente a lo anterior, se puede escribir directamente en `~/.dsh/settings.yaml`: 📝

```yaml
llm-pi-ai:
  providers:
    ollama:
      apiKeyEnv: OLLAMA_KEY
      api: openai-completions
      baseURL: http://127.0.0.1:11434/v1
      models:
        - id: qwen2.5-coder:7b
        - id: qwen2.5:3b
```

### 7.4 Ajuste de compatibilidad (modelos razonadores) 🧩

Ollama es OpenAI-compatible pero algunos gateways rechazan el rol `developer` o el campo `max_completion_tokens`. Si un modelo falla con eso, añadir `compat` en la ruta: ⚠️🛠️

```yaml
llm-pi-ai:
  providers:
    ollama:
      apiKeyEnv: OLLAMA_KEY
      api: openai-completions
      baseURL: http://127.0.0.1:11434/v1
      compat:
        supportsDeveloperRole: false
        maxTokensField: max_tokens
      models:
        - id: qwen2.5-coder:7b
```

---

## 7.5 Configuración con Z.AI (modelos gratuitos en la nube) ☁️🆓

Vía de respaldo cuando no interesa cargar modelos locales: **GLM de Zhipu AI (z.ai)** ofrece modelos **gratuitos** vía API en la nube (`glm-4.5-flash`, `glm-4.7-flash`). Esta es la configuración que quedó operativa y estable en este equipo (2026-08).

### 7.5.1 Crear cuenta y token en z.ai 🗝️

1. 🌐 Ir a <https://z.ai/> y crear una cuenta (Google o email).
2. 🪪 Iniciar sesión en <https://z.ai/console/overview> (la consola de usuarios).
3. 🔑 En la consola, sección **API Keys** → **Create New API Key** → copiar la clave (formato tipo `xxxxxxxx.yyyyyyyy`).
   - ⚠️ La clave se muestra **una sola vez**; guardarla en un gestor de contraseñas.
   - ℹ️ En el plan gratuito el token funciona sin tarjeta de crédito; hay límites de RPM/TPS (si se excede aparece HTTP 429 `1302/1305` — el harness reintenta automáticamente).
4. 🔌 Modelos gratuitos válidos en z.ai:
   - `glm-4.5-flash` — razonador rápido, ideal como agente default.
   - `glm-4.7-flash` — variante más reciente.

### 7.5.2 Guardar la clave en dsh 🔒

En **Settings → Models → Add a custom provider** (o manualmente, sección 7.5.3), y la clave se guarda en `~/.dsh/.credentials.yaml` (se referencia con `ZAI_API_KEY`, nunca se vuelve a mostrar en la UI):

```bash
grep -c ZAI_API_KEY ~/.dsh/.credentials.yaml   # debe devolver 1
```

### 7.5.3 Configuración manual (settings.yaml) — LA QUE FUNCIONA ✅

Equivalente a lo anterior, escrito directamente en `~/.dsh/settings.yaml`. **Claves del éxito:**
- `defaultContextWindow: 32768` — **importantísimo**. Con un valor pequeño (8192 probado previamente) el clamp interno de pi-ai (`clampMaxTokensToContext`: `contextWindow − contexto_estimado − 4096` de seguridad) derrumbaba `maxTokens` a **1**, provocando el síntoma `outputTokens: 1` + `finish=length` → *"Output token limit reached"* en **toda** pregunta, sin importar el `maxTokens` declarado.
- `maxTokens: 16384` **por entrada de modelo** (no solo `defaultMaxTokens` del proveedor) para que `configuredMaxTokens` se propague al request (`defaultMaxTokens` del adaptador se descarta en el proposal — ver `dsh-llm-pi-ai`).
- `compat.maxTokensField: max_tokens` + `supportsDeveloperRole: false` (GLM rechaza rol `developer`).

```yaml
llm-pi-ai:
  providers:
    zai:
      apiKeyEnv: ZAI_API_KEY
      api: openai-completions
      baseURL: https://api.z.ai/api/paas/v4
      defaultContextWindow: 32768
      defaultMaxTokens: 16384
      compat:
        supportsDeveloperRole: false
        maxTokensField: max_tokens
      models:
        - id: glm-4.7-flash
          maxTokens: 16384
        - id: glm-4.5-flash
          maxTokens: 16384

agent-default-model:
  provider: zai
  model: glm-4.5-flash
```

Notas:
- ✅ Probar el endpoint directamente (debug): `curl` al `chat/completions` con `Authorization: Bearer <KEY>`. Con `max_tokens: 16384` y una historia larga se recibe `finish_reason: "stop"` y `completion_tokens > 1`. Si se recibe `stopReason: "length"` con `outputTokens: 1`, revisar `contextWindow` (sección 7.5.3).
- ⚠️ `glm-4.5-flash` es un **modelo de razonamiento**: anteja un bloque `reasoning_content` (puede tardar 30-75 s). No es un cuelgue; es el "pensamiento" previo a responder (dsh lo muestra como bloque `thinking`).
- 💾 Tras editar `settings.yaml`: reiniciar `dsh` (las instancias viejas no siempre relen el archivo de inmediato). Ver `pkill -f "dsh web"` + sección 4.2.

---

## 8. Uso básico de la Web UI 🖥️💬

1. ⚙️ **Configurar modelo** (sección 6/7).
2. 📁 **Elegir workspace**: *Choose workspace* → añadir el directorio del proyecto donde se lanzó `dsh` y seleccionarlo. Sin workspace el composer de sesiones no está disponible.
3. 🚀 **Ejecutar una tarea**: iniciar sesión y enviar p.ej. *"Summarize this repository and identify its main packages"*. El agente puede leer/editar archivos del workspace, ejecutar comandos, delegar y mantener un plan. La UI pide aprobación según la política de permisos activa. 🤖✅

---

## 9. Troubleshooting 🛠️🔍

| 🚨 Problema | ✅ Solución |
|---|---|
| `Connection error.` / `TRANSPORT` tras `Retried model request (5/5)` con proveedores cloud (zai, huggingface, novita) | El runtime de Node ignora el proxy de npm y el firewall bloquea la salida directa (`ETIMEDOUT`). Lanzar dsh con `HTTPS_PROXY`/`HTTP_PROXY` apuntando al proxy corporativo **más** `NODE_USE_ENV_PROXY=1` (Node 24 no usa el proxy por defecto) y `NO_PROXY=127.0.0.1,localhost,::1`. El lanzador `~/.local/bin/dsh-web.sh` ya lo incluye |
| `Connection error.` solo con modelos Ollama | El servidor Ollama no está corriendo: `setsid /home/potlitel/.local/opt/ollama/bin/ollama serve >/tmp/ollama.log 2>&1 &` y verificar `ss -tln \| grep 11434` |
| `JavaScript heap out of memory` al arrancar (exit 134, `core dumped`) | `NODE_OPTIONS="--max-old-space-size=6144"` — procedimiento completo paso a paso en la **sección 5** |
| Error de red al instalar | Configurar proxy npm (sección 3) |
| `MISSING_CREDENTIAL` | Guardar la key del proveedor en Models page o definir la variable de entorno referenciada |
| `UNKNOWN_MODEL` | Seleccionar un modelo configurado o añadir el modelo al custom provider |
| `Fetching available models` da 401 | Revisar la key; introducir modelos manualmente si el endpoint no expone `GET /models` |
| El gateway rechaza todo aunque key/URL son correctos | `compat.supportsDeveloperRole: false` y/o `compat.maxTokensField: max_tokens` |
| Solo fallan los modelos razonadores | pi-ai envía system prompt con rol `developer`; poner `compat.supportsDeveloperRole: false` |
| `Output token limit reached` / `finish=length` con `outputTokens: 1` en **cualquier** pregunta | El `contextWindow` configurado es pequeño: el clamp `clampMaxTokensToContext` (contextWindow − contexto − 4096) reduce `maxTokens` a ~1. Subir `defaultContextWindow` a **32768** (sección 7.5.3). No es el `maxTokens` |
| HTTP 429 `1305` / `1302` (rate limit z.ai) | Compartido el plan gratuito: esperar los retries automáticos del harness (`llm/retry`, por defecto 5 reintentos con backoff) o esperar un minuto entre requests |

---

## 10. Comandos útiles de referencia ⌨️⚡

```bash
# Lanzar servidor y abrir navegador (default)
npx @deepseek-ai/dsh web

# Lanzar sin abrir navegador (útil para SSH/remote)
npx @deepseek-ai/dsh web --no-open

# Con más memoria de heap
NODE_OPTIONS="--max-old-space-size=6144" npx --yes @deepseek-ai/dsh web --no-open

# Verificar puerto
ss -tlnp | grep 3080

# Ollama local
/home/potlitel/.local/opt/ollama/bin/ollama serve      # arrancar
/home/potlitel/.local/opt/ollama/bin/ollama list        # listar modelos
```

---

*🕒 Última actualización: agosto 2026 · Sesión de instalación/configuración en equipo Ubuntu 24.04 (MATE) con proxy corporativo. Incluye configuración estable de z.ai (GLM) gratuita. 🎉*