# Bitácora de Decisiones Técnicas y Uso de IA

**Proyecto:** Base de Conocimiento Corporativa (BookStack + MySQL + Nginx)  
**Integrantes:** Lautaro Nahuel y Julia Gonzalez

---

## Decisión 1: Proxy inverso Nginx y preservación de puerto
- **Autoría:** Lautaro Nahuel
- **Herramienta y consulta:** Consulta sobre cómo configurar Nginx como proxy inverso hacia BookStack en un puerto no estándar (`8080`) y permitir la carga de imágenes.
- **Respuesta relevante:** Utilizar `proxy_pass http://bookstack:80;`, `proxy_set_header Host $http_host;` (en lugar de `$host`) y `client_max_body_size 20M;`.
- **Qué aceptamos / descartamos y por qué:** Aceptamos `$http_host` y `client_max_body_size 20M` porque BookStack necesita conservar el puerto `:8080` en sus redirecciones y aceptar adjuntos. Descartamos usar `$host` (elimina el puerto) y descartamos exponer directamente el contenedor `bookstack` al host para mantener un único punto de entrada.
- **Prueba propia:**
  - *Esperado:* Acceder vía `http://<IP-VM>:8080`, iniciar sesión y subir una imagen en una página sin perder el puerto ni recibir error 413.
  - *Observado:* En el primer intento devolvió `502 Bad Gateway` por falta de `APP_KEY` y bloqueo IPv6 (`listen [::]:80`) en la VM; tras generar `APP_KEY` y remover `listen [::]` del Nginx interno de BookStack, cargó correctamente el login, las páginas y la imagen en `:8080`.
  - *Conclusión:* El proxy en `nginx/Dockerfile` aísla la aplicación y mantiene correctamente el enrutamiento en `:8080`.

---

## Decisión 2: Healthcheck TCP de MySQL y respaldo sin privilegios de root
- **Autoría:** Julia Gonzalez
- **Herramienta y consulta:** Consulta sobre cómo garantizar que MySQL 8.4 esté listo antes de restaurar/conectar BookStack y cómo ejecutar `mysqldump` con el usuario de la aplicación.
- **Respuesta relevante:** Usar `mysqladmin ping -h 127.0.0.1` en el `healthcheck` de `compose.yaml` y agregar `--no-tablespaces` en `mysqldump`.
- **Qué aceptamos / descartamos y por qué:** Descartamos `-h localhost` porque el MySQL temporal de inicialización de `mysql:8.4` respondía por socket local y luego se reiniciaba, causando `ERROR 2002` durante la restauración; aceptamos `-h 127.0.0.1` porque solo responde cuando el servidor TCP definitivo está activo. También aceptamos `--no-tablespaces` para respaldar sin requerir privilegio `PROCESS` (`root`).
- **Prueba propia:**
  - *Esperado:* Tras `docker compose down -v`, restaurar `bookstack_config.tar.gz` y `backup.sql` esperando con `docker compose up -d --wait db`, recuperando el libro y las páginas creadas.
  - *Observado:* Con `-h localhost` falló la importación con `ERROR 2002`; con `-h 127.0.0.1` y la verificación `SELECT id, type, name FROM entities;`, la base y los archivos se restauraron completos sin errores de migración.
  - *Conclusión:* El `healthcheck` por TCP (`127.0.0.1`) junto al respaldo dual (`backup.sql` + `bookstack_config.tar.gz`) asegura una recuperación consistente.
