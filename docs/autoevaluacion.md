# Autoevaluación – Rúbrica TP Integrador

**Proyecto:** BookStack + MySQL + Nginx  
**Versión evaluada:** V2  

| Criterio | Nivel (V2) | Evidencia citada |
|---|---|---|
| **1. Despliegue reproducible** | Destacado | `compose.yaml`, `nginx/Dockerfile` (`nginx:1.27-alpine`), `mysql:8.4`, `bookstack:26.09.3` con versiones fijadas, `healthcheck` en los 3 servicios (`db`, `bookstack`, `proxy`) y `README.md` paso a paso sin pasos ocultos. |
| **2. Persistencia y recuperación** | Destacado | Prueba de conservación (`down` / `up`) y recuperación automatizada desde cero con `scripts/backup.sh` y `scripts/restore.sh` (`down -v`, restauración de `bookstack_config.tar.gz` + `backup.sql` en `29` segundos en VM Debian 13 `EVI-01`). Límite documentado en `README.md`: omitir `bookstack_config` pierde imágenes y configuración. |
| **3. Red y exposición** | Destacado | `docs/Diagrama-TP.png` y `compose.yaml`: red `frontend` (`proxy` ↔ `bookstack`), red `backend` con `internal: true` (`bookstack` ↔ `db`), único servicio expuesto `proxy` (`8080:80` → `8443:443`) y ajuste de `APP_URL` para acceso local vs remoto. |
| **4. Seguridad básica** | Destacado | `.env` y certificados en `.gitignore`, `.env.example` ficticio, `3306` sin publicar, respaldo sin `root` (`--no-tablespaces`) y tráfico cifrado con HTTPS/TLS en Nginx (certificado autofirmado). Riesgos residuales documentados en `README.md`. |
| **5. Evidencias y bitácora** | Destacado | `docs/bitacora.md` con decisiones documentadas (1 por integrante), esperado/observado/conclusión y capturas de V1 y V2 en `docs/evidencias/` (HTTPS, 3 servicios `healthy`, ejecución de `backup.sh`/`restore.sh`). |
| **6. Uso documentado de la IA** | Destacado | `docs/bitacora.md` declara consultas, respuestas relevantes, qué se aceptó/descartó (ej. `-h localhost` vs `-h 127.0.0.1`, generación de certificado en build vs host) y comprobaciones reales ejecutadas en la VM. |
| **7. Transferencia y defensa** | Destacado | Despliegue verificado en VM Debian 13 (`EVI-01`) y en la PC con Windows de Julia Gonzalez siguiendo únicamente el `README.md`; decisiones por integrante documentadas en `docs/bitacora.md`. |

---

## Trazabilidad V1 → V2

- **Limitaciones y riesgos detectados en V1:**
  1. Tráfico HTTP sin cifrado TLS entre navegador y proxy (`proxy` escuchando solo en puerto `80` mapeado a `8080`).
  2. Respaldo y restauración ejecutados con comandos manuales propensos a error humano.
  3. Solo el servicio `db` contaba con `healthcheck` explícito (`bookstack` y `proxy` dependían sin verificación de estado).
- **Mejoras aplicadas en V2:**
  1. **HTTPS en Nginx (`nginx/Dockerfile`, `nginx/nginx.conf`, `compose.yaml`):** generación automática de certificado autofirmado X.509 en el build de la imagen, soporte TLS 1.2/1.3 en puerto `443` (`8443:443`), redirección `301` desde HTTP (`8080:80`) y header `X-Forwarded-Proto https`.
  2. **Bonus *Botón de rescate* (`scripts/backup.sh`, `scripts/restore.sh`):** automatización del respaldo dual (`backup.sql` + `bookstack_config.tar.gz`) y de la recuperación completa desde cero (`down -v` → `up --wait`) con medición de tiempo y verificación SQL.
  3. **Healthcheck completo (`compose.yaml`):** incorporación de `healthcheck` en `bookstack` (`/login`) y `proxy` (`/healthz` sobre HTTPS), encadenando `depends_on` con `condition: service_healthy` en los 3 servicios.
  4. **Actualización documental:** `README.md`, `docs/autoevaluacion.md` y nuevas capturas en `docs/evidencias/`.
