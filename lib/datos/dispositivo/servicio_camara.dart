import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show PlatformException;
import 'package:geolocator/geolocator.dart' show Geolocator;
import 'package:image_picker/image_picker.dart';

import 'error_dispositivo.dart';

/// Captura de la fotografía del rescatado.
///
/// En Android abre la cámara (y solicita el permiso en tiempo de ejecución).
/// En Chrome usa el selector del navegador; si la cámara no está disponible,
/// se usa la galería como respaldo.
///
/// La foto se reduce (calidad 50 y ancho máximo 800 px) para que, convertida
/// a Base64, pese poco y quepa en el almacenamiento local de Chrome (~5 MB).
class ServicioCamara {
  const ServicioCamara._();

  static final ImagePicker _selector = ImagePicker();

  /// Devuelve los bytes de la foto, o `null` si el usuario cancela.
  /// El formulario los convierte con `base64Encode` antes de guardarlos.
  static Future<Uint8List?> capturarFotoRescatado() async {
    try {
      return await _seleccionar(ImageSource.camera);
    } catch (error) {
      if (error is PlatformException && _permisoDenegado(error)) {
        throw ErrorDispositivo(
          'Necesitamos el permiso de la cámara para fotografiar al '
          'rescatado. Acéptalo para continuar o actívalo en los ajustes de '
          'la app.',
          // Abre los ajustes de la app (no existe en Chrome).
          abrirAjustes: kIsWeb ? null : Geolocator.openAppSettings,
        );
      }
      // Respaldo: cámara no disponible (Chrome de escritorio, emulador...).
      return _seleccionarConRespaldo();
    }
  }

  static Future<Uint8List?> _seleccionarConRespaldo() async {
    try {
      return await _seleccionar(ImageSource.gallery);
    } catch (_) {
      throw const ErrorDispositivo(
        'No se pudo abrir la cámara ni la galería. Inténtalo de nuevo.',
      );
    }
  }

  static Future<Uint8List?> _seleccionar(ImageSource origen) async {
    final foto = await _selector.pickImage(
      source: origen,
      imageQuality: 50,
      maxWidth: 800,
    );
    if (foto == null) return null; // El usuario canceló.
    final bytes = await foto.readAsBytes();
    return bytes.isEmpty ? null : bytes;
  }

  static bool _permisoDenegado(PlatformException error) =>
      error.code.contains('access_denied') ||
      error.code.contains('access_restricted');
}
