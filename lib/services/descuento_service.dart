// services/descuento_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class DescuentoService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Verificar si un código de descuento es válido
  Future<Map<String, dynamic>> verificarCodigoDescuento(String codigoDescuento) async {
    try {
      print('🔍 [DescuentoService] Verificando código: $codigoDescuento');

      final query = await _firestore
          .collection('transferencias')
          .where('codigoDescuento', isEqualTo: codigoDescuento)
          .where('disponible', isEqualTo: true)
          .where('expirado', isEqualTo: false)
          .where('tipo', isEqualTo: 'menos')
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        print('❌ [DescuentoService] Código no encontrado o no disponible');
        return {
          'valido': false,
          'mensaje': 'Código no válido o ya utilizado'
        };
      }

      final transferenciaDoc = query.docs.first;
      final data = transferenciaDoc.data() as Map<String, dynamic>;

      // Verificar expiración (3 minutos)
      final fechaExpiracion = data['fechaExpiracion'] as Timestamp;
      final ahora = DateTime.now();
      if (ahora.isAfter(fechaExpiracion.toDate())) {
        // Marcar como expirado
        await transferenciaDoc.reference.update({
          'disponible': false,
          'expirado': true,
        });
        print('❌ [DescuentoService] Código expirado');
        return {
          'valido': false,
          'mensaje': 'El código de descuento ha expirado'
        };
      }

      final montoDescuento = data['montoTransferencia'].toDouble();
      print('✅ [DescuentoService] Código válido - Descuento: \$$montoDescuento');

      return {
        'valido': true,
        'montoDescuento': montoDescuento,
        'transferenciaId': transferenciaDoc.id,
        'mensaje': 'Código válido - Descuento: \$$montoDescuento',
        'transferenciaData': data,
      };
    } catch (e) {
      print('❌ [DescuentoService] Error verificando código: $e');
      return {
        'valido': false,
        'mensaje': 'Error verificando código: $e'
      };
    }
  }

  // Canjear código de descuento
  Future<Map<String, dynamic>> canjearCodigoDescuento({
    required String codigoDescuento,
    required String codigoBoleta,
    required double montoBoleta,
  }) async {
    try {
      print('🎫 [DescuentoService] Canjeando código: $codigoDescuento');

      // Primero verificar que el código es válido
      final verificacion = await verificarCodigoDescuento(codigoDescuento);

      if (!verificacion['valido']) {
        return verificacion;
      }

      final transferenciaId = verificacion['transferenciaId'];
      final montoDescuento = verificacion['montoDescuento'];

      // Marcar el código como CANJEADO (no disponible)
      await _firestore.collection('transferencias').doc(transferenciaId).update({
        'disponible': false,
        'canjeado': true,
        'fechaCanje': FieldValue.serverTimestamp(),
        'boletaAsociada': codigoBoleta,
        'montoBoletaAsociada': montoBoleta,
      });

      print('✅ [DescuentoService] Código canjeado exitosamente');

      return {
        'exito': true,
        'montoDescuento': montoDescuento,
        'transferenciaId': transferenciaId,
        'mensaje': 'Descuento aplicado: -\$$montoDescuento',
      };
    } catch (e) {
      print('❌ [DescuentoService] Error canjeando código: $e');
      return {
        'exito': false,
        'mensaje': 'Error al canjear el código: $e'
      };
    }
  }
}