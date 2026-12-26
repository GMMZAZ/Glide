# Glide

Controla el brillo, el volumen y las aplicaciones de tu MacBook con un dedo en los bordes del trackpad. El centro queda libre para mover el cursor y usar los gestos habituales.

**[Descargar Glide 1.4.0 para Mac con Apple Silicon](https://raw.githubusercontent.com/GMMZAZ/Glide/main/Glide-1.4.0-macOS-arm64.zip)** · [Manual](GitHub/README.md) · [Código fuente](GitHub/Sources/)

Requiere macOS 15 o posterior y un trackpad integrado. La app tiene firma local y carece de notarización de Apple. macOS puede bloquear su apertura.

## Primeros pasos

1. Descomprime el ZIP, arrastra Glide a Aplicaciones y abre la app.
2. Pulsa el icono del viento en la barra de menús y elige **Configurar Glide**.
3. Activa **Probar gestos** para ver dónde se detecta tu dedo sin ejecutar acciones. Sal de la prueba cuando estés listo.

| Zona | Gesto predeterminado |
| --- | --- |
| Borde izquierdo | Desliza arriba o abajo para ajustar el volumen. |
| Borde derecho | Desliza arriba o abajo para ajustar el brillo. |
| Borde inferior | Desliza a los lados y levanta el dedo para elegir una app. |
| Borde superior | Está libre para que le asignes una acción o uses Glide Tabs. |
| Esquinas | Toca dos veces la esquina superior izquierda para ver todas las apps. Puedes configurar cada esquina. |

Algunas acciones requieren permiso de Accesibilidad. Puedes consultar los detalles y las instrucciones de compilación en el [manual](GitHub/README.md).

## Mide distancias en pantalla

Asigna **Regla de pantalla** a la esquina inferior derecha. Apoya el dedo sin hacer clic y levántalo cuando aparezca la regla. Después haz clic y arrastra para medir. Al soltar, Glide copia el ancho, el alto y la diagonal en puntos.

![Demostración de la regla de Glide](GitHub/Glide-Regla.gif)

## Glide Tabs para Chrome

[Glide Tabs](GitHub/Glide%20Tabs/) es una extensión opcional que permite recorrer las pestañas deslizando un dedo por el borde superior. El gesto requiere instalar un lector local por separado. Los botones del panel funcionan sin él.

[Instalación de la extensión y el lector](GitHub/README.md#glide-tabs-para-google-chrome) · [Privacidad de Glide Tabs](GitHub/PRIVACY.md)

Para compilar la app o el lector, descarga el código del repositorio y ejecuta los comandos del manual desde la carpeta `GitHub/`.
