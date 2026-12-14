# Práctica 2.4. Despliegue automatizado de WordPress en AWS EC2

| Parte | Estado |
|---|---|
| A. Despliegue automatizado en mi instancia | Completada |
| B. Réplica en la instancia de un compañero | Pendiente |

## Estructura del repositorio

```
.
├── README.md
├── .gitignore
├── conf/
│   ├── 000-default.conf
│   └── default-ssl.conf
├── htaccess/
│   ├── .htaccess
│   └── wp-admin.htaccess
└── scripts/
    ├── .env.example
    ├── install_lamp.sh
    ├── setup_https.sh
    ├── deploy_wordpress_root_directory.sh
    ├── deploy_wordpress_own_directory.sh
    ├── backup_wordpress.sh      (parte B, pendiente)
    └── restore_wordpress.sh     (parte B, pendiente)
```

## Preparación en AWS

1. Instancia EC2 con Ubuntu Server 24.04 LTS.
2. Par de claves `vockey`.
3. Grupo de seguridad con los puertos 22 (SSH), 80 (HTTP) y 443 (HTTPS) abiertos.
4. IP elástica asociada a la instancia, para que no cambie al reiniciar el laboratorio.

<img width="2015" height="652" alt="image" src="https://github.com/user-attachments/assets/b583cdc7-3757-48d7-8b91-1f7e6ab27d4f" />


<img width="2032" height="452" alt="image" src="https://github.com/user-attachments/assets/acd37449-ac4d-4de5-8e89-f593f4ad9a8c" />


<img width="268" height="72" alt="image" src="https://github.com/user-attachments/assets/30db9abb-c492-4051-bceb-5feb64b9fbd2" />


## Cómo ejecutar el despliegue

```bash
git clone [URL_DEL_REPOSITORIO]
cd practica-daw-2-11/scripts
cp .env.example .env
nano .env    # rellenar con los valores propios

sudo ./install_lamp.sh
sudo ./setup_https.sh
sudo ./deploy_wordpress_root_directory.sh   # o deploy_wordpress_own_directory.sh
```

Todos los scripts usan `set -ex` (muestran cada comando y se detienen ante el primer error).

## A1. Variables de `.env`

| Variable | Uso |
|---|---|
| `WORDPRESS_DB_NAME` | Base de datos de WordPress |
| `WORDPRESS_DB_USER` | Usuario exclusivo de esa base de datos |
| `WORDPRESS_DB_PASSWORD` | Contraseña de ese usuario |
| `WORDPRESS_DB_HOST` | Servidor de MySQL |
| `IP_CLIENTE_MYSQL` | Desde dónde puede conectarse el usuario |
| `SERVER_NAME` | IP elástica: URL del sitio, `ServerName` y nombre del certificado |
| `CERT_ORGANIZATION` | Organización que aparece en el certificado |
| `IP_ADMIN` | IP pública con acceso a la administración |

El archivo `.env` está en `.gitignore` y no se sube al repositorio. Solo se sube `.env.example`, con valores de ejemplo. La contraseña no debe contener `/`, `&` ni `\`, porque se escribe en `wp-config.php` con `sed`.

## A2. Instalación (`install_lamp.sh`)

- Instala Apache, MySQL Server y PHP con los módulos `mysql`, `xml`, `mbstring`, `curl`, `zip`, `gd` e `intl`.
- Copia `conf/000-default.conf`, que incluye `AllowOverride All` para que funcionen los `.htaccess`.
- Activa `mod_rewrite`.
- Borra `/var/www/html/index.html` para que no se muestre la página por defecto de Apache.

## A3. HTTPS con certificado autofirmado (`setup_https.sh`)

- Genera con OpenSSL el certificado y la clave, solo si no existe ya uno para `SERVER_NAME`. El certificado incluye la IP en el campo `subjectAltName`, que es el que comprueban los navegadores.
- Configura el host virtual del puerto 443 (`default-ssl.conf`).
- Activa la redirección de HTTP a HTTPS.
- Activa el módulo `ssl` y el sitio `default-ssl`, comprueba la sintaxis y recarga Apache.

Comprobación del certificado:

```bash
echo | openssl s_client -connect localhost:443 2>/dev/null \
  | openssl x509 -noout -subject -dates -ext subjectAltName
```

<img width="1125" height="235" alt="image" src="https://github.com/user-attachments/assets/9bb63ecd-714c-4c40-ae63-4b54aa5dbaf9" />


<img width="1197" height="627" alt="image" src="https://github.com/user-attachments/assets/1ac228e2-016e-43b3-9449-ead3d65e4f3f" />


Comprobación de la redirección 301:

```bash
curl -I http://localhost
```
<img width="1050" height="235" alt="image" src="https://github.com/user-attachments/assets/ce6d538f-c7f5-45de-8db8-784ee0216234" />


## A4 y A5. Despliegue de WordPress
 
He usado `deploy_wordpress_root_directory.sh`, que instala WordPress en `/var/www/html`, de modo que el sitio se ve en `https://localhost/`. El script:
 
1. Borra los restos de ejecuciones anteriores en `/tmp`, descarga la última versión de WordPress y la copia a `/var/www/html`.
2. Crea la base de datos y el usuario.
3. Genera `wp-config.php` a partir de `wp-config-sample.php`.
4. Sustituye las security keys de ejemplo por unas nuevas.
5. Copia los `.htaccess`, pone como propietario `www-data` y deja las carpetas en 755, los archivos en 644 y `wp-config.php` en 640.
6. Reinicia Apache.
 
Se puede ejecutar más de una vez sin borrar el contenido: usa `CREATE ... IF NOT EXISTS` y `cp -a`. `wp-config.php` sí se genera de nuevo en cada ejecución, con claves nuevas, por lo que se cierran las sesiones abiertas.
 
La otra variante (A5), `deploy_wordpress_own_directory.sh`, instala WordPress en `/var/www/html/wordpress`. No la he usado en mi instancia.

### ¿Por qué hace falta `tr '\n' ' '`?
 
La API de WordPress devuelve las security keys en varias líneas, una por cada `define`. Se insertan con la orden `a` de `sed`, que para añadir varias líneas necesita una `\` al final de cada una. `tr '\n' ' '` las une en una sola línea y así `sed` las inserta sin error.

### Evidencias

<img width="741" height="427" alt="image" src="https://github.com/user-attachments/assets/efa6e2c8-21db-4dad-ac12-61e9c1bb7639" />

<img width="737" height="95" alt="image" src="https://github.com/user-attachments/assets/48357bce-990e-4832-8233-9c5157e46c82" />



<img width="1210" height="640" alt="image" src="https://github.com/user-attachments/assets/c3e2531e-267a-4619-bcba-c4528405310a" />


## A6. Seguridad con `.htaccess`

- `wp-config.php` no se sirve nunca, aunque PHP dejara de funcionar.
- `wp-login.php` y `wp-admin` solo son accesibles desde `IP_ADMIN`.
- `admin-ajax.php` queda permitido porque lo usa la parte pública del sitio.

```bash
curl -I https://localhost/wp-config.php
curl -kI https://localhost/wp-config.php
```

<img width="747" height="158" alt="image" src="https://github.com/user-attachments/assets/ba6dc70b-9233-4f9c-b25c-1cbf15245ac9" />


<img width="750" height="126" alt="image" src="https://github.com/user-attachments/assets/d5958364-4bb4-4a6b-973c-c12129a9eeb4" />


## A7. Instalación y contenido

Tras completar la instalación desde el navegador, se activan los enlaces permanentes («Nombre de la entrada») y se crea contenido: una entrada con imagen destacada, un enlace interno a otra entrada y un plugin activo.

<img width="747" height="327" alt="image" src="https://github.com/user-attachments/assets/c7038707-674a-46f2-9504-0f81e670e1b2" />


## Parte B. Réplica en otra instancia

Pendiente de realizar con un compañero. Se añadirán las salidas de `backup_wordpress.sh` y `restore_wordpress.sh`, la captura del sitio replicado y la salida de `grep -c`.

## B4. Preguntas

### 1. ¿Qué diferencia hay entre replicar la receta y replicar los datos?

La receta (los scripts) monta un WordPress igual configurado, pero vacío. Los datos son la base de datos (entradas, usuarios, ajustes) y `wp-content` (temas, plugins e imágenes), y son los que convierten esa instalación en mi sitio.

Si solo se copiara `/var/www/html` se perdería la base de datos: no habría entradas, páginas, usuarios ni ajustes. Además se sobrescribiría el `wp-config.php` del destino con las credenciales del origen.

### 2. ¿Por qué se usa `wp search-replace` y no `sed` sobre `wordpress.sql`?

PHP guarda algunos datos serializados, anotando la longitud de cada texto, por ejemplo `s:19:"https://203.0.113.5"`. Si `sed` cambia la IP por otra de distinta longitud, el número deja de coincidir y PHP no puede leer el dato, con lo que se pierden ajustes de temas, widgets o plugins. `wp search-replace` deserializa, sustituye y vuelve a serializar con las longitudes correctas.

### 3. ¿Por qué no se puede replicar de una instalación en la raíz a una en directorio propio?

Porque los archivos están en rutas distintas (`/var/www/html` y `/var/www/html/wordpress`) y las URL guardadas también: en el segundo modo la dirección de WordPress termina en `/wordpress`, mientras que la del sitio no. El script de restauración solo cambia la IP, así que las rutas no coincidirían y fallarían los archivos, el acceso a la administración o los enlaces.

### 4. ¿Qué pasaría con `DROP DATABASE IF EXISTS` en una instancia con contenido?

Se borraría la base de datos entera antes de volver a crearla: se perderían las entradas, páginas, comentarios, usuarios y ajustes. Los archivos de `wp-content` (imágenes, temas y plugins) seguirían en el disco, pero WordPress mostraría de nuevo el asistente de instalación. Por eso se usa `CREATE DATABASE IF NOT EXISTS`.

### 5. ¿Qué información sensible hay y cómo se ha protegido?

- **Repositorio:** no debe contener secretos. `.env.example` solo tiene valores de ejemplo.
- **`.env`:** contiene la contraseña de la base de datos y la IP de administración. Está excluido con `.gitignore`.
- **Servidor:** `wp-config.php` tiene permisos 640 y está bloqueado por `.htaccess`; la clave privada del certificado tiene permisos 600.
- **Paquete de copia (parte B):** contiene usuarios, correos y hashes de contraseñas. Debe tener permisos 600, no subirse a Git y borrarse de las dos instancias al terminar.

### 6. ¿Por qué avisa el navegador si la conexión va cifrada?

Cifrar y verificar la identidad son cosas distintas. La conexión va cifrada, pero el certificado lo ha firmado la propia instancia y el navegador no confía en ese firmante.

- **Con Let's Encrypt:** es una autoridad en la que los navegadores ya confían, así que no habría aviso. Comprueba que se controla el dominio o la IP y los certificados hay que renovarlos automáticamente. Lo habitual es usarlo con un dominio; para direcciones IP solo emite certificados de corta duración.
- **Con la CA del aula:** el aviso desaparece solo en los equipos donde se haya importado esa CA. En el resto seguiría apareciendo.
