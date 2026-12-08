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

1. Instala Python. Para preparar este manual se utilizó la versión 3.14.
2. Instala MarkItDown y sus dependencias opcionales.
3. Comprueba que el comando `markitdown` esté disponible en PowerShell.
4. Descarga `MarkitdownRecursive.ps1` desde la versión más reciente publicada en GitHub Releases.
5. (Recomendado) Crea el alias `mark-rec` para ejecutar la herramienta con un comando más corto.
6. Abre una terminal en la carpeta que quieras procesar y ejecuta el script.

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

Descarga el instalador para Windows desde la página oficial de [descargas de Python para Windows](https://www.python.org/downloads/windows/). Selecciona el instalador de Python 3.14 para Windows (64 bits), que es la versión utilizada al preparar este manual.

Ejecuta el instalador. Asegúrate de incluir Python Launcher y habilita la opción **Add python.exe to PATH** cuando aparezca.

Cuando termine la instalación, cierra PowerShell y abre una nueva terminal. Comprueba que Python se haya instalado correctamente:

```powershell
py --version
```

La versión mostrada debería ser Python 3.14.x.

## 3. Instalar y configurar MarkItDown

MarkItDown realiza la conversión de los documentos. MarkitdownRecursive ejecuta la aplicación de línea de comandos `markitdown`; no incluye el conversor ni sus paquetes de Python.

### Paso 1 — Actualizar pip

```powershell
py -m pip install --upgrade pip
```

### Paso 2 — Instalar MarkItDown

Para obtener la mayor compatibilidad posible con distintos formatos, instala el extra `all`:

```powershell
py -m pip install "markitdown[all]"
```

Esto instala MarkItDown y sus dependencias opcionales para una amplia variedad de formatos e integraciones. Esta es la opción de instalación utilizada en la configuración de Windows documentada.

**¿Por qué instalar `all`?** MarkItDown utiliza paquetes opcionales para procesar distintos tipos de documentos y ofrecer determinadas funcionalidades. Instalar todos los extras reduce la posibilidad de descubrir posteriormente que un formato necesita un paquete adicional.

#### Opcional — Instalar solo el soporte para determinados formatos

También puedes instalar únicamente los extras correspondientes a los formatos que esperas convertir. Por ejemplo:

```powershell
py -m pip install "markitdown[pdf,docx,pptx,xlsx,xls]"
```

Este ejemplo solicita soporte para PDF, Word, PowerPoint y Excel. No incluye todas las integraciones opcionales que se instalan con `markitdown[all]`.

Los formatos y extras disponibles pueden cambiar entre versiones de MarkItDown. Consulta el [proyecto oficial de MarkItDown](https://github.com/microsoft/markitdown) para conocer las instrucciones de instalación y los formatos compatibles actualmente.

### Paso 3 — Reiniciar PowerShell

Cierra la ventana actual de PowerShell y abre una nueva para que la sesión cargue los cambios recientes en la configuración del entorno.

### Paso 4 — Comprobar MarkItDown

Ejecuta:

```powershell
Get-Command markitdown
markitdown --help
```

El primer comando debería mostrar la ruta de `markitdown.exe`. El segundo debería mostrar la información de ayuda del conversor.

**Importante:** MarkitdownRecursive no busca entornos de Python ni activa uno automáticamente. Comprueba si existe un ejecutable llamado `markitdown` disponible en la variable `PATH` de la sesión actual de PowerShell. El comando debe funcionar en la misma sesión desde la que ejecutes el script.

### Si no se encuentra `markitdown`

Localiza el directorio `Scripts` asociado a la instalación de Python:

```powershell
py -c "import sysconfig; print(sysconfig.get_path('scripts'))"
```

Comprueba si ese directorio contiene `markitdown.exe`. Si es así, añade el directorio `Scripts` que mostró el comando a la variable `Path` de usuario de Windows:

1. Abre **Inicio** y busca **Editar las variables de entorno de tu cuenta**.
2. Selecciona la entrada `Path` en Variables de usuario y pulsa **Editar**.
3. Añade el directorio `Scripts` mostrado por el comando anterior.
4. Guarda los cambios y cierra todas las ventanas de PowerShell.
5. Abre una nueva ventana de PowerShell y ejecuta nuevamente `Get-Command markitdown`.

No añadas el directorio `site-packages` a `Path`. El ejecutable normalmente se encuentra en el directorio `Scripts` de Python.

### Tamaño aproximado de la instalación

El script de PowerShell ocupa aproximadamente **65 KB**. La instalación completa de MarkItDown mediante `markitdown[all]` requirió alrededor de **120 MB de descargas de paquetes** en el registro de instalación utilizado para este manual. El tamaño final instalado puede variar según las versiones de los paquetes y el entorno de instalación.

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

También puedes consultar la ayuda integrada del script antes de realizar una conversión:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -Help
```

Si PowerShell bloquea la ejecución del script debido a la directiva de ejecución configurada, no establezcas `Unrestricted` como solución general. Comprueba la directiva con:

```powershell
Get-ExecutionPolicy -List
```

Si el equipo está administrado por una organización, sigue sus políticas. En un equipo personal, utiliza una directiva adecuada para tu entorno y ejecuta únicamente scripts cuyo origen sea confiable.

## 5. Ejecutar el script manualmente

Antes de ejecutar el script, comprueba que MarkItDown esté disponible en la sesión actual de PowerShell:

```powershell
Get-Command markitdown
```

Si el comando falla, vuelve a la sección 3.

### 5.1 Mostrar la ayuda

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -Help
```

La ayuda muestra los parámetros y las principales reglas de procesamiento.

### 5.2 Ejecutarlo en la carpeta actual

Esta es la forma habitual de utilizar la herramienta:

1. Abre en el Explorador de archivos la carpeta que quieres procesar.
2. Haz clic derecho en un espacio vacío dentro de esa carpeta.
3. Selecciona **Abrir en Terminal** (*Open in Terminal*).
4. En la terminal, confirma que la ubicación actual sea la carpeta que quieres procesar:

```powershell
Get-Location
```

5. Ejecuta el script sin especificar una ruta:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1"
```

El directorio actual del sistema de archivos de PowerShell se utiliza automáticamente como carpeta de origen. De forma predeterminada, solo se procesan los archivos que están directamente dentro de esa carpeta; las subcarpetas no se incluyen.

Para incluir también las subcarpetas, añade `-Tree`:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -Tree
```

### 5.3 Procesar una carpeta indicando su ruta

También puedes procesar una carpeta sin abrir una terminal dentro de ella. Proporciona su ruta mediante `-SourcePath`:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -SourcePath "D:\Work\Reports"
```

Para incluir las subcarpetas:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -SourcePath "D:\Work\Reports" -Tree
```

La carpeta de origen también puede pasarse como primer argumento posicional:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" "D:\Work\Reports"
```

Utiliza siempre comillas alrededor de las rutas que contengan espacios. Por ejemplo:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -SourcePath "$HOME\My Documents\Research Papers" -Tree
```

### 5.4 Parámetros disponibles

| Parámetro | Descripción |
|---|---|
| `-SourcePath` | Carpeta de origen. Si se omite, se utiliza el directorio actual del sistema de archivos de PowerShell. |
| `-Tree` | Procesa la carpeta de origen y todas sus subcarpetas visibles de forma recursiva. |
| `-Help` | Muestra la información de ayuda integrada. |

La carpeta de origen puede proporcionarse como primer argumento posicional. Solo se acepta una carpeta de origen. El script no ofrece un parámetro para establecer un destino personalizado ni una opción para sobrescribir archivos.

## 6. Crear el alias `mark-rec`

No es necesario escribir la ruta completa del script cada vez que quieras ejecutarlo. Puedes crear un alias de PowerShell llamado `mark-rec` y utilizar ese comando para iniciar la herramienta.

El alias se guarda en tu perfil de PowerShell, por lo que se carga automáticamente cada vez que abres una nueva sesión.

### Paso 1 — Abrir o crear tu perfil de PowerShell

Ejecuta estos comandos:

```powershell
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $PROFILE) | Out-Null

if (-not (Test-Path -LiteralPath $PROFILE)) {
    New-Item -ItemType File -Path $PROFILE -Force | Out-Null
}

notepad $PROFILE
```

Esto crea la carpeta y el archivo del perfil si todavía no existen y, después, abre el perfil en el Bloc de notas.

### Paso 2 — Añadir el alias

Añade esta línea al perfil:

```powershell
Set-Alias -Name mark-rec -Value "$HOME\Scripts\MarkitdownRecursive.ps1"
```

Guarda el archivo y cierra el Bloc de notas.

### Paso 3 — Reiniciar PowerShell y comprobar el alias

Cierra la terminal actual y abre una nueva ventana de PowerShell. Ejecuta:

```powershell
Get-Alias mark-rec
```

PowerShell debería mostrar que `mark-rec` apunta a `MarkitdownRecursive.ps1`.

Ahora puedes ejecutar la herramienta con:

```powershell
mark-rec
```

Para incluir las subcarpetas visibles:

```powershell
mark-rec -Tree
```

El alias acepta los mismos parámetros que el script. Por ejemplo:

```powershell
mark-rec -SourcePath "D:\Work\Reports" -Tree
```

**Nota:** Los perfiles de PowerShell son específicos de cada entorno de ejecución. Si utilizas tanto Windows PowerShell 5.1 como PowerShell 7, añade el alias al perfil de cada uno para poder utilizarlo en ambos.

## 7. Comprender los resultados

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

### 7.1 Modo predeterminado — Solo la carpeta actual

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

### 7.2 Modo recursivo — `-Tree`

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

### 7.3 Reglas de procesamiento de archivos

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

### 7.4 Nombres de los archivos de salida

El script elimina únicamente la última extensión y añade `.md`:

| Nombre del archivo de origen | Nombre del archivo de salida |
|---|---|
| `report.pdf` | `report.md` |
| `presentation.pptx` | `presentation.md` |
| `data.v2.xlsx` | `data.v2.md` |
| `README` | `README.md` |
| `notes.MD` | `notes.md` |

Los archivos Markdown existentes se copian sin conversión. Los demás archivos regulares visibles se envían a MarkItDown sin filtrar por extensión. La posibilidad de convertirlos depende de la versión instalada de MarkItDown y de las dependencias opcionales disponibles.

### 7.5 Archivos existentes y colisiones de nombres

El script nunca sobrescribe un archivo de destino existente. Esto protege los resultados de ejecuciones anteriores.

Dos archivos de origen diferentes pueden generar el mismo nombre de archivo Markdown. Por ejemplo:

```text
report.docx
report.pdf
```

Ambos producirían `report.md`. El script procesa las entradas siguiendo un orden ordinal determinista. Se conserva el primer archivo candidato que consigue crear correctamente el destino, mientras que cualquier candidato posterior con el mismo destino se omite.

Si necesitas generar nuevamente un resultado, revisa y guarda una copia de seguridad del archivo existente antes de eliminarlo o moverlo. El script no incluye intencionalmente un modo automático de sobrescritura.

### 7.6 Archivos temporales

Durante el procesamiento, el script crea un directorio temporal con un nombre único dentro del directorio de destino correspondiente. El archivo Markdown temporal se valida antes de trasladarlo a su destino definitivo.

El script intenta eliminar los directorios temporales después de procesar cada archivo y realiza una limpieza final si es necesario. Si Windows u otro proceso impide la limpieza, el script informa de un error de eliminación de archivos temporales. Si ocurre, comprueba la ruta indicada.

## 8. Interpretar el resumen final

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

## 9. Códigos de salida

| Código | Significado |
|---:|---|
| `0` | El procesamiento terminó correctamente. |
| `1` | El procesamiento terminó con uno o más errores de archivo, directorio, recorrido o limpieza de archivos temporales. |
| `2` | Los argumentos, la ruta de origen o la ruta de salida no eran válidos, no se encontró el comando MarkItDown u otro problema inicial impidió comenzar el procesamiento. |
| `130` | El procesamiento se interrumpió mediante Ctrl+C. |

Si ejecutas el comando desde otro script o proceso de automatización, el código de salida puede consultarse mediante `$LASTEXITCODE` cuando el script se inicia como un proceso independiente de PowerShell. En una ejecución interactiva, revisa el resumen final y los mensajes de error.

## 10. Flujos de trabajo habituales

Los siguientes ejemplos muestran primero el comando utilizando la ruta completa del script. Cuando hayas configurado el alias `mark-rec`, se muestra inmediatamente después la alternativa más corta.

### Flujo A — Convertir la carpeta abierta en Terminal

Este es el flujo de trabajo recomendado para el uso cotidiano. En el Explorador de archivos, abre la carpeta que quieras procesar, haz clic derecho en un espacio vacío dentro de ella y selecciona **Abrir en Terminal** (*Open in Terminal*).

Para convertir únicamente los archivos que están directamente dentro de esa carpeta:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1"
```

Con el alias:

```powershell
mark-rec
```

No necesitas indicar ninguna ruta porque el script utiliza automáticamente el directorio actual de la terminal.

### Flujo B — Convertir la carpeta y todas sus subcarpetas visibles

Utiliza esta opción cuando quieras procesar un proyecto completo, una colección de informes o un árbol de directorios:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -Tree
```

Con el alias:

```powershell
mark-rec -Tree
```

La jerarquía de directorios se reproduce en la carpeta de salida Markdown.

### Flujo C — Procesar otra carpeta indicando su ruta

Utiliza esta opción cuando la terminal esté abierta en otra ubicación y quieras especificar directamente la carpeta de origen:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -SourcePath "D:\Projects\Research" -Tree
```

Con el alias:

```powershell
mark-rec -SourcePath "D:\Projects\Research" -Tree
```

### Flujo D — Procesar una carpeta cuya ruta contiene espacios

Escribe la ruta completa entre comillas:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -SourcePath "D:\My Documents\Research Papers" -Tree
```

Con el alias:

```powershell
mark-rec -SourcePath "D:\My Documents\Research Papers" -Tree
```

### Flujo E — Convertir una carpeta que contiene archivos Markdown existentes

Ejecuta el script normalmente. Los archivos `.md` existentes se copian byte por byte; los demás archivos compatibles se convierten. Esto permite crear una salida Markdown combinada sin volver a convertir los archivos Markdown existentes.

Desde una terminal abierta en la carpeta de origen:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1"
```

Con el alias:

```powershell
mark-rec
```

### Flujo F — Volver a ejecutar después de corregir archivos que dieron error

1. Lee el resumen final e identifica las conversiones fallidas.
2. Comprueba que esté instalado el soporte necesario para el formato correspondiente en MarkItDown.
3. Corrige el archivo de origen si está dañado o no puede leerse.
4. Inspecciona la carpeta de salida existente.
5. Guarda una copia de seguridad o mueve cualquier resultado existente que quieras generar nuevamente.
6. Ejecuta el script otra vez.

Para una carpeta abierta en Terminal:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1"
```

Con el alias:

```powershell
mark-rec
```

Recuerda que los archivos de destino existentes no se sobrescriben automáticamente.

## 11. Solución de problemas

### No se encontró `markitdown` en PATH

El script no puede localizar el comando de MarkItDown en la sesión actual de PowerShell.

Comprueba:

```powershell
Get-Command markitdown
py -m pip show markitdown
py -c "import sysconfig; print(sysconfig.get_path('scripts'))"
```

Si `markitdown.exe` se encuentra en el directorio `Scripts` mostrado, añade ese directorio a `Path` de usuario y abre una nueva ventana de PowerShell.

### No se pudo convertir un documento

Es posible que el formato no sea compatible con la versión instalada de MarkItDown o que falte una dependencia opcional.

- Lee el error mostrado para ese archivo.
- Consulta la [documentación oficial de MarkItDown](https://github.com/microsoft/markitdown).
- Instala el extra opcional necesario mediante `py -m pip`.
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

## 12. Actualizar el script y sus dependencias

### Actualizar MarkItDown

Para actualizar MarkItDown y sus dependencias:

```powershell
py -m pip install --upgrade "markitdown[all]"
```

Si originalmente instalaste solo algunos extras, actualiza utilizando la misma selección en lugar de cambiar accidentalmente a `all`.

Después, comprueba el comando:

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
- [Descargas de Python para Windows](https://www.python.org/downloads/windows/)
- [Microsoft — Uso de alias en PowerShell](https://learn.microsoft.com/powershell/scripting/learn/shell/using-aliases)
- [Microsoft — Perfiles de PowerShell](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_profiles)
- [Microsoft — Directivas de ejecución de PowerShell](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_execution_policies)

---

**Para colaboradores:** El repositorio completo contiene el código fuente de PowerShell, las pruebas automatizadas y la documentación de desarrollo. Esos archivos no son necesarios para utilizar el script independiente.