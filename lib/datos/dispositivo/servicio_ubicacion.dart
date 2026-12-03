import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';

import 'error_dispositivo.dart';

/// Captura del Punto de Hallazgo mediante el GPS del dispositivo.
///
/// Funciona en Android (GPS) y en Chrome (API de geolocalización del
/// navegador, que exige https o localhost).
class ServicioUbicacion {
  const ServicioUbicacion._();

  /// Devuelve latitud y longitud reales del rescate.
  ///
  /// Lanza [ErrorDispositivo] con un mensaje claro si el GPS está apagado,
  /// si se rechazó el permiso o si no se obtuvo la posición a tiempo.
  static Future<({double latitud, double longitud})?>
      capturarPuntoDeHallazgo() async {
    // 1. ¿Está encendido el GPS del dispositivo?
    final gpsActivo = await Geolocator.isLocationServiceEnabled();
    if (!gpsActivo) {
      throw ErrorDispositivo(
        'El GPS está apagado. Actívalo para registrar el Punto de Hallazgo.',
        abrirAjustes: kIsWeb ? null : Geolocator.openLocationSettings,
      );
    }

    // 2. Verificar y, si hace falta, solicitar el permiso en tiempo de ejecución.
    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }
    if (permiso == LocationPermission.denied) {
      throw const ErrorDispositivo(
        'Necesitamos el permiso de ubicación para guardar dónde se encontró '
        'al rescatado. Puedes volver a intentarlo cuando quieras.',
      );
    }
    if (permiso == LocationPermission.deniedForever) {
      throw ErrorDispositivo(
        kIsWeb
            ? 'El navegador bloqueó la ubicación. Permítela desde el ícono '
                'del candado junto a la dirección y vuelve a intentarlo.'
            : 'El permiso de ubicación está bloqueado. Actívalo en los '
                'ajustes de la app y vuelve a intentarlo.',
        abrirAjustes: kIsWeb ? null : Geolocator.openAppSettings,
      );
    }

    // 3. Obtener la posición real (operación asíncrona con tiempo límite).
    try {
      final posicion = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return (latitud: posicion.latitude, longitud: posicion.longitude);
    } on TimeoutException {
      throw const ErrorDispositivo(
        'No se pudo obtener la ubicación a tiempo. Sal a un lugar abierto '
        'e inténtalo de nuevo.',
      );
    } on PermissionDeniedException {
      throw const ErrorDispositivo(
        'Se rechazó el permiso de ubicación. Inténtalo de nuevo y acéptalo '
        'para continuar.',
      );
    } on LocationServiceDisabledException {
      throw ErrorDispositivo(
        'El GPS está apagado. Actívalo para registrar el Punto de Hallazgo.',
        abrirAjustes: kIsWeb ? null : Geolocator.openLocationSettings,
      );
    }
  }
}
