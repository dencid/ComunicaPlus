
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'database_helper.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ComunicaPlusApp());
}

class ComunicaPlusApp extends StatelessWidget {
  const ComunicaPlusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Comunica+',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF176B87),
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F8FC),
      ),
      home: const InicioScreen(),
    );
  }
}

class InicioScreen extends StatefulWidget {
  const InicioScreen({super.key});

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  final FlutterTts _tts = FlutterTts();
  final DatabaseHelper _db = DatabaseHelper.instancia;

  // Administrador de modelos de traducción.
  final OnDeviceTranslatorModelManager _modelManager =
      OnDeviceTranslatorModelManager();

  // Traductor de español a inglés.
  final OnDeviceTranslator _traductor = OnDeviceTranslator(
    sourceLanguage: TranslateLanguage.spanish,
    targetLanguage: TranslateLanguage.english,
  );

  List<Map<String, dynamic>> _frases = [];

  bool _cargando = true;
  bool _hablando = false;
  bool _traduciendo = false;
  bool _descargandoModelos = false;
  bool _modelosListos = false;

  String _categoriaSeleccionada = 'Todas';
  String _idiomaSeleccionado = 'es';
  String _ultimaTraduccion = '';
  String _mensajeProgreso = '';

  bool get _ocupado =>
      _hablando || _traduciendo || _descargandoModelos;

  // Iconos disponibles para las frases.
  static const List<IconData> _iconosDisponibles = [
    Icons.record_voice_over_rounded,
    Icons.front_hand_rounded,
    Icons.water_drop_rounded,
    Icons.restaurant_rounded,
    Icons.wc_rounded,
    Icons.bedtime_rounded,
    Icons.favorite_rounded,
    Icons.phone_rounded,
    Icons.home_rounded,
    Icons.school_rounded,
    Icons.medical_services_rounded,
    Icons.healing_rounded,
    Icons.sentiment_very_satisfied_rounded,
    Icons.sentiment_dissatisfied_rounded,
    Icons.sentiment_very_dissatisfied_rounded,
    Icons.check_circle_rounded,
    Icons.cancel_rounded,
    Icons.volunteer_activism_rounded,
    Icons.directions_walk_rounded,
    Icons.family_restroom_rounded,
    Icons.shopping_cart_rounded,
    Icons.directions_bus_rounded,
    Icons.pets_rounded,
    Icons.music_note_rounded,
    Icons.local_hospital_rounded,
    Icons.accessibility_new_rounded,
    Icons.restaurant_menu_rounded,
    Icons.bathtub_rounded,
    Icons.lightbulb_rounded,
    Icons.warning_rounded,
  ];

  // Frases predeterminadas de la aplicación.
  final List<Map<String, dynamic>> _frasesIniciales = [
    {
      'texto': 'Necesito ayuda',
      'categoria': 'Necesidades',
      'icono': Icons.front_hand_rounded.codePoint,
    },
    {
      'texto': 'Quiero agua',
      'categoria': 'Necesidades',
      'icono': Icons.water_drop_rounded.codePoint,
    },
    {
      'texto': 'Tengo hambre',
      'categoria': 'Necesidades',
      'icono': Icons.restaurant_rounded.codePoint,
    },
    {
      'texto': 'Necesito ir al baño',
      'categoria': 'Necesidades',
      'icono': Icons.wc_rounded.codePoint,
    },
    {
      'texto': 'Estoy feliz',
      'categoria': 'Emociones',
      'icono': Icons.sentiment_very_satisfied_rounded.codePoint,
    },
    {
      'texto': 'Estoy triste',
      'categoria': 'Emociones',
      'icono': Icons.sentiment_dissatisfied_rounded.codePoint,
    },
    {
      'texto': 'Tengo miedo',
      'categoria': 'Emociones',
      'icono': Icons.sentiment_very_dissatisfied_rounded.codePoint,
    },
    {
      'texto': 'Necesito descansar',
      'categoria': 'Salud',
      'icono': Icons.bedtime_rounded.codePoint,
    },
    {
      'texto': 'Me siento mal',
      'categoria': 'Salud',
      'icono': Icons.healing_rounded.codePoint,
    },
    {
      'texto': 'Me duele algo',
      'categoria': 'Salud',
      'icono': Icons.medical_services_rounded.codePoint,
    },
    {
      'texto': 'Sí',
      'categoria': 'Comunicación',
      'icono': Icons.check_circle_rounded.codePoint,
    },
    {
      'texto': 'No',
      'categoria': 'Comunicación',
      'icono': Icons.cancel_rounded.codePoint,
    },
    {
      'texto': 'Gracias',
      'categoria': 'Comunicación',
      'icono': Icons.favorite_rounded.codePoint,
    },
    {
      'texto': 'Por favor',
      'categoria': 'Comunicación',
      'icono': Icons.volunteer_activism_rounded.codePoint,
    },
  ];

  // Recupera un icono constante desde SQLite.
  IconData _obtenerIcono(int codigo) {
    for (final icono in _iconosDisponibles) {
      if (icono.codePoint == codigo) {
        return icono;
      }
    }

    return Icons.record_voice_over_rounded;
  }

  @override
  void initState() {
    super.initState();
    _inicializar();
  }

  // Configuración inicial de la aplicación.
  Future<void> _inicializar() async {
    try {
      await _tts.setLanguage('es-ES');
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);

      await _cargarFrasesIniciales();
      await _obtenerFrases();
    } catch (error) {
      if (!mounted) return;

      setState(() => _cargando = false);

      _mostrarMensaje(
        'Error al iniciar Comunica+: $error',
      );
    }
  }

  // Inserta las frases iniciales si la base está vacía.
  Future<void> _cargarFrasesIniciales() async {
    final frasesExistentes = await _db.obtenerFrases();

    if (frasesExistentes.isNotEmpty) return;

    for (final frase in _frasesIniciales) {
      await _db.insertarFrase(
        texto: frase['texto'] as String,
        categoria: frase['categoria'] as String,
        icono: frase['icono'] as int,
        esPredeterminada: true,
      );
    }
  }

  // Recupera las frases almacenadas en SQLite.
  Future<void> _obtenerFrases() async {
    final frases = await _db.obtenerFrases();

    if (!mounted) return;

    setState(() {
      _frases = frases;
      _cargando = false;
    });
  }

  // Comprueba y descarga los modelos de traducción.
  Future<bool> _prepararModelos() async {
    if (_modelosListos) return true;

    if (!mounted) return false;

    setState(() {
      _descargandoModelos = true;
      _mensajeProgreso = 'Verificando modelos de traducción...';
    });

    try {
      final idiomas = [
        TranslateLanguage.spanish,
        TranslateLanguage.english,
      ];

      for (final idioma in idiomas) {
        if (!mounted) return false;

        final codigo = idioma.bcpCode;

        final descargado =
            await _modelManager.isModelDownloaded(codigo);

        if (!descargado) {
          if (!mounted) return false;

          setState(() {
            _mensajeProgreso =
                idioma == TranslateLanguage.spanish
                    ? 'Descargando modelo de español...'
                    : 'Descargando modelo de inglés...';
          });

          final resultado =
              await _modelManager.downloadModel(
            codigo,
            isWifiRequired: false,
          );

          if (!resultado) {
            throw Exception(
              'No se pudo descargar el modelo $codigo.',
            );
          }
        }
      }

      _modelosListos = true;

      return true;
    } catch (error) {
      _modelosListos = false;

      _mostrarMensaje(
        'No se pudieron preparar los modelos. '
        'Verifica tu conexión a Internet e intenta nuevamente.',
      );

      return false;
    } finally {
      if (mounted) {
        setState(() {
          _descargandoModelos = false;
          _mensajeProgreso = '';
        });
      }
    }
  }

  // Cambia el idioma de reproducción.
  Future<void> _cambiarIdioma(String idioma) async {
    if (_ocupado || idioma == _idiomaSeleccionado) {
      return;
    }

    if (idioma == 'en') {
      final preparado = await _prepararModelos();

      if (!preparado || !mounted) return;
    }

    if (!mounted) return;

    setState(() {
      _idiomaSeleccionado = idioma;
      _ultimaTraduccion = '';
    });

    _mostrarMensaje(
      idioma == 'en'
          ? 'Traducción al inglés activada.'
          : 'Idioma español activado.',
    );
  }

  // Traduce y reproduce la frase seleccionada.
  Future<void> _reproducirFrase(String texto) async {
    if (_ocupado) return;

    final idioma = _idiomaSeleccionado;

    String textoFinal = texto;

    setState(() {
      _traduciendo = idioma == 'en';
      _hablando = idioma == 'es';
      _ultimaTraduccion = '';
      _mensajeProgreso =
          idioma == 'en' ? 'Traduciendo frase...' : '';
    });

    try {
      if (idioma == 'en') {
        final preparado = await _prepararModelos();

        if (!preparado || !mounted) return;

        setState(() {
          _mensajeProgreso = 'Traduciendo frase...';
        });

        textoFinal = await _traductor.translateText(texto);

        if (textoFinal.trim().isEmpty) {
          throw Exception('La traducción está vacía.');
        }

        if (!mounted) return;

        setState(() {
          _ultimaTraduccion = textoFinal;
          _traduciendo = false;
          _hablando = true;
          _mensajeProgreso = '';
        });
      }

      if (!mounted) return;

      final idiomaVoz =
          idioma == 'en' ? 'en-US' : 'es-ES';

      final disponible =
          await _tts.isLanguageAvailable(idiomaVoz);

      if (disponible != true) {
        _mostrarMensaje(
          'La voz del idioma seleccionado no está disponible. '
          'Revisa la configuración de voz de Android.',
        );

        return;
      }

      final configurado =
          await _tts.setLanguage(idiomaVoz);

      if (configurado != 1 && configurado != true) {
        _mostrarMensaje(
          'No se pudo configurar la voz seleccionada.',
        );

        return;
      }

      if (!mounted) return;

      final resultado = await _tts.speak(textoFinal);

      if (resultado != 1 && resultado != true) {
        _mostrarMensaje(
          'No se pudo reproducir la voz.',
        );
      }
    } catch (error) {
      _mostrarMensaje(
        _traduciendo
            ? 'No se pudo traducir la frase.'
            : 'No se pudo reproducir la frase.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _hablando = false;
          _traduciendo = false;
          _mensajeProgreso = '';
        });
      }
    }
  }

  // Muestra mensajes informativos.
  void _mostrarMensaje(String mensaje) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
      ),
    );
  }

  // Permite agregar una frase personalizada.
  Future<void> _agregarFrase() async {
    String textoIngresado = '';
    String categoria = 'Necesidades';

    int iconoSeleccionado =
        Icons.record_voice_over_rounded.codePoint;

    final resultado = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, actualizarDialogo) {
            return AlertDialog(
              title: const Text('Nueva frase'),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      TextField(
                        maxLength: 120,
                        maxLines: 2,
                        onChanged: (valor) {
                          textoIngresado = valor;
                        },
                        decoration: const InputDecoration(
                          labelText: 'Escribe tu frase en español',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: categoria,
                        decoration: const InputDecoration(
                          labelText: 'Categoría',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          'Necesidades',
                          'Emociones',
                          'Salud',
                          'Comunicación',
                        ].map((nombre) {
                          return DropdownMenuItem(
                            value: nombre,
                            child: Text(nombre),
                          );
                        }).toList(),
                        onChanged: (valor) {
                          if (valor != null) {
                            actualizarDialogo(() {
                              categoria = valor;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Selecciona un icono',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Elige la imagen que mejor '
                        'represente tu frase.',
                        style: TextStyle(
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 12),
                      GridView.builder(
                        shrinkWrap: true,
                        physics:
                            const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                        itemCount: _iconosDisponibles.length,
                        itemBuilder: (context, index) {
                          final icono =
                              _iconosDisponibles[index];

                          final seleccionado =
                              icono.codePoint ==
                                  iconoSeleccionado;

                          return Material(
                            color: seleccionado
                                ? const Color(0xFFD0EDF5)
                                : const Color(0xFFF0F2F5),
                            borderRadius:
                                BorderRadius.circular(10),
                            child: InkWell(
                              borderRadius:
                                  BorderRadius.circular(10),
                              onTap: () {
                                actualizarDialogo(() {
                                  iconoSeleccionado =
                                      icono.codePoint;
                                });
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius:
                                      BorderRadius.circular(10),
                                  border: Border.all(
                                    color: seleccionado
                                        ? const Color(0xFF176B87)
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                child: Icon(
                                  icono,
                                  size: 30,
                                  color: const Color(0xFF176B87),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () {
                    final texto = textoIngresado.trim();

                    if (texto.isEmpty) return;

                    Navigator.pop(context, {
                      'texto': texto,
                      'categoria': categoria,
                      'icono': iconoSeleccionado,
                    });
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (resultado == null || !mounted) return;

    try {
      await _db.insertarFrase(
        texto: resultado['texto'] as String,
        categoria: resultado['categoria'] as String,
        icono: resultado['icono'] as int,
      );

      await _obtenerFrases();

      _mostrarMensaje(
        'Frase guardada correctamente.',
      );
    } catch (error) {
      _mostrarMensaje(
        'No se pudo guardar la frase.',
      );
    }
  }

  // Elimina únicamente frases personalizadas.
  Future<void> _eliminarFrase(
    Map<String, dynamic> frase,
  ) async {
    if (frase['esPredeterminada'] == 1) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar frase'),
        content: Text(
          '¿Deseas eliminar "${frase['texto']}"?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    try {
      await _db.eliminarFrase(
        frase['id'] as int,
      );

      await _obtenerFrases();

      _mostrarMensaje('Frase eliminada.');
    } catch (error) {
      _mostrarMensaje(
        'No se pudo eliminar la frase.',
      );
    }
  }

  // Libera los recursos de voz y traducción.
  @override
  void dispose() {
    _tts.stop();
    _traductor.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categorias = [
      'Todas',
      'Necesidades',
      'Emociones',
      'Salud',
      'Comunicación',
    ];

    final frasesFiltradas =
        _categoriaSeleccionada == 'Todas'
            ? _frases
            : _frases.where((frase) {
                return frase['categoria'] ==
                    _categoriaSeleccionada;
              }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Comunica+',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF176B87),
        foregroundColor: Colors.white,
      ),
      floatingActionButton:
          FloatingActionButton.extended(
        onPressed:
            _ocupado || _cargando ? null : _agregarFrase,
        icon: const Icon(Icons.add),
        label: const Text('Nueva frase'),
      ),
      body: _cargando
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  color: const Color(0xFFE3F2F7),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.record_voice_over_rounded,
                        size: 42,
                        color: Color(0xFF176B87),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tu voz, tu comunicación',
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Selecciona una frase para '
                        'escucharla en voz alta.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),

                      // Selector de idioma.
                      const Text(
                        'Idioma de voz',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment<String>(
                            value: 'es',
                            label: Text('Español'),
                            icon: Icon(Icons.record_voice_over),
                          ),
                          ButtonSegment<String>(
                            value: 'en',
                            label: Text('English'),
                            icon: Icon(Icons.translate),
                          ),
                        ],
                        selected: {_idiomaSeleccionado},
                        onSelectionChanged: _ocupado
                            ? null
                            : (seleccion) {
                                _cambiarIdioma(
                                  seleccion.first,
                                );
                              },
                      ),
                    ],
                  ),
                ),

                // Indicador de descarga o traducción.
                if (_descargandoModelos || _traduciendo)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    color: const Color(0xFFFFF3D6),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _mensajeProgreso,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Resultado de la última traducción.
                if (_ultimaTraduccion.isNotEmpty)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(
                      14, 10, 14, 0,
                    ),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDDF3E4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF8BC9A3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.translate_rounded,
                          color: Color(0xFF237A45),
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Traducción al inglés',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF237A45),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _ultimaTraduccion,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 17,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Cerrar traducción',
                          onPressed: () {
                            setState(() {
                              _ultimaTraduccion = '';
                            });
                          },
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),

                // Categorías de frases.
                SizedBox(
                  height: 65,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                    ),
                    children: [
                      for (final categoria in categorias)
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 10,
                          ),
                          child: ChoiceChip(
                            label: Text(categoria),
                            selected:
                                _categoriaSeleccionada ==
                                    categoria,
                            onSelected: (_) {
                              setState(() {
                                _categoriaSeleccionada =
                                    categoria;
                              });
                            },
                          ),
                        ),
                    ],
                  ),
                ),

                // Cuadrícula de frases.
                Expanded(
                  child: frasesFiltradas.isEmpty
                      ? const Center(
                          child: Text(
                            'No hay frases en esta categoría.',
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(
                            14, 14, 14, 90,
                          ),
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 220,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            mainAxisExtent: 155,
                          ),
                          itemCount: frasesFiltradas.length,
                          itemBuilder: (context, index) {
                            final frase =
                                frasesFiltradas[index];

                            final esPersonalizada =
                                frase['esPredeterminada'] == 0;

                            return Card(
                              elevation: 2,
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: _ocupado
                                    ? null
                                    : () => _reproducirFrase(
                                          frase['texto'].toString(),
                                        ),
                                onLongPress:
                                    esPersonalizada && !_ocupado
                                        ? () => _eliminarFrase(
                                              frase,
                                            )
                                        : null,
                                child: Padding(
                                  padding:
                                      const EdgeInsets.all(12),
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        _obtenerIcono(
                                          frase['icono'] as int,
                                        ),
                                        size: 45,
                                        color: const Color(
                                          0xFF176B87,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        frase['texto'].toString(),
                                        textAlign: TextAlign.center,
                                        maxLines: 3,
                                        overflow:
                                            TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
