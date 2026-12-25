# Changelog

Cambios notables del frontend de Ottos (panel de operaciones y app de repartidores) por versión. Formato basado en
[Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y versionado según
`ottos/docs/STANDARDS.md` › Versioning and releases. Cómo y cuándo se escribe: el mismo documento › Changelog.

## [Unreleased]

## [1.0.0-rc.18] - 2026-12-24

### Añadido

- App › Caja: quien gestiona el efectivo ve la caja del negocio, con su saldo por moneda, y puede depositar y retirar; al tocarla se abren sus movimientos, con filtros por tipo y fechas (REQ-028).

### Cambiado

- App y panel › Caja: los movimientos de una remesa llevan de título el nombre del beneficiario, también sin conexión; en la app, al tocarlos se abre la remesa (REQ-028).
- App y panel: las listas desplegables se abren debajo de su campo y con su mismo ancho, con la opción elegida marcada; desde 8 opciones se puede buscar escribiendo, sin importar mayúsculas ni acentos. Los demás menús toman la misma forma (REQ-027).

### Corregido

- App y panel › Caja: al registrar un movimiento, el botón atrás ya no cierra el formulario mientras se envía y, si no llega la respuesta, avisa de que puede haberse registrado (REQ-028).
- App y panel en el teléfono: el teclado se cierra al tocar fuera del campo o al desplazar la página, y ya no vuelve solo al cerrar un diálogo, un calendario o un menú (REQ-027).
- App y panel: la etiqueta del primer campo de los formularios y de los filtros ya no sale cortada (REQ-027).

## [1.0.0-rc.17] - 2026-11-15

### Cambiado

- App y panel › Reportes › Remesas del mes: las remesas se agrupan por día de registro (hora de Cuba), cada día con su encabezado: la fecha («Hoy», «Ayer» en la app) y cuántas remesas, lo enviado y, en la tabla del panel, las comisiones de ese día; las anuladas se cuentan aparte. Los totales del día cuentan todas las páginas. El resto de la pantalla no cambia (REQ-026).
- App: build 20 en Android e iOS. Trae también lo de 1.0.0-rc.16, que en Android nunca se publicó (la build 18 no llegó a subirse).

## [1.0.0-rc.16] - 2026-11-13

### Añadido

- Panel › Detalle de remesa: cada entrada del historial dice quién hizo el cambio («por Ana», o «por el sistema»), y el resumen dice quién la entregó o recogió y cuándo (REQ-024).
- Panel › Caja y caja de un repartidor: todos los movimientos, por páginas de 50, con filtros de fechas y tipo; cada movimiento muestra quién lo registró y el código de su remesa (REQ-024).
- Panel › Detalle de remesa y confirmación de «Nueva remesa»: «Copiar» pone la remesa como texto en el portapapeles para pegarla en WhatsApp, sin PIN, remitente, comisión ni total; con el permiso `remittances:share` (REQ-025).
- App › Detalle de remesa y confirmación de «Nueva remesa»: «Compartir» abre el menú de compartir del teléfono con el mismo texto; funciona sin conexión; con el permiso `remittances:share` (REQ-025).
- App › Detalle de remesa: «Anular» en el menú, con el motivo obligatorio como en el panel; solo con conexión y con el permiso `remittances:void` (REQ-025).

### Cambiado

- Panel › Caja: la lista «Últimos movimientos» (los 100 más recientes) pasa a «Movimientos», completa y por páginas. Necesita el backend de REQ-024 (REQ-024).

## [1.0.0-rc.15] - 2026-11-07

### Cambiado

- Panel › Caja: el dinero que entra se pinta con el verde de la paleta de Ottos, el mismo que usa la app (antes era un verde de Material algo más claro).
- Panel y app: los campos de remitente, beneficiario y cotización de «Nueva remesa», la entrega de fondos o devolución de un repartidor y las listas de clientes y beneficiarios comparten código. Lo que se ve no cambia (REQ-022 lote 3).

## [1.0.0-rc.14] - 2026-11-07

### Añadido

- App › Android: «Actualizar» descarga la versión nueva dentro de la app, con el progreso, y abre el instalador de Android; si la conexión se corta, «Reintentar» sigue donde se quedó. La primera vez Android pide permitir que Ottos instale apps. En el aviso que se puede cerrar, «Cancelar» detiene la descarga. En iPhone, o sin enlace de descarga, todo sigue igual.
- Panel: sirve las actualizaciones de la app en `/descargas/ottos-<versión>.apk` desde el bucket indicado en `APK_BUCKET_UPSTREAM`; sin la variable, `/descargas` responde 404.

### Cambiado

- App › Android: una compilación release sin `key.properties` falla en vez de firmarse con la clave de depuración.

## [1.0.0-rc.13] - 2026-11-06

### Cambiado

- Panel › Inicio: los contadores (por estado, atrasadas, con incidencia y por revisar) llegan en una sola petición en vez de una por mosaico, así el Inicio carga antes. Los mosaicos, su orden y la lista que abren no cambian. Necesita el backend con REQ-022 lote 2 (salen juntos).

## [1.0.0-rc.12] - 2026-11-06

### Cambiado

- Panel y app: solo se incluyen los textos del sistema en español (calendario, menús de texto); el panel descarga unos 480 KB menos (−6 % comprimido) y la app pesa unos 450 KB menos.
- Panel: el Inicio, la ficha de un cliente y «Nueva remesa» desde un cliente piden a la vez los datos que no dependen unos de otros, así cargan antes.
- App › ventas: la lista pide solo las remesas abiertas y no anuladas, junto con los mosaicos «Pendiente por entregar/recoger», en una sola petición (antes eran dos). Las completadas con «Completadas» activado las filtra el servidor.

### Corregido

- App › ventas: ya no faltan remesas abiertas cuando había más de 100 remesas recientes de cualquier estado; ahora salen hasta 100 abiertas.
- Panel › Inicio: los mosaicos por estado (Pagada, Asignada…) ya no cuentan las remesas anuladas, y al tocarlos la lista tampoco las muestra.

## [1.0.0-rc.11] - 2026-11-06

### Añadido

- Panel › Inicio: mosaicos **«Pendiente por entregar»** y **«Pendiente por recoger»** con el dinero de las remesas abiertas y no anuladas, una línea por moneda con su número de remesas («Nada pendiente» si no hay). Tocar uno abre la lista de remesas filtrada por los estados pendientes y ese tipo. Si no cargan, muestran el error con «Reintentar» y el resto del Inicio sigue funcionando. Necesita el backend con REQ-021.
- App › ventas: los mismos mosaicos encima de la lista de remesas; sin conexión se ocultan como la lista.
- App › repartidor: «Mi caja» muestra **«Por entregar»** y **«Por recoger»** de sus remesas asignadas, por moneda, sumadas en el teléfono; funcionan sin conexión y una remesa completada sin enviar ya no cuenta.

### Cambiado

- App en iPhone: al abrirla, en vez de una pantalla en blanco sale el **logo de Ottos sobre el azul del icono**.

## [1.0.0-rc.10] - 2026-11-06

### Añadido

- App › ventas: la lista de remesas tiene un **buscador por beneficiario**, por nombre o por teléfono (sin importar tildes ni mayúsculas), desde 2 letras o 4 cifras. Muestra las remesas de cualquier estado, de 50 en 50 con «Ver más», y oculta los interruptores mientras se busca. Sin conexión avisa de que la búsqueda necesita conexión. Los repartidores no lo ven. Las demás búsquedas de la app (remitente y beneficiario en «Nueva remesa») ya ignoraban las tildes porque las hace el servidor.

### Cambiado

- Panel › Remesas: se puede **buscar por beneficiario**, por nombre o por teléfono (sin importar tildes ni mayúsculas), y se combina con los demás filtros; la búsqueda por código desaparece de la lista.
- App › repartidor: las completadas guardadas en el teléfono se borran a los 7 días, también al abrir la app aunque nadie inicie sesión (las abiertas y las acciones sin enviar nunca).

## [1.0.0-rc.9] - 2026-11-06

### Añadido

- App › ventas: botón **«Entregada por el negocio»** («Recogida por el negocio» en una recogida) en el detalle de una remesa abierta y no anulada, con o sin repartidor, igual que en el panel. Solo para quien tiene el permiso «Completar desde el negocio»; los repartidores no lo ven. Pide confirmación, explica qué pasa con la caja del negocio y, si la remesa tenía repartidor, que se le quita; admite una nota opcional y no pide PIN. Necesita conexión. Después, el detalle muestra «Entregada por: El negocio». Las versiones anteriores de la app siguen funcionando, sin el botón.
- Panel › Auditoría: el filtro «Sobre» tiene la opción **«Remesas antiguas»** y su acción **«Remesas antiguas importadas»**, para encontrar las importaciones de remesas antiguas; en la lista esas entradas ya salen en español.

- Panel › Configuración: **zona horaria del negocio**, una hora fija de UTC−12 a UTC+14 (hoy UTC−4). Los ajustes generales la muestran con la hora actual del negocio; quien puede cambiar la configuración la elige en «Editar», que dice qué hora sería con cada una, y antes de guardar confirma que «hoy», las remesas atrasadas y los informes de todos los meses pasan a calcularse con ella. El cambio queda en Auditoría («Zona horaria cambiada», de una zona a otra). Necesita el backend con la REQ-006; con uno anterior todo sigue con UTC−4.

### Cambiado

- Panel › Usuarios: en tu propia fila ya no aparece «Restablecer contraseña»; tu contraseña se cambia desde «Cambiar contraseña», en el menú de tu cuenta. Si no tienes todos los permisos de otro usuario, no puedes restablecer su contraseña, desactivarlo, activarlo, renombrarlo ni cambiar sus roles, y el panel lo explica con «Esta acción necesita permisos que tú no tienes.».
- App › repartidor: en **«Mis remesas»** aparece la opción **«Completadas»** (apagada al abrir, como en ventas). Encendida, después de las abiertas se ven con el título «Completadas (últimas 20)» las últimas 20 remesas que el repartidor entregó o recogió, la más reciente primero; solo se pueden consultar, sin entregar ni reportar incidencias. Funciona sin conexión con lo último que el teléfono descargó, y una que acabas de completar sin conexión sale arriba como «Sin enviar». «Más atrasadas primero» ordena solo las abiertas. Al cerrar sesión, esa copia se borra del teléfono. Necesita el backend de REQ-017; con un backend anterior la lista de completadas se queda vacía y todo lo demás funciona igual.
- Panel y app: las remesas se nombran por el beneficiario y no por el código. En las listas, las tarjetas y el detalle, el nombre va como título y el código, más pequeño, debajo; en una recogida, el nombre es el de la persona a quien se le recoge. Lo mismo en los avisos de remesa registrada, en los títulos de «Anular» y de «Entregada por el negocio» y en la nota de la caja del repartidor para lo que aún no se ha enviado. Si una remesa no tiene nombre, se muestra solo el código. La auditoría sigue mostrando el código.
- App › notificaciones: dicen primero de quién es la remesa y al final el código («Rosa Pérez · Boyeros · OT-…»). Cuando llegan muchas a la vez, nombran hasta tres y añaden «y N más». El nombre se ve también con el teléfono bloqueado.
- Reportes › «Remesas del mes»: cada remesa aparece por su beneficiario con el código debajo, en la tabla, en el PDF detallado y en el CSV, que tiene una columna nueva «Beneficiario» antes de «Código». El buscador encuentra también por nombre. Quien comparta el CSV o el PDF es responsable de ellos, porque ahora llevan nombres. Quién puede ver los reportes no cambia, y las estadísticas tampoco. Necesita el backend de REQ-019; con uno anterior, las filas se ven solo con el código.
- App: las remesas completadas se distinguen a primera vista de las abiertas: tarjeta gris con borde, texto más suave y la etiqueta «✓ Entregada» o «✓ Recogida» con una marca, no solo con el color. Se sigue viendo si es entrega o recogida. El detalle de una completada empieza por «Entregada el …» o «Recogida el …». El panel no cambia.
- Panel y app: el texto de los botones principales turquesa (por ejemplo «Entrar» o «Guardar») pasa de blanco a azul marino, para que se lea mejor (de 3.5:1 a 5.5:1 de contraste). El turquesa no cambia. Los botones de otros colores (rojo de anular, morado de recogida, magenta de por la casa) siguen con el texto blanco.
- Panel y app › Reportes y Estadísticas: ya no muestran el aviso «Esta sección todavía no está disponible». Si el servidor no responde bien, sale el mensaje de error con el botón «Reintentar», como en el resto de la aplicación. Necesita el backend 1.0.0-rc.4 o posterior.
- Panel y app: las etiquetas de estado «Pagada», «Asignada» y «Entregada» o «Recogida» se leen mejor (texto más oscuro, del mismo color, con al menos 4.5:1 de contraste). El fondo de la etiqueta no cambia. También el aviso y la etiqueta «Para revisar», la etiqueta «Sin enviar» de la app y las etiquetas de estado de «Remesas del mes» en Reportes. Las etiquetas rojas (con retraso, anulada) siguen igual.

### Corregido

- Panel y app: todas las fechas y horas se muestran en la zona horaria del negocio, tenga el ordenador o el teléfono la zona que tenga. Desde el 1 de noviembre los informes y las estadísticas usaban la regla antigua del horario de verano y daban una hora menos, y el resto de pantallas seguía la zona del dispositivo.
- App: lo que el repartidor hace sin conexión se guarda con la hora del servidor aunque el reloj del teléfono esté mal o se cambie, y el teléfono recuerda la zona del negocio y la diferencia de hora para cuando abre sin conexión.

### Seguridad

- App › entrar con huella: la contraseña guardada queda protegida por la huella del propio teléfono. En Android solo se lee con una huella fuerte (no vale el PIN); en iPhone solo con las huellas o la cara registradas ahora, no sale del teléfono y no va en las copias de seguridad. Si se añade o quita una huella, la entrada con huella deja de valer y hay que entrar una vez con la contraseña. Quien la tenía activada antes de esta versión tiene que volver a activarla. En Android 8 o anterior, o en teléfonos sin una huella fuerte, la entrada con huella ya no se puede activar.
- App › entrar con huella: el botón dice qué cuenta abre («Entrar con huella como …»). Si otra persona entra en el teléfono con su contraseña, la huella guardada de la anterior se olvida.
- App › cerrar sesión: si hay una entrada con huella guardada, se puede marcar «Olvidar la entrada con huella de …» antes de salir (por ejemplo, si otra persona va a usar el teléfono).
- App › cerrar sesión: el teléfono borra las remesas, la caja y los ajustes guardados para trabajar sin conexión. Solo se quedan las acciones sin enviar, que se envían al volver a entrar con la misma cuenta; si entra otra persona, se pierden. El aviso al cerrar sesión con acciones sin enviar lo explica así. Cuando la sesión caduca sola no se borra nada, para no perder el trabajo sin conexión.
- App: los datos de la app ya no van en las copias de seguridad de Google ni de iCloud ni pasan a un teléfono nuevo al cambiar de teléfono.
- Panel: el navegador recibe ahora reglas de seguridad que impiden que otra página muestre el panel dentro de la suya y que solo dejan cargar código del propio panel. Nada cambia al usarlo, salvo que los emojis u otros alfabetos que la fuente del panel no tiene se ven como cuadros, en vez de descargarse de Google.
- Panel y app › CSV de clientes y de remesas del mes: un valor que empieza por `=`, `+`, `-` o `@` se exporta con un apóstrofo delante (`'+5355551234`): Excel lo muestra como texto, con el apóstrofo visible, y nunca lo ejecuta como fórmula. Los importes negativos siguen siendo números. Al importar el CSV de clientes, el apóstrofo se quita y los teléfonos vuelven a quedar como `+53…`.

## [1.0.0-rc.8] - 2026-10-24

Necesita el backend 1.0.0-rc.8 (por la casa, remesas del mes a detalle y estadísticas). Con un backend anterior las
remesas del mes y las estadísticas muestran un aviso de que aún no están disponibles, por la casa no aparece y todo lo
demás funciona como antes. Se publica el panel web; la app pasa a la compilación 10 (iPhone la genera el usuario en su
Mac) y no exige actualizar: una versión antigua sigue funcionando, solo que sin estas novedades.

### Añadido

- Panel › Reportes: sección **«Remesas del mes»** debajo del resumen, con todas las remesas registradas en el mes y sin datos personales: código (abre el detalle si se tiene permiso), tipo, fecha de registro (hora de Cuba), municipio, repartidor, estado, importe, comisión, cobrado, a entregar y tasa. Buscar por código; filtros de tipo, estado, repartidor, «Solo por la casa» y «Mostrar anuladas»; orden por fecha (de la más reciente a la más antigua, o al revés); páginas de 50 y una franja con los totales de lo filtrado sin anuladas. Las anuladas salen en gris, con los importes tachados y, debajo, la fecha y el motivo tal cual se escribió. En el móvil, tarjetas y filtros plegados.
- Panel › **Estadísticas** (nueva sección del menú, con el mismo permiso que Reportes): mes actual, mes anterior, últimos 3 meses o un periodo personalizado de hasta 366 días. Tarjetas de remesas, importe medio, cobrado y ganancias; ventas por semana (número de remesas y cobrado, en dos gráficos), ventas por día de la semana, importe medio por remesa con la comparación frente al periodo anterior y su evolución semanal, remesas por municipio (los 10 primeros y «Otros») y remesas por la casa (por mes o por semana). Por fecha de registro, hora de Cuba, sin anuladas. Con menos de 10 remesas avisa de que son pocos datos y no compara.
- App › ventas: secciones **«Reportes»** y **«Estadísticas»** en la barra inferior, solo para ventas con el permiso de ver los reportes; los repartidores no las ven. Reportes muestra las remesas del mes como tarjetas, con buscador, filtros y totales; «Exportar» comparte desde el teléfono (WhatsApp, Drive, Archivos…) el resumen general o el resumen a detalle en PDF, o las remesas en CSV. Estadísticas tiene los mismos gráficos que el panel, uno debajo de otro.
- Panel y app › Nueva remesa: casilla **«Por la casa (sin comisión)»** en las entregas, solo para quien tiene el permiso «Registrar entregas por la casa». Al marcarla pide un motivo (obligatorio, hasta 500 caracteres), el resumen se recalcula con comisión 0, total igual al monto y la «Comisión no cobrada», y el botón pasa a «Registrar por la casa». La tasa y el monto mínimo son los de siempre. No se puede marcar ni desmarcar después de registrarla. Las recogidas no la tienen.
- Panel › Remesas: insignia «Por la casa» en el listado y en el detalle; el detalle muestra además la comisión no cobrada y el motivo. Nuevo filtro «Solo por la casa».
- App › remesas: insignia «Por la casa» en la lista y en el detalle, también para el repartidor.
- Panel › Reportes: el resumen mensual y su PDF muestran el bloque «Por la casa» con las comisiones no cobradas, cuántas entregas fueron y cuánto se envió (sin anuladas).
- Panel › Auditoría: la acción «Remesa por la casa (sin comisión)», con el monto, remitente, beneficiario, comisión no cobrada y motivo; también en el filtro de acciones.
- Panel › Roles: el permiso nuevo se llama «Registrar entregas por la casa (sin comisión)». Quien lo recibe tiene que salir y volver a entrar.

### Cambiado

- Panel y app › Por la casa: la insignia, la casilla de «Nueva remesa» y el filtro «Solo por la casa» usan ahora el icono de una casa en vez del corazón.
- App y panel en el móvil › Reportes: los totales de las remesas del mes se ven como mosaicos de colores (remesas, enviado, cobrado, recogido y comisiones) en vez de una franja de texto. En el ordenador, el panel no cambia.
- Panel › Reportes: el botón «Exportar PDF» pasa a ser un menú **«Exportar»** con «Resumen general (PDF)» (el de siempre), «Resumen a detalle (PDF)» (A4 horizontal: el resumen, las entregas, las recogidas y las anuladas con su motivo, cada parte desde una página nueva) y «Remesas (CSV)» (una fila por remesa, anuladas incluidas y marcadas, `;` y decimales con coma para Excel). Exportan siempre el mes entero, sin datos personales.
- Panel › Roles: el permiso de los reportes se describe ahora como «Ver los reportes del negocio (resumen mensual, remesas del mes y estadísticas)». No cambia quién lo tiene.

### Corregido

- Panel › Remesas: al registrar una remesa y volver a «Remesas», la lista no la mostraba hasta recargar la página. Ahora se actualiza sola al volver, y lo mismo tras anular, asignar, entregar o aplazar desde el detalle. También se actualizan Clientes al volver de la ficha de un cliente y Caja al volver del efectivo de un repartidor. La app del móvil ya lo hacía bien.

## [1.0.0-rc.7] - 2026-10-22

Funciona con el backend 1.0.0-rc.5; la acción «Completada desde el negocio» de Auditoría solo aparece con el backend
1.0.0-rc.6, que es el que la registra. Se publica el panel web. La app del móvil pasa a la compilación 9 (solo cambia
para ventas), pero esa compilación todavía no se ha distribuido.

### Añadido

- Panel › Auditoría: la acción «Completada desde el negocio» (con el backend que la registra), con el tipo, el importe, si se le quitó al repartidor y la nota. También está en el filtro de acciones.
- App › lista de ventas: opción **«Completadas»** junto a «Del día» y «Más atrasadas primero». Sin marcar, la lista es la de siempre. Marcada, debajo de las pendientes salen las entregadas y recogidas, de la más reciente a la más antigua, con «Completada el …» y «Entregado:» o «Recogido:»; «Ver más» trae las 50 siguientes. Se ve aunque no quede nada pendiente. El repartidor no la tiene.

### Corregido

- Panel en el móvil: los botones de cada pantalla van debajo del título (antes lo aplastaban letra a letra); Clientes, Beneficiarios, Usuarios y el efectivo de los repartidores se ven como listas en vez de tablas cortadas; Reportes muestra sus tablas como filas sin scroll lateral; en Remesas los filtros se pliegan bajo «Filtros»; en Caja cada moneda ocupa una fila y los movimientos muestran el importe bajo el título. En el ordenador no cambia nada.

## [1.0.0-rc.6] - 2026-10-14

Necesita el backend 1.0.0-rc.5 (entregar o recoger desde el negocio; las listas por páginas ya venían en la rc.4). Solo
cambia el panel web: la app del móvil no tiene cambios y no hay compilación nueva de Android ni de iPhone.

### Añadido

- Panel › detalle de remesa: botón **«Entregada por el negocio»** («Recogida por el negocio» en las recogidas) para ventas y el admin, en remesas abiertas, asignadas o no. Pide confirmación con una nota opcional y no pide PIN. El dinero sale de la caja del negocio en las entregas (aunque quede en negativo) y entra en ella en las recogidas; si tenía repartidor, se le quita. Después, el detalle dice «Entregada por el negocio» y el listado, «El negocio». Ventas lo ve tras volver a entrar en el panel.
- Panel › Clientes y Beneficiarios: las listas van por páginas de 50, como Remesas, con el total al pie («1–50 de 339») y flechas para pasar de página. Con una búsqueda, el total es el de los que coinciden y se vuelve a la primera página. Antes solo se veían los 50 más recientes o los 50 primeros que coincidían.

## [1.0.0-rc.5] - 2026-10-13

Necesita el backend 1.0.0-rc.4 (informe mensual con la moneda del negocio). Compilación 7 en Android e iPhone.

### Cambiado

- Panel › Reportes: el informe mensual y su PDF leen «Entregado» con el nombre nuevo del backend 1.0.0-rc.4 y muestran los importes en la moneda del negocio que indica el backend (USD en esta instalación). Sigue funcionando con el backend 1.0.0-rc.3.

## [1.0.0-rc.4] - 2026-10-13

Necesita el backend 1.0.0-rc.3 (remesas anuladas y remesas antiguas a mano). Compilación 6 en Android e iPhone (la rc.3
de iPhone ya usó la 5).

### Añadido

- Panel: el admin puede **anular** una remesa desde su detalle, en cualquier estado y con un motivo obligatorio. La remesa queda guardada con «Anulada por …», la fecha y el motivo, pero deja de contar en reportes, estadísticas y listas de trabajo y ya no se puede cambiar. Si movió efectivo, se devuelve solo a la caja de donde salió («Anulación de remesa»). En el listado de remesas, las anuladas llevan el chip «Anulada» y el filtro «Solo anuladas» las muestra. En Auditoría queda «Remesa anulada» con el motivo.
- App: una remesa anulada muestra por qué y no ofrece acciones; ventas no la ve en su lista de remesas.
- Panel: el admin puede **registrar una remesa antigua** a mano desde Remesas › «Registrar remesa antigua», con los datos de su ticket: entrega o recogida, remitente (o «Cliente histórico sin identificar»), beneficiario, fecha y hora, monto y comisión en USD y, si se entregó en CUP, la tasa y los CUP entregados tal cual. Queda entregada o recogida en esa fecha, sin repartidor y sin mover ninguna caja, y se abre su detalle.

## [1.0.0-rc.3] - 2026-10-13

Necesita el backend 1.0.0-rc.2 (aviso de versiones y caja del negocio sin cobros). Con el backend 1.0.0-rc.1 funciona,
pero sin avisos de versión.

### Añadido

- App: avisa cuando hay una versión nueva y, si la instalada ya no sirve, muestra «Actualiza para continuar» y no deja seguir trabajando. Antes de bloquear envía lo que tenga pendiente sin conexión.
- Panel y app: el menú de la cuenta (donde se cierra sesión) muestra al final la versión que está funcionando.
- App: ventas puede crear un remitente nuevo y un beneficiario nuevo al registrar una remesa, sin pasar por el panel.
- App: en «Caja», ventas puede tocar a un repartidor para ver su saldo y todos sus movimientos, como los ve él en «Mi caja», y desde ahí entregarle fondos o registrar una devolución.
- Panel: nueva sección «Beneficiarios» con todos los beneficiarios, también los que no tienen cliente (por ejemplo, los importados sueltos). Se buscan por nombre o teléfono, se editan y se crean sin cliente.
- App: al crear un remitente o un beneficiario, «Elegir de contactos» abre los contactos del teléfono para buscar a la persona y rellena su nombre y su teléfono. La app no pide permiso para leer la agenda: solo recibe el contacto que eliges.

### Cambiado

- Panel › Caja: la caja del negocio explica qué cuenta. Es el efectivo disponible en Cuba para las entregas: sube con depósitos y devoluciones de repartidores, y baja con fondos y retiros. Registrar una remesa ya no suma a la caja, porque se cobra fuera; lo cobrado está en Reportes. Necesita el backend con este cambio.
- App: el aviso de versión nueva y la pantalla «Actualiza para continuar» tienen un botón «Actualizar» (antes «Descargar», o un texto para pedir el enlace). Abre la versión nueva en Play Store o, en iPhone, en TestFlight.

### Corregido

- Panel: en Auditoría la fecha ya no se parte en varias líneas.
- Panel: al editar un cliente o un beneficiario, la pantalla muestra el cambio en cuanto guardas (antes, si solo cambiaba la dirección o el número de casa, había que recargar).
- App: la ventana para crear un remitente se llama «Nuevo remitente» (decía «Nuevo cliente»).
- App: el inicio de sesión dice «Repartos y ventas» en vez de «App de repartidores», porque la usan también ventas.

## [1.0.0-rc.2] - 2026-10-11

Necesita el backend 1.0.0-rc.1.

### Añadido

- Panel: se publica en su propio dominio (panel-staging y, en producción, panel.remesadeotto.com) y habla con el backend a través de ese mismo dominio.
- App de iPhone: se compila en la nube y se reparte por TestFlight.

### Cambiado

- App: se llama «Ottos» y su identificador pasa a ser com.remesadeotto.ottos en Android e iOS. **Incompatible:** quien tenga instalada una versión anterior de prueba debe desinstalarla e instalar esta; el teléfono la trata como otra app.
- App: apunta al backend de producción (api.remesadeotto.com).
- Panel: el texto usa siempre su propia fuente Roboto y no descarga nada de Google al abrirse (puede estar bloqueado desde Cuba).

### Corregido

- App: la versión publicada se quedaba en la pantalla de inicio; ahora abre aunque las notificaciones no puedan arrancar.
- App de iPhone: pide permiso para las notificaciones y explica para qué usa Face ID.

## [1.0.0-rc.1] - 2026-10-11

Primera versión candidata a producción. Necesita el backend 1.0.0-rc.1.

### Añadido

- Panel y app › Acceso: inicio de sesión con bloqueo tras varios intentos fallidos, «Recordar mi usuario», cambio de la propia contraseña y cierre de sesión en todos los dispositivos al cambiarla.
- App › Acceso: entrar con huella después de aceptarlo una vez; si la contraseña cambia, la pide de nuevo.
- Panel › Inicio: remesas abiertas por estado, atrasadas, con incidencia y para revisar.
- Panel › Remesas: listado con filtros y búsqueda, detalle con historial y movimientos de caja, registrar entregas y recogidas con su cotización, asignar y reasignar repartidor, entregar, aplazar, marcar incidencia y resolver revisiones con una nota.
- Panel y app › Recogidas: tasa y comisión propias de cada recogida; el repartidor solo recoge el monto y la tasa es informativa.
- App de día › Repartidor: sus remesas del día o las más atrasadas primero, llamar y escribir por WhatsApp al beneficiario, entregar con PIN, deslizar para marcar incidencia, aplazar y su caja con todos los movimientos.
- App de día › Ventas: todas las remesas abiertas, nueva remesa con repartidor, asignar desde el detalle y entregar o recibir efectivo de cada repartidor.
- App › Sin conexión: entregas, recogidas, incidencias y cambios de moneda se guardan en el teléfono, el saldo se mueve al momento y todo se envía solo al volver la red.
- App › Cambio de moneda: el repartidor registra USD ↔ CUP con la tasa del momento; una tasa lejos de la configurada queda para revisar en el panel.
- App › Notificaciones: remesa nueva para el repartidor y remesa entregada o recogida completada para ventas, mientras la app está abierta.
- Panel › Caja: caja del negocio, efectivo de cada repartidor, fondos, devoluciones, cambios de moneda en su nombre y cambios con tasa inusual para revisar.
- Panel › Clientes: fichas de clientes y beneficiarios, búsqueda, exportar e importar CSV con vista previa, e importar beneficiarios sin remitente; la primera remesa los vincula.
- Panel › Configuración: tasas y comisiones de entregas y recogidas, monto mínimo, días de entrega, tolerancia del cambio de moneda y calculadora.
- Panel › Reportes: resumen mensual de ventas (cobrado, entregado, diferencia, recogidas y ganancias) y su PDF en una página A4.
- Panel › Usuarios, Roles y Auditoría: alta, edición, desactivación y contraseña de usuarios, roles con permisos y registro de quién cambió qué.

[Unreleased]: https://github.com/jjhurtado/ottos-frontend/compare/1.0.0-rc.2...develop
[1.0.0-rc.2]: https://github.com/jjhurtado/ottos-frontend/compare/1.0.0-rc.1...1.0.0-rc.2
[1.0.0-rc.1]: https://github.com/jjhurtado/ottos-frontend/releases/tag/1.0.0-rc.1
