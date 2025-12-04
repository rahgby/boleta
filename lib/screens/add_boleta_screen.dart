// screens/add_boleta_screen.dart
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/boleta.dart';
import '../services/firestore_service.dart';

class AddBoletaScreen extends StatefulWidget {
  const AddBoletaScreen({super.key});

  @override
  State<AddBoletaScreen> createState() => _AddBoletaScreenState();
}

class _AddBoletaScreenState extends State<AddBoletaScreen> {
  final _formKey = GlobalKey<FormState>();
  final FirestoreService _firestoreService = FirestoreService();

  final TextEditingController _montoTotalController = TextEditingController();
  final TextEditingController _codigoDescuentoController = TextEditingController();

  String _codigoBoleta = '';
  double _descuento = 0.0;
  double _montoFinal = 0.0;
  bool _isLoading = false;
  bool _verificandoCodigo = false;
  String _mensajeCodigo = '';
  bool _codigoValido = false;

  @override
  void initState() {
    super.initState();
    _generarCodigoBoleta();
  }

  void _generarCodigoBoleta() {
    setState(() {
      _codigoBoleta = const Uuid().v4().substring(0, 8).toUpperCase();
    });
  }

  Future<void> _verificarCodigoDescuento() async {
    final codigo = _codigoDescuentoController.text.trim();
    final montoTotal = double.tryParse(_montoTotalController.text) ?? 0;

    if (codigo.isEmpty) {
      setState(() {
        _descuento = 0.0;
        _montoFinal = montoTotal;
        _mensajeCodigo = '';
        _codigoValido = false;
      });
      return;
    }

    setState(() {
      _verificandoCodigo = true;
      _mensajeCodigo = 'Verificando código...';
      _codigoValido = false;
    });

    try {
      final resultado = await _firestoreService.verificarCodigoDescuento(
        codigoDescuento: codigo,
        montoTotal: montoTotal,
      );

      setState(() {
        _verificandoCodigo = false;
        _mensajeCodigo = resultado['mensaje'];
        _codigoValido = resultado['valido'];

        if (resultado['valido']) {
          _descuento = resultado['descuento'];
          _montoFinal = resultado['montoFinal'];
        } else {
          _descuento = 0.0;
          _montoFinal = montoTotal;
        }
      });
    } catch (e) {
      setState(() {
        _verificandoCodigo = false;
        _mensajeCodigo = 'Error verificando código';
        _descuento = 0.0;
        _montoFinal = montoTotal;
        _codigoValido = false;
      });
    }
  }

  void _calcularMontoFinal() {
    final montoTotal = double.tryParse(_montoTotalController.text) ?? 0;
    setState(() {
      _montoFinal = montoTotal - _descuento;
    });
  }

  Future<void> _guardarBoleta() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final montoTotal = double.parse(_montoTotalController.text);

      final boleta = Boleta(
        codigoBoleta: _codigoBoleta,
        montoTotal: montoTotal,
        codigoDescuento: _codigoDescuentoController.text.trim(),
        descuento: _descuento,
        fechaCreacion: DateTime.now(),
      );

      final resultado = await _firestoreService.addBoleta(boleta);

      if (mounted) {
        if (resultado['exito']) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(resultado['mensaje']),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(resultado['mensaje']),
              backgroundColor: Colors.orange,
            ),
          );
          // Actualizar la UI para reflejar que el descuento no se aplicó
          setState(() {
            _descuento = 0.0;
            _montoFinal = montoTotal;
            _mensajeCodigo = resultado['mensaje'];
            _codigoValido = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al guardar boleta: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crear Nueva Boleta'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Código de boleta (auto-generado)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      const Icon(Icons.receipt, color: Colors.blue),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Código de Boleta',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            Text(
                              _codigoBoleta,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh),
                        onPressed: _generarCodigoBoleta,
                        tooltip: 'Generar nuevo código',
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Campo monto total
              TextFormField(
                controller: _montoTotalController,
                decoration: const InputDecoration(
                  labelText: 'Monto Total',
                  prefixIcon: Icon(Icons.attach_money),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  _calcularMontoFinal();
                  if (_codigoDescuentoController.text.isNotEmpty) {
                    _verificarCodigoDescuento();
                  }
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor ingrese el monto total';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Por favor ingrese un monto válido';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // Campo código de descuento
              TextFormField(
                controller: _codigoDescuentoController,
                decoration: InputDecoration(
                  labelText: 'Código de Descuento',
                  prefixIcon: const Icon(Icons.discount),
                  border: const OutlineInputBorder(),
                  hintText: 'Ingrese código de descuento Yapita',
                  suffixIcon: _verificandoCodigo
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : null,
                ),
                onChanged: (value) => _verificarCodigoDescuento(),
              ),

              // Mensaje de verificación del código
              if (_mensajeCodigo.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _codigoValido ? Colors.green[50] : Colors.orange[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _codigoValido ? Colors.green : Colors.orange,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _codigoValido ? Icons.check_circle : Icons.info,
                        color: _codigoValido ? Colors.green : Colors.orange,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _mensajeCodigo,
                          style: TextStyle(
                            color: _codigoValido ? Colors.green : Colors.orange,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Resumen de la boleta
              Card(
                color: Colors.blue[50],
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      const Text(
                        'Resumen de la Boleta',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Monto Total:'),
                          Text(
                            '\$${double.tryParse(_montoTotalController.text)?.toStringAsFixed(2) ?? '0.00'}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Descuento:'),
                          Text(
                            '-\$${_descuento.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _descuento > 0 ? Colors.green : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Monto Final:',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '\$${_montoFinal.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // Botón guardar
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _guardarBoleta,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                      : const Text(
                    'Guardar Boleta',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _montoTotalController.dispose();
    _codigoDescuentoController.dispose();
    super.dispose();
  }
}