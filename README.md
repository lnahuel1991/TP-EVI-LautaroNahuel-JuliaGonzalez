# Base de Conocimiento Corporativa (BookStack + MySQL + Nginx)

**Trabajo Práctico Integrador – Entornos Virtualizados (TUTI · UTN Santa Fe · 2026)**  
**Integrantes:** Lautaro Nahuel · Julia Gonzalez  
**Versión actual:** V2 (HTTPS + Healthchecks completos + Scripts de respaldo/recuperación)

Despliegue reproducible de **BookStack** (plataforma web de documentación interna y manuales para equipos/empresas) integrado con **MySQL 8.4** y un proxy inverso **Nginx** con **HTTPS (certificado autofirmado)** construido mediante `Dockerfile` propio.

---

## Arquitectura

![Diagrama de arquitectura](docs/Diagrama-TP.png)

- **`proxy` (`./nginx/Dockerfile`, basado en `nginx:1.27-alpine`):** único servicio con puertos publicados al host (`${APP_HTTPS_PORT:-8443}:443` en HTTPS con certificado autofirmado TLS 1.2/1.3 y `${APP_PORT:-8080}:80` con redirección `301` a HTTPS). Reenvía el tráfico hacia `bookstack:80` preservando `Host $http_host` y `X-Forwarded-Proto https`, permitiendo adjuntos de hasta `20M` y exponiendo `/healthz` para su `healthcheck`.
- **`bookstack` (`lscr.io/linuxserver/bookstack:26.09.3`):** aplicación web conectada a `frontend` y `backend`. Espera a que `db` esté `healthy` mediante `depends_on` y cuenta con `healthcheck` HTTP sobre `/login`.
- **`db` (`mysql:8.4`):** motor de base de datos aislado en la red `backend` (`internal: true`), sin puertos expuestos al host y con `healthcheck` (`mysqladmin ping -h 127.0.0.1`).
- **Volúmenes nombrados (portables entre Linux y Windows):**
  - `mysql_data`: tablas, usuarios, libros y páginas.
  - `bookstack_config`: configuración de la app, clave de cifrado (`APP_KEY`) y archivos/imágenes adjuntas.

---

## Requisitos previos

- **Docker Engine** y **Docker Compose v2** (`docker compose version`), en Linux o Windows (Docker Desktop).
- Puertos `8080` y `8443` libres en el equipo destino (configurables mediante `APP_PORT` y `APP_HTTPS_PORT` en `.env`).

---

## Despliegue paso a paso

### Despliegue en Linux (Docker Engine + Bash)

1. **Clonar el repositorio:**
   ```bash
   git clone https://github.com/lnahuel1991/TP-EVI-LautaroNahuel-JuliaGonzalez.git
   cd TP-EVI-LautaroNahuel-JuliaGonzalez
   ```

2. **Crear `.env` y generar automáticamente `APP_KEY`:**
   ```bash
   cp .env.example .env
   APP_KEY=$(docker run --rm --entrypoint /bin/bash lscr.io/linuxserver/bookstack:26.09.3 appkey | grep -o 'base64:[^[:space:]]*')
   sed -i "s|^APP_KEY=.*|APP_KEY=${APP_KEY}|" .env
   ```

3. **Revisar `.env`:**
   Editar `.env` si necesitás cambiar:
   - `APP_URL`: `https://localhost:8443` (acceso local) o `https://<IP-DEL-EQUIPO>:8443` (acceso desde otro equipo en la red).
   - `MYSQL_ROOT_PASSWORD`, `MYSQL_DATABASE`, `MYSQL_USER`, `MYSQL_PASSWORD`: valores de prueba propios.

4. **Construir y levantar los servicios:**
   ```bash
   docker compose up -d --build
   docker compose ps
   ```
   Esperar a que los 3 contenedores (`bookstack_db`, `bookstack_app`, `bookstack_proxy`) figuren `Up` y `(healthy)`.

5. **Solo si el host/VM Linux tiene IPv6 deshabilitado** *(si en `docker compose logs bookstack` aparece `socket() [::]:80 failed`)*:
   ```bash
   docker compose exec bookstack sed -i '/listen \[::\]/d' /config/nginx/site-confs/default.conf
   docker compose restart bookstack
   ```

6. **Acceso inicial:**
   - Abrir en el navegador la URL configurada en `APP_URL` (por defecto `https://localhost:8443`) y aceptar la advertencia del certificado autofirmado.
   - Credenciales iniciales de prueba de BookStack:
     - **Email:** `admin@admin.com`
     - **Contraseña:** `password`

### Despliegue en Windows (Docker Desktop + PowerShell)

1. **Requisitos previos:** tener habilitado WSL 2 (`wsl --install` en PowerShell como Administrador) e instalado **Docker Desktop** (abrirlo y esperar a que figure *Engine running*).

2. **Descargar el proyecto:**
   - **Opción A (con Git en PowerShell):**
     ```powershell
     git clone https://github.com/lnahuel1991/TP-EVI-LautaroNahuel-JuliaGonzalez.git
     cd TP-EVI-LautaroNahuel-JuliaGonzalez
     ```
   - **Opción B (sin Git, descargando ZIP):** ir a `https://github.com/lnahuel1991/TP-EVI-LautaroNahuel-JuliaGonzalez` → **`<> Code`** → **`Download ZIP`**, descomprimir la carpeta y abrir **PowerShell** dentro de ella.

3. **Crear `.env` y generar automáticamente `APP_KEY` (PowerShell):**
   ```powershell
   copy .env.example .env
   $out = docker run --rm --entrypoint /bin/bash lscr.io/linuxserver/bookstack:26.09.3 appkey
   $key = [regex]::Match(($out -join " "), 'base64:\S+').Value
   (Get-Content .env) -replace '^APP_KEY=.*', "APP_KEY=$key" | Set-Content .env
   ```

4. **Revisar `.env`:**
   Abrir `.env` (por ejemplo con `notepad .env`) si necesitás cambiar:
   - `APP_URL`: `https://localhost:8443` (acceso local) o `https://<IP-DEL-EQUIPO>:8443` (acceso desde otro equipo en la red).
   - `MYSQL_ROOT_PASSWORD`, `MYSQL_DATABASE`, `MYSQL_USER`, `MYSQL_PASSWORD`: valores de prueba propios.

5. **Construir y levantar los servicios (PowerShell):**
   ```powershell
   docker compose up -d --build
   docker compose ps
   ```
   Esperar a que los 3 contenedores (`bookstack_db`, `bookstack_app`, `bookstack_proxy`) figuren `Up` y `(healthy)`.

6. **Acceso inicial:**
   - Abrir en el navegador la URL configurada en `APP_URL` (por defecto `https://localhost:8443`) y aceptar la advertencia del certificado autofirmado.
   - Credenciales iniciales de prueba de BookStack:
     - **Email:** `admin@admin.com`
     - **Contraseña:** `password`

---

## Persistencia, respaldo y recuperación

### Conservación de datos (recreación de contenedores)
```bash
docker compose down
docker compose up -d
```
Los datos persisten en los volúmenes nombrados `mysql_data` y `bookstack_config`.

### Respaldo y recuperación automatizados (Linux / Windows)

Los scripts en `scripts/` automatizan el respaldo dual y la recuperación desde cero midiendo el tiempo total:

```bash
# Respaldar base de datos + volumen bookstack_config en backups/
./scripts/backup.sh

# Simular pérdida total (down -v) y recuperar en limpio midiendo segundos
./scripts/restore.sh
```

> **En Windows (PowerShell):** como Docker Desktop utiliza WSL 2, podés ejecutar los mismos scripts con `wsl bash ./scripts/backup.sh` y `wsl bash ./scripts/restore.sh` (o directamente desde **Git Bash**).

> **Límite del respaldo:** respaldar únicamente `backup.sql` sin `bookstack_config.tar.gz` conserva los textos/usuarios en MySQL, pero pierde las imágenes adjuntas y la configuración local (`APP_KEY`).

---

## Seguridad básica

- `.env`, `backups/` y claves/certificados (`*.key`, `*.crt`, `*.pem`) están excluidos del repositorio mediante `.gitignore`; se entrega `.env.example` con valores ficticios.
- La base de datos `db` no expone el puerto `3306` al host y solo es accesible desde `bookstack` en la red interna `backend`.
- El proxy Nginx cifra el tráfico cliente ↔ proxy con **HTTPS (TLS 1.2/1.3)** y certificado autofirmado generado en build, redirigiendo HTTP (`8080`) a HTTPS (`8443`).
- **Riesgos residuales conocidos:**
  - El certificado autofirmado genera advertencia en el navegador hasta reemplazarlo por uno emitido por una CA confiable (ej. Let's Encrypt en producción).
  - La contraseña inicial por defecto (`password`) debe cambiarse luego del primer inicio de sesión.

---

## Documentación adicional

- `docs/Diagrama-TP.png`: diagrama de arquitectura.
- `docs/bitacora.md`: registro de decisiones técnicas y uso de IA.
- `docs/autoevaluacion.md`: autoevaluación según la rúbrica y trazabilidad V1 → V2.
- `docs/evidencias/`: capturas de despliegue, healthchecks y restauración.
