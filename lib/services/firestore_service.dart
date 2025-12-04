// services/firestore_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/boleta.dart';
import 'descuento_service.dart';

class FirestoreService {
  final CollectionReference _boletasCollection =
  FirebaseFirestore.instance.collection('boletas');
  final DescuentoService _descuentoService = DescuentoService();

  // Agregar nueva boleta con posible descuento
  Future<Map<String, dynamic>> addBoleta(Boleta boleta) async {
    try {
      // Si hay código de descuento, intentar canjearlo
      if (boleta.codigoDescuento.isNotEmpty && boleta.codigoDescuento != '12345678') {
        print('🎫 [FirestoreService] Intentando canjear código: ${boleta.codigoDescuento}');

        final resultadoCanje = await _descuentoService.canjearCodigoDescuento(
          codigoDescuento: boleta.codigoDescuento,
          codigoBoleta: boleta.codigoBoleta,
          montoBoleta: boleta.montoTotal,
        );

        if (resultadoCanje['exito']) {
          // Actualizar boleta con información del canje exitoso
          boleta.descuentoAplicado = true;
          boleta.idTransferenciaDescuento = resultadoCanje['transferenciaId'];
          boleta.descuento = resultadoCanje['montoDescuento'];
          print('✅ [FirestoreService] Descuento aplicado exitosamente');
        } else {
          // Si el canje falla, no aplicar descuento
          boleta.descuento = 0;
          boleta.descuentoAplicado = false;
          print('❌ [FirestoreService] Descuento no aplicado: ${resultadoCanje['mensaje']}');

          return {
            'exito': false,
            'mensaje': resultadoCanje['mensaje'],
            'boleta': boleta,
          };
        }
      }

      // Guardar boleta en Firestore
      await _boletasCollection.add(boleta.toMap());

      return {
        'exito': true,
        'mensaje': boleta.descuentoAplicado
            ? 'Boleta guardada con descuento aplicado'
            : 'Boleta guardada exitosamente',
        'boleta': boleta,
      };

    } catch (e) {
      throw Exception('Error al agregar boleta: $e');
    }
  }

  // Verificar código de descuento (sin canjear)
  Future<Map<String, dynamic>> verificarCodigoDescuento({
    required String codigoDescuento,
    required double montoTotal,
  }) async {
    try {
      if (codigoDescuento.isEmpty) {
        return {
          'valido': false,
          'montoFinal': montoTotal,
          'descuento': 0,
          'mensaje': 'Ingrese un código de descuento'
        };
      }

      // Código especial de prueba (12345678)
      if (codigoDescuento == '12345678') {
        final descuento = 0.50;
        final montoFinal = montoTotal - descuento;
        return {
          'valido': true,
          'montoFinal': montoFinal,
          'descuento': descuento,
          'mensaje': 'Código de prueba - Descuento: \$$descuento'
        };
      }

      final verificacion = await _descuentoService.verificarCodigoDescuento(codigoDescuento);

      if (!verificacion['valido']) {
        return {
          'valido': false,
          'montoFinal': montoTotal,
          'descuento': 0,
          'mensaje': verificacion['mensaje']
        };
      }

      final montoDescuento = verificacion['montoDescuento'];
      final montoFinal = montoTotal - montoDescuento;

      return {
        'valido': true,
        'montoFinal': montoFinal,
        'descuento': montoDescuento,
        'mensaje': verificacion['mensaje']
      };
    } catch (e) {
      return {
        'valido': false,
        'montoFinal': montoTotal,
        'descuento': 0,
        'mensaje': 'Error verificando código: $e'
      };
    }
  }

  // Obtener todas las boletas
  Stream<List<Boleta>> getBoletas() {
    return _boletasCollection
        .orderBy('fechaCreacion', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Boleta.fromFirestore(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      }).toList();
    });
  }

  // Eliminar boleta
  Future<void> deleteBoleta(String id) async {
    try {
      await _boletasCollection.doc(id).delete();
    } catch (e) {
      throw Exception('Error al eliminar boleta: $e');
    }
  }
}