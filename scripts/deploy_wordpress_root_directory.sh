#!/bin/bash

# Detenerse ante errores (-e) y mostrar cada comando (-x). 

set -ex


# Carga las variables de la base de datos y la IP de administración. 

source .env

# ---------- 1. Descargar WordPress ----------


# Borra restos de ejecuciones anteriores (-r carpetas, -f sin errores). 

rm -rf /tmp/wordpress /tmp/latest.tar.gz

# Descarga la última versión en /tmp. -P indica la carpeta de destino. 

wget https://wordpress.org/latest.tar.gz -P /tmp

# Descomprime: x extraer, z gzip, f archivo. -C indica dónde. 

tar -xzf /tmp/latest.tar.gz -C /tmp


# Copia el CONTENIDO de wordpress (por eso el /.) incluyendo ocultos. 

# -a conserva la estructura y los atributos. No borra lo que ya había. 

cp -a /tmp/wordpress/. /var/www/html/

# ---------- 2. Base de datos y usuario ---------- 

  

# <<< envía el texto a mysql como entrada. 

# IF NOT EXISTS: si ya existe no falla ni se borran los datos. 

# utf8mb4 admite todos los caracteres, incluidos los emojis. 

mysql -u root <<< "CREATE DATABASE IF NOT EXISTS $WORDPRESS_DB_NAME

  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"

# Crea un usuario exclusivo para WordPress. 

mysql -u root <<< "CREATE USER IF NOT EXISTS

  '$WORDPRESS_DB_USER'@'$IP_CLIENTE_MYSQL' IDENTIFIED BY '$WORDPRESS_DB_PASSWORD'"


# Le da permisos SOLO sobre la base de datos de WordPress.

mysql -u root <<< "GRANT ALL PRIVILEGES ON $WORDPRESS_DB_NAME.*

  TO '$WORDPRESS_DB_USER'@'$IP_CLIENTE_MYSQL'"


# ---------- 3. Archivo wp-config.php ---------- 


# Crea la configuración a partir del archivo de ejemplo. 

cp /var/www/html/wp-config-sample.php /var/www/html/wp-config.php


# Sustituye los valores de ejemplo por los del .env. 

sed -i "s/database_name_here/$WORDPRESS_DB_NAME/" /var/www/html/wp-config.php

sed -i "s/username_here/$WORDPRESS_DB_USER/" /var/www/html/wp-config.php

sed -i "s/password_here/$WORDPRESS_DB_PASSWORD/" /var/www/html/wp-config.php

sed -i "s/localhost/$WORDPRESS_DB_HOST/" /var/www/html/wp-config.php


# ---------- 4. Claves de seguridad ---------- 

# WordPress las usa para proteger las cookies y las sesiones. 


# Borra las líneas de ejemplo. /texto/d = borrar las líneas que lo contienen. 

sed -i "/AUTH_KEY/d" /var/www/html/wp-config.php

sed -i "/LOGGED_IN_KEY/d" /var/www/html/wp-config.php

sed -i "/NONCE_KEY/d" /var/www/html/wp-config.php

sed -i "/AUTH_SALT/d" /var/www/html/wp-config.php

sed -i "/LOGGED_IN_SALT/d" /var/www/html/wp-config.php

sed -i "/NONCE_SALT/d" /var/www/html/wp-config.php


# Pide claves aleatorias nuevas a WordPress. -s = modo silencioso.

SECURITY_KEYS=$(curl -s https://api.wordpress.org/secret-key/1.1/salt/)


# tr '\n' ' ' une todo en una sola línea, porque el comando "a" de sed 

# esperaría una \ al final de cada línea para añadir varias. 

# tr / _ cambia las barras para que no den problemas con sed. 

SECURITY_KEYS=$(echo "$SECURITY_KEYS" | tr '\n' ' ' | tr / _)


# Añade (a) las claves debajo de la línea que contiene @-

sed -i "/@-/a $SECURITY_KEYS" /var/www/html/wp-config.php


# ---------- 5. .htaccess, propietario y permisos ---------- 


# .htaccess principal: reglas de WordPress y protección. 

cp ../htaccess/.htaccess /var/www/html/.htaccess



# .htaccess de la carpeta de administración (cambia de nombre al copiar). 

cp ../htaccess/wp-admin.htaccess /var/www/html/wp-admin/.htaccess


# Cambia el texto IP_ADMIN_HERE por la IP autorizada.

sed -i "s/IP_ADMIN_HERE/$IP_ADMIN/" /var/www/html/.htaccess

sed -i "s/IP_ADMIN_HERE/$IP_ADMIN/" /var/www/html/wp-admin/.htaccess


# www-data es el usuario de Apache. -R aplica a todo el contenido. 

chown -R www-data:www-data /var/www/html


# Carpetas 755: el dueño todo; los demás puede leer y entrar. 

find /var/www/html -type d -exec chmod 755 {} \;



# Archivos 644: el dueño lee y escribe; los demás solo leen. 

find /var/www/html -type f -exec chmod 644 {} \;


# wp-config.php 640: tiene la contraseña, "otros" no pueden leerlo. 

# Va después del find para que este no lo vuelva a dejar en 644. 

chmod 640 /var/www/html/wp-config.php


# ---------- 6. Reiniciar Apache ---------- 

systemctl restart apache2
