# Base de Conocimiento Corporativa (BookStack + MySQL + Nginx)

**Trabajo Práctico Integrador – Entornos Virtualizados (TUTI · UTN Santa Fe · 2026)**  
**Integrantes:** Lautaro Nahuel · Julia Gonzalez

Despliegue reproducible de **BookStack** (plataforma web de documentación interna y manuales para equipos/empresas) integrado con **MySQL 8.4** y un proxy inverso **Nginx** construido mediante `Dockerfile` propio.

---

## Arquitectura

![Diagrama de arquitectura](docs/Diagrama-TP.png)

- **`proxy` (`./nginx/Dockerfile`, basado en `nginx:1.27-alpine`):** único servicio con puerto publicado al host (`${APP_PORT:-8080}:80`). Reenvía el tráfico hacia `bookstack:80` preservando el header `Host $http_host` y permitiendo adjuntos de hasta `20M`.
- **`bookstack` (`lscr.io/linuxserver/bookstack:26.09.3`):** aplicación web conectada a `frontend` y `backend`. Espera a que `db` esté `healthy` mediante `depends_on`.
- **`db` (`mysql:8.4`):** motor de base de datos aislado en la red `backend` (`internal: true`), sin puertos expuestos al host y con `healthcheck` (`mysqladmin ping`).
- **Volúmenes nombrados (portables entre Linux y Windows):**
  - `mysql_data`: tablas, usuarios, libros y páginas.
  - `bookstack_config`: configuración de la app, clave de cifrado y archivos/imágenes adjuntas.


---

## Requisitos previos

- **Docker Engine** y **Docker Compose v2** (`docker compose version`), en Linux o Windows (Docker Desktop).
- Puerto `8080` libre en el equipo destino (configurable mediante `APP_PORT` en `.env`).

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
   - `APP_URL`: `http://localhost:8080` (acceso local) o `http://<IP-DEL-EQUIPO>:8080` (acceso desde otro equipo en la red).
   - `MYSQL_ROOT_PASSWORD`, `MYSQL_DATABASE`, `MYSQL_USER`, `MYSQL_PASSWORD`: valores de prueba propios.

4. **Construir y levantar los servicios:**
   ```bash
   docker compose up -d --build
   docker compose ps
   ```
   Esperar a que `bookstack_db` figure `(healthy)` y los 3 contenedores estén `Up`.

5. **Solo si el host/VM Linux tiene IPv6 deshabilitado** *(si en `docker compose logs bookstack` aparece `socket() [::]:80 failed`)*:
   ```bash
   docker compose exec bookstack sed -i '/listen \[::\]/d' /config/nginx/site-confs/default.conf
   docker compose restart bookstack
   ```

6. **Acceso inicial:**
   - Abrir en el navegador la URL configurada en `APP_URL` (por defecto `http://localhost:8080`).
   - Credenciales iniciales de prueba de BookStack:
     - **Email:** `admin@admin.com`
     - **Contraseña:** `password`

### Despliegue rápido en Windows (Docker Desktop + PowerShell)

1. **Requisitos:** tener habilitado WSL 2 (`wsl --install`) e instalado **Docker Desktop** (esperar a que figure *Engine running*).
2. **Descargar el proyecto:**
   - **Con Git (Git Bash):** `git clone https://github.com/lnahuel1991/TP-EVI-LautaroNahuel-JuliaGonzalez.git && cd TP-EVI-LautaroNahuel-JuliaGonzalez` (luego seguir los mismos pasos de Linux).
   - **Sin Git (ZIP + PowerShell):** ir a `https://github.com/lnahuel1991/TP-EVI-LautaroNahuel-JuliaGonzalez` → **`<> Code`** → **`Download ZIP`**, descomprimir y abrir PowerShell dentro de la carpeta.
3. **Configurar `.env` y levantar el stack (PowerShell):**
   ```powershell
   # 1. Crear el archivo .env a partir de la plantilla de ejemplo
   copy .env.example .env

   # 2. Generar una APP_KEY válida usando un contenedor temporal (--rm se borra al terminar)
   $out = docker run --rm --entrypoint /bin/bash lscr.io/linuxserver/bookstack:26.09.3 appkey

   # 3. Extraer la clave "base64:..." de la salida y guardarla dentro de .env
   $key = [regex]::Match(($out -join " "), 'base64:\S+').Value
   (Get-Content .env) -replace '^APP_KEY=.*', "APP_KEY=$key" | Set-Content .env

   # 4. Construir la imagen propia de Nginx y levantar los 3 servicios en segundo plano
   docker compose up -d --build

   # 5. Verificar que los contenedores estén Up y db figure (healthy)
   docker compose ps
   ```
4. Esperar a que `bookstack_db` figure `(healthy)` y abrir `http://localhost:8080` (`admin@admin.com` / `password`).

---

## Persistencia, respaldo y recuperación

### Conservación de datos (recreación de contenedores)
```bash
docker compose down
docker compose up -d
```
Los datos persisten en los volúmenes nombrados `mysql_data` y `bookstack_config`.

### Respaldo completo (base de datos + archivos)
```bash
mkdir -p backups
set -a && source .env && set +a

# Base de datos (--no-tablespaces evita requerir privilegios de root)
docker compose exec -T db mysqldump --no-tablespaces -u"$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE" > backups/backup.sql

# Volumen de configuración y adjuntos (verificar prefijo de volumen con: docker volume ls)
docker run --rm \
  -v tp-evi-lautaronahuel-juliagonzalez_bookstack_config:/data \
  -v "$(pwd)/backups:/backup" \
  alpine tar czf /backup/bookstack_config.tar.gz -C /data .
```

### Recuperación en otro entorno (desde cero)
```bash
# 1. Crear redes y volúmenes vacíos sin iniciar contenedores
docker compose up --no-start

# 2. Restaurar archivos/configuración
docker run --rm \
  -v tp-evi-lautaronahuel-juliagonzalez_bookstack_config:/data \
  -v "$(pwd)/backups:/backup" \
  alpine tar xzf /backup/bookstack_config.tar.gz -C /data

# 3. Iniciar MySQL y esperar a que pase el healthcheck
docker compose up -d --wait db

# 4. Importar el dump SQL
set -a && source .env && set +a
docker compose exec -T db mysql -u"$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE" < backups/backup.sql

# 5. Iniciar el resto de los servicios
docker compose up -d
```

> **Límite del respaldo:** respaldar únicamente `backup.sql` sin `bookstack_config.tar.gz` conserva los textos/usuarios en MySQL, pero pierde las imágenes adjuntas y la configuración local.

---

## Seguridad básica

- `.env` y `backups/` están excluidos del repositorio mediante `.gitignore`; se entrega `.env.example` con valores ficticios.
- La base de datos `db` no expone el puerto `3306` al host y solo es accesible desde `bookstack` en la red interna `backend`.
- **Riesgos abiertos en V1 y mitigación prevista (V2):**
  - El tráfico proxy ↔ cliente utiliza HTTP sin cifrado en red local (mitigación V2: habilitar HTTPS con certificado en Nginx).
  - La contraseña inicial por defecto (`password`) debe cambiarse luego del primer inicio de sesión.

---

## Documentación adicional

- `docs/Diagrama-TP.png`: diagrama de arquitectura.
- `docs/bitacora.md`: registro de decisiones técnicas y uso de IA.
- `docs/autoevaluacion.md`: autoevaluación según la rúbrica (V1 / V2).
