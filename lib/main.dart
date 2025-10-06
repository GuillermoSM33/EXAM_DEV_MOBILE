import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const FerryAforoApp());
}

class FerryAforoApp extends StatelessWidget {
  const FerryAforoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Control de Aforo - Ferry Isla Mujeres',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF006E7F),
        brightness: Brightness.light,
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
        cardTheme: const CardThemeData(
          elevation: 0,
          color: Color(0xFFF6F8F9),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
      ),
      home: const AforoPage(),
    );
  }
}

class AforoPage extends StatefulWidget {
  const AforoPage({super.key});

  @override
  State<AforoPage> createState() => _AforoPageState();
}

class _AforoPageState extends State<AforoPage> {
  final TextEditingController _capController = TextEditingController();
  final FocusNode _capFocus = FocusNode();

  int _capacidad = 100;
  int _aforo = 0;
  final List<Evento> _historial = [
    Evento.capacidadEstablecida(100, 0),
  ];

  double get _porcentaje => _capacidad > 0 ? _aforo / _capacidad : 0.0;
  int get _disponibles => (_capacidad - _aforo).clamp(0, _capacidad).toInt();

  @override
  void dispose() {
    _capController.dispose();
    _capFocus.dispose();
    super.dispose();
  }

  void _aplicarCapacidad() {
    final text = _capController.text.trim();
    if (text.isEmpty) {
      _showSnack('Ingresa una capacidad válida.');
      return;
    }
    final nuevaCap = int.tryParse(text);
    if (nuevaCap == null || nuevaCap <= 0) {
      _showSnack('La capacidad debe ser un número entero > 0.');
      return;
    }

    setState(() {
      _capacidad = nuevaCap;
      if (_aforo > _capacidad) _aforo = _capacidad;
      _historial.insert(0, Evento.capacidadEstablecida(_capacidad, _aforo));
    });

    _capFocus.unfocus();
    HapticFeedback.selectionClick();
  }

  void _modificarAforo(int delta) {
    if (_capacidad == 0) {
      _showSnack('Primero establece la capacidad.');
      return;
    }

    final nuevo = _aforo + delta;
    if (nuevo < 0) {
      _showSnack('El aforo no puede ser menor a 0.');
      return;
    }
    if (nuevo > _capacidad) {
      _showSnack('No se puede exceder la capacidad máxima ($_capacidad).');
      return;
    }

    setState(() {
      _aforo = nuevo;
      if (delta > 0) {
        _historial.insert(0, Evento.entrada(delta, _aforo, _capacidad));
      } else if (delta < 0) {
        _historial.insert(0, Evento.salida(-delta, _aforo, _capacidad));
      }
    });

    HapticFeedback.lightImpact();
  }

  void _reiniciar() {
    setState(() {
      _aforo = 0;
      _historial.insert(0, Evento.reinicio(_aforo, _capacidad));
    });
    HapticFeedback.mediumImpact();
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  SemaforoColor _colorSemaforo(double p) {
    if (p >= 0.90) return SemaforoColor.rojo;
    if (p >= 0.60) return SemaforoColor.amarillo;
    return SemaforoColor.verde;
  }

  @override
  Widget build(BuildContext context) {
    final semColor = _colorSemaforo(_porcentaje);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Control de Aforo - Ferry Isla Mujeres'),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Imagen ilustrativa
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  'https://quintafuerzamx.s3.us-east-2.amazonaws.com/wp-content/uploads/2025/01/09122131/OTRO-FERRI2-09-ENE-25-696x375.jpg',
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 160,
                    color: Colors.grey.shade300,
                    alignment: Alignment.center,
                    child: const Text('Imagen no disponible'),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Capacidad
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Row(
                    children: [
                      const Icon(Icons.settings_input_component_rounded),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _capController,
                          focusNode: _capFocus,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: const InputDecoration(
                            labelText: 'Capacidad máxima',
                            hintText: 'Ej. 100',
                            border: OutlineInputBorder(),
                          ),
                          onSubmitted: (_) => _aplicarCapacidad(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: _aplicarCapacidad,
                        icon: const Icon(Icons.check_circle),
                        label: const Text('Aplicar'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Estado + Semáforo
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.people_alt_rounded),
                                const SizedBox(width: 8),
                                Text(
                                  'Aforo: $_aforo / $_capacidad',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.0, end: _porcentaje.clamp(0.0, 1.0)),
                              duration: const Duration(milliseconds: 400),
                              builder: (context, value, _) => ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(value: value, minHeight: 12),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _infoChip(Icons.data_usage_rounded, '${(_porcentaje * 100).toStringAsFixed(0)}%'),
                                _infoChip(Icons.event_seat_rounded, 'Disponibles: $_disponibles'),
                                _infoChip(Icons.shield_rounded, _semaforoTexto(semColor)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SemaforoWidget(colorActivo: semColor),
                ],
              ),
              const SizedBox(height: 12),

              Card(
                color: Theme.of(context).colorScheme.surfaceContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _ControlButton(label: '-5', onTap: () => _modificarAforo(-5)),
                              const SizedBox(width: 12),
                              _ControlButton(label: '-1', onTap: () => _modificarAforo(-1)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          // Fila de botones para Sumar
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _ControlButton(label: '+1', onTap: () => _modificarAforo(1)),
                              const SizedBox(width: 12),
                              _ControlButton(label: '+2', onTap: () => _modificarAforo(2)),
                              const SizedBox(width: 12),
                              _ControlButton(label: '+5', onTap: () => _modificarAforo(5)),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Botón de Reinicio
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _reiniciar,
                          icon: const Icon(Icons.restart_alt, size: 20),
                          label: const Text('Reiniciar Aforo'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
                            side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // ### FIN: SECCIÓN DE BOTONERA CORREGIDA ###

              const SizedBox(height: 12),

              _historial.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          'Sin eventos todavía',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(top: 8),
                      itemCount: _historial.length,
                      itemBuilder: (context, i) {
                        return _HistorialItem(evento: _historial[i]);
                      },
                    ),
            ],
          ),
        ),
      ),
    );
  }

  String _semaforoTexto(SemaforoColor c) {
    switch (c) {
      case SemaforoColor.verde:
        return 'Flujo normal';
      case SemaforoColor.amarillo:
        return 'Precaución';
      case SemaforoColor.rojo:
        return 'Cupo al límite';
    }
  }

  Widget _infoChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 6),
          Text(text),
        ],
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isNegative = label.contains('-');
    final colorScheme = Theme.of(context).colorScheme;

    final Color foregroundColor = isNegative ? colorScheme.error : colorScheme.primary;
    final Color backgroundColor = isNegative ? colorScheme.errorContainer : colorScheme.primaryContainer;

    return SizedBox(
      width: 64,
      height: 64,
      child: FilledButton.tonal(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          shape: const CircleBorder(),
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          padding: EdgeInsets.zero,
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

enum SemaforoColor { verde, amarillo, rojo }

class SemaforoWidget extends StatelessWidget {
  const SemaforoWidget({super.key, required this.colorActivo});
  final SemaforoColor colorActivo;

  @override
  Widget build(BuildContext context) {
    Color activo(SemaforoColor c) {
      switch (c) {
        case SemaforoColor.verde:
          return Colors.green;
        case SemaforoColor.amarillo:
          return Colors.amber;
        case SemaforoColor.rojo:
          return Colors.red;
      }
    }

    Color color(SemaforoColor c) => colorActivo == c ? activo(c) : Colors.grey.shade300;

    Widget luz(SemaforoColor c) => AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: color(c),
            shape: BoxShape.circle,
            boxShadow: colorActivo == c
                ? [
                    BoxShadow(
                      color: activo(c).withOpacity(0.5),
                      blurRadius: 16,
                      spreadRadius: 1,
                    ),
                  ]
                : [],
          ),
        );

    return Container(
      width: 54,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          luz(SemaforoColor.rojo),
          const SizedBox(height: 10),
          luz(SemaforoColor.amarillo),
          const SizedBox(height: 10),
          luz(SemaforoColor.verde),
        ],
      ),
    );
  }
}

class Evento {
  Evento({
    required this.descripcion,
    required this.detalle,
    required this.icono,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  final String descripcion;
  final String detalle;
  final IconData icono;
  final DateTime timestamp;

  factory Evento.entrada(int delta, int aforoActual, int capacidad) {
    return Evento(
      descripcion: 'Entraron +$delta -> Aforo: $aforoActual/$capacidad',
      detalle: _formatNow(),
      icono: Icons.login,
    );
  }

  factory Evento.salida(int deltaAbs, int aforoActual, int capacidad) {
    return Evento(
      descripcion: 'Salieron -$deltaAbs -> Aforo: $aforoActual/$capacidad',
      detalle: _formatNow(),
      icono: Icons.logout,
    );
  }

  factory Evento.reinicio(int aforoActual, int capacidad) {
    return Evento(
      descripcion: 'Reinicio -> Aforo: $aforoActual/$capacidad',
      detalle: _formatNow(),
      icono: Icons.restart_alt,
    );
  }

  factory Evento.capacidadEstablecida(int capacidad, int aforoActual) {
    return Evento(
      descripcion: 'Capacidad establecida en $capacidad -> Aforo: $aforoActual/$capacidad',
      detalle: _formatNow(),
      icono: Icons.settings,
    );
  }

  static String _formatNow() {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return 'Fecha: ${two(now.day)}/${two(now.month)}/${now.year} Hora: ${two(now.hour)}:${two(now.minute)}';
  }
}

class _HistorialItem extends StatelessWidget {
  const _HistorialItem({required this.evento});
  final Evento evento;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          color: Colors.grey.shade100,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                child: Icon(evento.icono, size: 20, color: Theme.of(context).colorScheme.onPrimaryContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(evento.descripcion, style: Theme.of(context).textTheme.titleSmall),
                    Text(evento.detalle, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey.shade600)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}