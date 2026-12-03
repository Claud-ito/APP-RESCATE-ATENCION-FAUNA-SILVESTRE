# HuellaAlerta

Proyecto de Programación Móvil II para Android y Chrome.

## Ejecutar

```sh
flutter pub get
flutter run -d chrome
```

Para Android, conectar el celular o iniciar un emulador, consultar su identificador
con `flutter devices` y ejecutar `flutter run -d IDENTIFICADOR`.

## Pantalla 1 — Sebastian Eguez

`lib/vistas/pantalla_poblacion.dart` contiene el inicio y las tarjetas:

- Resumen de rescatados, dieta especial y candidatos a hogar temporal.
- Búsqueda por alias/especie y filtro por estado nutricional. Se pueden combinar.
- Foto Base64, peso, coordenadas y estado de cada rescatado.
- Mensajes cuando el albergue está vacío o no hay coincidencias.
- Diseño con desplazamiento para celular y ancho limitado en navegador.

El resumen siempre muestra los totales del albergue, aunque haya filtros activos.
Las fotos se muestran con `Image.memory(base64Decode(...))`; si una foto está
dañada, se muestra un ícono y los datos siguen disponibles.

### Cómo explicar el código

1. `busqueda` y `estadoSeleccionado` son los dos valores que maneja la pantalla.
   `setState` actualiza la vista cuando el usuario cambia alguno.
2. `where` selecciona los rescatados que cumplen ambos filtros.
3. `ListView.builder` construye el encabezado y las tarjetas a medida que se ven.
4. `context.watch<AlbergueProvider>()` escucha los cambios. Si se registra, modifica
   o elimina un rescatado, la pantalla se actualiza sin volver a cargar los datos.
5. `Navigator.pushNamed` abre otra pantalla. Para el detalle, `arguments` lleva el
   `Rescatado` seleccionado. La flecha de regreso vuelve al inicio.

### Conectar las pantallas del equipo

El formulario de Josué ya está conectado desde el inicio. Su constructor recibe
las funciones `capturarFoto` y `capturarUbicacion`; falta que el módulo de Josep
las proporcione en la ruta de registro para habilitar la captura de evidencia.

Las rutas se configuran en `lib/main.dart`:

- `/nuevo-rescate`: abre `ReporteNuevoRescate`, el formulario de Josué.
- `/detalle-rescatado`: abre `PantallaDetallePendiente` hasta integrar el detalle
  de Sergio. El rescatado se obtiene con
  `ModalRoute.of(context)!.settings.arguments as Rescatado`, o se pasa al
  constructor desde la configuración de rutas.

Las pantallas deben usar el mismo `AlbergueProvider` creado en `main.dart` para
guardar sus cambios. El inicio ya está suscrito a ese estado compartido.

## Verificar

```sh
flutter analyze
flutter test
flutter build web
```

Las pruebas cubren resumen, fotos válidas y dañadas, filtros combinados,
navegación, paso de parámetros, actualizaciones del estado y distintos tamaños
de pantalla. La prueba integral de cámara, GPS y permisos depende de integrar los
módulos del equipo y probarlos en Android y Chrome.
