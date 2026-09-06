# O MyAAC serve jquery/bootstrap/tinymce de tools/ext, e essa pasta so existe
# depois do `npm install` (o postinstall do package.json copia de node_modules
# para la). O build nunca rodava npm, entao tools/ext nao existia e o site
# pedia /tools/ext/jquery/jquery.min.js recebendo o 404 do MyAAC — que responde
# HTML, e o navegador ainda recusava por MIME type. Fica num estagio separado
# para o node nao sobrar na imagem final.
FROM node:20-alpine AS npmdeps
ARG MYAAC_REF=develop
RUN set -eux; \
	apk add --no-cache curl tar; \
	curl --retry 5 --retry-delay 2 --retry-connrefused -fsSL "https://github.com/slawkens/myaac/archive/${MYAAC_REF}.tar.gz" -o /tmp/myaac.tar.gz; \
	mkdir -p /src; \
	tar -xzf /tmp/myaac.tar.gz -C /src --strip-components=1; \
	cd /src; \
	npm install --omit=dev --no-audit --no-fund

FROM php:8.3-apache

ARG MYAAC_REF=develop
ENV COMPOSER_ALLOW_SUPERUSER=1

RUN apt-get update \
	&& apt-get install -y --no-install-recommends \
		ca-certificates \
		curl \
		git \
		libfreetype6-dev \
		libicu-dev \
		libjpeg62-turbo-dev \
		libpng-dev \
		libzip-dev \
		unzip \
	`# Sem --with-freetype o GD sai sem imagettftext(), e o headline.php do` \
	`# template tibiacom morre com "Call to undefined function" — todo titulo` \
	`# de pagina do site e uma imagem gerada por ele, entao davam 500 em` \
	`# silencio (o navegador so nao mostra a imagem).` \
	&& docker-php-ext-configure gd --with-freetype --with-jpeg \
	&& docker-php-ext-install -j"$(nproc)" gd intl mysqli opcache pdo_mysql zip \
	&& a2enmod headers rewrite \
	&& rm -rf /var/lib/apt/lists/*

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

RUN set -eux; \
	curl --retry 5 --retry-delay 2 --retry-connrefused -fsSL "https://github.com/slawkens/myaac/archive/${MYAAC_REF}.tar.gz" -o /tmp/myaac.tar.gz; \
	mkdir -p /tmp/myaac-src; \
	tar -xzf /tmp/myaac.tar.gz -C /tmp/myaac-src --strip-components=1; \
	cp -a /tmp/myaac-src/. /var/www/html/; \
	cd /var/www/html; \
	composer install --no-dev --prefer-dist --no-interaction --no-progress --optimize-autoloader || \
		composer install --no-dev --prefer-source --no-interaction --no-progress --optimize-autoloader; \
	rm -f login.php; \
	if [ -f .htaccess.dist ]; then cp .htaccess.dist .htaccess; fi; \
	mkdir -p system/cache system/cache/twig system/logs system/php_sessions; \
	chown -R www-data:www-data /var/www/html; \
	apt-get purge -y --auto-remove git; \
	rm -rf /tmp/myaac.tar.gz /tmp/myaac-src /root/.cache/composer

# Depois do cp -a acima, senao a copia do fonte apagaria a pasta.
COPY --from=npmdeps --chown=www-data:www-data /src/tools/ext /var/www/html/tools/ext

# Server Info do Elysera: pagina estatica (sem consultas) no lugar do
# ots-info.php do MyAAC — e a pagina do item "Server Info" do menu.
# elysera-ui.css e o estilo compartilhado de TODAS as paginas custom do site
# (as paginas guardadas no banco, como downloads, tambem linkam ele).
COPY --chown=www-data:www-data quickstart/myaac/pages/ots-info.php /var/www/html/system/pages/ots-info.php
COPY --chown=www-data:www-data quickstart/myaac/pages/elysera-ui.css /var/www/html/elysera-ui.css
# desembarque do "Sign in with Google" (token do gauth -> sessao do MyAAC)
COPY --chown=www-data:www-data quickstart/myaac/pages/gauth-login.php /var/www/html/system/pages/gauth-login.php
# Template proprio (redesign 2026-08-20); ativado por MYAAC_TEMPLATE=elysera
COPY --chown=www-data:www-data quickstart/myaac/templates/elysera /var/www/html/templates/elysera
# Gifs de monstro que faltavam no acervo do MyAAC (bosses do bosstiary etc.),
# baixados da TibiaWiki por tools/site/fetch_monster_gifs.py — o box Boosted
# do template usa images/monsters/<nome>.gif
COPY --chown=www-data:www-data quickstart/myaac/monsters/ /var/www/html/images/monsters/
# GIFs dos outfits/montarias custom usados nas noticias (Latest News), gerados
# por tools/site/make_outfit_gifs.py a partir de tools/outfits/source. Subpasta
# propria: images/news/ ja e do MyAAC (icones de categoria icon_N.gif).
COPY --chown=www-data:www-data quickstart/myaac/news/*.gif /var/www/html/images/news/elysera/
COPY --chown=www-data:www-data quickstart/myaac/news/*.jpg /var/www/html/images/news/elysera/
# Imagens dos itens equipaveis, extraidas dos nossos assets por
# tools/site/make_item_images.py (o MyAAC so traz os no_*.gif de slot vazio).
COPY --chown=www-data:www-data quickstart/myaac/items/ /var/www/html/images/items/
# Renderizador de outfit proprio (raiz do site, fora do roteador do MyAAC) e a
# arte dos outfits custom que ele desenha — o servico publico so conhece os
# looktypes oficiais. Ver quickstart/myaac/pages/outfit.php.
COPY --chown=www-data:www-data quickstart/myaac/pages/outfit.php /var/www/html/outfit.php
COPY --chown=www-data:www-data quickstart/myaac/outfits/ /var/www/html/images/outfits/
# Validacao do nome de personagem (substitui o tools/check_name.js do MyAAC,
# que so confere no blur e escreve em ingles) — ver o cabecalho do arquivo.
COPY --chown=www-data:www-data quickstart/myaac/pages/elysera-checkname.js /var/www/html/tools/elysera-checkname.js

COPY --chmod=755 quickstart/myaac/entrypoint.sh /usr/local/bin/myaac-entrypoint
COPY quickstart/myaac/bootstrap.php /usr/local/bin/myaac-bootstrap.php

# Endurecimento: instalador fechado para HTTP, IP real do visitante atras do
# proxy e sessao Secure sob HTTPS. Cada arquivo explica o porque no cabecalho.
COPY quickstart/myaac/trusted-proxy.php /usr/local/etc/php/elysera-trusted-proxy.php
COPY quickstart/myaac/php-hardening.ini /usr/local/etc/php/conf.d/zz-elysera-hardening.ini
COPY quickstart/myaac/apache-hardening.conf /etc/apache2/conf-available/zz-elysera-hardening.conf
RUN a2enconf zz-elysera-hardening

ENTRYPOINT ["myaac-entrypoint"]
CMD ["apache2-foreground"]
