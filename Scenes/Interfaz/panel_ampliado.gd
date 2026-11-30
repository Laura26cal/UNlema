extends CanvasLayer

signal dato_elegido(dato: Dictionary)
signal dato_eliminado(dato: Dictionary)
signal panel_cerrado

const COLORES_ELIMINAR := {
	"normal": Color("B23A48"),
	"hover": Color("C94F5D"),
	"pressed": Color("8E2C38"),
}

const SHADER_BRILLO := """
shader_type canvas_item;

uniform vec4 color_borde : source_color = vec4(1.0, 0.9, 0.4, 1.0);
uniform float brillo : hint_range(0.0, 1.0) = 0.35;
uniform float pulso : hint_range(0.0, 1.0) = 0.15;
uniform float grosor = 2.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE * grosor;
	float vecino = 0.0;
	vecino = max(vecino, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
	vecino = max(vecino, texture(TEXTURE, UV - vec2(px.x, 0.0)).a);
	vecino = max(vecino, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
	vecino = max(vecino, texture(TEXTURE, UV - vec2(0.0, px.y)).a);
	float onda = 0.5 + 0.5 * sin(TIME * 5.0);
	vec3 rgb = c.rgb + vec3(brillo + pulso * onda) * c.a;
	if (c.a < 0.1 && vecino > 0.5) {
		COLOR = vec4(color_borde.rgb, color_borde.a * (0.7 + 0.3 * onda));
	} else {
		COLOR = vec4(rgb, c.a);
	}
}
"""

var material_brillo: ShaderMaterial

var estilos_guardar: Dictionary = {}
var estilos_eliminar: Dictionary = {}

const AREA_DOC := Rect2(0, 4, 640, 228)   # zona de la pantalla donde se centra el dibujo

@onready var contenedor: Control = $Documento
@onready var titulo: Label = $CajaTexto/Titulo
@onready var texto: RichTextLabel = $CajaTexto/Texto
@onready var guardar: Button = $CajaTexto/Guardar
@onready var cerrar: Button = $Cerrar
@onready var ayuda: Label = $Ayuda

var datos: Dictionary = {}
var zonas: Dictionary = {}      # nombre de la zona -> TextureButton
var info: Dictionary = {}       # nombre de la zona -> dato del JSON
var elegida: String = ""
var guardados: Array = []       # ids guardados (T35 lo pasará a la libreta)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("panel_ampliado")
	visible = false
	cerrar.pressed.connect(cerrar_panel)
	guardar.pressed.connect(_guardar_elegida)
	var f := FileAccess.open("res://Scripts/Datos/mision1.json", FileAccess.READ)
	datos = JSON.parse_string(f.get_as_text())
	_preparar_botones()
	_crear_material_brillo()


func _crear_material_brillo() -> void:
	var sh := Shader.new()
	sh.code = SHADER_BRILLO
	material_brillo = ShaderMaterial.new()
	material_brillo.shader = sh
	material_brillo.set_shader_parameter("brillo", 0.05)   # más claro
	material_brillo.set_shader_parameter("pulso", 0.1)   # late más fuerte
	material_brillo.set_shader_parameter("grosor", 1.0)   # borde más grueso



func abrir(tipo: String) -> void:
	for hijo in contenedor.get_children():
		hijo.queue_free()
	zonas.clear()
	info.clear()
	elegida = ""

	var escena: PackedScene = load("res://Scenes/Documentos/Documento_%s.tscn" % tipo)
	var doc: Control = escena.instantiate()
	contenedor.add_child(doc)
	var tam: Vector2 = doc.get_combined_minimum_size()
	contenedor.position = Vector2(
		(640 - tam.x) / 2,
		AREA_DOC.position.y + (AREA_DOC.size.y - tam.y) / 2)

	for d in datos[tipo]:
		info[String(d["zona"])] = d

	for hijo in doc.get_children():
		var id := String(hijo.name)
		if hijo is TextureButton and info.has(id):
			var mascara := BitMap.new()
			mascara.create_from_image_alpha(hijo.texture_normal.get_image())
			hijo.texture_click_mask = mascara      # solo responde donde hay píxeles
			hijo.pressed.connect(_elegir.bind(id))
			zonas[id] = hijo

	titulo.text = ""
	texto.text = "Elige una parte del documento para leerla."
	guardar.visible = false
	_actualizar()
	visible = true
	get_tree().paused = true

func _elegir(id: String) -> void:
	elegida = id
	var d: Dictionary = info[id]
	titulo.text = d["titulo"]
	texto.text = d["texto"]
	guardar.visible = true
	_pintar_boton(d["id"] in guardados)
	_actualizar()

func _guardar_elegida() -> void:
	if elegida == "":
		return
	var d: Dictionary = info[elegida]
	if d["id"] in guardados:
		guardados.erase(d["id"])
		dato_eliminado.emit(d)
		_pintar_boton(false)
	else:
		guardados.append(d["id"])
		dato_elegido.emit(d)
		_pintar_boton(true)
	_actualizar()

func _actualizar() -> void:
	for id in zonas:
		var z: TextureButton = zonas[id]
		if id == elegida:
			z.material = material_brillo
			z.modulate = Color.WHITE
			z.z_index = 1                      # se dibuja por encima de los vecinos
		else:
			z.material = null
			z.z_index = 0
			if info[id]["id"] in guardados:
				z.modulate = Color(0.65, 0.65, 0.65)
			else:
				z.modulate = Color.WHITE

func cerrar_panel() -> void:
	visible = false
	get_tree().paused = false
	panel_cerrado.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo() and event.keycode == KEY_O:
		abrir("folleto")                    # SOLO PARA PROBAR: bórralo antes del commit
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		cerrar_panel()
		get_viewport().set_input_as_handled()
		

func _preparar_botones() -> void:
	for estado in ["normal", "hover", "pressed"]:
		var original := guardar.get_theme_stylebox(estado) as StyleBoxFlat
		if original == null:
			return
		estilos_guardar[estado] = original
		var rojo := original.duplicate() as StyleBoxFlat
		rojo.bg_color = COLORES_ELIMINAR[estado]
		estilos_eliminar[estado] = rojo

func _pintar_boton(eliminar: bool) -> void:
	guardar.text = "Eliminar" if eliminar else "Guardar"
	var estilos: Dictionary = estilos_eliminar if eliminar else estilos_guardar
	for estado in estilos:
		guardar.add_theme_stylebox_override(estado, estilos[estado])
