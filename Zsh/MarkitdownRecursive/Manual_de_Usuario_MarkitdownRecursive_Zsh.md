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
3. Descarga `MarkitdownRecursive.zsh` en `~/scripts/`.
4. Ejecútalo sobre una carpeta. De forma predeterminada, procesa únicamente los archivos que están directamente dentro de esa carpeta. Añade `--tree` para procesar recursivamente sus subcarpetas visibles.

> **Entorno recomendado:** Ubuntu en WSL2 o una distribución Linux nativa con GNU Findutils y GNU Coreutils. Más adelante también se proporcionan instrucciones para macOS.

## 1. Instalar las dependencias del sistema

Selecciona las instrucciones correspondientes a tu sistema operativo.

<details>
<summary><strong>Windows — WSL2 con Ubuntu (recomendado)</strong></summary>

### Paso 1 — Instalar WSL2

Abre PowerShell como administrador:

```powershell
wsl --install
```

Reinicia Windows si se solicita. Abre Ubuntu desde el menú Inicio y completa la configuración inicial.

Si WSL ya está instalado, comprueba la distribución y la versión de WSL:

```powershell
wsl --list --verbose
```

Asegúrate de que Ubuntu utilice WSL versión 2.

### Paso 2 — Instalar los paquetes

En la terminal de Ubuntu:

```bash
sudo apt update

sudo apt install -y \
    zsh \
    findutils \
    coreutils \
    python3 \
    python3-venv \
    curl
```

### Paso 3 — Comprobar Python

```bash
python3 --version
```

MarkItDown admite actualmente Python **3.10 a 3.14**. Python 3.15 está fuera del rango compatible con la versión actual del paquete. Si la versión predeterminada de Python de Ubuntu está fuera del rango admitido, instala una versión compatible antes de continuar.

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
    python3-venv \
    curl
```

Comprueba la versión de Python:

```bash
python3 --version
```

Debe ser **Python 3.10–3.14**. Python 3.15 no es compatible con la versión actual del paquete MarkItDown. Si la versión predeterminada de Python de tu distribución está fuera de este rango, instala un intérprete compatible y utilízalo para crear el entorno virtual.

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

Si indica Python **3.10–3.14**, puedes utilizar `python3` en las instrucciones para crear el entorno virtual que aparecen más adelante.

**Usuarios de Fedora 45:** Fedora 45 utiliza Python 3.15 como versión predeterminada de `python3`, que está fuera del rango compatible con MarkItDown. Instala el intérprete compatible Python 3.14:

```bash
sudo dnf install -y python3.14
python3.14 --version
```

Utiliza `python3.14` al crear el entorno virtual. No cambies el comando `python3` del sistema de Fedora.

Para obtener más información, consulta el [cambio de Python 3.15 en Fedora](https://fedoraproject.org/wiki/Changes/Python3.15) y el [paquete de Fedora para Python 3.14](https://packages.fedoraproject.org/pkgs/python3.14/python3.14/).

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

Comprueba que Python sea compatible:

```bash
python --version
```

Debe ser **Python 3.10–3.14**. Si la versión de Python del sistema está fuera de este rango, instala un intérprete compatible y utilízalo para crear el entorno virtual.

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

### Características necesarias de las utilidades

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

MarkItDown proporciona el comando `markitdown` que utiliza el script. Los metadatos actuales del paquete requieren **Python >=3.10 y <3.15** (Python 3.10–3.14). Se recomienda utilizar un entorno virtual para mantener sus dependencias separadas de los paquetes de Python del sistema, pero **no es obligatorio**. MarkitdownRecursive no comprueba si hay un entorno virtual activo; comprueba si el ejecutable `markitdown` está disponible en `PATH` cuando se inicia el script.

### Paso 1 — Crear un entorno virtual

En WSL2, Ubuntu/Debian y las distribuciones Linux cuya versión predeterminada de `python3` esté dentro del rango compatible, utiliza:

```bash
mkdir -p "$HOME/.venvs"
python3 -m venv "$HOME/.venvs/markitdown-recursive"
```

En Fedora 45, utiliza el intérprete compatible Python 3.14 instalado en la sección anterior:

```bash
mkdir -p "$HOME/.venvs"
python3.14 -m venv "$HOME/.venvs/markitdown-recursive"
```

En otras versiones de Fedora, utiliza `python3` solo si su versión está dentro del rango compatible:

```bash
mkdir -p "$HOME/.venvs"
python3 -m venv "$HOME/.venvs/markitdown-recursive"
```

En macOS con Python 3.14 de Homebrew:

```bash
mkdir -p "$HOME/.venvs"
python3.14 -m venv "$HOME/.venvs/markitdown-recursive"
```

### Paso 2 — Activarlo (recomendado)

Activa el entorno para que su ejecutable `markitdown` se añada al `PATH` de la shell actual. Esta activación es necesaria cuando instalas MarkItDown en este entorno virtual, a menos que añadas el directorio `bin` del entorno a `PATH` por otro medio.

```bash
source "$HOME/.venvs/markitdown-recursive/bin/activate"
```

### Paso 3 — Instalar MarkItDown

Para obtener la mayor variedad posible de formatos compatibles:

```bash
python -m pip install --upgrade pip
python -m pip install 'markitdown[all]'
```

También puedes instalar únicamente las dependencias opcionales correspondientes a los formatos que necesites. Por ejemplo:

```bash
python -m pip install 'markitdown[pdf,docx,pptx,xlsx,xls]'
```

Los extras disponibles y los formatos compatibles pueden cambiar. Consulta la [documentación oficial de MarkItDown](https://github.com/microsoft/markitdown) antes de elegir un conjunto reducido de dependencias.

### Paso 4 — Verificar la instalación

Ejecuta estos comandos en el mismo entorno de shell que utilizarás para iniciar MarkitdownRecursive:

```bash
command -v markitdown
markitdown --help
```

Ambos comandos deben funcionar. `command -v markitdown` debe mostrar la ruta del ejecutable y `markitdown --help` debe mostrar su información de uso.

Si utilizas el entorno virtual creado anteriormente, actívalo primero y comprueba también la versión de Python:

```bash
python --version
```

Debe mostrar una versión compatible. El ejecutable `markitdown` debe resolverse dentro del entorno virtual. **El entorno virtual no tiene que estar activo en todas las configuraciones.** Si MarkItDown está instalado en otro entorno de Python o en el sistema, el script puede utilizarlo siempre que el ejecutable `markitdown` esté disponible en `PATH` y se haya instalado con una versión compatible de Python. Si instalaste MarkItDown en el entorno virtual, vuelve a activarlo en cada terminal nueva (o añade su directorio `bin` a `PATH`):

```bash
source "$HOME/.venvs/markitdown-recursive/bin/activate"
```

Para salir del entorno:

```bash
deactivate
```

## 3. Descargar el script

Solo necesitas este archivo:

`MarkitdownRecursive.zsh`

Crea una carpeta `scripts` en tu directorio personal:

```bash
mkdir -p "$HOME/scripts"
```

### Opción A — Descargar desde el navegador

[**⬇️ Descargar MarkitdownRecursive.zsh**](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.zsh)

Este enlace descarga el archivo del script adjunto al último GitHub Release. Utiliza la descarga del release para obtener una versión estable destinada a los usuarios.

Guarda el archivo descargado aquí:

```text
~/scripts/MarkitdownRecursive.zsh
```

**Usuarios de WSL que descargan desde un navegador de Windows:** normalmente, el navegador guarda los archivos en la carpeta de descargas de Windows, no directamente en el directorio personal de Linux. Desde Ubuntu, copia el archivo descargado a `~/scripts/`. Por ejemplo (sustituye `<WindowsUser>` por el nombre de tu cuenta de Windows):

```bash
cp "/mnt/c/Users/<WindowsUser>/Downloads/MarkitdownRecursive.zsh" \
   "$HOME/scripts/MarkitdownRecursive.zsh"
```

### Opción B — Descargar desde la terminal

Ejecuta:

```bash
curl -fL \
    "https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.zsh" \
    -o "$HOME/scripts/MarkitdownRecursive.zsh"
```

`curl -fL` sigue las redirecciones y falla si se produce un error HTTP; `-o` guarda el archivo en la ubicación especificada.

### Dar permisos de ejecución al script

Utiliza este comando independientemente del método de descarga que hayas elegido:

```bash
chmod +x "$HOME/scripts/MarkitdownRecursive.zsh"
```

La instalación debe tener ahora esta estructura:

```text
Directorio personal
└── scripts/
    └── MarkitdownRecursive.zsh
```

Las ubicaciones habituales son:

- Linux / WSL2: `/home/tu-usuario/scripts/MarkitdownRecursive.zsh`
- macOS: `/Users/tu-usuario/scripts/MarkitdownRecursive.zsh`

> **Ya puedes ejecutar el script.**

## 4. Ejecutar el script

Asegúrate de que el ejecutable `markitdown` esté disponible en `PATH` dentro del entorno de shell desde el que inicias el script. Si instalaste MarkItDown en el entorno virtual descrito en la sección 2, activa ese entorno primero. En los demás casos no es necesario tener activo un entorno virtual.

### Mostrar la ayuda

```bash
"$HOME/scripts/MarkitdownRecursive.zsh" --help
```

También puedes utilizar `-h`:

```bash
"$HOME/scripts/MarkitdownRecursive.zsh" -h
```

### Procesar una carpeta específica — modo predeterminado

Por ejemplo, para procesar tu carpeta Documents:

```bash
"$HOME/scripts/MarkitdownRecursive.zsh" "$HOME/Documents"
```

De forma predeterminada, el script procesa únicamente los archivos regulares que están directamente dentro de la carpeta de origen. **No** procesa los archivos de las subcarpetas ni crea las subcarpetas correspondientes en el directorio de salida.

### Procesar una carpeta y todas sus subcarpetas visibles — modo recursivo

Añade `--tree` para procesar la carpeta de origen y todas sus subcarpetas visibles de forma recursiva:

```bash
"$HOME/scripts/MarkitdownRecursive.zsh" "$HOME/Documents" --tree
```

La opción también puede aparecer antes del argumento de la carpeta:

```bash
"$HOME/scripts/MarkitdownRecursive.zsh" --tree "$HOME/Documents"
```

Ambas formas tienen el mismo efecto. En el modo recursivo, la salida reproduce la estructura de directorios visible, incluidas las subcarpetas vacías.

### Procesar la carpeta actual

Muévete a la carpeta que quieras procesar:

```bash
cd "$HOME/Documents"
```

Ejecuta el script sin indicar una carpeta:

```bash
"$HOME/scripts/MarkitdownRecursive.zsh"
```

Se utilizará como origen el directorio de trabajo actual. Para procesarlo de forma recursiva:

```bash
"$HOME/scripts/MarkitdownRecursive.zsh" --tree
```

### Procesar una carpeta cuyo nombre comienza con un guion

Utiliza `--` para indicarle al script que el argumento siguiente es la ruta de la carpeta y no una opción:

```bash
"$HOME/scripts/MarkitdownRecursive.zsh" -- "-source-folder"
```

Puedes combinarlo con el modo recursivo:

```bash
"$HOME/scripts/MarkitdownRecursive.zsh" --tree -- "-source-folder"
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

## 5. Opcional — Ejecutar el script sin escribir la ruta completa

Puedes añadir `~/scripts` a tu `PATH`. Esto te permitirá ejecutar el script por su nombre desde cualquier directorio. Añade la línea al archivo de inicio de la shell que utilices.

**Para Zsh**, ejecuta:

```zsh
touch "$HOME/.zshrc"
grep -qxF 'export PATH="$HOME/scripts:$PATH"' "$HOME/.zshrc" || \
    printf '\nexport PATH="$HOME/scripts:$PATH"\n' >> "$HOME/.zshrc"

source "$HOME/.zshrc"
```

**Para Bash**, ejecuta:

```bash
touch "$HOME/.bashrc"
grep -qxF 'export PATH="$HOME/scripts:$PATH"' "$HOME/.bashrc" || \
    printf '\nexport PATH="$HOME/scripts:$PATH"\n' >> "$HOME/.bashrc"

source "$HOME/.bashrc"
```

Entonces podrás ejecutar:

```bash
MarkitdownRecursive.zsh "$HOME/Documents"
```

Para el procesamiento recursivo:

```bash
MarkitdownRecursive.zsh "$HOME/Documents" --tree
```

Este paso es opcional. Utilizar la ruta completa de la sección 4 funciona sin modificar `PATH`.

## 6. Entender los resultados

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

## 7. Códigos de salida

| Código | Significado |
|---:|---|
| `0` | El procesamiento terminó correctamente. |
| `1` | El procesamiento terminó con uno o más errores de archivos, directorios, recorrido del árbol o limpieza. |
| `2` | Los argumentos, la ruta de origen, una dependencia ausente o un directorio de salida no válido impidieron iniciar la ejecución. |
| `130` | Interrupción con Ctrl+C (SIGINT). |
| `143` | Terminación mediante SIGTERM. |

Un error de conversión no necesariamente detiene el procesamiento del resto de los archivos. Cuando el código de salida no sea cero, revisa el resumen final que aparece en la terminal.

## 8. Solución de problemas

<details>
<summary><strong>markitdown: command not found</strong></summary>

Si instalaste MarkItDown en el entorno virtual recomendado, actívalo:

```bash
source "$HOME/.venvs/markitdown-recursive/bin/activate"
```

Si lo instalaste en otro entorno, asegúrate de que el directorio de ejecutables de ese entorno esté en `PATH`. Después, comprueba:

```bash
command -v markitdown
```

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

## 9. Actualizar el script

Para instalar o actualizar el script a la última versión publicada en un GitHub Release, ejecuta:

```bash
curl -fL \
    "https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.zsh" \
    -o "$HOME/scripts/MarkitdownRecursive.zsh" \
    && chmod +x "$HOME/scripts/MarkitdownRecursive.zsh"
```

Esto descarga el archivo independiente del script adjunto al último release. Los cambios de desarrollo no están destinados a las instalaciones habituales de los usuarios.

## Recursos adicionales

- [Repositorio de MarkitdownRecursive](https://github.com/LionnyRdguez/MarkdownTreeTools)
- [MarkItDown — instalación y formatos compatibles](https://github.com/microsoft/markitdown)
- [Microsoft — instalar WSL](https://learn.microsoft.com/windows/wsl/install/)
- [Homebrew](https://brew.sh/)
- [GNU Findutils](https://www.gnu.org/software/findutils/)
- [GNU Coreutils](https://www.gnu.org/software/coreutils/)

**Para colaboradores:** el repositorio completo contiene el árbol de código fuente, las pruebas automatizadas, los archivos de ejemplo y los resultados de referencia. No necesitas ninguno de esos elementos para utilizar el script independiente.
