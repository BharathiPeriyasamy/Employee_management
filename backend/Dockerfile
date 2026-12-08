FROM php:8.3-apache

# PDO MySQL driver (the API uses PDO only)
RUN docker-php-ext-install pdo pdo_mysql

# Render passes the port in $PORT (default 10000); fall back to 80 locally
ENV PORT=80
RUN sed -ri 's/Listen 80/Listen ${PORT}/' /etc/apache2/ports.conf \
 && sed -ri 's/<VirtualHost \*:80>/<VirtualHost *:${PORT}>/' /etc/apache2/sites-available/000-default.conf

COPY . /var/www/html/

EXPOSE 80
