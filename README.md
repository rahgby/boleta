import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

void main() async {
WidgetsFlutterBinding.ensureInitialized();
runApp(MyApp());
}

class MyApp extends StatelessWidget {
@override
Widget build(BuildContext context) {
return MaterialApp(
title: 'Generador de Boletas',
theme: ThemeData(
primarySwatch: Colors.blue,
),
home: BillGenerator(),
);
}
}

class BillGenerator extends StatefulWidget {
@override
_BillGeneratorState createState() => _BillGeneratorState();
}

class _BillGeneratorState extends State<BillGenerator> {
final TextEditingController _totalController = TextEditingController();
final TextEditingController _discountCodeController = TextEditingController();
final FirebaseFirestore _firestore = FirebaseFirestore.instance;
double _discountAmount = 0.0;

void _generateBill() async {
double total = double.tryParse(_totalController.text) ?? 0.0;
String discountCode = _discountCodeController.text;

    // Generar código de boleta único
    String billCode = DateTime.now().millisecondsSinceEpoch.toString();
    
    // Guardar en Firebase
    await _firestore.collection('boletas').add({
      'id': '',
      'total': total,
      'estado': 1,
      'codigo_boleta': billCode,
      'codigo_pago': discountCode,
      'descuento': _discountAmount,
      'fechacreado': Timestamp.now(),
    }).then((docRef) {
      // Actualizar el ID con el document ID generado por Firebase
      docRef.update({'id': docRef.id});
    });

    // Generar PDF
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Column(
            children: [
              pw.Text('BOLETA ELECTRÓNICA', style: pw.TextStyle(fontSize: 24)),
              pw.SizedBox(height: 20),
              pw.Text('Código: $billCode'),
              pw.Text('Fecha: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}'),
              pw.Divider(),
              pw.Text('Total: \$${total.toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 18)),
              if (_discountAmount > 0) ...[
                pw.Text('Descuento: -\$${_discountAmount.toStringAsFixed(2)}'),
                pw.Text('Total Final: \$${(total - _discountAmount).toStringAsFixed(2)}', 
                  style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
              ],
            ],
          );
        },
      ),
    );

    // Imprimir/compartir PDF
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );

    // Limpiar campos
    _totalController.clear();
    _discountCodeController.clear();
    setState(() {
      _discountAmount = 0.0;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Boleta generada exitosamente')),
    );
}

void _calculateDiscount() async {
if (_discountCodeController.text.isNotEmpty) {
// Simular búsqueda de descuento en Firebase
var snapshot = await _firestore
.collection('descuentos')
.where('codigo', isEqualTo: _discountCodeController.text)
.get();

      if (snapshot.docs.isNotEmpty) {
        setState(() {
          _discountAmount = snapshot.docs.first['monto'].toDouble();
        });
      } else {
        setState(() {
          _discountAmount = 0.0;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Código de descuento no válido')),
        );
      }
    }
}

@override
Widget build(BuildContext context) {
return Scaffold(
appBar: AppBar(
title: Text('Generador de Boletas'),
),
body: Padding(
padding: const EdgeInsets.all(16.0),
child: Column(
children: [
TextField(
controller: _totalController,
keyboardType: TextInputType.number,
decoration: InputDecoration(
labelText: 'Monto Total',
border: OutlineInputBorder(),
),
),
SizedBox(height: 20),
TextField(
controller: _discountCodeController,
decoration: InputDecoration(
labelText: 'Código de Descuento (Opcional)',
border: OutlineInputBorder(),
suffixIcon: IconButton(
icon: Icon(Icons.discount),
onPressed: _calculateDiscount,
),
),
),
if (_discountAmount > 0) ...[
SizedBox(height: 10),
Text(
'Descuento aplicado: \$${_discountAmount.toStringAsFixed(2)}',
style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
),
],
SizedBox(height: 30),
ElevatedButton(
onPressed: _generateBill,
child: Text('Generar Boleta'),
style: ElevatedButton.styleFrom(
padding: EdgeInsets.symmetric(horizontal: 40, vertical: 15),
),
),
],
),
),
);
}
}