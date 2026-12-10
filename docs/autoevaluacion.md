# Autoevaluación – Rúbrica TP Integrador

**Proyecto:** BookStack + MySQL + Nginx  
**Versión evaluada:** V1  

| Criterio | Nivel (V1) | Evidencia citada |
|---|---|---|
| **1. Despliegue reproducible** | Destacado | `compose.yaml`, `nginx/Dockerfile` (`nginx:1.27-alpine`), `mysql:8.4`, `bookstack:26.09.3` con versiones fijadas, `healthcheck` y `README.md` paso a paso sin pasos ocultos. |
| **2. Persistencia y recuperación** | Destacado | Prueba de conservación (`down` / `up`) y recuperación desde cero (`down -v`, restauración de `bookstack_config.tar.gz` + `backup.sql` en 30 segundos (medido en VM Debian 13 EVI-01)). Límite documentado en `README.md`: omitir `bookstack_config` pierde imágenes y configuración. |
| **3. Red y exposición** | Destacado | `docs/Diagrama-TP.png` y `compose.yaml`: red `frontend` (`proxy` ↔ `bookstack`), red `backend` con `internal: true` (`bookstack` ↔ `db`), único puerto expuesto `8080:80` y ajuste de `APP_URL` para acceso local vs remoto. |
| **4. Seguridad básica** | Destacado | `.env` en `.gitignore`, `.env.example` ficticio, `3306` sin publicar, respaldo sin `root` (`--no-tablespaces`). Riesgos abiertos en V1 (HTTP sin TLS, clave inicial por defecto) y mitigación prevista para V2 documentados en `README.md`. |
| **5. Evidencias y bitácora** | Logrado | `docs/bitacora.md` con 2 decisiones (1 por integrante), acciones, esperado/observado/conclusión y capturas de funcionamiento/restauración. |
| **6. Uso documentado de la IA** | Destacado | `docs/bitacora.md` declara consultas, respuestas relevantes, qué se aceptó/descartó (ej. `-h localhost` vs `-h 127.0.0.1`) y comprobaciones reales ejecutadas en la VM. |
| **7. Transferencia y defensa** | Logrado | Despliegue verificado en VM Debian 13 (`EVI-01`) y en la PC con Windows de Julia Gonzalez siguiendo únicamente el `README.md`; decisiones por integrante documentadas en `docs/bitacora.md`. |

---

## Trazabilidad V1 → V2 *(a completar en el cierre de V2)*
- **Limitaciones y riesgos detectados en V1:**
  - Tráfico HTTP sin cifrado TLS entre navegador y proxy.
  - Respaldo y restauración ejecutados con comandos manuales.
  - Solo el servicio `db` cuenta con `healthcheck` explícito.
- **Mejoras aplicadas en V2:** *(a completar en V2: HTTPS en Nginx con certificado autofirmado, scripts `scripts/backup.sh` y `scripts/restore.sh`, `healthcheck` en los 3 servicios)*
