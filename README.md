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
- `/detalle-rescatado`: abre `PantallaControlSalud`, el módulo de Sergio.
  Recibe el `Rescatado` seleccionado por los argumentos de la ruta y consulta
  su identificador en el provider para mostrar siempre el expediente actualizado.

Las pantallas deben usar el mismo `AlbergueProvider` creado en `main.dart` para
guardar sus cambios. El inicio ya está suscrito a ese estado compartido.

## Pantalla 3 — Sergio Aguilera

`lib/vistas/pantalla_control_salud.dart` implementa el control de alimentación,
salud y cierre de caso:

- Expediente completo con foto grande Base64 (`Image.memory`), edad, peso,
  estado nutricional, observaciones y coordenadas del punto de hallazgo.
- Banner **Dieta especial cada 6 horas** si pesa menos de 2 kg o está Desnutrido.
- Edición conjunta de peso y estado nutricional. Acepta coma decimal y rechaza
  pesos vacíos, no finitos, iguales a cero o negativos.
- **Aprobar Hogar Temporal** solo se habilita con peso de al menos 2 kg y estado
  Saludable. Una recaída revoca la aprobación al guardar el seguimiento.
- Registro de la ración del turno con fecha y hora. El botón queda deshabilitado
  con el texto **Ración entregada** y muestra la última entrega.
- Baja con confirmación explícita; al eliminar vuelve al inicio actualizado.
- Mensajes de éxito/error y bloqueo de botones durante el guardado. Los datos
  se mantienen intactos cuando falla la persistencia, permitiendo reintentar.

### Turnos y persistencia

El reparto no define horarios: este módulo usa cuatro turnos locales de seis
horas, **00:00–06:00, 06:00–12:00, 12:00–18:00 y 18:00–24:00**. El horario se
muestra en pantalla. `Rescatado.recibioRacionEnTurno` compara la fecha completa
con el inicio y fin del turno; por eso no se confunde con el mismo turno de ayer.
Al cambiar el turno o regresar a la aplicación, el detalle actualiza el botón.

`AlbergueProvider.registrarRacionDiaria(id)` obtiene la hora del reloj de la
aplicación y valida otra vez la regla antes de guardar: ocultar o desactivar el
botón no es la única protección. Las escrituras se procesan en orden y se
publican después de persistir, evitando duplicados por pulsaciones simultáneas.
Los campos existentes `racionEntregadaTurno` y `horaUltimaRacion` conservan la
compatibilidad con los expedientes almacenados. La última hora debe ser una
fecha ISO completa; una hora aislada o dañada no permite acreditar el turno.

### Cómo defender el módulo

1. Abrir un rescatado de 1.5 kg: mostrar el banner y la aprobación bloqueada.
2. Registrar la ración: enseñar la hora guardada y el botón deshabilitado.
3. Volver a abrir la aplicación: la misma ración sigue bloqueada en ese turno.
4. Actualizar a 2.5 kg y Saludable: desaparece el banner y se habilita el hogar.
5. Aprobar el hogar: el caso queda cerrado y la alimentación del albergue se
   deshabilita. La aprobación también persiste al reiniciar.
6. Abrir la baja, cancelar para demostrar la confirmación y luego eliminar.

La interfaz escucha `context.watch<AlbergueProvider>()`. La lógica de dieta y
turnos pertenece al modelo; las validaciones y el guardado, al provider; la
serialización permanente sigue en `RepositorioAlbergue`.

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

Las pruebas de Sergio añaden el límite de 2 kg, cambio de turno y fecha,
reinicio, doble pulsación, edición clínica, aprobación, baja con confirmación,
fallos de almacenamiento y detalle adaptable a celular y navegador.
