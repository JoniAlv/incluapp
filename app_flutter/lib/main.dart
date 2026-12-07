import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// Emulador Android: 10.0.2.2 apunta al localhost de la computadora.
// En un teléfono físico, reemplaza esta dirección por la IPv4 de tu PC
// (por ejemplo http://192.168.1.50:3000). Obtén tu IPv4 con `ipconfig`.
const String baseUrl = 'http://localhost:3000';

void main() {
  runApp(const IncluApp());
}

class IncluApp extends StatefulWidget {
  const IncluApp({super.key});

  @override
  State<IncluApp> createState() => _IncluAppState();
}

class _IncluAppState extends State<IncluApp> {
  // MEJORA de accesibilidad: tamaño de texto configurable por la persona usuaria.
  double escalaTexto = 1.0;

  void cambiarEscala(double valor) => setState(() => escalaTexto = valor);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IncluApp',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(escalaTexto)),
        child: child!,
      ),
      home: InicioPage(escalaTexto: escalaTexto, onEscala: cambiarEscala),
    );
  }
}

class InicioPage extends StatefulWidget {
  final double escalaTexto;
  final ValueChanged<double> onEscala;

  const InicioPage({
    super.key,
    required this.escalaTexto,
    required this.onEscala,
  });

  @override
  State<InicioPage> createState() => _InicioPageState();
}

class _InicioPageState extends State<InicioPage> {
  final descripcionCtrl = TextEditingController();
  final ubicacionCtrl = TextEditingController();
  bool cargando = false;
  String resultado = '';
  String mensaje = '';
  bool mensajeEsError = false;
  List<dynamic> incidencias = [];

  Future<void> enviarReporte() async {
    final descripcion = descripcionCtrl.text.trim();
    if (descripcion.length < 10) {
      setState(() {
        mensaje = 'Escribe una descripción de al menos 10 caracteres.';
        mensajeEsError = true;
      });
      return;
    }

    setState(() {
      cargando = true;
      mensaje = '';
      resultado = '';
    });

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/incidencias'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'descripcion': descripcion,
              'ubicacion': ubicacionCtrl.text.trim(),
            }),
          )
          .timeout(const Duration(seconds: 60));

      final data = jsonDecode(response.body);

      if (response.statusCode == 201) {
        setState(() {
          resultado = data['analisis_ia'] ?? 'Reporte registrado.';
          mensaje = 'Reporte #${data['id']} guardado correctamente.';
          mensajeEsError = false;
          descripcionCtrl.clear();
          ubicacionCtrl.clear();
        });
        await cargarReportes();
      } else {
        setState(() {
          mensaje = data['error'] ?? 'Error al enviar el reporte.';
          mensajeEsError = true;
        });
      }
    } catch (e) {
      setState(() {
        mensaje =
            'No se pudo conectar con el servidor. Verifica la URL y la red.';
        mensajeEsError = true;
      });
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  Future<void> cargarReportes() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/api/incidencias'));
      if (response.statusCode == 200 && mounted) {
        setState(() => incidencias = jsonDecode(response.body));
      }
    } catch (_) {
      // El mensaje de conexión se mostrará al intentar enviar el reporte.
    }
  }

  @override
  void initState() {
    super.initState();
    cargarReportes();
  }

  @override
  void dispose() {
    descripcionCtrl.dispose();
    ubicacionCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('IncluApp | Reportes de accesibilidad'),
        actions: [
          IconButton(
            tooltip: 'Reducir tamaño de texto',
            icon: const Icon(Icons.text_decrease),
            onPressed: widget.escalaTexto > 0.8
                ? () => widget.onEscala(widget.escalaTexto - 0.1)
                : null,
          ),
          IconButton(
            tooltip: 'Aumentar tamaño de texto',
            icon: const Icon(Icons.text_increase),
            onPressed: widget.escalaTexto < 1.6
                ? () => widget.onEscala(widget.escalaTexto + 0.1)
                : null,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: cargarReportes,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Semantics(
              header: true,
              child: const Text(
                'Reporta una barrera de accesibilidad',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Describe la situación. Gemini generará una orientación '
              'para apoyar su clasificación.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descripcionCtrl,
              minLines: 3,
              maxLines: 5,
              maxLength: 1000,
              decoration: const InputDecoration(
                labelText: 'Descripción del problema',
                hintText: 'Ej. La rampa está bloqueada...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ubicacionCtrl,
              decoration: const InputDecoration(
                labelText: 'Ubicación (opcional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: cargando ? null : enviarReporte,
              icon: cargando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(cargando ? 'Procesando...' : 'Enviar reporte'),
            ),
            if (mensaje.isNotEmpty) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  mensaje,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: mensajeEsError ? colores.error : colores.primary,
                  ),
                ),
              ),
            ],
            if (resultado.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Análisis de Gemini',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(resultado),
                      const SizedBox(height: 8),
                      const Text(
                        'Orientación automatizada; requiere validación humana.',
                        style: TextStyle(
                            fontSize: 12, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const Divider(height: 32),
            Row(
              children: [
                const Expanded(
                  child: Text('Reportes registrados',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                IconButton(
                  tooltip: 'Actualizar lista de reportes',
                  icon: const Icon(Icons.refresh),
                  onPressed: cargarReportes,
                ),
              ],
            ),
            if (incidencias.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Aún no hay reportes registrados.'),
              ),
            // MEJORA: cada reporte se puede expandir para ver el análisis de IA.
            for (final item in incidencias)
              Card(
                child: ExpansionTile(
                  title: Text(item['descripcion'] ?? ''),
                  subtitle: Text(
                    '#${item['id']} · '
                    '${(item['ubicacion'] ?? '').toString().isEmpty ? 'Sin ubicación' : item['ubicacion']}\n'
                    '${item['fecha'] ?? ''}',
                  ),
                  childrenPadding: const EdgeInsets.all(16),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Análisis de Gemini',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text(item['analisis_ia'] ?? ''),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
