// models/boleta.dart
class Boleta {
  String? id;
  String codigoBoleta;
  double montoTotal;
  String codigoDescuento;
  double descuento;
  DateTime fechaCreacion;
  bool descuentoAplicado; // Nuevo campo
  String? idTransferenciaDescuento; // Nuevo campo

  Boleta({
    this.id,
    required this.codigoBoleta,
    required this.montoTotal,
    required this.codigoDescuento,
    required this.descuento,
    required this.fechaCreacion,
    this.descuentoAplicado = false,
    this.idTransferenciaDescuento,
  });

  // Convertir a Map para Firestore
  Map<String, dynamic> toMap() {
    return {
      'codigoBoleta': codigoBoleta,
      'montoTotal': montoTotal,
      'codigoDescuento': codigoDescuento,
      'descuento': descuento,
      'fechaCreacion': fechaCreacion.millisecondsSinceEpoch,
      'descuentoAplicado': descuentoAplicado,
      'idTransferenciaDescuento': idTransferenciaDescuento,
    };
  }

  // Crear Boleta desde Firestore
  factory Boleta.fromFirestore(Map<String, dynamic> data, String id) {
    return Boleta(
      id: id,
      codigoBoleta: data['codigoBoleta'] ?? '',
      montoTotal: (data['montoTotal'] ?? 0).toDouble(),
      codigoDescuento: data['codigoDescuento'] ?? '',
      descuento: (data['descuento'] ?? 0).toDouble(),
      fechaCreacion: DateTime.fromMillisecondsSinceEpoch(data['fechaCreacion'] ?? 0),
      descuentoAplicado: data['descuentoAplicado'] ?? false,
      idTransferenciaDescuento: data['idTransferenciaDescuento'],
    );
  }

  // Calcular monto final con descuento
  double get montoFinal {
    return montoTotal - descuento;
  }
}