# MarkitdownRecursive — Manual de usuario para Zsh

[![Shell: Zsh](https://img.shields.io/badge/Shell-Zsh-4EAA25?style=flat-square)](https://www.zsh.org/)
[![Python: 3.10–3.14](https://img.shields.io/badge/Python-3.10--3.14-3776AB?style=flat-square)](https://www.python.org/)
[![Descargar](https://img.shields.io/badge/Descargar-Archivo%20individual-blue?style=flat-square)](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.zsh)

**Instala las dependencias, descarga un solo archivo y ejecuta el script.**

**No** necesitas clonar el repositorio, instalar Git ni descargar el proyecto completo. El script independiente es todo lo que necesitas, junto con sus dependencias externas.

---

## Primeros pasos

1. Instala las dependencias del sistema operativo que utilices.
2. Instala una versión compatible de Python y MarkItDown.
3. Descarga `MarkitdownRecursive.zsh` en `~/Scripts/`.
4. Ejecútalo sobre una carpeta. De forma predeterminada, procesa únicamente los archivos que están directamente dentro de esa carpeta. Añade `--tree` para procesar recursivamente sus subcarpetas visibles.

> **Entorno recomendado:** Ubuntu en WSL2 o una distribución Linux nativa con GNU Findutils y GNU Coreutils. Más adelante también se proporcionan instrucciones para macOS.

## 1. Instalar las dependencias del sistema

Selecciona las instrucciones correspondientes a tu sistema operativo.

<details>
<summary><strong>Windows — WSL2 con Ubuntu</strong></summary>

### Paso 1 — Instalar WSL2

Abre PowerShell como administrador:

```powershell
wsl --install
```

Reinicia Windows si se solicita. Abre Ubuntu desde el menú Inicio y completa la configuración inicial.

Si WSL ya está instalado, puedes consultar las distribuciones instaladas y la versión que utilizan:

```powershell
wsl --list --verbose
```

### Paso 2 — Instalar los paquetes

En la terminal de Ubuntu:

```bash
sudo apt update

sudo apt install -y \
    zsh \
    findutils \
    coreutils \
    python3 \
    curl
```

### Paso 3 — Comprobar Python

```bash
python3 --version
```

Continúa con [Instalar Python y MarkItDown](#2-instalar-python-y-markitdown).

[Microsoft: instalar WSL](https://learn.microsoft.com/windows/wsl/install/)

</details>

<details>
<summary><strong>Linux — Ubuntu / Debian</strong></summary>

```bash
sudo apt update

sudo apt install -y \
    zsh \
    findutils \
    coreutils \
    python3 \
    curl
```

Comprueba la versión de Python:

```bash
python3 --version
```

Si la versión predeterminada de Python de tu distribución está fuera del rango admitido por MarkItDown, instala un intérprete compatible antes de continuar.

</details>

<details>
<summary><strong>Linux — Fedora</strong></summary>

```bash
sudo dnf install -y \
    zsh \
    findutils \
    coreutils \
    python3 \
    curl
```

Comprueba la versión de Python del sistema:

```bash
python3 --version
```

En Fedora 45, si necesitas un intérprete dentro del rango admitido por MarkItDown, instala Python 3.14:

```bash
sudo dnf install -y python3.14
python3.14 --version
```

Más adelante, utiliza `--python python3.14` al instalar MarkItDown mediante pipx.

</details>

<details>
<summary><strong>Linux — Arch Linux</strong></summary>

```bash
sudo pacman -Syu --needed \
    zsh \
    findutils \
    coreutils \
    python \
    python-pip \
    curl
```

Comprueba la versión de Python:

```bash
python --version
```

Si la versión de Python del sistema está fuera del rango admitido por MarkItDown, instala un intérprete compatible antes de continuar.

</details>

<details>
<summary><strong>macOS — Homebrew</strong></summary>

### Paso 1 — Instalar Homebrew

Si no tienes Homebrew instalado, sigue sus instrucciones oficiales: [brew.sh](https://brew.sh/).

### Paso 2 — Instalar Python y las utilidades GNU

```bash
brew update

brew install \
    zsh \
    python@3.14 \
    findutils \
    coreutils
```

### Paso 3 — Colocar las utilidades GNU al principio de PATH

macOS incluye versiones BSD de algunos comandos. MarkitdownRecursive necesita las versiones GNU de `find`, `sort`, `mv` y otras utilidades.

Añade los directorios de comandos GNU de Homebrew a la configuración de Zsh:

```bash
echo 'export PATH="$(brew --prefix findutils)/libexec/gnubin:$(brew --prefix coreutils)/libexec/gnubin:$PATH"' >> "$HOME/.zshrc"
```

Recarga la configuración:

```bash
source "$HOME/.zshrc"
```

Si ejecutas el script desde Bash u otra shell, asegúrate de que los mismos directorios GNU también estén en el `PATH` de esa shell. El script hereda el entorno de la shell que lo inicia.

### Paso 4 — Verificar las utilidades GNU

```bash
find --version
sort --version
mv --version
```

Deben indicar que son implementaciones GNU.

Referencias: [Findutils de Homebrew](https://formulae.brew.sh/formula/findutils) · [Coreutils de Homebrew](https://formulae.brew.sh/formula/coreutils).

</details>

### Instalar pipx y configurarlo en PATH

**pipx es el método oficial y recomendado para instalar MarkItDown** en las versiones Zsh y PowerShell de MarkitdownRecursive.

pipx instala cada aplicación de Python en un entorno aislado, mantiene sus dependencias separadas de las demás aplicaciones y administra ese entorno automáticamente. También coloca los comandos de la aplicación en un directorio incluido en `PATH`; por eso podrás ejecutar `markitdown` desde la terminal sin activar ningún entorno virtual.

La instalación de pipx requiere Python 3.11 o posterior. Selecciona las instrucciones correspondientes a tu sistema:

#### Windows — PowerShell

Con Python instalado, abre PowerShell y ejecuta:

```powershell
py -m pip install --user pipx
py -m pipx ensurepath
```

`ensurepath` configura el `PATH` del usuario para incluir la ubicación de pipx y el directorio donde pipx expone los comandos instalados. Cierra y vuelve a abrir PowerShell para que los cambios tengan efecto.

#### Linux — Ubuntu / Debian

```bash
sudo apt update
sudo apt install -y pipx
pipx ensurepath
```

#### Linux — Fedora

```bash
sudo dnf install -y pipx
pipx ensurepath
```

#### Linux — Arch Linux

```bash
sudo pacman -S --needed python-pipx
pipx ensurepath
```

En Linux, pipx suele exponer los comandos instalados en `~/.local/bin`. `pipx ensurepath` añade ese directorio al `PATH` cuando sea necesario.

#### macOS — Homebrew

```bash
brew install pipx
pipx ensurepath
```

En macOS, pipx también suele exponer los comandos instalados en `~/.local/bin`. `pipx ensurepath` configura el `PATH` para que la terminal pueda encontrarlos.

Después de ejecutar `pipx ensurepath`, cierra y vuelve a abrir la terminal. Comprueba que pipx esté disponible:

```bash
pipx --version
```

Si el comando muestra una versión, pipx está instalado y disponible en `PATH`. Continúa con la instalación de MarkItDown.

Documentación oficial: [Instalar pipx](https://pipx.pypa.io/stable/how-to/install-pipx.html) · [Configurar las rutas de pipx](https://pipx.pypa.io/latest/how-to/configure-paths.html).

### Características necesarias de las utilidades GNU

El script utiliza opciones específicas de GNU:

| Comando | Opciones necesarias |
|---|---|
| `find` | `-samefile`, `-print0` |
| `sort` | `-z` |
| `mv` | `-nT` |

El script comprueba al iniciarse que `sort -z` esté disponible. Puedes comprobarlo manualmente con:

```bash
sort -z </dev/null
```

En macOS, verifica que `find`, `sort` y `mv` correspondan a las versiones GNU y no a las versiones BSD predeterminadas.

## 2. Instalar Python y MarkItDown

MarkItDown admite **Python 3.10 a 3.14**. pipx requiere Python 3.11 o posterior para instalarse y crear los entornos que administra; para este procedimiento, utiliza un intérprete entre Python 3.11 y 3.14.

### Paso 1 — Instalar MarkItDown

Para disponer de compatibilidad con la mayor variedad posible de formatos, instala MarkItDown junto con todas sus dependencias opcionales:

```bash
pipx install "markitdown[all]"
```

Este comando instala MarkItDown con todas las integraciones opcionales disponibles.

En Fedora 45, si instalaste Python 3.14 en la sección anterior, indica expresamente ese intérprete:

```bash
pipx install --python python3.14 "markitdown[all]"
```

#### Instalación selectiva — solo los formatos que necesitas

No es obligatorio instalar todas las integraciones opcionales. Si solo necesitas convertir determinados tipos de documentos, puedes instalar los extras correspondientes. Por ejemplo, para PDF, Word, PowerPoint y Excel:

```bash
pipx install "markitdown[pdf,docx,pptx,xlsx,xls]"
```

Los extras de este ejemplo corresponden a:

- `pdf`: documentos PDF (`.pdf`).
- `docx`: documentos Word (`.docx`).
- `pptx`: presentaciones PowerPoint (`.pptx`).
- `xlsx`: hojas de cálculo Excel (`.xlsx`).
- `xls`: hojas de cálculo Excel del formato antiguo (`.xls`).

Puedes sustituir o eliminar los nombres dentro de los corchetes según los formatos que necesites. Combina varios extras separándolos con comas y conserva las comillas alrededor de toda la especificación.

**Importante:** utiliza uno de los dos comandos de instalación: `markitdown[all]` para instalar todas las integraciones o una lista selectiva para instalar solo algunas. Si ya habías instalado MarkItDown mediante pipx y quieres cambiar la selección de extras, primero elimina esa instalación y después ejecuta el comando correspondiente:

```bash
pipx uninstall markitdown
pipx install "markitdown[pdf,docx,pptx,xlsx,xls]"
```

En Fedora 45, si necesitas seleccionar Python 3.14, añade `--python python3.14` al comando `pipx install`.

Los formatos y extras disponibles pueden cambiar entre versiones de MarkItDown. Consulta el [proyecto oficial de MarkItDown](https://github.com/microsoft/markitdown) para conocer la lista vigente y sus instrucciones de instalación.

Si tu sistema utiliza un intérprete predeterminado que esté fuera del rango admitido, instala y selecciona primero una versión compatible de Python.

**Si ya tienes MarkItDown instalado y puedes ejecutar el comando `markitdown` desde la terminal, puedes omitir la instalación de pipx y MarkItDown** y continuar con la sección siguiente.

### Paso 2 — Verificar la instalación

Abre una terminal nueva y ejecuta:

```bash
command -v markitdown
markitdown --help
```

`command -v markitdown` debe mostrar la ruta del ejecutable y `markitdown --help` debe mostrar su información de uso. Si ambos comandos funcionan, MarkItDown está listo para utilizarse con MarkitdownRecursive.


Consulta la [documentación oficial de MarkItDown](https://github.com/microsoft/markitdown) para obtener más información sobre sus formatos compatibles.

## 3. Descargar el script

Solo necesitas este archivo:

`MarkitdownRecursive.zsh`

Crea una carpeta `Scripts` en tu directorio personal:

```bash
mkdir -p "$HOME/Scripts"
```

### Opción A — Descargar desde el navegador

[**⬇️ Descargar MarkitdownRecursive.zsh**](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.zsh)

Este enlace descarga el archivo del script adjunto al último GitHub Release. Utiliza la descarga del release para obtener una versión estable destinada a los usuarios.

Guarda el archivo descargado aquí:

```text
~/Scripts/MarkitdownRecursive.zsh
```

**Usuarios de WSL que descargan desde un navegador de Windows:** normalmente, el navegador guarda los archivos en la carpeta de descargas de Windows, no directamente en el directorio personal de Linux. Desde Ubuntu, puedes copiar el archivo descargado a `~/Scripts/` con el comando siguiente (sustituye `<WindowsUser>` por el nombre de tu cuenta de Windows):

```bash
cp "/mnt/c/Users/<WindowsUser>/Downloads/MarkitdownRecursive.zsh" \
   "$HOME/Scripts/MarkitdownRecursive.zsh"
```

También puedes abrir la carpeta `Scripts` de tu distribución WSL desde el Explorador de archivos de Windows y copiar el archivo descargado con **Copiar** y **Pegar** directamente en esa carpeta.

Al copiar el archivo desde Windows a la carpeta de WSL, Windows puede crear junto al script un archivo adicional llamado `MarkitdownRecursive.zsh:Zone.Identifier`. Es un archivo auxiliar que contiene información que indica que el script fue descargado de Internet; no forma parte del script y puedes borrarlo sin afectar su funcionamiento.

### Opción B — Descargar desde la terminal

Ejecuta:

```bash
curl -fL \
    "https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.zsh" \
    -o "$HOME/Scripts/MarkitdownRecursive.zsh"
```

`curl -fL` sigue las redirecciones y falla si se produce un error HTTP; `-o` guarda el archivo en la ubicación especificada.

### Dar permisos de ejecución al script

Utiliza este comando independientemente del método de descarga que hayas elegido:

```bash
chmod +x "$HOME/Scripts/MarkitdownRecursive.zsh"
```

La instalación debe tener ahora esta estructura:

```text
Directorio personal
└── Scripts/
    └── MarkitdownRecursive.zsh
```

Las ubicaciones habituales son:

- Linux / WSL2: `/home/tu-usuario/Scripts/MarkitdownRecursive.zsh`
- macOS: `/Users/tu-usuario/Scripts/MarkitdownRecursive.zsh`

> **Ya puedes ejecutar el script.**

## 4. Ejecutar el script

### Crear un alias permanente

Para no tener que escribir la ruta completa del script cada vez que quieras utilizarlo, crea el alias permanente `mark-rec`. Así podrás ejecutarlo desde cualquier directorio escribiendo únicamente ese alias.

En Zsh, añade el alias a tu archivo de configuración `~/.zshrc`:

```zsh
touch "$HOME/.zshrc"
if ! grep -q '^alias mark-rec=' "$HOME/.zshrc"; then
    cat >> "$HOME/.zshrc" <<'EOF'
alias mark-rec='"$HOME/Scripts/MarkitdownRecursive.zsh"'
EOF
fi

source "$HOME/.zshrc"
```

El cambio es permanente y se aplicará automáticamente en las nuevas terminales de Zsh. El comando `source` lo activa también en la terminal actual.

En los ejemplos de esta sección se utiliza siempre `mark-rec`. Si decides no crear el alias, la ruta completa equivalente es `"$HOME/Scripts/MarkitdownRecursive.zsh"`.

### Mostrar la ayuda

```bash
mark-rec --help
```

También puedes utilizar `-h`:

```bash
mark-rec -h
```

### Procesar una carpeta específica — modo predeterminado

Por ejemplo, para procesar tu carpeta Documents:

```bash
mark-rec "$HOME/Documents"
```

De forma predeterminada, el script procesa únicamente los archivos regulares que están directamente dentro de la carpeta de origen. **No** procesa los archivos de las subcarpetas ni crea las subcarpetas correspondientes en el directorio de salida.

### Procesar una carpeta y todas sus subcarpetas visibles — modo recursivo

Añade `--tree` para procesar la carpeta de origen y todas sus subcarpetas visibles de forma recursiva:

```bash
mark-rec "$HOME/Documents" --tree
```

La opción también puede aparecer antes del argumento de la carpeta:

```bash
mark-rec --tree "$HOME/Documents"
```

Ambas formas tienen el mismo efecto. En el modo recursivo, la salida reproduce la estructura de directorios visible, incluidas las subcarpetas vacías.

### Procesar la carpeta actual

Muévete a la carpeta que quieras procesar:

```bash
cd "$HOME/Documents"
```

Ejecuta el alias sin indicar una carpeta:

```bash
mark-rec
```

Se utilizará como origen el directorio de trabajo actual. Para procesarlo de forma recursiva:

```bash
mark-rec --tree
```

### Procesar una carpeta cuyo nombre comienza con un guion

Utiliza `--` para indicarle al script que el argumento siguiente es la ruta de la carpeta y no una opción:

```bash
mark-rec -- "-source-folder"
```

Puedes combinarlo con el modo recursivo:

```bash
mark-rec --tree -- "-source-folder"
```

### Argumentos disponibles

| Argumento | Descripción |
|---|---|
| `folder` | Directorio de origen opcional. Si se omite, se utiliza el directorio de trabajo actual. |
| `--tree` | Procesa la carpeta de origen y todas sus subcarpetas visibles de forma recursiva. |
| `-h` | Muestra la ayuda. |
| `--help` | Muestra la ayuda. |
| `--` | Trata el argumento siguiente como la carpeta de origen, incluso si su nombre comienza con `-`. |

La opción `--tree` puede aparecer antes o después de la carpeta de origen. Solo se puede indicar un directorio de origen. Las opciones desconocidas o repetidas se rechazan. El script no ofrece un argumento para personalizar el destino ni una opción para sobrescribir archivos.

## 5. Entender los resultados

La carpeta de salida se crea **dentro de la carpeta de origen**. Su nombre es el nombre de la carpeta de origen seguido de ` Markdown`.

El modo de procesamiento determina qué elementos del origen se incluyen en la salida:

### Modo predeterminado — solo la carpeta actual

El script procesa los archivos que están directamente dentro de la carpeta de origen. No procesa ni reproduce las subcarpetas.

**Antes**

```text
Documents/
├── report.pdf
├── notes.md
└── Projects/
    └── presentation.pptx
```

**Después de ejecutar sin `--tree`**

```text
Documents/
├── report.pdf
├── notes.md
├── Projects/
│   └── presentation.pptx
└── Documents Markdown/
    ├── report.md
    └── notes.md
```

### Modo recursivo — `--tree`

El script procesa los archivos de la carpeta de origen y de todas sus subcarpetas visibles. Reproduce la estructura de directorios y añade ` Markdown` al nombre de cada subcarpeta de salida. También se reproducen las subcarpetas visibles que estén vacías.

**Después de ejecutar con `--tree`**

```text
Documents/
├── report.pdf
├── notes.md
├── Projects/
│   └── presentation.pptx
└── Documents Markdown/
    ├── report.md
    ├── notes.md
    └── Projects Markdown/
        └── presentation.md
```

Los archivos originales del origen no se modifican ni se eliminan.

### Reglas de procesamiento de archivos

| Elemento de origen | Qué sucede |
|---|---|
| Archivo regular visible que no sea Markdown | Se envía a MarkItDown para su conversión, siempre que esté dentro del alcance del modo de procesamiento seleccionado. |
| Archivo `.md` existente | Se copia byte por byte, sin conversión. |
| `.MD` y otras variantes de mayúsculas/minúsculas de `.md` | Se copian y la extensión se normaliza a `.md`. |
| Archivo o directorio oculto | Se omite, incluido el contenido de los directorios ocultos. |
| Enlace simbólico | Se omite; el destino no se procesa a través del enlace. |
| Entrada especial del sistema de archivos | Se omite. |
| Archivo de destino existente | Nunca se sobrescribe. |
| Colisión de nombres | Se conserva el primer resultado satisfactorio; las colisiones posteriores se omiten. |

Solo se elimina la extensión final:

```text
report.pdf       → report.md
data.v2.xlsx     → data.v2.md
README           → README.md
```

El script reconoce los archivos `.md` sin distinguir entre mayúsculas y minúsculas. Los demás archivos regulares visibles se envían a MarkItDown sin filtrar por extensión. La conversión efectiva depende de la versión instalada de MarkItDown y de las dependencias opcionales que hayas instalado.

### Resultados existentes y colisiones de nombres

El script nunca sobrescribe un archivo de destino existente. Esto se aplica tanto a los archivos que quedaron de ejecuciones anteriores como a las colisiones que se produzcan durante una misma ejecución.

Por ejemplo, `report.docx` y `report.pdf` generan el mismo destino: `report.md`. Los archivos se procesan en un orden lexicográfico determinista; se conserva el primer candidato que consigue generar el destino y se omite cualquier archivo posterior que tenga el mismo destino.

Si necesitas volver a generar un archivo, revisa y guarda una copia de seguridad del resultado existente antes de eliminarlo o moverlo.

### Interpretar el resumen final de ejecución

Al terminar, MarkitdownRecursive muestra un resumen con la carpeta procesada, el modo utilizado y los resultados de la ejecución. Por ejemplo:

```text
================ Resumen de MarkItDown ================
Source:                        /home/alex/Documents
Mode:                          Tree (--tree)
Destination:                   /home/alex/Documents/Documents Markdown
Regular files found:           12
Successfully converted:        8
Failed conversions:            1
Existing Markdown copied:      2
Skipped (destination exists):  1
Skipped (name collision):      0
Skipped symlinks:              0
Skipped special files:         0
Folder creation errors:        0
Traversal errors:              0
Temporary cleanup errors:      0
========================================================
Process finished with errors. Review the messages above.
```

Los valores son ilustrativos. El resumen real depende de los archivos encontrados y de los resultados de la ejecución.

Los datos principales significan lo siguiente:

- **Source:** ruta absoluta de la carpeta de origen.
- **Mode:** modo de procesamiento. `Current folder only` indica que solo se procesó la carpeta de origen; `Tree (--tree)` indica que también se recorrieron sus subcarpetas visibles.
- **Destination:** ruta de la carpeta donde se guardan los resultados Markdown.
- **Regular files found:** cantidad de archivos regulares visibles incluidos en el alcance del procesamiento.
- **Successfully converted:** cantidad de archivos que MarkItDown convirtió correctamente y cuyos resultados se guardaron.
- **Failed conversions:** cantidad de archivos que no pudieron procesarse correctamente. Puede incluir errores de lectura, conversión, preparación de la carpeta de destino, validación del resultado o guardado.
- **Existing Markdown copied:** cantidad de archivos Markdown existentes que se copiaron sin conversión.
- **Skipped (destination exists):** cantidad de archivos omitidos porque su destino ya existía, ya fuera antes de empezar o porque apareció durante la conversión. El script no sobrescribe esos archivos.
- **Skipped (name collision):** cantidad de archivos omitidos porque otro archivo procesado durante la misma ejecución ya había generado ese mismo nombre de destino.
- **Skipped symlinks:** cantidad de enlaces simbólicos omitidos. El script no sigue esos enlaces ni procesa sus destinos.
- **Skipped special files:** cantidad de entradas que no son archivos regulares, como sockets, tuberías o dispositivos, que se omiten para evitar lecturas no deseadas.
- **Folder creation errors:** cantidad de errores al crear o validar directorios de destino, especialmente al reproducir subcarpetas en el modo `--tree`.
- **Traversal errors:** indica si hubo problemas al recorrer el árbol de origen. Un valor distinto de cero significa que `find` no pudo completar el recorrido; por tanto, algunos archivos podrían no haberse detectado.
- **Temporary cleanup errors:** cantidad de errores detectados al intentar eliminar directorios temporales. El script vuelve a intentar limpiar los directorios pendientes al finalizar; si aparece una advertencia, revisa la ruta indicada en la terminal.

Un error de conversión no detiene necesariamente el procesamiento de los demás archivos. Por eso es posible que algunos archivos se conviertan correctamente y que otros aparezcan contabilizados en `Failed conversions`. Revisa también los mensajes individuales mostrados durante la ejecución para identificar qué archivos necesitan atención.

Si el resumen indica errores, el código de salida normalmente será `1`. Consulta la sección siguiente para conocer todos los códigos de salida y su significado.

## 6. Códigos de salida

| Código | Significado |
|---:|---|
| `0` | El procesamiento terminó correctamente. |
| `1` | El procesamiento terminó con uno o más errores de archivos, directorios, recorrido del árbol o limpieza. |
| `2` | Los argumentos, la ruta de origen, una dependencia ausente o un directorio de salida no válido impidieron iniciar la ejecución. |
| `130` | Interrupción con Ctrl+C (SIGINT). |
| `143` | Terminación mediante SIGTERM. |

Un error de conversión no necesariamente detiene el procesamiento del resto de los archivos. Cuando el código de salida no sea cero, revisa el resumen final que aparece en la terminal.

## 7. Solución de problemas

<details>
<summary><strong>markitdown: command not found</strong></summary>

Si instalaste MarkItDown mediante pipx, vuelve a configurar el `PATH`:

```bash
pipx ensurepath
```

Cierra y vuelve a abrir la terminal. Después, comprueba que el comando esté disponible:

```bash
command -v markitdown
```

Si ya lo tenías instalado mediante otro método, comprueba que la ubicación de su ejecutable esté incluida en `PATH`.

</details>

<details>
<summary><strong>sort: invalid option -- z</strong></summary>

El script necesita GNU Coreutils. Instálalo y asegúrate de que la versión GNU de `sort` esté al principio de `PATH`. En macOS, comprueba la configuración `gnubin` de Homebrew.

</details>

<details>
<summary><strong>find: unknown predicate -samefile</strong></summary>

El script necesita GNU Findutils. Instálalo y verifica la versión:

```bash
find --version
```

</details>

<details>
<summary><strong>mv does not recognize -nT</strong></summary>

El script necesita GNU Coreutils. Verifica que `mv --version` indique GNU Coreutils y no BSD `mv`.

</details>

<details>
<summary><strong>No se pudo convertir un documento</strong></summary>

Es posible que el formato no sea compatible con la versión instalada de MarkItDown o que falten las dependencias opcionales correspondientes a ese formato. Comprueba el error mostrado en la terminal y consulta la [documentación oficial de MarkItDown](https://github.com/microsoft/markitdown).

</details>

<details>
<summary><strong>Se omitió un archivo existente</strong></summary>

Este comportamiento es intencional: los archivos de destino existentes nunca se sobrescriben. Revisa y guarda una copia de seguridad del resultado existente antes de eliminarlo o moverlo.

</details>

<details>
<summary><strong>Se rechazó el directorio de salida</strong></summary>

La carpeta raíz de salida no puede ser un enlace simbólico ni un archivo que no sea un directorio. También se comprueban los directorios de destino anidados. Revisa la ruta indicada antes de modificarla.

</details>

## 8. Actualizar el script

Para instalar o actualizar el script a la última versión publicada en un GitHub Release, ejecuta:

```bash
curl -fL \
    "https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.zsh" \
    -o "$HOME/Scripts/MarkitdownRecursive.zsh" \
    && chmod +x "$HOME/Scripts/MarkitdownRecursive.zsh"
```

Esto descarga el archivo independiente del script adjunto al último release. Los cambios de desarrollo no están destinados a las instalaciones habituales de los usuarios.

## Recursos adicionales

- [Repositorio de MarkdownTreeTools](https://github.com/LionnyRdguez/MarkdownTreeTools)
- [MarkItDown — instalación y formatos compatibles](https://github.com/microsoft/markitdown)
- [Microsoft — instalar WSL](https://learn.microsoft.com/windows/wsl/install/)
- [Homebrew](https://brew.sh/)
- [GNU Findutils](https://www.gnu.org/software/findutils/)
- [GNU Coreutils](https://www.gnu.org/software/coreutils/)

**Para colaboradores:** el repositorio completo contiene el árbol de código fuente, las pruebas automatizadas, los archivos de ejemplo y los resultados de referencia. No necesitas ninguno de esos elementos para utilizar el script independiente.
