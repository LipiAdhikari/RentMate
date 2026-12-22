# Images come from Amazon's mirror of the Docker official images (no pull limits).
FROM public.ecr.aws/docker/library/composer:2 AS composer

FROM public.ecr.aws/docker/library/php:8.3-apache AS vendor
RUN apt-get update && apt-get install -y --no-install-recommends unzip git libpq-dev libpng-dev \
    && docker-php-ext-install pdo_mysql pdo_pgsql && rm -rf /var/lib/apt/lists/*
COPY --from=composer /usr/bin/composer /usr/bin/composer
WORKDIR /app
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-scripts --no-autoloader --prefer-dist --no-interaction
COPY . .
RUN composer dump-autoload --no-dev --optimize --no-scripts

FROM public.ecr.aws/docker/library/node:24-slim AS assets
WORKDIR /app
COPY package.json package-lock.json ./
# Install scripts stay off so a compromised package cannot run code here.
RUN npm ci --ignore-scripts --no-audit --no-fund
COPY vite.config.js ./
COPY resources ./resources
COPY --from=vendor /app/vendor/laravel/framework/src/Illuminate/Pagination ./vendor/laravel/framework/src/Illuminate/Pagination
RUN npm run build

FROM public.ecr.aws/docker/library/php:8.3-apache
RUN apt-get update && apt-get install -y --no-install-recommends libpq-dev libpng-dev \
    && rm -rf /var/lib/apt/lists/* \
    && docker-php-ext-install pdo_mysql pdo_pgsql gd opcache \
    && a2enmod rewrite \
    && sed -ri 's!/var/www/html!/var/www/html/public!g' /etc/apache2/sites-available/000-default.conf \
    && printf '<Directory /var/www/html/public>\nAllowOverride All\nRequire all granted\n</Directory>\nServerName localhost\nServerTokens Prod\n' > /etc/apache2/conf-enabled/app.conf \
    && mv "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini"
WORKDIR /var/www/html
COPY --from=vendor /app ./
COPY --from=assets /app/public/build ./public/build
RUN mkdir -p storage/fonts && chown -R www-data:www-data storage bootstrap/cache
COPY docker/start.sh /usr/local/bin/start-app
RUN chmod +x /usr/local/bin/start-app
CMD ["start-app"]
