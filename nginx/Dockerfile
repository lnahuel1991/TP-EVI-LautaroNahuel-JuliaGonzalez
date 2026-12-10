FROM nginx:1.27-alpine

RUN apk add --no-cache openssl curl \
    && mkdir -p /etc/nginx/certs \
    && openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
       -keyout /etc/nginx/certs/selfsigned.key \
       -out /etc/nginx/certs/selfsigned.crt \
       -subj "/C=AR/ST=SantaFe/L=SantaFe/O=UTN-EVI/CN=bookstack.local" \
       -addext "subjectAltName=DNS:localhost,IP:127.0.0.1,IP:10.100.10.150" \
    && rm -f /etc/nginx/conf.d/default.conf

COPY nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 80 443
