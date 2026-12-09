extends Control

@export var nombre_simulacion: String = "Jugador"
@export var color_texto_claro: Color = Color("#163331")
@export var color_texto_habilidades: Color = Color("#163331")
@export var dominio_correo: String = "@unlema.edu.co"

# Opcional: solo si quieres asignar el nodo manualmente o dejar un respaldo en HojaDeVida
@export var jugador_nodo: Node
@export var nombre_animacion_perfil: StringName = &"1_quieto_abajo"
@export var textura_respaldo_perfil: Texture2D

# Tamaño, límite de líneas e interlineado solo para el texto que queda en la hoja
@export var tamano_fuente_zonas: int = 6
@export var max_lineas_por_zona: int = 4
@export var interlineado_zonas: int = -3

# Tamaño y ancho de las fichas de opciones en el panel lateral
@export var ancho_ficha: float = 200.0
@export var tamano_fuente_fichas: int = 10

# Espacio vertical entre líneas al arrastrar la ficha
@export var interlineado_arrastre: int = -3

# Configuración de cuadrícula: 2 columnas con las opciones de cada ronda
@export var columnas_fichas: int = 2
@export var separacion_cuadricula: int = 8
@export var escala_cuadricula: float = 1.05

# Colores estéticos para el anuncio final (evita blanco plano)
@export var color_fondo_anuncio_final: Color = Color("#163331")
@export var color_borde_anuncio_final: Color = Color("#6EC6B8")
@export var color_texto_anuncio_final: Color = Color("#F2F7F5")
@export var color_cuadro_idioma: Color = Color("#6EC6B8")

@export_multiline var texto_instrucciones_iniciales: String = (
	"Instrucciones:\n"
	+ "• Arma tu hoja de vida con un enfoque analítico y de evidencia.\n"
	+ "• Pulsa E para comenzar y habilitar el arrastre.\n"
	+ "• Arrastra una ficha hacia la hoja de vida en cada ronda."
)

@onready var nombre_label: Label = get_node_or_null("NombreJugadorLabel")
@onready var panel_fichas: Control = get_node_or_null("PanelFichas")
@onready var estado_label: Label = get_node_or_null("PanelFichas/EstadoLabel")
@onready var lista_fichas_base: Control = get_node_or_null("PanelFichas/ListaFichas")
@onready var anuncio_final: Label = get_node_or_null("AnuncioFinalLabel")
@onready var foto_perfil_rect: TextureRect = get_node_or_null("ZonasHoja/FotoPerfilRect") as TextureRect

var contenedor_fichas: GridContainer = null

# Solo etiquetas de CONTENIDO donde se escribe el texto de cada ronda.
@onready var zonas_por_clave: Dictionary = {
	"correo": get_node_or_null("ZonasHoja/correo"),
	"telefono": get_node_or_null("ZonasHoja/tel"),
	"nacionalidad": get_node_or_null("ZonasHoja/nacionalidad"),
	"perfil": get_node_or_null("ZonasHoja/PerfilContenido"),
	"semillero": get_node_or_null("ZonasHoja/SemilleroLabel"),
	"auxiliar": get_node_or_null("ZonasHoja/AuxiliarLabel"),
	"congresos": get_node_or_null("ZonasHoja/CongresosLabel"),
	"estudios": get_node_or_null("ZonasHoja/EstudiosContenidoLabel"),
	"experiencia": get_node_or_null("ZonasHoja/ExperienciaContenidoLabel"),
	"idiomas": get_node_or_null("ZonasHoja/IdiomasContenidoLabel"),
	"habilidad_1": get_node_or_null("ZonasHoja/HabilidadRecuadro1"),
	"habilidad_2": get_node_or_null("ZonasHoja/HabilidadRecuadro2"),
	"habilidad_3": get_node_or_null("ZonasHoja/HabilidadRecuadro3"),
	"habilidad_4": get_node_or_null("ZonasHoja/HabilidadRecuadro4")
}

# 4 cuadritos fila 1 (idioma 1) y 4 cuadritos fila 2 (idioma 2) bajo ZonasHoja
@onready var cuadros_idioma_fila_1: Array[ColorRect] = [
	get_node_or_null("ZonasHoja/CuadroIdioma1") as ColorRect,
	get_node_or_null("ZonasHoja/CuadroIdioma2") as ColorRect,
	get_node_or_null("ZonasHoja/CuadroIdioma3") as ColorRect,
	get_node_or_null("ZonasHoja/CuadroIdioma4") as ColorRect
]

@onready var cuadros_idioma_fila_2: Array[ColorRect] = [
	get_node_or_null("ZonasHoja/CuadroIdioma5") as ColorRect,
	get_node_or_null("ZonasHoja/CuadroIdioma6") as ColorRect,
	get_node_or_null("ZonasHoja/CuadroIdioma7") as ColorRect,
	get_node_or_null("ZonasHoja/CuadroIdioma8") as ColorRect
]

# Claves de zonas que caen sobre fondo claro y deben usar #163331
@export var zonas_sobre_fondo_claro: Array[String] = ["correo", "telefono", "nacionalidad"]

var interaccion_activa: bool = false
var indice_seccion: int = 0
var puntaje_total: int = 0
var respuestas_elegidas: Array[String] = []
var correo_enlazado_sumado: bool = false

# Estado del minijuego de idiomas
var fase_idiomas_activa: bool = false
var modo_seleccion_idiomas: bool = false
var idiomas_seleccionados: Array[String] = []
var indice_idioma_evaluado: int = 0
var aciertos_idioma_actual: int = 0
var pares_restantes_idioma: Array[Dictionary] = []
var resumen_idiomas: Array[String] = []

# Base ligera y fija de palabras/verbos por idioma -> traducción en español
var base_idiomas: Dictionary = {
	"Francés": [
		{"palabra": "avoir", "espanol": "tener"},
		{"palabra": "faire", "espanol": "hacer"},
		{"palabra": "aller", "espanol": "ir"},
		{"palabra": "savoir", "espanol": "saber"}
	],
	"Inglés": [
		{"palabra": "analyze", "espanol": "analizar"},
		{"palabra": "build", "espanol": "construir"},
		{"palabra": "share", "espanol": "compartir"},
		{"palabra": "solve", "espanol": "resolver"}
	],
	"Portugués": [
		{"palabra": "falar", "espanol": "hablar"},
		{"palabra": "estudar", "espanol": "estudiar"},
		{"palabra": "criar", "espanol": "crear"},
		{"palabra": "ajudar", "espanol": "ayudar"}
	],
	"Italiano": [
		{"palabra": "scrivere", "espanol": "escribir"},
		{"palabra": "ascoltare", "espanol": "escuchar"},
		{"palabra": "progettare", "espanol": "proyectar"},
		{"palabra": "scoprire", "espanol": "descubrir"}
	]
}

var secciones: Array[Dictionary] = [
	{
		"titulo": "Teléfono",
		"zona": "telefono",
		"opciones": [
			{
				"texto": "75760986",
				"puntos": 1
			},
			{
				"texto": "Banano",
				"puntos": 0
			}
		]
	},
	{
		"titulo": "Nacionalidad",
		"zona": "nacionalidad",
		"opciones": [
			{
				"texto": "Colombia",
				"puntos": 1
			},
			{
				"texto": "Mandarina",
				"puntos": 0
			}
		]
	},
	{
		"titulo": "Semillero de investigación",
		"zona": "semillero",
		"opciones": [
			{
				"texto": "Identifiqué vacíos de análisis en el semillero\ny apliqué una matriz de observación que redujo\nen un 25 % el tiempo de revisión y agilizó entregas.",
				"puntos": 2
			},
			{
				"texto": "Analicé patrones en un caso del semillero\ny redacté un informe con hipótesis y hallazgos\nclave que orientó los siguientes encuentros.",
				"puntos": 2
			},
			{
				"texto": "Participé en un semillero de investigación\nuniversitario centrado en análisis de casos,\ncreatividad y trabajo en equipo.",
				"puntos": 1
			},
			{
				"texto": "Busqué fuentes y organicé fichas de lectura\npara apoyar las reuniones y discusiones\ndel semillero.",
				"puntos": 1
			},
			{
				"texto": "Asistí a un semillero donde se conversaba\nsobre distintos temas y se hacían actividades\nsegún lo que surgía en el momento.",
				"puntos": 0
			}
		]
	},
	{
		"titulo": "Estudiante auxiliar",
		"zona": "auxiliar",
		"opciones": [
			{
				"texto": "Como estudiante auxiliar, detecté cuellos de\nbotella en consultas e implementé un tablero\nde seguimiento que redujo retrasos en un 30 %.",
				"puntos": 2
			},
			{
				"texto": "Apoyé como estudiante auxiliar en sesiones\nprácticas y revisión de avances, diseñando guías\npaso a paso para resolver dudas.",
				"puntos": 2
			},
			{
				"texto": "Me desempeñé como estudiante auxiliar apoyando\nlas actividades académicas y operativas\nasignadas durante el periodo.",
				"puntos": 1
			},
			{
				"texto": "Colaboré en la organización de materiales,\nregistros y tareas de apoyo general como\nestudiante auxiliar.",
				"puntos": 1
			},
			{
				"texto": "Ayudé en diferentes cosas cuando estuve\ncomo estudiante auxiliar en la universidad.",
				"puntos": 0
			}
		]
	},
	{
		"titulo": "Congresos o ponencias",
		"zona": "congresos",
		"opciones": [
			{
				"texto": "Expuse un avance de investigación en un\nencuentro académico, estructurando problema,\nmétodo y resultados preliminares para validar.",
				"puntos": 2
			},
			{
				"texto": "Preparé y presenté una ponencia sintetizando\nevidencia y hallazgos clave, logrando que el\npúblico comprendiera con claridad el diagnóstico.",
				"puntos": 2
			},
			{
				"texto": "Participé como ponente o asistente activo en\nun congreso o jornada académica presentando\nun tema de investigación.",
				"puntos": 1
			},
			{
				"texto": "Apoyé en la redacción del resumen o armado\nde presentación para una ponencia vinculada a\nmateria, semillero o tesis.",
				"puntos": 1
			},
			{
				"texto": "Estuve en un evento o congreso académico\ndonde se habló de temas relacionados con lo\nque estaba viendo o investigando.",
				"puntos": 0
			}
		]
	},
	{
		"titulo": "Estudios (Pregrado)",
		"zona": "estudios",
		"opciones": [
			{
				"texto": "Estudiante de último semestre de pregrado\ncon enfoque analítico; apliqué observación y\nsíntesis que elevaron entregas en un 25 %.",
				"puntos": 2
			},
			{
				"texto": "Cursando pregrado con énfasis en pensamiento\ncrítico y resolución de problemas; estructuré\nanálisis de casos en materias clave.",
				"puntos": 2
			},
			{
				"texto": "Estudiante de pregrado en áreas afines al\nanálisis, la comunicación o la investigación\nacadémica.",
				"puntos": 1
			},
			{
				"texto": "Cursando pregrado con formación complementaria\nen talleres, proyectos de curso y trabajo\ncolaborativo.",
				"puntos": 1
			},
			{
				"texto": "Estoy estudiando una carrera universitaria\ny he visto varias materias y trabajos variados.",
				"puntos": 0
			}
		]
	},
	{
		"titulo": "Experiencia laboral",
		"zona": "experiencia",
		"opciones": [
			{
				"texto": "Rediseñé piezas y plan de difusión para una\nmuestra cultural estudiantil, logrando\naumentar la asistencia del público en un 30 %.",
				"puntos": 2
			},
			{
				"texto": "Reorganicé sobre la marcha agenda y turnos\nde talleres ante cambio de sala, manteniendo\nel ritmo y el 90 % de participación.",
				"puntos": 2
			},
			{
				"texto": "Me desempeñé como diseñador de contenidos\ny apoyo logístico en la difusión de una\nmuestra cultural estudiantil.",
				"puntos": 1
			},
			{
				"texto": "Colaboré en la creación de piezas gráficas\ny en la coordinación de actividades durante\nla realización del evento.",
				"puntos": 1
			},
			{
				"texto": "Estuve en un proyecto donde se hicieron piezas\ny actividades según iba saliendo el trabajo.",
				"puntos": 0
			}
		]
	},
	{
		"titulo": "Habilidad blanda (1/4)",
		"zona": "habilidad_1",
		"opciones": [
			{
				"texto": "Negociación compleja",
				"puntos": 2
			},
			{
				"texto": "Mediación estratégica",
				"puntos": 2
			},
			{
				"texto": "Escuchar atentamente",
				"puntos": 1
			},
			{
				"texto": "Saludar amablemente",
				"puntos": 1
			},
			{
				"texto": "Patinaje artístico",
				"puntos": 0
			}
		]
	},
	{
		"titulo": "Habilidad blanda (2/4)",
		"zona": "habilidad_2",
		"opciones": [
			{
				"texto": "Argumentación ejecutiva",
				"puntos": 2
			},
			{
				"texto": "Síntesis estratégica",
				"puntos": 2
			},
			{
				"texto": "Hablar pausado",
				"puntos": 1
			},
			{
				"texto": "Leer mensajes",
				"puntos": 1
			},
			{
				"texto": "Cocina molecular",
				"puntos": 0
			}
		]
	},
	{
		"titulo": "Habilidad dura (3/4)",
		"zona": "habilidad_3",
		"opciones": [
			{
				"texto": "Modelado predictivo",
				"puntos": 2
			},
			{
				"texto": "Automatización avanzada",
				"puntos": 2
			},
			{
				"texto": "Copiar celdas",
				"puntos": 1
			},
			{
				"texto": "Crear carpetas",
				"puntos": 1
			},
			{
				"texto": "Jardinería ornamental",
				"puntos": 0
			}
		]
	},
	{
		"titulo": "Habilidad personal (4/4)",
		"zona": "habilidad_4",
		"opciones": [
			{
				"texto": "Toma decisiones",
				"puntos": 2
			},
			{
				"texto": "Visión sistémica",
				"puntos": 2
			},
			{
				"texto": "Llegar temprano",
				"puntos": 1
			},
			{
				"texto": "Anotar pendientes",
				"puntos": 1
			},
			{
				"texto": "Ajedrez rápido",
				"puntos": 0
			}
		]
	},
	{
		"titulo": "Perfil",
		"zona": "perfil",
		"opciones": [
			{
				"texto": "Recién egresado con enfoque analítico y base en investigación y apoyo académico, con interés en aportar diagnósticos claros respaldados por evidencia.",
				"puntos": 2
			},
			{
				"texto": "Recién egresado con criterio analítico y práctica en análisis de datos y proyectos académicos, con interés en impulsar soluciones concretas y verificables.",
				"puntos": 2
			},
			{
				"texto": "Recién egresado con interés en apoyar proyectos y equipos, organizando información y reportes de seguimiento con orden.",
				"puntos": 1
			},
			{
				"texto": "Recién egresado con base en actividades académicas y trabajo en equipo, con interés en colaborar en procesos y tareas asignadas.",
				"puntos": 1
			},
			{
				"texto": "Hago de todo un poco sobre la marcha.",
				"puntos": 0
			}
		]
	}
]

func _ready() -> void:
	randomize()
	correo_enlazado_sumado = false
	_preparar_grid_fichas()
	_configurar_estilo_zonas()
	_configurar_estilo_estado()
	_resetear_cuadros_idiomas()
	actualizar_nombre_jugador()
	_enlazar_correo_automatico(false)
	_sincronizar_foto_desde_player()
	if anuncio_final != null:
		anuncio_final.visible = false
	actualizar_estado()
	mostrar_instrucciones_iniciales()

func _buscar_nodo_jugador() -> Node:
	if jugador_nodo != null and is_instance_valid(jugador_nodo):
		return jugador_nodo
	var raiz_arbol: Node = get_tree().root
	if raiz_arbol == null:
		return null
	var encontrado := raiz_arbol.find_child("Player", true, false)
	if encontrado == null:
		encontrado = raiz_arbol.find_child("player", true, false)
	return encontrado

func _sincronizar_foto_desde_player() -> void:
	if foto_perfil_rect == null:
		return

	var obj_jugador: Node = _buscar_nodo_jugador()
	if obj_jugador != null:
		var anim_sprite := obj_jugador.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if anim_sprite == null:
			anim_sprite = obj_jugador.find_child("*AnimatedSprite2D*", true, false) as AnimatedSprite2D

		if anim_sprite != null and anim_sprite.sprite_frames != null:
			var anim_a_usar: StringName = nombre_animacion_perfil
			if not anim_sprite.sprite_frames.has_animation(anim_a_usar):
				anim_a_usar = anim_sprite.animation
			if anim_sprite.sprite_frames.has_animation(anim_a_usar) and anim_sprite.sprite_frames.get_frame_count(anim_a_usar) > 0:
				foto_perfil_rect.texture = anim_sprite.sprite_frames.get_frame_texture(anim_a_usar, 0)
				return

		var sprite_2d := obj_jugador.get_node_or_null("Sprite2D") as Sprite2D
		if sprite_2d == null:
			sprite_2d = obj_jugador.find_child("*Sprite2D*", true, false) as Sprite2D

		if sprite_2d != null and sprite_2d.texture != null:
			foto_perfil_rect.texture = sprite_2d.texture
			return

	if textura_respaldo_perfil != null:
		foto_perfil_rect.texture = textura_respaldo_perfil

func _resetear_cuadros_idiomas() -> void:
	for cuadro in cuadros_idioma_fila_1:
		if cuadro != null:
			cuadro.color = color_cuadro_idioma
			cuadro.visible = false
	for cuadro in cuadros_idioma_fila_2:
		if cuadro != null:
			cuadro.color = color_cuadro_idioma
			cuadro.visible = false

func _actualizar_cuadros_idioma(indice_idioma: int, cantidad_encendidos: int) -> void:
	var fila: Array[ColorRect] = cuadros_idioma_fila_1 if indice_idioma == 0 else cuadros_idioma_fila_2
	for i in range(fila.size()):
		var cuadro: ColorRect = fila[i]
		if cuadro != null:
			cuadro.color = color_cuadro_idioma
			cuadro.visible = i < cantidad_encendidos

func _obtener_cols_validas() -> int:
	var cols: int = int(max(1, columnas_fichas))
	return cols

func _obtener_ancho_total_grid() -> float:
	var cols: int = _obtener_cols_validas()
	var gaps: int = int(max(0, cols - 1))
	return ancho_ficha * float(cols) + float(separacion_cuadricula * gaps)

func _preparar_grid_fichas() -> void:
	if lista_fichas_base != null:
		lista_fichas_base.visible = false

	var padre: Control = panel_fichas if panel_fichas != null else self
	contenedor_fichas = GridContainer.new()
	contenedor_fichas.name = "GridFichas"
	contenedor_fichas.columns = _obtener_cols_validas()
	contenedor_fichas.add_theme_constant_override("h_separation", separacion_cuadricula)
	contenedor_fichas.add_theme_constant_override("v_separation", separacion_cuadricula)
	contenedor_fichas.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	contenedor_fichas.scale = Vector2(escala_cuadricula, escala_cuadricula)

	if lista_fichas_base != null:
		contenedor_fichas.position = lista_fichas_base.position
	elif estado_label != null:
		contenedor_fichas.position = estado_label.position + Vector2(0, max(48.0, estado_label.size.y + 16.0))
	else:
		contenedor_fichas.position = Vector2(560, 160)

	padre.add_child(contenedor_fichas)

func _configurar_estilo_estado() -> void:
	if estado_label == null:
		return
	estado_label.visible = true
	estado_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	estado_label.add_theme_color_override("font_color", Color("#E6F2EF"))

func _aplicar_color_a_zona(clave: String, label_zona: Label) -> void:
	if label_zona == null:
		return
	if clave in zonas_sobre_fondo_claro:
		label_zona.add_theme_color_override("font_color", color_texto_claro)
	elif clave.begins_with("habilidad_"):
		label_zona.add_theme_color_override("font_color", color_texto_habilidades)

func _configurar_estilo_zonas() -> void:
	for clave in zonas_por_clave.keys():
		var clave_str: String = str(clave)
		var label_zona: Label = zonas_por_clave[clave] as Label
		if label_zona != null:
			label_zona.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label_zona.clip_contents = true
			label_zona.max_lines_visible = max_lineas_por_zona
			label_zona.add_theme_font_size_override("font_size", tamano_fuente_zonas)
			label_zona.add_theme_constant_override("line_spacing", interlineado_zonas)
			_aplicar_color_a_zona(clave_str, label_zona)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E and not interaccion_activa:
			interaccion_activa = true
			actualizar_nombre_jugador()
			_enlazar_correo_automatico(true)
			_sincronizar_foto_desde_player()
			actualizar_estado()
			cargar_fichas_seccion()

func mostrar_instrucciones_iniciales() -> void:
	if contenedor_fichas == null:
		return
	for hijo in contenedor_fichas.get_children():
		hijo.queue_free()

	var ancho_total: float = _obtener_ancho_total_grid()
	var tarjeta := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#163331")
	estilo.border_color = Color("#5BA89C")
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(8)
	estilo.set_content_margin_all(12)
	tarjeta.add_theme_stylebox_override("panel", estilo)
	tarjeta.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tarjeta.custom_minimum_size = Vector2(ancho_total, 72)

	var instruccion := Label.new()
	instruccion.text = texto_instrucciones_iniciales
	instruccion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instruccion.custom_minimum_size = Vector2(max(60.0, ancho_total - 24.0), 0)
	instruccion.add_theme_font_size_override("font_size", tamano_fuente_fichas + 1)
	instruccion.add_theme_color_override("font_color", Color("#F2F7F5"))
	instruccion.add_theme_constant_override("line_spacing", 2)
	tarjeta.add_child(instruccion)
	contenedor_fichas.add_child(tarjeta)

func actualizar_nombre_jugador() -> void:
	if nombre_label != null:
		nombre_label.text = obtener_nombre_jugador()
	_enlazar_correo_automatico(false)

func obtener_nombre_jugador() -> String:
	var limpio: String = nombre_simulacion.strip_edges()
	if limpio != "":
		return limpio
	return "Jugador"

func _construir_correo_desde_nombre(nombre_base: String) -> String:
	var limpio: String = nombre_base.strip_edges().to_lower()
	if "@" in limpio:
		limpio = limpio.split("@")[0].strip_edges()
	limpio = limpio.replace(" ", ".")
	var usuario := ""
	for i in range(limpio.length()):
		var ch: String = limpio.substr(i, 1)
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "." or ch == "_":
			usuario += ch
	if usuario == "":
		return ""
	var dominio_limpio: String = dominio_correo.strip_edges()
	if not dominio_limpio.begins_with("@"):
		dominio_limpio = "@" + dominio_limpio
	return usuario + dominio_limpio

func _enlazar_correo_automatico(sumar_si_valido: bool) -> void:
	var correo_generado: String = _construir_correo_desde_nombre(obtener_nombre_jugador())
	if correo_generado == "":
		return
	_escribir_en_zona_hoja("correo", correo_generado)
	if sumar_si_valido and not correo_enlazado_sumado:
		correo_enlazado_sumado = true
		puntaje_total += 1
		respuestas_elegidas.append("Correo (1 pt): " + correo_generado)

func actualizar_estado() -> void:
	if estado_label == null:
		return
	if fase_idiomas_activa:
		estado_label.visible = true
		if modo_seleccion_idiomas:
			estado_label.text = "Elige 2 idiomas adicionales (%d/2)" % idiomas_seleccionados.size()
		elif indice_idioma_evaluado < idiomas_seleccionados.size():
			var idioma_act: String = idiomas_seleccionados[indice_idioma_evaluado]
			estado_label.text = "Idioma %d/2: %s - Arrastra cada palabra a su español" % [indice_idioma_evaluado + 1, idioma_act]
		else:
			estado_label.visible = false
		return

	if indice_seccion >= secciones.size():
		estado_label.visible = false
		return
	estado_label.visible = true
	var titulo_actual: String = secciones[indice_seccion]["titulo"]
	if not interaccion_activa:
		estado_label.text = "Pulsa E para comenzar"
	else:
		estado_label.text = "Arrastra una ficha a la hoja - " + titulo_actual + " (%d/%d)" % [indice_seccion + 1, secciones.size()]

func cargar_fichas_seccion() -> void:
	if contenedor_fichas == null:
		return
	for hijo in contenedor_fichas.get_children():
		hijo.queue_free()

	if fase_idiomas_activa:
		if modo_seleccion_idiomas:
			_cargar_selector_idiomas()
		else:
			_cargar_ronda_idioma_actual()
		return

	if indice_seccion >= secciones.size():
		_iniciar_fase_idiomas()
		return

	contenedor_fichas.columns = _obtener_cols_validas()
	contenedor_fichas.add_theme_constant_override("h_separation", separacion_cuadricula)
	contenedor_fichas.add_theme_constant_override("v_separation", separacion_cuadricula)
	contenedor_fichas.scale = Vector2(escala_cuadricula, escala_cuadricula)

	var opciones: Array = secciones[indice_seccion]["opciones"]
	var opciones_mezcladas: Array = opciones.duplicate()
	opciones_mezcladas.shuffle()

	for i in range(opciones_mezcladas.size()):
		var item: Dictionary = opciones_mezcladas[i]
		var ficha := FichaArrastrable.new()
		ficha.texto_ficha = str(item.get("texto", ""))
		ficha.puntos_opcion = int(item.get("puntos", 0))
		ficha.ancho_ficha = ancho_ficha
		ficha.tamano_fuente = tamano_fuente_fichas
		ficha.interlineado = interlineado_arrastre
		ficha.es_arrastrable = func() -> bool: return interaccion_activa
		ficha.ficha_soltada.connect(_on_ficha_soltada)
		contenedor_fichas.add_child(ficha)

func _iniciar_fase_idiomas() -> void:
	fase_idiomas_activa = true
	modo_seleccion_idiomas = true
	idiomas_seleccionados.clear()
	resumen_idiomas.clear()
	indice_idioma_evaluado = 0
	actualizar_estado()
	cargar_fichas_seccion()

func _cargar_selector_idiomas() -> void:
	if contenedor_fichas == null:
		return
	for hijo in contenedor_fichas.get_children():
		hijo.queue_free()

	contenedor_fichas.columns = _obtener_cols_validas()
	contenedor_fichas.add_theme_constant_override("h_separation", separacion_cuadricula)
	contenedor_fichas.add_theme_constant_override("v_separation", separacion_cuadricula)
	contenedor_fichas.scale = Vector2(escala_cuadricula, escala_cuadricula)

	for idioma_nombre in base_idiomas.keys():
		var nombre_str: String = str(idioma_nombre)
		var btn := Button.new()
		var ya_elegido: bool = nombre_str in idiomas_seleccionados
		btn.text = ("✓ " + nombre_str) if ya_elegido else nombre_str
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		btn.custom_minimum_size = Vector2(ancho_ficha, 44)
		btn.add_theme_font_size_override("font_size", tamano_fuente_fichas)
		btn.disabled = ya_elegido
		btn.pressed.connect(_on_idioma_elegido.bind(nombre_str))
		contenedor_fichas.add_child(btn)

func _on_idioma_elegido(idioma_nombre: String) -> void:
	if idioma_nombre in idiomas_seleccionados or idiomas_seleccionados.size() >= 2:
		return
	idiomas_seleccionados.append(idioma_nombre)
	actualizar_estado()

	if idiomas_seleccionados.size() < 2:
		_cargar_selector_idiomas()
	else:
		modo_seleccion_idiomas = false
		indice_idioma_evaluado = 0
		_preparar_idioma_evaluacion(0)
		actualizar_estado()
		_cargar_ronda_idioma_actual()

func _preparar_idioma_evaluacion(idx_idioma: int) -> void:
	indice_idioma_evaluado = idx_idioma
	aciertos_idioma_actual = 0
	pares_restantes_idioma.clear()
	_actualizar_cuadros_idioma(idx_idioma, 0)

	var nombre_idioma: String = idiomas_seleccionados[idx_idioma]
	var lista_base: Array = base_idiomas.get(nombre_idioma, [])
	for item in lista_base:
		pares_restantes_idioma.append(item)
	pares_restantes_idioma.shuffle()

func _cargar_ronda_idioma_actual() -> void:
	if contenedor_fichas == null:
		return
	for hijo in contenedor_fichas.get_children():
		hijo.queue_free()

	if indice_idioma_evaluado >= idiomas_seleccionados.size():
		_cerrar_fase_idiomas()
		return

	if pares_restantes_idioma.is_empty():
		_registrar_resultado_idioma_actual()
		if indice_idioma_evaluado + 1 < idiomas_seleccionados.size():
			_preparar_idioma_evaluacion(indice_idioma_evaluado + 1)
			actualizar_estado()
			_cargar_ronda_idioma_actual()
		else:
			_cerrar_fase_idiomas()
		return

	var par_actual: Dictionary = pares_restantes_idioma[0]
	var palabra_extranjera: String = str(par_actual.get("palabra", ""))
	var traduccion_correcta: String = str(par_actual.get("espanol", ""))

	var candidatos_es: Array[String] = [traduccion_correcta]
	var lista_idioma: Array = base_idiomas.get(idiomas_seleccionados[indice_idioma_evaluado], [])
	var extras: Array[String] = []
	for item in lista_idioma:
		var esp: String = str(item.get("espanol", ""))
		if esp != "" and esp != traduccion_correcta and not (esp in extras):
			extras.append(esp)
	extras.shuffle()
	for e in extras:
		if candidatos_es.size() < 4:
			candidatos_es.append(e)
	candidatos_es.shuffle()

	contenedor_fichas.columns = _obtener_cols_validas()
	contenedor_fichas.add_theme_constant_override("h_separation", separacion_cuadricula)
	contenedor_fichas.add_theme_constant_override("v_separation", separacion_cuadricula)
	contenedor_fichas.scale = Vector2(escala_cuadricula, escala_cuadricula)

	var tarjeta_palabra := PanelContainer.new()
	var estilo_guia := StyleBoxFlat.new()
	estilo_guia.bg_color = Color("#163331")
	estilo_guia.border_color = Color("#6EC6B8")
	estilo_guia.set_border_width_all(1)
	estilo_guia.set_corner_radius_all(6)
	estilo_guia.set_content_margin_all(8)
	tarjeta_palabra.add_theme_stylebox_override("panel", estilo_guia)
	tarjeta_palabra.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tarjeta_palabra.custom_minimum_size = Vector2(ancho_ficha, 48)

	var lbl_palabra := Label.new()
	lbl_palabra.text = "Palabra: " + palabra_extranjera + "\n(Arrastra su traducción)"
	lbl_palabra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_palabra.add_theme_font_size_override("font_size", tamano_fuente_fichas)
	lbl_palabra.add_theme_color_override("font_color", Color("#A8F0E2"))
	tarjeta_palabra.add_child(lbl_palabra)
	contenedor_fichas.add_child(tarjeta_palabra)

	for esp_op in candidatos_es:
		var es_correcta: bool = (esp_op == traduccion_correcta)
		var ficha := FichaArrastrable.new()
		ficha.texto_ficha = esp_op
		ficha.puntos_opcion = 1 if es_correcta else 0
		ficha.ancho_ficha = ancho_ficha
		ficha.tamano_fuente = tamano_fuente_fichas
		ficha.interlineado = interlineado_arrastre
		ficha.es_arrastrable = func() -> bool: return interaccion_activa
		ficha.ficha_soltada.connect(_on_ficha_idioma_soltada)
		contenedor_fichas.add_child(ficha)

func _on_ficha_idioma_soltada(puntos_opcion: int, _texto_ficha: String, posicion_global: Vector2) -> void:
	if not fase_idiomas_activa or modo_seleccion_idiomas:
		return
	if not _esta_sobre_hoja(posicion_global):
		return
	if pares_restantes_idioma.is_empty():
		return

	if puntos_opcion > 0:
		aciertos_idioma_actual += 1
		puntaje_total += 1
		_actualizar_cuadros_idioma(indice_idioma_evaluado, aciertos_idioma_actual)

	pares_restantes_idioma.remove_at(0)
	_cargar_ronda_idioma_actual()

func _registrar_resultado_idioma_actual() -> void:
	var nombre_idioma: String = idiomas_seleccionados[indice_idioma_evaluado]
	resumen_idiomas.append("%s: %d/4" % [nombre_idioma, aciertos_idioma_actual])
	_escribir_en_zona_hoja("idiomas", " | ".join(resumen_idiomas))

func _cerrar_fase_idiomas() -> void:
	fase_idiomas_activa = false
	_finalizar_mision()

func _on_ficha_soltada(puntos_opcion: int, texto_ficha: String, posicion_global: Vector2) -> void:
	if not interaccion_activa:
		return
	if fase_idiomas_activa:
		_on_ficha_idioma_soltada(puntos_opcion, texto_ficha, posicion_global)
		return
	if indice_seccion >= secciones.size():
		return
	if not _esta_sobre_hoja(posicion_global):
		return

	var seccion_actual: Dictionary = secciones[indice_seccion]
	puntaje_total += puntos_opcion
	var texto_limpio: String = texto_ficha.replace("\n", " ")
	respuestas_elegidas.append(str(seccion_actual["titulo"]) + " (" + str(puntos_opcion) + " pts): " + texto_limpio)

	var clave_zona: String = str(seccion_actual.get("zona", ""))
	_escribir_en_zona_hoja(clave_zona, texto_limpio)

	indice_seccion += 1

	if indice_seccion >= secciones.size():
		_iniciar_fase_idiomas()
		return

	actualizar_estado()
	cargar_fichas_seccion()

func _escribir_en_zona_hoja(clave_zona: String, texto: String) -> void:
	if clave_zona == "" or not zonas_por_clave.has(clave_zona):
		return
	var label_zona: Label = zonas_por_clave[clave_zona] as Label
	if label_zona != null:
		label_zona.text = texto
		label_zona.clip_contents = true
		label_zona.max_lines_visible = max_lineas_por_zona
		label_zona.add_theme_font_size_override("font_size", tamano_fuente_zonas)
		label_zona.add_theme_constant_override("line_spacing", interlineado_zonas)
		_aplicar_color_a_zona(clave_zona, label_zona)

func _esta_sobre_hoja(pos_global: Vector2) -> bool:
	var rect_hoja: Rect2 = _obtener_rect_hoja()
	return rect_hoja.has_point(pos_global)

func _obtener_rect_hoja() -> Rect2:
	var tex_rect: TextureRect = get_node_or_null("TextureRect") as TextureRect
	if tex_rect != null:
		return tex_rect.get_global_rect()
	return get_global_rect()

func _obtener_mensaje_cierre(puntos: int, max_puntos: int) -> String:
	var ratio: float = float(puntos) / float(max(1, max_puntos))
	if ratio >= 0.8:
		return "Enfoque analítico y con evidencia muy claro."
	elif ratio >= 0.5:
		return "Buena base pero puedes reforzar más los resultados."
	return "Puntaje bajo, intenta elegir opciones más acordes al perfil."

func _obtener_puntaje_maximo() -> int:
	return 1 + secciones.size() * 2 + 8

func _finalizar_mision() -> void:
	if estado_label != null:
		estado_label.visible = false
	if contenedor_fichas != null:
		for hijo in contenedor_fichas.get_children():
			hijo.queue_free()
	if anuncio_final != null:
		var max_puntos: int = _obtener_puntaje_maximo()
		var estilo_caja := StyleBoxFlat.new()
		estilo_caja.bg_color = color_fondo_anuncio_final
		estilo_caja.border_color = color_borde_anuncio_final
		estilo_caja.set_border_width_all(2)
		estilo_caja.set_corner_radius_all(10)
		estilo_caja.set_content_margin_all(12)

		anuncio_final.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		anuncio_final.clip_contents = true
		anuncio_final.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		anuncio_final.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		anuncio_final.add_theme_stylebox_override("normal", estilo_caja)
		anuncio_final.add_theme_color_override("font_color", color_texto_anuncio_final)
		anuncio_final.add_theme_font_size_override("font_size", 12)
		anuncio_final.add_theme_constant_override("line_spacing", 2)

		var ancho_hoja: float = _obtener_rect_hoja().size.x - 24.0
		if ancho_hoja > 80.0:
			anuncio_final.custom_minimum_size.x = float(min(anuncio_final.size.x, ancho_hoja))

		var cierre: String = _obtener_mensaje_cierre(puntaje_total, max_puntos)
		anuncio_final.text = "Misión Completada, Buen trabajo\nPuntaje: %d / %d\n%s" % [puntaje_total, max_puntos, cierre]
		anuncio_final.visible = true


class FichaArrastrable:
	extends Button

	signal ficha_soltada(puntos_opcion: int, texto_ficha: String, posicion_global: Vector2)

	var texto_ficha: String = ""
	var puntos_opcion: int = 0
	var ancho_ficha: float = 200.0
	var tamano_fuente: int = 10
	var interlineado: int = -3
	var es_arrastrable: Callable = func() -> bool: return true

	var _arrastrando: bool = false
	var _hubo_arrastre: bool = false
	var _pos_inicio_mouse: Vector2 = Vector2.ZERO
	var _fantasma: Label = null
	var _estilo_arrastre: StyleBoxFlat = null

	func _ready() -> void:
		text = texto_ficha
		autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		custom_minimum_size = Vector2(ancho_ficha, 56)
		add_theme_font_size_override("font_size", tamano_fuente)
		add_theme_constant_override("line_spacing", interlineado)
		_aplicar_estilo_ficha()

	func _aplicar_estilo_ficha() -> void:
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color("#2B3030")
		normal.border_color = Color("#4B5756")
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(6)
		normal.set_content_margin_all(7)

		var hover := normal.duplicate()
		hover.bg_color = Color("#344442")
		hover.border_color = Color("#6EC6B8")

		var pressed := normal.duplicate()
		pressed.bg_color = Color("#1B3B38")
		pressed.border_color = Color("#8CE0D0")

		_estilo_arrastre = normal.duplicate()
		_estilo_arrastre.bg_color = Color("#183835")
		_estilo_arrastre.border_color = Color("#8CE0D0")
		_estilo_arrastre.set_border_width_all(2)

		add_theme_stylebox_override("normal", normal)
		add_theme_stylebox_override("hover", hover)
		add_theme_stylebox_override("pressed", pressed)
		add_theme_color_override("font_color", Color("#EEF4F2"))
		add_theme_color_override("font_hover_color", Color("#FFFFFF"))

	func _gui_input(event: InputEvent) -> void:
		if not es_arrastrable.call():
			return

		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pos_inicio_mouse = get_global_mouse_position()
				_hubo_arrastre = false
				_iniciar_arrastre()
				accept_event()
			elif _arrastrando:
				var pos_final: Vector2 = get_global_mouse_position()
				_terminar_arrastre(pos_final, _hubo_arrastre)
				accept_event()
		elif event is InputEventMouseMotion and _arrastrando:
			var pos_actual: Vector2 = get_global_mouse_position()
			if pos_actual.distance_to(_pos_inicio_mouse) >= 16.0:
				_hubo_arrastre = true
			if _fantasma != null:
				_fantasma.global_position = pos_actual + Vector2(12, 12)
			accept_event()

	func _iniciar_arrastre() -> void:
		_arrastrando = true
		modulate = Color(1, 1, 1, 0.55)
		if _estilo_arrastre != null:
			add_theme_stylebox_override("normal", _estilo_arrastre)

		var raiz: Control = get_tree().current_scene as Control
		if raiz == null:
			return

		_fantasma = Label.new()
		_fantasma.text = texto_ficha
		_fantasma.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_fantasma.custom_minimum_size = Vector2(ancho_ficha, 0)
		_fantasma.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_fantasma.add_theme_font_size_override("font_size", tamano_fuente)
		_fantasma.add_theme_constant_override("line_spacing", interlineado)
		_fantasma.add_theme_constant_override("paragraph_spacing", 0)
		_fantasma.add_theme_color_override("font_color", Color("#A8F0E2"))
		_fantasma.mouse_filter = Control.MOUSE_FILTER_IGNORE
		raiz.add_child(_fantasma)
		_fantasma.global_position = get_global_mouse_position() + Vector2(12, 12)

	func _terminar_arrastre(pos_global: Vector2, valido: bool) -> void:
		_arrastrando = false
		modulate = Color(1, 1, 1, 1)
		_aplicar_estilo_ficha()
		if _fantasma != null:
			_fantasma.queue_free()
			_fantasma = null
		if valido:
			emit_signal("ficha_soltada", puntos_opcion, texto_ficha, pos_global)
