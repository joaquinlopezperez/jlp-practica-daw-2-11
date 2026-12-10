#!/bin/bash 

# Detenerse ante errores (-e) y mostrar cada comando (-x). 

set -ex 

# Carga las variables de la base de datos, la IP del servidor y la IP de administración. 

source .env 

# ---------- 1. Descargar WordPress ---------- 

# Borra restos de ejecuciones anteriores. 

rm -rf /tmp/wordpress /tmp/latest.tar.gz 

# Descarga y descomprime la última versión en /tmp. 

wget https://wordpress.org/latest.tar.gz -P /tmp 

tar -xzf /tmp/latest.tar.gz -C /tmp 

# DIFERENCIA 1: WordPress va a su propia carpeta, /var/www/html/wordpress. 

# mkdir -p la crea si no existe y no falla si ya existe. 

mkdir -p /var/www/html/wordpress 

# Copia el contenido de /tmp/wordpress a esa carpeta (-a conserva atributos 

# y no borra lo que ya hubiera, por eso el script se puede repetir). 

cp -a /tmp/wordpress/. /var/www/html/wordpress/ 

# ---------- 2. Base de datos y usuario (igual que en la raíz) ---------- 

mysql -u root <<< "CREATE DATABASE IF NOT EXISTS $WORDPRESS_DB_NAME 

  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci" 

mysql -u root <<< "CREATE USER IF NOT EXISTS 

  '$WORDPRESS_DB_USER'@'$IP_CLIENTE_MYSQL' IDENTIFIED BY '$WORDPRESS_DB_PASSWORD'" 

mysql -u root <<< "GRANT ALL PRIVILEGES ON $WORDPRESS_DB_NAME.* 

  TO '$WORDPRESS_DB_USER'@'$IP_CLIENTE_MYSQL'" 

# ---------- 3. wp-config.php ---------- 

# Se crea a partir del archivo de ejemplo, ahora dentro de /wordpress. 

cp /var/www/html/wordpress/wp-config-sample.php /var/www/html/wordpress/wp-config.php 

sed -i "s/database_name_here/$WORDPRESS_DB_NAME/" /var/www/html/wordpress/wp-config.php 

sed -i "s/username_here/$WORDPRESS_DB_USER/" /var/www/html/wordpress/wp-config.php 

sed -i "s/password_here/$WORDPRESS_DB_PASSWORD/" /var/www/html/wordpress/wp-config.php 

sed -i "s/localhost/$WORDPRESS_DB_HOST/" /var/www/html/wordpress/wp-config.php 

# DIFERENCIA 2: WP_SITEURL es la dirección donde están los archivos de WordPress 

# (https://IP/wordpress). Se añade (a) debajo de la línea DB_COLLATE. 

sed -i "/DB_COLLATE/a define('WP_SITEURL', 'https://$SERVER_NAME/wordpress');" \ 

  /var/www/html/wordpress/wp-config.php 

# WP_HOME es la dirección que ven los visitantes (https://IP/, sin /wordpress). 

# Se añade debajo de la línea WP_SITEURL que acabamos de crear. 

sed -i "/WP_SITEURL/a define('WP_HOME', 'https://$SERVER_NAME');" \ 

  /var/www/html/wordpress/wp-config.php 

# ---------- 4. Claves de seguridad (igual que en la raíz) ---------- 

sed -i "/AUTH_KEY/d" /var/www/html/wordpress/wp-config.php 

sed -i "/LOGGED_IN_KEY/d" /var/www/html/wordpress/wp-config.php 

sed -i "/NONCE_KEY/d" /var/www/html/wordpress/wp-config.php 

sed -i "/AUTH_SALT/d" /var/www/html/wordpress/wp-config.php 

sed -i "/LOGGED_IN_SALT/d" /var/www/html/wordpress/wp-config.php 

sed -i "/NONCE_SALT/d" /var/www/html/wordpress/wp-config.php 

SECURITY_KEYS=$(curl -s https://api.wordpress.org/secret-key/1.1/salt/) 

SECURITY_KEYS=$(echo "$SECURITY_KEYS" | tr '\n' ' ' | tr / _) 

sed -i "/@-/a $SECURITY_KEYS" /var/www/html/wordpress/wp-config.php 

# ---------- 5. index.php en la raíz ---------- 

 # DIFERENCIA 3: copia el index.php de WordPress a /var/www/html para que 

# https://IP/ cargue WordPress sin escribir /wordpress. 

cp /var/www/html/wordpress/index.php /var/www/html/index.php 

# Cambia la ruta de wp-blog-header.php para que apunte a la subcarpeta. 

# Se usa # como separador de sed porque el texto contiene barras /. 

sed -i "s#wp-blog-header.php#wordpress/wp-blog-header.php#" /var/www/html/index.php 

# ---------- 6. .htaccess, propietario y permisos ---------- 

# DIFERENCIA 4: el .htaccess principal va en /var/www/html (la raíz del sitio), 

# no dentro de wordpress. El de administración va en wordpress/wp-admin. 

cp ../htaccess/.htaccess /var/www/html/.htaccess 

cp ../htaccess/wp-admin.htaccess /var/www/html/wordpress/wp-admin/.htaccess 

sed -i "s/IP_ADMIN_HERE/$IP_ADMIN/" /var/www/html/.htaccess 

sed -i "s/IP_ADMIN_HERE/$IP_ADMIN/" /var/www/html/wordpress/wp-admin/.htaccess 

chown -R www-data:www-data /var/www/html 

find /var/www/html -type d -exec chmod 755 {} \; 

find /var/www/html -type f -exec chmod 644 {} \; 

# wp-config.php contiene la contraseña: 640. Va después del find. 

chmod 640 /var/www/html/wordpress/wp-config.php 

# ---------- 7. Reiniciar Apache ---------- 

systemctl restart apache2 
