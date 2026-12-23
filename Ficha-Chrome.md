# Glide Tabs

## Descripción para la tienda

Recorre las pestañas de la ventana activa de Chrome deslizando un dedo por el borde superior del trackpad de tu MacBook. Ajusta la sensibilidad, invierte el sentido o desactiva la inercia. El movimiento se detiene al llegar a la primera o última pestaña.

El gesto físico requiere un MacBook con trackpad integrado y un lector local que se instala por separado. Sin el lector puedes cambiar de pestaña con los botones Anterior y Siguiente del panel. Incluye las instrucciones de instalación del lector en la ficha antes de enviarla a revisión.

## Campos del panel

- **Finalidad única**. Cambiar entre las pestañas de la ventana activa de Chrome.
- **nativeMessaging**. La extensión recibe instrucciones de navegación de un lector local que detecta el gesto en el borde del trackpad y permite configurar su sensibilidad.
- **storage**. Guarda localmente la activación del gesto, el sentido, la sensibilidad y la inercia.
- **Política de privacidad**. Revisa el borrador PRIVACY.md y enlaza su URL pública después de subir el repositorio a GitHub.
- **Prueba para revisión**. Abre al menos dos pestañas en una ventana normal. Usa los botones del panel. Para probar el gesto instala el lector correspondiente al ID de la tienda, abre el panel y comprueba que indica «Trackpad conectado». Desliza un dedo horizontalmente en el centro del borde superior sin hacer clic.

## Antes de enviar

1. Sube el archivo Glide-Tabs-1.2.0-Chrome-Web-Store.zip como borrador en el panel de Google.
2. En la sección Package abre View public key. Copia el contenido de la clave pública, sin cabeceras, pies ni saltos de línea, al campo key de GitHub/Glide Tabs/manifest.json. Conserva intacto el proyecto original de uso local.
3. En una copia de prueba del código actualizado, ejecuta zsh ChromeHost/build.sh. Verifica que el ID que imprime coincide con el de la ficha y que el lector y la extensión funcionan juntos en un perfil de prueba. El ID queda incorporado al ejecutable y al registro del lector. El instalador actual evita sobrescribir una instalación previa.
4. Actualiza el README público con las instrucciones del lector de la tienda. Sustituye la última frase de la descripción propuesta por el enlace a esas instrucciones. Añade capturas y recursos gráficos, completa privacidad y distribución y revisa la ficha antes de enviarla.
