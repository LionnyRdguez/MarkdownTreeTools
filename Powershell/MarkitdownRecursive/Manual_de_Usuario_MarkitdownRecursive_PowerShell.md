# MarkitdownRecursive — Manual de usuario para PowerShell

[![Shell: PowerShell](https://img.shields.io/badge/Shell-PowerShell-5391FE?style=flat-square)](https://learn.microsoft.com/powershell/)
[![Converter: MarkItDown](https://img.shields.io/badge/Converter-MarkItDown-blue?style=flat-square)](https://github.com/microsoft/markitdown)
[![Download](https://img.shields.io/badge/Download-Latest%20Release-blue?style=flat-square)](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.ps1)

**Instala los requisitos, descarga un único script de PowerShell y convierte tus archivos a Markdown.**

Este manual explica cómo instalar los requisitos en Windows, descargar MarkitdownRecursive y utilizar la herramienta.

**No necesitas instalar Git ni clonar el repositorio completo** para utilizar el script. Solo necesitas el script de PowerShell y una instalación funcional de MarkItDown.

> **Plataforma:** Solo Windows. El script requiere Windows PowerShell 5.1 o posterior y se ha probado con Windows PowerShell 5.1 y PowerShell 7.7.0.

---

## Primeros pasos

1. Instala Python 3.14 si todavía no tienes Python 3.11 o posterior en tu equipo.
2. Instala `pipx` y configúralo en el `PATH` siguiendo las instrucciones de este manual.
3. Instala MarkItDown mediante `pipx`.
4. Comprueba que el comando `markitdown` esté disponible en PowerShell.
5. Descarga `MarkitdownRecursive.ps1` desde la versión más reciente publicada en GitHub Releases.
6. Crea el alias permanente `mark-rec` para ejecutar la herramienta con un comando más corto.
7. Abre una terminal en la carpeta que quieras procesar y ejecuta `mark-rec`.

**¿Ya tienes MarkItDown instalado?** Si puedes ejecutar `markitdown` desde la terminal y funciona correctamente, puedes omitir la instalación de Python, `pipx` y MarkItDown. No necesitas cambiar tu instalación actual; pasa directamente a descargar el script.

El script crea una carpeta de salida Markdown **dentro de la carpeta de origen**. No modifica ni elimina los archivos originales.

## 1. Requisitos

### 1.1 Sistema operativo

- Windows 10 o Windows 11.
- Conexión a Internet para la instalación inicial de Python y MarkItDown.

Esta implementación de PowerShell utiliza las API del sistema de archivos de Windows.

### 1.2 PowerShell

Windows PowerShell 5.1 está incluido en las instalaciones compatibles de Windows. También puedes utilizar PowerShell 7.

### 1.3 Python

MarkItDown es una aplicación de Python. La versión 3.14 se utilizó para la instalación descrita en este manual. Esta fue la versión empleada durante su preparación; sigue las instrucciones oficiales del proyecto si cambian las versiones de Python compatibles.

## 2. Instalar Python

Para instalar `pipx` necesitas Python 3.11 o posterior. Este manual utiliza Python 3.14.

Puedes instalar Python de cualquiera de estas dos maneras:

### Opción A — Instalar desde PowerShell con WinGet

Si tienes disponible el administrador de paquetes WinGet, abre PowerShell y ejecuta:

```powershell
winget install --id Python.Python.3.14 -e
```

Cuando termine la instalación, cierra PowerShell y abre una nueva terminal. Comprueba que Python esté disponible:

```powershell
py --version
```

La versión mostrada debería ser Python 3.14.x.

### Opción B — Utilizar el instalador de Python

Descarga el instalador para Windows desde la página oficial de [descargas de Python para Windows](https://www.python.org/downloads/windows/). Selecciona el instalador de Python 3.14 para Windows (64 bits), que es la versión utilizada al preparar este manual.

Ejecuta el instalador. Asegúrate de incluir Python Launcher y habilita la opción **Add python.exe to PATH** cuando aparezca.

Cuando termine la instalación, cierra PowerShell y abre una nueva terminal. Comprueba que Python se haya instalado correctamente:

```powershell
py --version
```

La versión mostrada debería ser Python 3.14.x.

> Si instalaste Python desde Microsoft Store y el comando `py` no está disponible, utiliza `python` en su lugar en los comandos de instalación de este manual.

## 3. Instalar y configurar MarkItDown

MarkItDown realiza la conversión de los documentos. MarkitdownRecursive ejecuta la aplicación de línea de comandos `markitdown`; no incluye el conversor ni sus paquetes de Python.

**`pipx` es el método oficial de instalación de MarkItDown para MarkitdownRecursive**, tanto en la versión PowerShell como en la versión Zsh. `pipx` instala MarkItDown y sus dependencias en un entorno aislado, administra ese entorno automáticamente y expone el comando `markitdown` en el `PATH`, sin que tengas que activar ni gestionar manualmente ningún entorno virtual.

Si ya tienes MarkItDown instalado y el comando `markitdown` funciona desde la terminal, puedes omitir los pasos de instalación de esta sección.

### Paso 1 — Instalar pipx

El procedimiento depende del sistema operativo. Sigue las instrucciones correspondientes a tu equipo.

#### Windows — PowerShell

Instala `pipx` para tu usuario:

```powershell
py -m pip install --user pipx
```

A continuación, localiza el directorio donde se instaló `pipx.exe` y ejecuta `ensurepath` para incorporar las rutas necesarias al `PATH` de usuario:

```powershell
$PipxScripts = py -c "import sysconfig; print(sysconfig.get_path('scripts', scheme='nt_user'))"
& (Join-Path $PipxScripts "pipx.exe") ensurepath
```

Cierra PowerShell y abre una nueva ventana para que se apliquen los cambios del `PATH`.

#### macOS — Terminal (Zsh)

Si tienes [Homebrew](https://brew.sh/) instalado, ejecuta:

```zsh
brew install pipx
pipx ensurepath
```

Cierra y vuelve a abrir la terminal después de ejecutar los comandos.

#### Linux — Terminal

En Ubuntu 23.04 o posterior y Debian 12 o posterior, utiliza:

```bash
sudo apt update
sudo apt install pipx
pipx ensurepath
```

En Fedora, utiliza:

```bash
sudo dnf install pipx
pipx ensurepath
```

Para otras distribuciones, consulta las instrucciones oficiales de instalación de [`pipx`](https://pipx.pypa.io/stable/how-to/install-pipx.html) y utiliza el paquete proporcionado por la distribución cuando esté disponible.

### Paso 2 — Comprobar pipx

Abre una terminal nueva y ejecuta:

```powershell
pipx --version
```

Debe mostrarse el número de versión instalado. Si el comando no se reconoce, comprueba que hayas ejecutado `pipx ensurepath` y reinicia la terminal.

### Paso 3 — Instalar MarkItDown

Para disponer de compatibilidad con la mayor variedad posible de formatos, instala MarkItDown junto con todas sus dependencias opcionales:

```powershell
pipx install "markitdown[all]"
```

Este es el procedimiento estándar para las nuevas instalaciones. No se documentan instalaciones alternativas mediante `pip` para evitar configuraciones distintas entre usuarios.

#### Instalación selectiva — solo los formatos que necesitas

Si no necesitas todos los formatos, puedes instalar únicamente las dependencias opcionales correspondientes a los tipos de archivos que vayas a convertir. Por ejemplo, para PDF, Word, PowerPoint y Excel:

```powershell
pipx install "markitdown[pdf,docx,pptx,xlsx,xls]"
```

Los extras de este ejemplo corresponden a:

- `pdf`: documentos PDF (`.pdf`).
- `docx`: documentos Word (`.docx`).
- `pptx`: presentaciones PowerPoint (`.pptx`).
- `xlsx`: hojas de cálculo Excel (`.xlsx`).
- `xls`: hojas de cálculo Excel del formato antiguo (`.xls`).

Sustituye o elimina los nombres dentro de los corchetes según los formatos que necesites. Puedes combinar varios extras separándolos con comas, pero conserva las comillas alrededor de toda la especificación.

**Importante:** utiliza uno de los dos comandos de instalación: `markitdown[all]` para instalar todas las integraciones o la lista selectiva para instalar solo algunas. Si ya habías instalado MarkItDown con otra selección de extras y quieres cambiarla, primero elimina esa instalación de `pipx` y luego instala la nueva selección:

```powershell
pipx uninstall markitdown
pipx install "markitdown[pdf,docx,pptx,xlsx,xls]"
```

Los formatos y extras disponibles pueden cambiar entre versiones de MarkItDown. Consulta el [proyecto oficial de MarkItDown](https://github.com/microsoft/markitdown) para conocer la lista vigente y sus instrucciones de instalación.

### Paso 4 — Comprobar MarkItDown

En PowerShell, ejecuta:

```powershell
Get-Command markitdown
markitdown --help
```

El primer comando debería mostrar la ubicación del ejecutable `markitdown`. El segundo debería mostrar la información de ayuda del conversor.

Si ambos comandos funcionan, MarkItDown está listo para utilizarse desde MarkitdownRecursive.

## 4. Descargar MarkitdownRecursive

Solo necesitas el script de PowerShell:

`MarkitdownRecursive.ps1`

### Paso 1 — Crear una carpeta para los scripts

```powershell
New-Item -ItemType Directory -Force -Path "$HOME\Scripts"
```

### Paso 2 — Descargar el script

Utiliza el enlace de descarga directa de la versión más reciente publicada en GitHub Releases:

[**⬇️ Descargar MarkitdownRecursive.ps1**](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.ps1)

Guarda el archivo en:

```text
%USERPROFILE%\Scripts\MarkitdownRecursive.ps1
```

Si lo descargas mediante un navegador, asegúrate de que la extensión del archivo sea `.ps1`, no `.txt`.

### Paso 3 — Desbloquear el script descargado

Windows puede marcar los scripts descargados desde un navegador como archivos procedentes de Internet. Desbloquea el script:

```powershell
Unblock-File -LiteralPath "$HOME\Scripts\MarkitdownRecursive.ps1"
```

Esto elimina la marca de archivo descargado de este script. No modifica la directiva de ejecución de PowerShell a nivel de equipo ni de usuario.

### Paso 4 — Comprobar el archivo

```powershell
Test-Path -LiteralPath "$HOME\Scripts\MarkitdownRecursive.ps1"
```

El resultado debería ser `True`.

La ayuda integrada del script (`-Help`) estará disponible después de crear el alias `mark-rec`, como se explica en la sección 5.

Si PowerShell bloquea la ejecución del script debido a la directiva de ejecución configurada, no establezcas `Unrestricted` como solución general. Comprueba la directiva con:

```powershell
Get-ExecutionPolicy -List
```

Si el equipo está administrado por una organización, sigue sus políticas. En un equipo personal, utiliza una directiva adecuada para tu entorno y ejecuta únicamente scripts cuyo origen sea confiable.

## 5. Ejecutar el script manualmente

### 5.1 Crear el alias permanente `mark-rec`

Para no tener que escribir la ruta completa del script cada vez que quieras utilizarlo, crea un alias permanente de PowerShell llamado `mark-rec`. El alias se guardará en tu perfil de PowerShell y se cargará automáticamente cada vez que abras una nueva sesión.

#### Paso 1 — Abrir o crear tu perfil de PowerShell

Ejecuta estos comandos:

```powershell
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $PROFILE) | Out-Null

if (-not (Test-Path -LiteralPath $PROFILE)) {
    New-Item -ItemType File -Path $PROFILE -Force | Out-Null
}

notepad $PROFILE
```

Esto crea la carpeta y el archivo del perfil si todavía no existen y, después, abre el perfil en el Bloc de notas.

#### Paso 2 — Añadir el alias

Añade esta línea al perfil:

```powershell
Set-Alias -Name mark-rec -Value "$HOME\Scripts\MarkitdownRecursive.ps1"
```

Guarda el archivo y cierra el Bloc de notas.

#### Paso 3 — Reiniciar PowerShell y comprobar el alias

Cierra la terminal actual y abre una nueva ventana de PowerShell. Ejecuta:

```powershell
Get-Alias mark-rec
```

PowerShell debería mostrar que `mark-rec` apunta a `MarkitdownRecursive.ps1`.

A partir de ahora, utiliza `mark-rec` para ejecutar la herramienta. Si decides no crear el alias, puedes iniciar el script escribiendo directamente su ruta:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1"
```

Los ejemplos restantes de este manual utilizan el alias `mark-rec`.

> Los perfiles de PowerShell son específicos de cada entorno de ejecución. Si utilizas tanto Windows PowerShell 5.1 como PowerShell 7, añade el alias al perfil de cada uno para poder utilizarlo en ambos.

### 5.2 Mostrar la ayuda

```powershell
mark-rec -Help
```

La ayuda muestra los parámetros y las principales reglas de procesamiento.

### 5.3 Ejecutarlo en la carpeta actual

Esta es la forma habitual de utilizar la herramienta:

1. Abre en el Explorador de archivos la carpeta que quieres procesar.
2. Haz clic derecho en un espacio vacío dentro de esa carpeta.
3. Selecciona **Abrir en Terminal** (*Open in Terminal*).
4. En la terminal, confirma que la ubicación actual sea la carpeta que quieres procesar:

```powershell
Get-Location
```

5. Ejecuta el script:

```powershell
mark-rec
```

El directorio actual del sistema de archivos de PowerShell se utiliza automáticamente como carpeta de origen. De forma predeterminada, solo se procesan los archivos que están directamente dentro de esa carpeta; las subcarpetas no se incluyen.

Para incluir también las subcarpetas, añade `-Tree`:

```powershell
mark-rec -Tree
```

### 5.4 Procesar una carpeta indicando su ruta

También puedes procesar una carpeta sin abrir una terminal dentro de ella. Proporciona su ruta mediante `-SourcePath`:

```powershell
mark-rec -SourcePath "D:\Work\Reports"
```

Para incluir las subcarpetas:

```powershell
mark-rec -SourcePath "D:\Work\Reports" -Tree
```

La carpeta de origen también puede pasarse como primer argumento posicional:

```powershell
mark-rec "D:\Work\Reports"
```

Utiliza siempre comillas alrededor de las rutas que contengan espacios. Por ejemplo:

```powershell
mark-rec -SourcePath "$HOME\My Documents\Research Papers" -Tree
```

### 5.5 Parámetros disponibles

| Parámetro | Descripción |
|---|---|
| `-SourcePath` | Carpeta de origen. Si se omite, se utiliza el directorio actual del sistema de archivos de PowerShell. |
| `-Tree` | Procesa la carpeta de origen y todas sus subcarpetas visibles de forma recursiva. |
| `-Help` | Muestra la información de ayuda integrada. |

La carpeta de origen puede proporcionarse como primer argumento posicional. Solo se acepta una carpeta de origen. El script no ofrece un parámetro para establecer un destino personalizado ni una opción para sobrescribir archivos.

## 6. Comprender los resultados

La carpeta de salida se crea **dentro de la carpeta de origen**. Su nombre es el nombre de la carpeta de origen seguido de ` Markdown`.

Por ejemplo, al procesar:

```text
C:\Users\Alex\Documents
```

se crea:

```text
C:\Users\Alex\Documents\Documents Markdown
```

Los archivos originales no se modifican ni se eliminan.

### 6.1 Modo predeterminado — Solo la carpeta actual

Supongamos que la carpeta de origen contiene:

```text
Documents\
├── report.pdf
├── notes.md
└── Projects\
    └── presentation.pptx
```

Después de ejecutar el script sin `-Tree`:

```text
Documents\
├── report.pdf
├── notes.md
├── Projects\
│   └── presentation.pptx
└── Documents Markdown\
    ├── report.md
    └── notes.md
```

La carpeta `Projects` no se procesa en el modo predeterminado.

### 6.2 Modo recursivo — `-Tree`

Después de ejecutar el script con `-Tree`:

```text
Documents\
├── report.pdf
├── notes.md
├── Projects\
│   └── presentation.pptx
└── Documents Markdown\
    ├── report.md
    ├── notes.md
    └── Projects Markdown\
        └── presentation.md
```

La salida reproduce los subdirectorios visibles. Cada subdirectorio reproducido recibe el sufijo ` Markdown`. También se reproducen los subdirectorios visibles que estén vacíos.

### 6.3 Reglas de procesamiento de archivos

| Entrada de origen | Comportamiento |
|---|---|
| Archivo regular visible que no sea Markdown | Se envía a MarkItDown para su conversión, si está dentro del alcance de procesamiento seleccionado. |
| Archivo `.md` existente | Se copia byte por byte, sin conversión. |
| `.MD` u otra variante de mayúsculas/minúsculas de `.md` | Se reconoce como Markdown y se copia; la extensión de destino se normaliza a `.md`. |
| Archivo oculto | Se omite. |
| Directorio oculto | Se omite, incluido su contenido. |
| Enlace simbólico | Se omite; el destino no se procesa a través del enlace. |
| Junction | Se omite; no se recorre su destino. |
| Entrada especial del sistema de archivos | Se omite. |
| Archivo de destino existente | Nunca se sobrescribe. |
| Colisión de nombres | Se conserva el primer resultado satisfactorio; las colisiones posteriores se omiten. |

El script considera que una entrada está oculta si su nombre comienza con un punto o si Windows informa que tiene el atributo Hidden.

Otras entradas de tipo *reparse point*, como algunos marcadores de posición de servicios en la nube, no se tratan automáticamente como enlaces simbólicos. Leer un archivo disponible únicamente en línea puede provocar que el proveedor de almacenamiento en la nube lo descargue.

### 6.4 Nombres de los archivos de salida

El script elimina únicamente la última extensión y añade `.md`:

| Nombre del archivo de origen | Nombre del archivo de salida |
|---|---|
| `report.pdf` | `report.md` |
| `presentation.pptx` | `presentation.md` |
| `data.v2.xlsx` | `data.v2.md` |
| `README` | `README.md` |
| `notes.MD` | `notes.md` |

Los archivos Markdown existentes se copian sin conversión. Los demás archivos regulares visibles se envían a MarkItDown sin filtrar por extensión. La posibilidad de convertirlos depende de la versión instalada de MarkItDown y de las dependencias opcionales disponibles.

### 6.5 Archivos existentes y colisiones de nombres

El script nunca sobrescribe un archivo de destino existente. Esto protege los resultados de ejecuciones anteriores.

Dos archivos de origen diferentes pueden generar el mismo nombre de archivo Markdown. Por ejemplo:

```text
report.docx
report.pdf
```

Ambos producirían `report.md`. El script procesa las entradas siguiendo un orden ordinal determinista. Se conserva el primer archivo candidato que consigue crear correctamente el destino, mientras que cualquier candidato posterior con el mismo destino se omite.

Si necesitas generar nuevamente un resultado, revisa y guarda una copia de seguridad del archivo existente antes de eliminarlo o moverlo. El script no incluye intencionalmente un modo automático de sobrescritura.

### 6.6 Archivos temporales

Durante el procesamiento, el script crea un directorio temporal con un nombre único dentro del directorio de destino correspondiente. El archivo Markdown temporal se valida antes de trasladarlo a su destino definitivo.

El script intenta eliminar los directorios temporales después de procesar cada archivo y realiza una limpieza final si es necesario. Si Windows u otro proceso impide la limpieza, el script informa de un error de eliminación de archivos temporales. Si ocurre, comprueba la ruta indicada.

## 7. Interpretar el resumen final

Al terminar una ejecución, el script muestra un resumen similar al siguiente:

```text
================ MarkItDown Summary ================
Source:                         C:\Users\Alex\Documents
Source path resolution:         Physical filesystem path
Mode:                           Tree (-Tree)
Destination:                    C:\Users\Alex\Documents\Documents Markdown
Regular files found:            12
Successfully converted:         8
Failed conversions:             1
Existing Markdown copied:       2
Skipped (destination exists):   1
Skipped (name collision):        0
Skipped symbolic links/junctions: 0
Skipped special files:           0
Folder creation errors:          0
Traversal errors:                0
Temporary cleanup errors:        0
=====================================================
Process finished with errors. Review the messages above.
```

Los valores anteriores son ilustrativos. El resumen real dependerá de la carpeta de origen y de los resultados de la conversión.

Contadores importantes:

- **Regular files found:** archivos regulares incluidos dentro del alcance de procesamiento seleccionado.
- **Successfully converted:** archivos que no eran Markdown y se convirtieron correctamente.
- **Failed conversions:** archivos que no pudieron leerse, convertirse, validarse o guardarse.
- **Existing Markdown copied:** archivos Markdown copiados sin conversión.
- **Skipped (destination exists):** rutas de salida que ya existían.
- **Skipped (name collision):** archivo de origen cuyo nombre de destino ya había sido generado durante la ejecución actual.
- **Folder creation errors:** directorios de destino que no pudieron crearse o validarse.
- **Traversal errors:** entradas o directorios de origen que no pudieron inspeccionarse.
- **Temporary cleanup errors:** directorios temporales que no pudieron eliminarse correctamente.

Un error de conversión no detiene automáticamente el procesamiento de los demás archivos. Revisa los mensajes y el resumen final para identificar los archivos que requieren atención.

## 8. Códigos de salida

| Código | Significado |
|---:|---|
| `0` | El procesamiento terminó correctamente. |
| `1` | El procesamiento terminó con uno o más errores de archivo, directorio, recorrido o limpieza de archivos temporales. |
| `2` | Los argumentos, la ruta de origen o la ruta de salida no eran válidos, no se encontró el comando MarkItDown u otro problema inicial impidió comenzar el procesamiento. |
| `130` | El procesamiento se interrumpió mediante Ctrl+C. |

Si ejecutas el comando desde otro script o proceso de automatización, el código de salida puede consultarse mediante `$LASTEXITCODE` cuando el script se inicia como un proceso independiente de PowerShell. En una ejecución interactiva, revisa el resumen final y los mensajes de error.

## 9. Flujos de trabajo habituales

Los siguientes ejemplos utilizan el alias permanente `mark-rec`, creado al principio de la sección 5.

### Flujo A — Convertir la carpeta abierta en Terminal

Este es el flujo de trabajo recomendado para el uso cotidiano. En el Explorador de archivos, abre la carpeta que quieras procesar, haz clic derecho en un espacio vacío dentro de ella y selecciona **Abrir en Terminal** (*Open in Terminal*).

Para convertir únicamente los archivos que están directamente dentro de esa carpeta:

```powershell
mark-rec
```

No necesitas indicar ninguna ruta porque el script utiliza automáticamente el directorio actual de la terminal.

### Flujo B — Convertir la carpeta y todas sus subcarpetas visibles

Utiliza esta opción cuando quieras procesar un proyecto completo, una colección de informes o un árbol de directorios:

```powershell
mark-rec -Tree
```

La jerarquía de directorios se reproduce en la carpeta de salida Markdown.

### Flujo C — Procesar otra carpeta indicando su ruta

Utiliza esta opción cuando la terminal esté abierta en otra ubicación y quieras especificar directamente la carpeta de origen:

```powershell
mark-rec -SourcePath "D:\Projects\Research" -Tree
```

### Flujo D — Procesar una carpeta cuya ruta contiene espacios

Escribe la ruta completa entre comillas:

```powershell
mark-rec -SourcePath "D:\My Documents\Research Papers" -Tree
```

### Flujo E — Convertir una carpeta que contiene archivos Markdown existentes

Ejecuta el script normalmente. Los archivos `.md` existentes se copian byte por byte; los demás archivos compatibles se convierten. Esto permite crear una salida Markdown combinada sin volver a convertir los archivos Markdown existentes.

Desde una terminal abierta en la carpeta de origen:

```powershell
mark-rec
```

### Flujo F — Volver a ejecutar después de corregir archivos que dieron error

1. Lee el resumen final e identifica las conversiones fallidas.
2. Comprueba que MarkItDown tenga instalado el soporte necesario para el formato correspondiente.
3. Corrige el archivo de origen si está dañado o no puede leerse.
4. Inspecciona la carpeta de salida existente.
5. Guarda una copia de seguridad o mueve cualquier resultado existente que quieras generar nuevamente.
6. Ejecuta el script otra vez.

Para una carpeta abierta en Terminal:

```powershell
mark-rec
```

Recuerda que los archivos de destino existentes no se sobrescriben automáticamente.

## 10. Solución de problemas

### No se encontró `markitdown` en PATH

El script no puede localizar el comando de MarkItDown en la sesión actual de PowerShell.

Comprueba:

```powershell
Get-Command markitdown
pipx list
pipx ensurepath
```

Comprueba que `pipx list` muestre MarkItDown. Si no aparece, instálalo con `pipx install "markitdown[all]"` o utiliza la instalación selectiva explicada en el paso 3. Después de ejecutar `pipx ensurepath`, cierra y vuelve a abrir PowerShell.

### No se pudo convertir un documento

Es posible que el formato no sea compatible con la versión instalada de MarkItDown o que falte una dependencia opcional.

- Lee el error mostrado para ese archivo.
- Consulta la [documentación oficial de MarkItDown](https://github.com/microsoft/markitdown) para comprobar qué extra necesita ese formato.
- Si falta un extra, cambia la selección de instalación siguiendo las instrucciones del paso 3. Incluye en el nuevo comando todos los extras que quieras conservar.
- Vuelve a ejecutar el script después de comprobar que el comando `markitdown` funciona.

### Se omitió un archivo existente

Este comportamiento es intencional. El script nunca sobrescribe un archivo de destino existente. Inspecciona y guarda una copia de seguridad del resultado antes de moverlo o eliminarlo.

### No se procesó un archivo dentro de una carpeta oculta

Los archivos y directorios ocultos se excluyen. Una carpeta se considera oculta si su nombre comienza con un punto o si tiene el atributo Hidden de Windows.

### Se omitió un enlace simbólico o una junction

Este comportamiento es intencional. El script no sigue enlaces simbólicos ni junctions dentro del árbol de origen. Procesa directamente el directorio de destino real si quieres incluir sus archivos.

### No se pudo crear o validar la carpeta de salida

La carpeta raíz de salida y los directorios de destino anidados deben ser directorios reales, no archivos, enlaces simbólicos ni junctions. Comprueba la ruta indicada por el script y verifica que tengas permisos para crear carpetas allí.

### PowerShell bloquea el script

Comprueba las directivas de ejecución efectivas:

```powershell
Get-ExecutionPolicy -List
```

Si descargaste el script desde un navegador, primero verifica su origen y utiliza `Unblock-File` sobre ese archivo. No debilites globalmente la directiva de ejecución solo para ejecutar un script desconocido. En equipos administrados, sigue las políticas de la organización.

### No se reconoce el alias `mark-rec`

- Comprueba que la línea `Set-Alias` se haya guardado en el perfil indicado por `$PROFILE`.
- Cierra y vuelve a abrir la ventana de PowerShell.
- Si utilizas Windows PowerShell y PowerShell 7, asegúrate de que el alias esté añadido al perfil correspondiente al entorno que has abierto.

También puedes crear el alias únicamente para la sesión actual ejecutando:

```powershell
Set-Alias -Name mark-rec -Value "$HOME\Scripts\MarkitdownRecursive.ps1"
```

### Falló la limpieza de archivos temporales

El script intenta eliminar automáticamente los archivos y directorios temporales. Si la limpieza falla, el resumen final informa del número de errores y una advertencia en la consola identifica la ruta afectada. Cierra las aplicaciones que puedan estar utilizando esos archivos y, después, inspecciona y elimina el directorio temporal indicado si es seguro hacerlo.

## 11. Actualizar el script y sus dependencias

### Actualizar MarkItDown

Para actualizar MarkItDown a la versión más reciente disponible:

```powershell
pipx upgrade markitdown
```

Después, comprueba que el comando siga funcionando:

```powershell
Get-Command markitdown
markitdown --help
```

### Actualizar MarkitdownRecursive

Descarga el script más reciente publicado mediante el enlace directo de [descarga de MarkitdownRecursive.ps1 desde Releases](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.ps1) y reemplaza tu copia actual en:

```text
%USERPROFILE%\Scripts\MarkitdownRecursive.ps1
```

El alias seguirá funcionando porque apunta a esta ruta del archivo. Si guardaste el script en otra ubicación, actualiza el alias en tu perfil de PowerShell para que coincida con la nueva ruta.

## Recursos adicionales

- [Repositorio MarkdownTreeTools](https://github.com/LionnyRdguez/MarkdownTreeTools)
- [GitHub Releases — Descargar MarkitdownRecursive.ps1](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.ps1)
- [Microsoft MarkItDown — Instalación y formatos compatibles](https://github.com/microsoft/markitdown)
- [pipx — Instrucciones oficiales de instalación](https://pipx.pypa.io/stable/how-to/install-pipx.html)
- [Descargas de Python para Windows](https://www.python.org/downloads/windows/)
- [Microsoft Learn — Instalar Python desde la terminal con WinGet](https://learn.microsoft.com/en-us/windows/dev-environment/python)
- [Microsoft — Uso de alias en PowerShell](https://learn.microsoft.com/powershell/scripting/learn/shell/using-aliases)
- [Microsoft — Perfiles de PowerShell](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_profiles)
- [Microsoft — Directivas de ejecución de PowerShell](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_execution_policies)

---

**Para colaboradores:** El repositorio completo contiene el código fuente de PowerShell, las pruebas automatizadas y la documentación de desarrollo. Esos archivos no son necesarios para utilizar el script independiente.