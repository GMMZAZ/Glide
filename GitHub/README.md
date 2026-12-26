# Glide

Controla el volumen, el brillo y otras funciones de macOS deslizando un dedo por los bordes del trackpad integrado de tu MacBook. Puedes asignar una acción diferente a cada borde y esquina.

## Instalación

La descarga de Glide 1.4.0 está compilada para Apple Silicon y requiere macOS 15 o posterior. Descarga el archivo desde la [página del proyecto](../README.md), descomprímelo y arrastra Glide.app a Aplicaciones. La aplicación tiene firma local y carece de notarización de Apple. macOS puede bloquear la apertura. También puedes revisar el código y compilarla en tu Mac siguiendo las instrucciones al final.

Abre Glide desde el icono del viento en la barra de menús. Si cierras la ventana, los gestos siguen activos. Puedes pausarlos o salir desde ese menú.

## Empieza aquí

1. Pulsa **Probar gestos** para comprobar las zonas sin modificar nada. Apoya un solo dedo directamente en una franja y deslízalo en paralelo al borde. El punto indica el contacto y el texto identifica el gesto. Pulsa **Salir de prueba** para ejecutar acciones.
2. En la izquierda subes o bajas el volumen. En la derecha ajustas el brillo de la pantalla integrada. Por defecto el borde superior queda libre y abajo eliges una app abierta, que se activa al soltar. Si usas VolumePad u otra utilidad similar, páusala para evitar ajustes dobles.
3. Pulsa **Dar acceso** si quieres usar las acciones de teclado, el control de ventanas y el bloqueo del movimiento del puntero durante el ajuste. En Ajustes del Sistema → Privacidad y seguridad → Accesibilidad, autoriza únicamente la copia instalada de Glide si te parece bien. Si macOS lo solicita, sal y vuelve a abrir la app. Sin permiso el puntero puede moverse.
4. Selecciona una franja o un signo + y abre el menú de acciones del panel derecho. Los cambios se guardan en local. Por defecto, dos toques con un dedo en la esquina superior izquierda abren la vista de todas las apps. Puedes asignar «Mostrar todas las apps» a cualquier esquina. En cada esquina puedes elegir **Un toque** o **Doble toque**. Con un toque, mueve el deslizador a la izquierda para ejecutar al soltar o elige entre 0,1 y 2 segundos de contacto continuo. El toque al soltar y el doble toque usan una zona mínima del 13 % de cada dimensión. El tiempo máximo entre toques es de medio segundo. Cuando las configuras tienen prioridad sobre los extremos de las franjas contiguas.
5. Para una acción rápida en un borde, recorre aproximadamente un 12 % del ancho o alto del trackpad. Las demás acciones de esquina empiezan con una espera de 0,7 s que puedes ajustar. Bloquear pantalla y cerrar pestaña solo se ofrecen en esquinas. Levanta el dedo antes de repetir. Al añadir otro dedo se cancela la selección pendiente. Los ajustes continuos ya hechos se conservan.

## Glide Tabs para Google Chrome

Desde la versión 1.2, el cambio de pestañas queda fuera de Glide. El lector local de Glide Tabs es independiente y la app puede permanecer cerrada.

1. Abre `chrome://extensions` en Google Chrome y activa **Modo de desarrollador**.
2. Pulsa **Cargar descomprimida** y elige [Glide Tabs](Glide%20Tabs/), la carpeta que contiene `manifest.json`. Conserva la carpeta mientras uses la extensión.
3. En una ventana normal de Chrome, abre dos o más pestañas. Apoya un dedo en la parte central del 12 % superior del trackpad, evita las esquinas y desliza horizontalmente sin hacer clic. Levanta el dedo antes de empezar otra vez. Con Glide 1.4.0 y el lector actualizado, Glide Tabs tiene prioridad en esa zona mientras Chrome está en primer plano y el lector está conectado. Puedes mantener **Luz del teclado** u otra acción en el borde superior. La recuperarás al cambiar de app o al pausar Glide Tabs en todos los perfiles.
4. Abre Glide Tabs desde el icono de extensiones de Chrome. El deslizador **Sensibilidad** ajusta cuánto recorrido hace falta para cambiar de pestaña. A 1,6× (valor inicial) basta un movimiento más corto que a 1× (versión anterior). Admite de 0,5× a 3× y guarda el valor en el perfil de Chrome. Tras actualizar los archivos, pulsa **Recargar** en la tarjeta de Glide Tabs de `chrome://extensions`. También puedes invertir el sentido o pausar el gesto. Dispones de botones Anterior y Siguiente incluso si el lector se desconecta. Si aparece «Sin conexión», pulsa Volver a conectar. El cursor puede moverse durante el gesto.
5. **Inercia al soltar** está activada por defecto. Un gesto rápido puede recorrer de una a cuatro pestañas más, con una pausa cada vez mayor entre ellas. Toca de nuevo el trackpad para frenar. Para cambiar con precisión, desliza despacio o detén el dedo antes de levantarlo. La navegación termina en la primera o última pestaña, también con los botones del panel.
6. Para desactivarlo, pausa el gesto en el menú de Glide Tabs o quita la extensión de Chrome. El lector se cierra al desconectar la extensión. Cada perfil de Chrome que la tenga habilitada mantiene su propia conexión.

### Componente local de Glide Tabs

El lector se instala por separado. Consulta también la [privacidad de Glide Tabs](PRIVACY.md). Chrome inicia el ejecutable bajo demanda mediante Native Messaging. El lector usa MultitouchSupport, una interfaz privada que macOS puede cambiar. Comunica el estado, la sensibilidad, la dirección y las instrucciones de inercia o frenado, y no usa Accesibilidad ni registra coordenadas en disco. La extensión no solicita acceso al contenido de los sitios. El permiso de almacenamiento conserva únicamente las preferencias.

Para desinstalar por completo, quita primero la extensión y después elimina los archivos siguientes de tu usuario.

- `~/Library/Application Support/Glide Tabs/glide-tabs`
- `~/Library/Application Support/Google/Chrome/NativeMessagingHosts/local.glide.tabs.json`

Los botones del panel funcionan sin el lector. Para activar el gesto con la extensión cargada en modo de desarrollador, descarga el código del repositorio y ejecuta desde su carpeta raíz `zsh ChromeHost/build.sh` y luego `zsh ChromeHost/install.sh` con las herramientas de compilación de Apple y Python 3. El registro queda limitado al identificador de esta extensión. Las pruebas de navegación se ejecutan con `node Tests/chrome.cjs` y simulan las API de Chrome.

## Temporizador y regla

![Demostración de la regla](Glide-Regla.gif)

- **Temporizador**. Asígnalo a un borde y desliza para elegir los minutos. Al soltar, verás la cuenta atrás junto al icono del viento. En ese menú puedes pausar, reanudar, añadir cinco minutos o cancelar. Si añades tiempo durante una pausa, el reloj seguirá pausado. Un nuevo gesto sustituye el tiempo anterior.
- **Sonido del temporizador**. En el menú del viento, elige una alerta para escucharla y guardarla. Glide la reproduce una vez al finalizar y muestra «Tiempo cumplido». La alerta predeterminada es la del sistema. Con el Mac en reposo la alerta puede retrasarse hasta que se despierte. Salir de Glide cancela la cuenta atrás.
- **Regla de pantalla**. Mantén 0,7 segundos en la esquina asignada, levanta el dedo y arrastra desde el primer punto al segundo. Al soltar se copian el ancho, el alto y la diagonal, por ejemplo `300 × 400 pt · Diagonal 500 pt`. Pega con ⌘V. Para salir sin cambiar el portapapeles haz clic sin arrastrar.

## Catálogo

| Control | Uso |
|---|---|
| Volumen, brillo, luz del teclado | Desliza para regular. Algunas salidas HDMI tienen volumen fijo. El brillo de pantalla tiene un mínimo del 3 %. |
| Aplicaciones | El orden se mantiene entre gestos. El contador indica la posición. Al llegar al primer o último elemento se detiene. Suelta para activar la app elegida. |
| Recorrer vídeo o audio, velocidad | Se envían las flechas de dirección o las teclas < y >. Selecciona antes el reproductor. La velocidad está pensada para YouTube. El resultado depende del foco y de los atajos del reproductor. |
| Scroll horizontal, zoom | Desplaza el contenido bajo el cursor o envía ⌘+ y ⌘− a la aplicación activa. |
| Salida de audio | Recorre los dispositivos conectados sin saltar de un extremo a otro. Suelta para confirmar. |
| Temporizador | Elige hasta 60 minutos. Suelta para iniciar. Vuelve a cero o cancela desde el menú. Glide debe seguir abierto. |
| Tamaño de ventana | Cambia las dimensiones de una ventana que admita redimensionado. |
| Referencia translúcida | Crea una copia en vivo de la ventana frontal, fija y sin capturar clics. Cambia a otra app para trabajar debajo. Requiere permiso de grabación de pantalla. Vuelve al 100 %, usa Quitar referencia en el menú o pausa Glide para detener la captura. La imagen se procesa en memoria, sin guardar archivos ni audio. |
| Bloquear pantalla, Night Shift, True Tone | El bloqueo usa Control + ⌘ + Q. Los otros dos dependen del hardware. |
| Nota rápida, app de portapapeles | Usa Fn + Q o elige una app instalada, por ejemplo Paste. Glide no conserva el historial. |
| Cuentagotas y regla | Selecciona un color para copiar su código HEX en sRGB. Con la regla, arrastra para ver medidas en puntos y suelta para salir. |
| Concentración | Crea en Atajos un atajo que alterne No molestar o el modo que elijas. Ponle el mismo nombre que figura en Glide. |
| Ocultar app, minimizar ventana, mostrar escritorio | La primera oculta toda la app activa. Las otras usan ⌘M y ⌘F3. |
| Cerrar, duplicar o volver | Cerrar usa ⌘W en el navegador y puede cerrar la ventana si solo hay una pestaña. Duplicar abre la misma URL en Chrome, sin copiar el historial y con permiso de Automatización. Volver usa ⌘←. |
| Atajo de Apple | Introduce el nombre exacto de un atajo de confianza que pueda ejecutarse sin entrada. Se ejecuta localmente con la herramienta shortcuts. |

## Compilar y comprobar

Para compilar instala las herramientas de línea de comandos de Xcode. Requiere macOS 15 o posterior. Las interfaces privadas MultitouchSupport, CoreBrightness y DisplayServices pueden cambiar con macOS. El paquete tiene firma local ad hoc, sin notarización.

```sh
zsh build.sh
swiftc -module-cache-path build/cache Sources/Gestures.swift Sources/Utilities.swift Tests/main.swift -o build/tests
build/tests
swiftc -module-cache-path build/cache Sources/Alarm.swift Sources/Utilities.swift Tests/Alarm/main.swift -o build/alarmTests
build/alarmTests
```

El paquete se firma en una carpeta temporal para evitar metadatos de iCloud y se guarda como Glide.zip. Descomprime en una carpeta local y arrastra Glide.app a Aplicaciones si necesitas reinstalar. Tras recompilar, macOS puede pedir de nuevo los permisos. Para desinstalar sal desde el menú, retira los permisos y borra la app instalada.

Las pruebas incluidas simulan contactos. Los gestos físicos, los permisos y las integraciones con otras aplicaciones requieren una prueba interactiva.
