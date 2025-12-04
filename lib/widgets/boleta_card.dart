// widgets/boleta_card.dart
import 'package:flutter/material.dart';
import '../models/boleta.dart';

class BoletaCard extends StatelessWidget {
  final Boleta boleta;
  final VoidCallback onDelete;

  const BoletaCard({
    super.key,
    required this.boleta,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header con código y fecha
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Boleta: ${boleta.codigoBoleta}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: onDelete,
                  iconSize: 20,
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Información de la boleta
            Row(
              children: [
                const Icon(Icons.attach_money, size: 16, color: Colors.green),
                const SizedBox(width: 5),
                const Text('Monto:'),
                const Spacer(),
                Text(
                  '\$${boleta.montoTotal.toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),

            const SizedBox(height: 5),

            // Mostrar información del descuento si existe
            if (boleta.codigoDescuento.isNotEmpty) ...[
              Row(
                children: [
                  const Icon(Icons.discount, size: 16, color: Colors.orange),
                  const SizedBox(width: 5),
                  const Text('Código Desc.:'),
                  const Spacer(),
                  Text(
                    boleta.codigoDescuento,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: boleta.descuentoAplicado ? Colors.green : Colors.red,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  const Icon(Icons.percent, size: 16, color: Colors.red),
                  const SizedBox(width: 5),
                  const Text('Descuento:'),
                  const Spacer(),
                  Text(
                    '-\$${boleta.descuento.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: boleta.descuento > 0 ? Colors.green : Colors.grey,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Icon(
                    boleta.descuentoAplicado ? Icons.check_circle : Icons.cancel,
                    size: 16,
                    color: boleta.descuentoAplicado ? Colors.green : Colors.red,
                  ),
                ],
              ),
              const SizedBox(height: 5),
            ],

            const Divider(),

            // Total final
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'TOTAL:',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '\$${boleta.montoFinal.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 5),

            // Fecha
            Text(
              'Creado: ${_formatDate(boleta.fechaCreacion)}',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),

            // Estado del descuento
            if (boleta.codigoDescuento.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                'Descuento: ${boleta.descuentoAplicado ? "APLICADO" : "NO APLICADO"}',
                style: TextStyle(
                  fontSize: 12,
                  color: boleta.descuentoAplicado ? Colors.green : Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}