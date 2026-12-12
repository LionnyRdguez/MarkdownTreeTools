# Markdown Merger — Manual de Usuario

[![Shell: Zsh](https://img.shields.io/badge/Shell-Zsh-4EAA25?style=flat-square)](https://www.zsh.org/)
[![Plataformas: Linux / macOS / WSL2](https://img.shields.io/badge/Plataformas-Linux%20%7C%20macOS%20%7C%20WSL2-blue?style=flat-square)](https://github.com/LionnyRdguez/MarkdownTreeTools)
[![Descarga](https://img.shields.io/badge/Descarga-Un%20solo%20archivo-blue?style=flat-square)](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh)

**Instala las dependencias del sistema, descarga un único script y ejecútalo sobre una carpeta que contenga archivos Markdown.**

No necesitas clonar el repositorio, instalar Git, Python ni MarkItDown. Markdown Merger es un script independiente escrito en Zsh. Combina archivos Markdown existentes; no convierte documentos PDF, Word, PowerPoint, Excel ni otros formatos que no sean Markdown.

> **Entorno recomendado:** Ubuntu en WSL2 o una distribución Linux con Zsh, GNU Findutils y GNU Coreutils. También se puede utilizar en macOS después de instalar las utilidades GNU. En Windows, el script debe ejecutarse dentro de WSL2; no es un script nativo de PowerShell.

## Primeros pasos

1. Instala Zsh, GNU Findutils y GNU Coreutils para tu sistema operativo.
2. Descarga `MarkdownMerger.zsh` directamente mediante el [enlace de descarga](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh).
3. Guarda el script en una ubicación cómoda, por ejemplo `~/scripts/`.
4. Dale permiso de ejecución y ejecútalo sobre un directorio.
5. Añade `--tree` antes del argumento del directorio cuando quieras buscar recursivamente.

[**Descargar MarkdownMerger.zsh**](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh)

Este enlace descarga directamente el archivo `MarkdownMerger.zsh` adjunto al lanzamiento.

## 1. Instalar las dependencias del sistema

Markdown Merger necesita Zsh y las versiones GNU de Findutils y Coreutils. Utiliza opciones específicas de GNU para recorrer directorios, ordenar rutas y publicar el documento de forma segura. No requiere Python ni ningún paquete de conversión de documentos.

Selecciona las instrucciones correspondientes a tu sistema operativo.

### Windows — WSL2 con Ubuntu (recomendado)

Markdown Merger se ejecuta dentro de Linux, no directamente desde PowerShell ni desde el Símbolo del sistema. WSL2 proporciona un entorno Ubuntu dentro de Windows.

**Paso 1 — Instalar WSL2 y Ubuntu**

El comando simplificado `wsl --install` utilizado en esta guía requiere Windows 10 versión 2004 (compilación 19041) o posterior, o Windows 11. Para comprobar la versión y el número de compilación de Windows, pulsa `Win + R`, escribe `winver` y selecciona Aceptar. Si tu sistema es anterior, consulta los [pasos de instalación manual de WSL de Microsoft](https://learn.microsoft.com/es-es/windows/wsl/install-manual); los requisitos para versiones anteriores de Windows dependen de la arquitectura y de la compilación del sistema.

Abre PowerShell como administrador y ejecuta:

```powershell
wsl --install -d Ubuntu
```

Reinicia Windows si se solicita. Abre Ubuntu desde el menú Inicio y completa la configuración inicial. Si ya tienes WSL instalado, comprueba las distribuciones disponibles y sus versiones de WSL:

```powershell
wsl --list --verbose
```

Asegúrate de que Ubuntu utilice WSL versión 2. Consulta la guía oficial de Microsoft: [Instalar WSL](https://learn.microsoft.com/es-es/windows/wsl/install).

**Paso 2 — Instalar las dependencias dentro de Ubuntu**

Ejecuta estos comandos en la terminal de Ubuntu, no en PowerShell:

```bash
sudo apt update
sudo apt install -y zsh findutils coreutils curl
```

**Paso 3 — Comprobar las herramientas**

```bash
zsh --version
find --version
sort --version
mv --version
```

`find`, `sort` y `mv` deben mostrar implementaciones GNU. Continúa con [Descargar el script](#2-descargar-el-script).

### Linux — Ubuntu / Debian

Abre una terminal e instala los paquetes necesarios:

```bash
sudo apt update
sudo apt install -y zsh findutils coreutils curl
```

Comprueba las instalaciones:

```bash
zsh --version
find --version
sort --version
mv --version
```

### Linux — Fedora

Instala Zsh, GNU Findutils, GNU Coreutils y `curl`:

```bash
sudo dnf install -y zsh findutils coreutils curl
```

Comprueba las instalaciones:

```bash
zsh --version
find --version
sort --version
mv --version
```

### Linux — Arch Linux

Actualiza el sistema e instala los paquetes necesarios:

```bash
sudo pacman -Syu --needed zsh findutils coreutils curl
```

Comprueba las instalaciones:

```bash
zsh --version
find --version
sort --version
mv --version
```

### macOS — Homebrew

macOS incluye Zsh, pero sus utilidades de sistema de archivos son versiones BSD. Markdown Merger necesita GNU Findutils y GNU Coreutils.

**Paso 1 — Instalar Homebrew**

Si no tienes Homebrew, sigue las instrucciones oficiales en [brew.sh](https://brew.sh/).

**Paso 2 — Instalar las utilidades GNU**

```bash
brew install findutils coreutils
```

Homebrew instala varios comandos GNU con el prefijo `g` para evitar reemplazar los comandos de macOS. Añade los directorios `gnubin` de GNU al principio de `PATH` para que el script pueda utilizar los nombres de comando habituales. Este comando comprueba si la línea de configuración ya existe antes de añadirla. La opción `typeset -U` de Zsh también mantiene únicos los elementos del arreglo `path`, evitando rutas duplicadas a las utilidades GNU cuando se vuelve a cargar la configuración:

```zsh
touch "$HOME/.zshrc"
PATH_LINE='typeset -U path; path=("$(brew --prefix findutils)/libexec/gnubin" "$(brew --prefix coreutils)/libexec/gnubin" $path)'
grep -qxF "$PATH_LINE" "$HOME/.zshrc" || printf '\n%s\n' "$PATH_LINE" >> "$HOME/.zshrc"
source "$HOME/.zshrc"
```

**Paso 3 — Comprobar las utilidades GNU**

```bash
command -v find
command -v sort
command -v mv
find --version
sort --version
mv --version
```

Los comandos deben resolverse a las utilidades GNU de Homebrew y mostrar sus versiones GNU. Si ejecutas el script desde otro shell o aplicación, asegúrate de que ese proceso también tenga los mismos directorios en `PATH`.

Referencias útiles: [Homebrew Findutils](https://formulae.brew.sh/formula/findutils) · [Homebrew Coreutils](https://formulae.brew.sh/formula/coreutils).

### Funciones GNU requeridas

El script utiliza las siguientes funciones específicas de GNU:

| Comando | Funciones requeridas |
|---|---|
| `find` | `-mindepth`, `-maxdepth`, `-iname`, `-print0` y `-prune` |
| `sort` | `-z` para ordenar rutas delimitadas por NUL |
| `mv` | `-nT` para publicar de forma segura sin sobrescribir un destino existente |

El script comprueba que los comandos necesarios estén disponibles y prueba `sort -z` al iniciarse. En macOS, no utilices las versiones BSD predeterminadas de estas herramientas.

## 2. Descargar el script

Solo necesitas un archivo:

`MarkdownMerger.zsh`

No necesitas descargar los tests, los fixtures, el historial del repositorio ni el proyecto completo.

**Paso 1 — Crear una carpeta para scripts**

```bash
mkdir -p "$HOME/scripts"
```

**Paso 2 — Descargar el script**

Utiliza el [enlace de descarga directa](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh) para descargar `MarkdownMerger.zsh`. El enlace descarga el archivo del script, no la página de lanzamientos.

Guárdalo o muévelo a esta ubicación:

```text
~/scripts/MarkdownMerger.zsh
```

**Usuarios de WSL que descargan desde un navegador de Windows:** las descargas del navegador suelen guardarse en el sistema de archivos de Windows. Desde Ubuntu, copia el archivo a tu directorio personal de Linux. Sustituye `TuUsuarioDeWindows` por el nombre de tu cuenta de Windows:

```bash
cp "/mnt/c/Users/TuUsuarioDeWindows/Downloads/MarkdownMerger.zsh" \
   "$HOME/scripts/MarkdownMerger.zsh"
```

También puedes descargar el script directamente desde WSL:

```bash
curl -fL \
  "https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh" \
  -o "$HOME/scripts/MarkdownMerger.zsh"
```

**Paso 3 — Conceder permiso de ejecución**

```bash
chmod +x "$HOME/scripts/MarkdownMerger.zsh"
```

**Paso 4 — Comprobar la descarga**

```bash
"$HOME/scripts/MarkdownMerger.zsh" --help
```

La información de uso debe aparecer en la terminal. Si el comando no puede ejecutarse, comprueba los permisos del archivo y confirma que Zsh esté instalado.

La instalación debe quedar así:

```text
Directorio personal
└── scripts/
    └── MarkdownMerger.zsh
```

### Opcional — Crear un alias de comando

Puedes crear un alias corto para no tener que escribir la ruta completa del script cada vez que quieras ejecutarlo. Los ejemplos utilizan `mark-mer` y suponen que guardaste el script en `~/scripts/MarkdownMerger.zsh`.

Elige las instrucciones correspondientes al shell que utilizas.

**Para Zsh**, añade el alias a `~/.zshrc`:

```zsh
touch "$HOME/.zshrc"
ALIAS_LINE="alias mark-mer='\"\$HOME/scripts/MarkdownMerger.zsh\"'"
grep -qxF "$ALIAS_LINE" "$HOME/.zshrc" || printf '%s\n' "$ALIAS_LINE" >> "$HOME/.zshrc"
source "$HOME/.zshrc"
```

**Para Bash**, añade el alias a `~/.bashrc`:

```bash
touch "$HOME/.bashrc"
ALIAS_LINE="alias mark-mer='\"\$HOME/scripts/MarkdownMerger.zsh\"'"
grep -qxF "$ALIAS_LINE" "$HOME/.bashrc" || printf '%s\n' "$ALIAS_LINE" >> "$HOME/.bashrc"
source "$HOME/.bashrc"
```

Estos comandos añaden el alias solo si todavía no existe y después recargan la configuración del shell. La ruta del script queda entre comillas, por lo que también funciona si el directorio personal contiene espacios.

A partir de ese momento puedes ejecutar Markdown Merger con el comando abreviado:

```bash
# Mostrar la ayuda
mark-mer --help

# Procesar un directorio
mark-mer "$HOME/Documents"

# Procesar un directorio recursivamente
mark-mer --tree "$HOME/Documents"

# Continuar después de errores recuperables
mark-mer --continue "$HOME/Documents"
```

Si guardaste el script en una ubicación distinta de `~/scripts/MarkdownMerger.zsh`, sustituye esa ruta en la definición de `ALIAS_LINE` por su ubicación real. Si `mark-mer` ya está siendo utilizado por otro comando o alias, elige otro nombre y sustitúyelo en esa misma línea.

Los alias pertenecen al shell interactivo. Estarán disponibles en nuevas terminales interactivas después de cargar la configuración, pero no se incorporan automáticamente a los scripts de shell no interactivos. Siempre puedes ejecutar el programa utilizando su ruta completa.

## 3. Ejecutar Markdown Merger

La sintaxis del comando es:

```bash
MarkdownMerger.zsh [OPTIONS] [DIRECTORY]
```

- `DIRECTORY` es opcional. Si se omite, se utiliza el directorio de trabajo actual.
- Se admiten rutas absolutas y relativas.
- Solo se acepta un argumento de directorio.
- Las opciones deben aparecer **antes** del argumento del directorio.
- Las rutas que contienen espacios deben escribirse entre comillas.

Las opciones disponibles son:

| Opción | Descripción |
|---|---|
| `--tree` | Busca recursivamente en los subdirectorios válidos. |
| `--continue` | Continúa después de errores de procesamiento recuperables y omite los elementos afectados. |
| `-h`, `--help` | Muestra la información de uso. La opción de ayuda debe utilizarse por sí sola. |

Las opciones desconocidas o repetidas se rechazan. El script no admite un separador `--` para indicar el final de las opciones. Si el nombre de un directorio comienza con un guion, utiliza una ruta absoluta o una ruta relativa que comience por `./`.

### Mostrar la ayuda

```bash
"$HOME/scripts/MarkdownMerger.zsh" --help
```

### Procesar una carpeta específica — modo predeterminado

Por ejemplo, procesa los archivos Markdown que están directamente dentro de Documents:

```bash
"$HOME/scripts/MarkdownMerger.zsh" "$HOME/Documents"
```

El modo predeterminado es **no recursivo**. Recopila únicamente archivos regulares `.md` y `.markdown` que se encuentren directamente dentro del directorio de origen. No examina los subdirectorios.

### Procesar una carpeta y sus subdirectorios — modo recursivo

Coloca `--tree` antes del argumento del directorio:

```bash
"$HOME/scripts/MarkdownMerger.zsh" --tree "$HOME/Documents"
```

El modo recursivo examina el directorio de origen y sus subdirectorios válidos. Excluye los directorios ocultos, los enlaces simbólicos y los directorios de resultados generados anteriormente.

### Continuar después de errores recuperables

Utiliza `--continue` cuando quieras que el programa omita determinados archivos o subdirectorios ilegibles, no disponibles o problemáticos y continúe procesando los demás elementos:

```bash
"$HOME/scripts/MarkdownMerger.zsh" --continue "$HOME/Documents"
```

Combina ambas opciones cuando necesites una recopilación recursiva con recuperación de errores:

```bash
"$HOME/scripts/MarkdownMerger.zsh" --tree --continue "$HOME/Documents"
```

Las opciones pueden proporcionarse en cualquier orden, siempre que aparezcan antes del directorio:

```bash
"$HOME/scripts/MarkdownMerger.zsh" --continue --tree "$HOME/Documents"
```

`--continue` no permite recuperarse de fallos del almacenamiento temporal, de la escritura del documento ni de su publicación. Esos errores siguen siendo fatales.

### Procesar el directorio actual

Entra en el directorio que quieras procesar:

```bash
cd "$HOME/Documents"
```

Ejecuta el script sin indicar un directorio:

```bash
"$HOME/scripts/MarkdownMerger.zsh"
```

Se utilizará el directorio de trabajo actual. Para recopilarlo recursivamente:

```bash
"$HOME/scripts/MarkdownMerger.zsh" --tree
```

## 4. Comprender los resultados

Markdown Merger crea **un directorio de salida dentro del directorio de origen**. Después escribe **un único documento Markdown combinado** dentro de ese directorio. No convierte los archivos individualmente ni reproduce el árbol de directorios de origen en la salida.

### Modo predeterminado — archivos del directorio de origen

Supongamos que el directorio de origen se llama `Documents`:

```text
Documents/
├── notes.md
├── meeting.markdown
├── Projects/
│   └── plan.md
└── Documents Markdown Merged/
    └── Documents Context.md
```

Sin `--tree`, se incluyen `notes.md` y `meeting.markdown`. `Projects/plan.md` no se incluye porque está dentro de un subdirectorio.

### Modo recursivo — `--tree`

Con `--tree`, también se incluyen los archivos de los subdirectorios válidos en el mismo documento combinado:

```text
Documents/
├── notes.md
├── meeting.markdown
├── Projects/
│   └── plan.md
└── Documents Markdown Merged/
    └── Documents Context_Tree.md
```

El archivo anidado `Projects/plan.md` se incluye en el documento combinado. El resultado sigue siendo un solo archivo Markdown; no se vuelve a crear el árbol de directorios original.

### Reglas para nombrar los resultados

El nombre del directorio de salida y el del documento se basan en el nombre del directorio de origen.

Si el nombre del directorio de origen **no** termina en `Markdown` (sin distinguir entre mayúsculas y minúsculas), el directorio de salida es:

```text
SOURCE_NAME Markdown Merged
```

Si el nombre del directorio de origen ya termina en `Markdown`, el directorio de salida es:

```text
SOURCE_NAME Merged
```

El nombre del documento se construye a partir del nombre original del directorio de origen. Se conserva íntegramente su escritura, incluidos los espacios y cualquier aparición de la palabra `Markdown`.

El nombre del documento no elimina espacios ni agrega automáticamente la palabra `Markdown`. Únicamente se añade el sufijo correspondiente al modo de ejecución:

- **Modo predeterminado:** ` Context.md`.
- **Modo recursivo (`--tree`):** ` Context_Tree.md`.

| Directorio de origen | Directorio de salida | Documento predeterminado | Documento recursivo |
|---|---|---|---|
| `Research Notes` | `Research Notes Markdown Merged` | `Research Notes Context.md` | `Research Notes Context_Tree.md` |
| `Research Markdown` | `Research Markdown Merged` | `Research Markdown Context.md` | `Research Markdown Context_Tree.md` |
| `ProjectMarkdown` | `ProjectMarkdown Merged` | `ProjectMarkdown Context.md` | `ProjectMarkdown Context_Tree.md` |
| `Markdown` | `Markdown Merged` | `Markdown Context.md` | `Markdown Context_Tree.md` |
| `Research markdown` | `Research markdown Merged` | `Research markdown Context.md` | `Research markdown Context_Tree.md` |

El modo recursivo utiliza el sufijo ` Context_Tree.md`, con un guion bajo entre `Context` y `Tree`.

### Reglas de recopilación de archivos

| Elemento de origen | Comportamiento |
|---|---|
| Archivo regular `.md` | Se incluye sin modificar el archivo original. |
| Archivo regular `.markdown` | Se incluye sin modificar el archivo original. |
| Extensión `.MD` o `.Markdown`, en mayúsculas o combinada | Se incluye; la comparación de extensiones no distingue entre mayúsculas y minúsculas. |
| Otras extensiones, como `.txt` o `.mdx` | Se ignoran. |
| Archivo o directorio oculto | Se excluye, incluido el contenido de los directorios ocultos. |
| Enlace simbólico | Se excluye. El propio directorio de origen tampoco puede ser un enlace simbólico. |
| Entrada especial del sistema de archivos | No se incluye; solo se recopilan archivos regulares. |
| Directorio de salida existente | Nunca se reutiliza ni sobrescribe. |

En el modo recursivo, se excluyen del recorrido los directorios cuyos nombres terminan en `Markdown Merged`, sin distinguir entre mayúsculas y minúsculas. Esto evita que los resultados de ejecuciones anteriores de Markdown Merger vuelvan a recopilarse.

### Orden de los archivos y estructura del documento

Los archivos se ordenan por sus rutas utilizando la configuración regional C antes de combinarlos. Cada archivo incluido recibe un número secuencial rellenado con ceros a la izquierda hasta alcanzar un mínimo de seis dígitos, comenzando por `000001`.

El documento combinado comienza con un resumen que contiene el nombre del directorio de origen, el modo de recopilación, el estado de la recopilación y la cantidad de archivos y directorios incluidos u omitidos. Cada archivo de origen queda delimitado por marcadores `MARKDOWNMERGER - BEGIN FILE` y `MARKDOWNMERGER - END FILE`. Un registro de metadatos `SOURCE` identifica la ruta relativa de cada archivo incluido.

El contenido Markdown original se lee y se copia al documento combinado. Los archivos de origen no se modifican ni se eliminan.

### Directorios de salida existentes

Markdown Merger nunca reutiliza ni sobrescribe una ruta de salida existente. Si el directorio de salida esperado ya existe, el programa se detiene en lugar de reemplazar su contenido.

Para ejecutar el script otra vez sobre el mismo directorio de origen, mueve o archiva primero el directorio de resultados anterior fuera del directorio de origen, o utiliza otro directorio de origen.

## 5. Advertencias y recopilaciones parciales

De forma predeterminada, Markdown Merger utiliza un manejo estricto de errores: un error de procesamiento recuperable detiene la ejecución. Con `--continue`, determinados errores de archivos y subdirectorios se registran como advertencias, se omiten los elementos afectados y el programa continúa.

Cuando se genera correctamente un documento parcial, este incluye una sección `Collection Warnings` con registros JSON Lines. Cada registro contiene:

- `path`: ruta relativa del archivo o directorio afectado.
- `type`: categoría de la advertencia.
- `message`: descripción del problema.

Entre los posibles tipos de advertencia se encuentran:

- `directory-unavailable`
- `directory-enumeration-error`
- `file-disappeared`
- `not-a-regular-file`
- `file-unreadable`
- `file-read-error`

El estado final depende de lo que se haya podido recopilar:

- **Recopilación completa:** se procesaron todos los archivos elegibles; el documento indica `Collection status: COMPLETE` y el programa termina con el código `0`.
- **Recopilación parcial con al menos un archivo incluido:** se genera un documento con `Collection status: PARTIAL`; el programa termina con el código `1`.
- **Recopilación incompleta sin archivos incluidos:** no se genera ningún documento; la terminal muestra `Collection status: PARTIAL` y el programa termina con el código `1`.
- **No hay archivos Markdown elegibles y no existen errores de recorrido:** no se crea ningún directorio ni documento de salida; el programa termina con el código `0`.

Los errores al escribir contenido temporal o publicar el documento final no se pueden recuperar mediante `--continue`.

## 6. Códigos de salida

| Código | Significado |
|---:|---|
| `0` | Finalización correcta, incluida una búsqueda sin archivos Markdown elegibles cuando el recorrido termina sin errores. |
| `1` | Error de procesamiento, recopilación parcial o problema de limpieza/publicación. |
| `2` | Error de inicio o validación, como argumentos no válidos, dependencias ausentes, directorio de origen no válido, ruta de salida ocupada o imposibilidad de crear el directorio de salida. |
| `130` | Proceso interrumpido mediante SIGINT, normalmente al pulsar Ctrl+C. |
| `143` | Proceso terminado mediante SIGTERM. |

Un código de salida distinto de cero no significa necesariamente que no se haya generado ningún documento. Con `--continue`, puede haberse creado correctamente un documento parcial aunque se hayan omitido algunos elementos. Consulta el resumen final de la terminal y cualquier sección de advertencias generada.

## 7. Solución de problemas

<details>
<summary><strong>zsh: command not found</strong></summary>

Instala Zsh mediante el gestor de paquetes de tu sistema operativo. En macOS normalmente ya está incluido; compruébalo con `zsh --version`.

</details>

<details>
<summary><strong>find: opción o predicado no compatible</strong></summary>

Markdown Merger necesita GNU Findutils. En macOS, instálalo con Homebrew y coloca el directorio `gnubin` de `findutils` de Homebrew antes que los directorios del sistema en `PATH`. Comprueba `find --version` y `command -v find`.

</details>

<details>
<summary><strong>sort no admite -z</strong></summary>

El script necesita GNU Coreutils `sort` con soporte para ordenar entradas delimitadas por NUL. Instala GNU Coreutils y comprueba que la versión GNU aparezca primero en `PATH`. Verifica con `sort --version`.

</details>

<details>
<summary><strong>mv no reconoce -nT</strong></summary>

El script necesita GNU Coreutils `mv` con soporte para `-nT`. En macOS, configura el directorio `gnubin` de Coreutils de Homebrew en `PATH`. Comprueba con `mv --version`.

</details>

<details>
<summary><strong>El directorio de salida ya existe</strong></summary>

Es intencional. Markdown Merger nunca reutiliza ni sobrescribe un directorio de salida existente. Mueve o archiva el directorio de resultados anterior fuera del directorio de origen antes de ejecutar el programa otra vez.

</details>

<details>
<summary><strong>No se encontraron archivos Markdown</strong></summary>

Comprueba que el directorio de origen contenga archivos regulares con extensiones `.md` o `.markdown`. El modo predeterminado solo examina el propio directorio de origen. Utiliza `--tree` para incluir los subdirectorios válidos. Se excluyen los archivos ocultos, los directorios ocultos, los enlaces simbólicos y las extensiones no admitidas.

</details>

<details>
<summary><strong>La recopilación es parcial o se omitió un archivo</strong></summary>

Utiliza `--continue` para omitir determinados errores recuperables y continuar con los demás elementos. Revisa las advertencias de la terminal y, si se generó un documento, su sección `Collection Warnings`. Los fallos del almacenamiento temporal, de la escritura del documento y de su publicación siguen siendo fatales.

</details>

<details>
<summary><strong>Se rechaza el directorio de origen</strong></summary>

Comprueba que la ruta exista, sea un directorio, tenga permisos de lectura y búsqueda, no sea un enlace simbólico y no sea la raíz del sistema de archivos. Si el nombre del directorio comienza con un guion, utiliza una ruta absoluta o antepón `./` a la ruta relativa.

</details>

## 8. Actualizar el script

Para instalar una versión más reciente, descarga directamente el script mediante el [enlace de descarga de MarkdownMerger.zsh](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh) y sustituye la copia que tienes en `~/scripts/`. Después, comprueba que conserve el permiso de ejecución:

```bash
chmod +x "$HOME/scripts/MarkdownMerger.zsh"
```

## Recursos adicionales

- [Repositorio MarkdownTreeTools](https://github.com/LionnyRdguez/MarkdownTreeTools)
- [Descargar MarkdownMerger.zsh](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh)
- [Zsh — sitio web oficial](https://www.zsh.org/)
- [GNU Findutils](https://www.gnu.org/software/findutils/)
- [Manual de GNU Findutils](https://www.gnu.org/software/findutils/manual/)
- [GNU Coreutils](https://www.gnu.org/software/coreutils/)
- [Manual de GNU Coreutils](https://www.gnu.org/software/coreutils/manual/)
- [Microsoft — Instalar WSL](https://learn.microsoft.com/es-es/windows/wsl/install)
- [Homebrew](https://brew.sh/)
- [Fórmula de Findutils para Homebrew](https://formulae.brew.sh/formula/findutils)
- [Fórmula de Coreutils para Homebrew](https://formulae.brew.sh/formula/coreutils)
- [Fedora — Paquete Zsh](https://packages.fedoraproject.org/pkgs/zsh/zsh/)
- [Fedora — Paquete Findutils](https://packages.fedoraproject.org/pkgs/findutils/findutils/)
- [Fedora — Paquete Coreutils](https://packages.fedoraproject.org/pkgs/coreutils/coreutils/)
- [Arch Linux — Paquete Zsh](https://archlinux.org/packages/extra/x86_64/zsh/)
- [Arch Linux — Paquete Findutils](https://archlinux.org/packages/core/x86_64/findutils/)
- [Arch Linux — Paquete Coreutils](https://archlinux.org/packages/core/x86_64/coreutils/)

**Para colaboradores:** el repositorio completo contiene el código fuente, las pruebas automatizadas, los fixtures y los informes de prueba. No son necesarios para utilizar el script independiente.
