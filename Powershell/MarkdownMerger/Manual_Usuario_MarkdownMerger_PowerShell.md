# Markdown Merger — Manual de usuario

[![Shell: PowerShell](https://img.shields.io/badge/Shell-PowerShell-5391FE?style=flat-square)](https://learn.microsoft.com/es-es/powershell/)
[![Plataforma: Windows](https://img.shields.io/badge/Plataforma-Windows-blue?style=flat-square)](https://www.microsoft.com/windows)
[![Descarga](https://img.shields.io/badge/Descarga-Archivo%20%C3%BAnico-blue?style=flat-square)](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1)

**Descarga un único script de PowerShell, guárdalo en tu carpeta `Scripts` y ejecútalo sobre un directorio que contenga archivos Markdown.**

Markdown Merger combina archivos Markdown existentes en un único documento Markdown. No convierte archivos PDF, Word, PowerPoint, Excel ni otros documentos que no estén en formato Markdown.

> **Entorno compatible:** Windows con Windows PowerShell 5.1 o PowerShell 7 o posterior. Este es un script nativo de Windows PowerShell; no está diseñado para ejecutarse en entornos PowerShell de Linux o macOS.

## Primeros pasos

1. Comprueba que Windows PowerShell 5.1 o PowerShell 7 esté disponible.
2. Descarga `MarkdownMerger.ps1` mediante el [enlace de descarga directa](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1).
3. Guarda el script en una ubicación conveniente, como `C:\Users\TuUsuario\Scripts\`.
4. Abre PowerShell y ejecuta el script sobre un directorio.
5. Añade `--tree` antes del argumento del directorio cuando quieras buscar también en sus subdirectorios.

[**Descargar MarkdownMerger.ps1**](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1)

Este enlace está pensado para descargar directamente el script de PowerShell desde la última versión publicada en GitHub Releases.

## 1. Requisitos

Markdown Merger requiere:

- Windows.
- Windows PowerShell 5.1 o PowerShell 7 o posterior.

Windows PowerShell 5.1 está incluido en las versiones compatibles de Windows. PowerShell 7 es una versión opcional que se puede instalar por separado.

El script utiliza funcionalidades integradas de .NET y API de Windows. No requiere Python, Git, módulos externos de PowerShell ni paquetes de terceros.

### Comprobar la versión de PowerShell

Abre Windows PowerShell o PowerShell y ejecuta:

```powershell
$PSVersionTable.PSVersion
```

El script requiere PowerShell 5.1 o posterior. La tabla de versiones identifica la versión de PowerShell que se está ejecutando en el terminal actual.

### Instalar PowerShell 7 (opcional)

Puedes utilizar la instalación de Windows PowerShell 5.1 que ya está disponible en Windows. Si prefieres PowerShell 7, sigue las [instrucciones oficiales de Microsoft para instalar PowerShell en Windows](https://learn.microsoft.com/es-es/powershell/scripting/install/installing-powershell-on-windows).

Después de instalarlo, abre PowerShell 7 desde el menú Inicio o ejecuta `pwsh.exe`.

## 2. Descargar el script

Solo necesitas un archivo:

`MarkdownMerger.ps1`

### Paso 1 — Crear una carpeta Scripts

Abre PowerShell y ejecuta:

```powershell
$ScriptDirectory = Join-Path $HOME 'Scripts'
New-Item -ItemType Directory -Path $ScriptDirectory -Force | Out-Null
```

Esto crea la siguiente carpeta dentro del perfil de usuario de Windows:

```text
C:\Users\TuUsuario\Scripts\
```

### Paso 2 — Descargar el script

Utiliza el [enlace de descarga directa](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1) y guarda el archivo descargado con el nombre:

```text
C:\Users\TuUsuario\Scripts\MarkdownMerger.ps1
```

Puedes elegir otra ubicación, pero los ejemplos de este manual suponen que el script está guardado en tu carpeta `Scripts`.

### Paso 3 — Verificar la descarga

En PowerShell, ejecuta:

```powershell
$ScriptPath = Join-Path $HOME 'Scripts\MarkdownMerger.ps1'
Test-Path -LiteralPath $ScriptPath
```

El comando debe devolver:

```text
True
```

### Paso 4 — Mostrar la ayuda

El siguiente comando ejecuta el script utilizando Windows PowerShell 5.1:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --help
```

Para utilizar PowerShell 7 en su lugar:

```powershell
pwsh.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --help
```

La información de uso debe aparecer en el terminal.

#### Acerca del parámetro de directiva de ejecución

Los ejemplos utilizan `-ExecutionPolicy Bypass` para el proceso de PowerShell que ejecuta el script. Esto no modifica permanentemente la directiva de ejecución de todo el equipo ni la del usuario.

Si tu organización aplica restricciones de ejecución mediante Group Policy (Directiva de grupo), esas políticas podrían impedir que el script se ejecute. Sigue las instrucciones de tu administrador en lugar de intentar eludir las restricciones de la organización.

La instalación debería tener ahora esta estructura:

```text
C:\Users\TuUsuario\
└── Scripts\
    └── MarkdownMerger.ps1
```

### Opcional — Crear un comando corto de PowerShell

Puedes definir una función de PowerShell llamada `mark-mer` para no tener que escribir la ruta completa del script cada vez.

**Paso 1 — Abrir tu perfil de PowerShell**

Ejecuta:

```powershell
if (-not (Test-Path -LiteralPath $PROFILE)) {
    New-Item -ItemType File -Path $PROFILE -Force | Out-Null
}

notepad $PROFILE
```

Si el Bloc de notas abre un archivo vacío, es normal. El perfil es un script de PowerShell que se ejecuta cuando se inicia la sesión de la consola correspondiente.

**Paso 2 — Añadir esta función**

Pega el siguiente código en el perfil y guarda el archivo:

```powershell
function mark-mer {
    powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" @args
}
```

La función reenvía los argumentos que proporcionas a `MarkdownMerger.ps1`.

**Paso 3 — Recargar el perfil**

De vuelta en PowerShell, ejecuta:

```powershell
. $PROFILE
```

Ahora puedes utilizar el comando abreviado:

```powershell
# Mostrar la ayuda
mark-mer --help

# Procesar un directorio
mark-mer "$HOME\Documents"

# Procesar un directorio de forma recursiva
mark-mer --tree "$HOME\Documents"

# Continuar después de errores recuperables
mark-mer --continue "$HOME\Documents"
```

La función estará disponible en las sesiones de PowerShell que carguen este perfil. No crea un comando global del sistema y no estará disponible automáticamente para procesos no interactivos.

Si guardaste el script en una ubicación distinta de `"$HOME\Scripts\MarkdownMerger.ps1"`, actualiza la ruta en la función.

## 3. Ejecutar Markdown Merger

La sintaxis del comando es:

```powershell
MarkdownMerger.ps1 [OPTIONS] [DIRECTORY]
```

Cuando invoques el script desde PowerShell utilizando su ruta completa, usa el operador de invocación (`&`):

```powershell
& "$HOME\Scripts\MarkdownMerger.ps1" --help
```

Si la directiva de ejecución actual impide la invocación directa, utiliza el comando `powershell.exe` o `pwsh.exe` mostrado en la sección 2.

- `DIRECTORY` es opcional. Si se omite, se utiliza la ubicación actual del sistema de archivos de PowerShell.
- Se aceptan rutas absolutas y relativas.
- Solo se admite un argumento de directorio.
- Las opciones deben aparecer **antes** del argumento del directorio.
- Las rutas que contengan espacios deben encerrarse entre comillas.
- El origen debe ser un directorio real del sistema de archivos. No se puede utilizar como origen una raíz del sistema de archivos, un enlace simbólico, una junction ni otro directorio que sea un punto de reanálisis (*reparse point*).

Las opciones disponibles son:

| Opción | Descripción |
|---|---|
| `--tree` | Busca recursivamente en los subdirectorios válidos. |
| `--continue` | Continúa después de errores recuperables de procesamiento y omite los elementos afectados. |
| `-h`, `--help` | Muestra la información de uso. La opción de ayuda debe utilizarse por sí sola. |

Las opciones desconocidas y las opciones repetidas se rechazan. Los nombres de las opciones distinguen entre mayúsculas y minúsculas. El script no admite el separador `--` para indicar el final de las opciones. Si el nombre de un directorio comienza con un guion, especifícalo mediante una ruta absoluta o una ruta relativa que comience con `.`\`.

### Mostrar la ayuda

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --help
```

### Procesar una carpeta específica — modo predeterminado

Por ejemplo, para procesar los archivos Markdown que se encuentran directamente dentro de Documents:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" "$HOME\Documents"
```

El modo predeterminado es **no recursivo**. Recopila únicamente los archivos regulares `.md` y `.markdown` que se encuentran directamente dentro del directorio de origen. No busca en los subdirectorios.

### Procesar una carpeta y sus subdirectorios — modo recursivo

Coloca `--tree` antes del argumento del directorio:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --tree "$HOME\Documents"
```

El modo recursivo busca en el directorio de origen y en sus subdirectorios válidos. Se excluyen los directorios ocultos, los enlaces simbólicos, las junctions, otros puntos de reanálisis y los directorios de salida generados anteriormente.

### Continuar después de errores recuperables

Utiliza `--continue` cuando quieras que el programa omita determinados archivos o subdirectorios ilegibles, no disponibles o problemáticos por otros motivos, y continúe procesando los elementos restantes:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --continue "$HOME\Documents"
```

Combina ambas opciones cuando necesites recopilar archivos recursivamente y recuperarte de errores:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --tree --continue "$HOME\Documents"
```

Las opciones pueden aparecer en cualquier orden, siempre que ambas estén antes del directorio:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --continue --tree "$HOME\Documents"
```

`--continue` no convierte en recuperables los errores de almacenamiento temporal, escritura del documento o publicación. Esos errores siguen siendo fatales. Los errores relacionados con el propio directorio de origen también detienen la ejecución.

### Procesar la carpeta actual

Cambia al directorio que quieras procesar:

```powershell
Set-Location "$HOME\Documents"
```

Ejecuta el script sin proporcionar un argumento de directorio:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1"
```

Para recopilar recursivamente los archivos del directorio actual:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --tree
```

## 4. Comprender los resultados

Markdown Merger crea **un directorio de salida dentro del directorio de origen**. A continuación, escribe **un único documento Markdown combinado** dentro de ese directorio de salida. No convierte los archivos individualmente ni reproduce en la salida el árbol de directorios de origen.

### Modo predeterminado — solo archivos del directorio de origen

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

Sin `--tree`, se incluyen `notes.md` y `meeting.markdown`. `Projects\plan.md` no se incluye porque está dentro de un subdirectorio.

### Modo recursivo — `--tree`

Con `--tree`, los archivos de los subdirectorios válidos se incluyen en el mismo documento combinado:

```text
Documents/
├── notes.md
├── meeting.markdown
├── Projects/
│   └── plan.md
└── Documents Markdown Merged/
    └── Documents Context_Tree.md
```

El archivo anidado `Projects\plan.md` se incluye en el documento combinado. El resultado sigue siendo un único archivo Markdown; no se vuelve a crear el árbol de directorios original.

### Reglas para nombrar los resultados

El nombre del directorio de salida y el del documento se basan en el nombre del directorio de origen.

Si el nombre del directorio de origen **no** termina en `Markdown` (sin distinguir entre mayúsculas y minúsculas), el directorio de salida será:

```text
SOURCE_NAME Markdown Merged
```

Si el nombre del directorio de origen ya termina en `Markdown`, el directorio de salida será:

```text
SOURCE_NAME Merged
```

El nombre del documento se construye a partir del nombre original del directorio de origen. Se conserva exactamente su escritura, incluidos los espacios y cualquier aparición de la palabra `Markdown`.

Solo se añade el sufijo correspondiente al modo seleccionado:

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

| Entrada de origen | Comportamiento |
|---|---|
| Archivo regular `.md` | Se incluye sin modificar el archivo de origen. |
| Archivo regular `.markdown` | Se incluye sin modificar el archivo de origen. |
| Extensión `.MD` / `.Markdown` en mayúsculas o combinación de mayúsculas y minúsculas | Se incluye; la comparación de extensiones no distingue entre mayúsculas y minúsculas. |
| Otras extensiones, como `.txt` o `.mdx` | Se ignoran. |
| Archivo o directorio oculto | Se excluye, incluido el contenido de los directorios ocultos. Esto incluye las entradas cuyo nombre comienza con un punto y las entradas que tienen el atributo Hidden de Windows. |
| Enlace simbólico, junction u otro punto de reanálisis | Se excluye. El propio directorio de origen tampoco puede ser un punto de reanálisis. |
| Entrada especial del sistema de archivos | No se incluye; solo se recopilan archivos regulares. |
| Directorio de salida existente | Nunca se reutiliza ni se sobrescribe. |

En el modo recursivo, se excluyen del recorrido los directorios cuyos nombres terminan en `Markdown Merged` (sin distinguir entre mayúsculas y minúsculas). Esto evita que los resultados de ejecuciones anteriores de Markdown Merger vuelvan a recopilarse.

### Orden de los archivos y estructura del documento

Los archivos se ordenan por sus rutas relativas utilizando el orden de bytes UTF-8. Esto hace que el orden sea independiente de la configuración regional de Windows del usuario.

A cada archivo incluido se le asigna un número secuencial rellenado con ceros a la izquierda hasta alcanzar un mínimo de seis dígitos, comenzando por `000001`.

El documento combinado comienza con un resumen que contiene:

- El nombre del directorio de origen.
- El modo de recopilación.
- El estado de la recopilación.
- La cantidad de archivos incluidos.
- La cantidad de archivos omitidos.
- La cantidad de directorios omitidos.

Cada archivo de origen queda delimitado por los marcadores `MARKDOWNMERGER - BEGIN FILE` y `MARKDOWNMERGER - END FILE`. Un registro de metadatos `SOURCE` identifica la ruta relativa de cada archivo incluido.

El contenido Markdown original se copia en el documento combinado. Los archivos de origen nunca se modifican ni se eliminan.

### Directorios de salida existentes

Markdown Merger nunca reutiliza ni sobrescribe una ruta de salida existente. Si el directorio de salida esperado ya existe, el programa se detiene en lugar de reemplazar su contenido.

Para volver a ejecutar el script sobre el mismo directorio de origen, mueve o archiva primero el directorio de salida anterior fuera del directorio de origen, o utiliza otro directorio de origen.

## 5. Advertencias y recopilaciones parciales

De forma predeterminada, Markdown Merger utiliza un manejo estricto de errores: un error de procesamiento recuperable detiene la ejecución. Con `--continue`, determinados errores de archivos y subdirectorios se registran como advertencias, se omiten los elementos afectados y el programa continúa.

Cuando se genera correctamente un documento parcial, este incluye una sección `Collection Warnings` que contiene registros en formato JSON Lines. Cada registro tiene:

- `path`: la ruta relativa del archivo o directorio afectado.
- `type`: la categoría de la advertencia.
- `message`: una descripción del problema.

Un registro de advertencia tiene esta estructura general:

```json
{"path":"Projects/plan.md","type":"file-read-error","message":"The file could not be read."}
```

Los posibles tipos de advertencia incluyen:

- `directory-unavailable`
- `directory-enumeration-error`
- `file-disappeared`
- `not-a-regular-file`
- `file-unreadable`
- `file-read-error`

El estado final depende de lo que se haya podido recopilar:

- **Recopilación completa:** se procesaron todos los archivos elegibles; el documento informa `Collection status: COMPLETE` y el programa termina con el código `0`.
- **Recopilación parcial con al menos un archivo incluido:** se genera un documento con `Collection status: PARTIAL`; el programa termina con el código `1`.
- **Recopilación incompleta sin archivos incluidos:** no se genera ningún documento; el terminal informa `Collection status: PARTIAL` y el programa termina con el código `1`.
- **No hay archivos Markdown elegibles y no se producen errores durante el recorrido:** no se crea ningún directorio de salida ni documento; el programa termina con el código `0`.

Los errores al escribir contenido temporal o publicar el documento final no se pueden recuperar mediante `--continue`.

## 6. Códigos de salida

| Código | Significado |
|---:|---|
| `0` | Ejecución satisfactoria, incluida una búsqueda que no encuentra archivos Markdown elegibles cuando el recorrido termina sin errores. |
| `1` | Recopilación parcial, fallo inesperado durante la ejecución o problema durante la limpieza. Es posible que ya se haya generado un documento parcial. |
| `2` | Argumentos no válidos, error de validación del origen o error fatal de inicialización, procesamiento, almacenamiento temporal o salida. |

Un código de salida distinto de cero no siempre significa que no se haya producido ningún documento. Con `--continue`, es posible que se haya generado correctamente un documento parcial aunque se hayan omitido algunos elementos. Comprueba el resumen final del terminal y cualquier sección de advertencias que se haya generado.

## 7. Solución de problemas

<details>
<summary><strong>PowerShell indica que la ejecución de scripts está deshabilitada</strong></summary>

Las directivas de ejecución de PowerShell controlan si se pueden ejecutar scripts. Si las políticas de tu organización lo permiten, utiliza la invocación siguiente, cuyo alcance se limita al proceso:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --help
```

Esto no modifica permanentemente la directiva de ejecución. Si se aplica una restricción mediante Group Policy (Directiva de grupo), sigue las instrucciones de tu administrador.

Consulta la documentación de Microsoft sobre [directivas de ejecución (`about_Execution_Policies`)](https://learn.microsoft.com/es-es/powershell/module/microsoft.powershell.core/about/about_execution_policies).

</details>

<details>
<summary><strong>No se encuentra el script o la ruta es incorrecta</strong></summary>

Comprueba que el archivo exista en la ruta esperada:

```powershell
Test-Path -LiteralPath "$HOME\Scripts\MarkdownMerger.ps1"
```

Si el comando devuelve `False`, verifica dónde guardaste la descarga. Encierra entre comillas las rutas que contengan espacios.

</details>

<details>
<summary><strong>El directorio de salida ya existe</strong></summary>

Este comportamiento es intencional. Markdown Merger nunca reutiliza ni sobrescribe un directorio de salida existente. Antes de volver a ejecutar el programa, mueve o archiva el directorio de salida anterior fuera del directorio de origen.

</details>

<details>
<summary><strong>No se encontraron archivos Markdown</strong></summary>

Comprueba que el directorio de origen contenga archivos regulares con las extensiones `.md` o `.markdown`. El modo predeterminado solo busca en el propio directorio de origen. Utiliza `--tree` para incluir los subdirectorios válidos. Se excluyen los archivos y directorios ocultos, los enlaces simbólicos, las junctions, otros puntos de reanálisis y las extensiones no compatibles.

</details>

<details>
<summary><strong>La recopilación es parcial o se omitió un archivo</strong></summary>

Utiliza `--continue` para omitir determinados errores recuperables y continuar con los demás elementos. Revisa las advertencias del terminal y, si se generó un documento, su sección `Collection Warnings`. Los errores de almacenamiento temporal, escritura del documento y publicación siguen siendo fatales.

</details>

<details>
<summary><strong>Se rechaza el directorio de origen</strong></summary>

Comprueba que la ruta exista, pertenezca al proveedor `FileSystem` de Windows PowerShell y sea un directorio. El origen no puede ser una raíz del sistema de archivos, un enlace simbólico, una junction ni otro punto de reanálisis.

Si el nombre del directorio comienza con un guion, utiliza una ruta absoluta o antepón `.\` a la ruta relativa.

</details>

<details>
<summary><strong>No se reconoce `powershell.exe` o `pwsh.exe`</strong></summary>

`powershell.exe` inicia Windows PowerShell, que está incluido en Windows. `pwsh.exe` inicia PowerShell 7 y está disponible después de instalar PowerShell 7.

Puedes abrir la aplicación correspondiente desde el menú Inicio de Windows.

</details>

## 8. Actualizar el script

Para instalar una versión más reciente, vuelve a descargar `MarkdownMerger.ps1` mediante el [enlace de descarga directa](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1) y reemplaza el archivo existente en:

```text
C:\Users\TuUsuario\Scripts\MarkdownMerger.ps1
```

Después, verifica el script actualizado:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --help
```

El enlace directo siempre apunta al recurso llamado `MarkdownMerger.ps1` de la última versión publicada en GitHub Releases.

## Recursos adicionales

- [Repositorio de MarkdownTreeTools](https://github.com/LionnyRdguez/MarkdownTreeTools)
- [Versiones publicadas de MarkdownTreeTools](https://github.com/LionnyRdguez/MarkdownTreeTools/releases)
- [Descargar MarkdownMerger.ps1](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1)
- [PowerShell — Documentación oficial](https://learn.microsoft.com/es-es/powershell/)
- [Instalar PowerShell en Windows](https://learn.microsoft.com/es-es/powershell/scripting/install/installing-powershell-on-windows)
- [Directivas de ejecución de PowerShell](https://learn.microsoft.com/es-es/powershell/module/microsoft.powershell.core/about/about_execution_policies)

**Para colaboradores:** el repositorio completo contiene el código fuente, las pruebas automatizadas y los informes de pruebas. No son necesarios para utilizar el script independiente.
