extends CanvasLayer
# Interfaz visual de la libreta. Los datos viven en el autoload "Libreta" (libreta.gd).
# Va en el nodo raíz (CanvasLayer) de Scenes/Interfaz/Libreta.tscn.
#
# libreta.png mide 300x190 y tiene renglones cada 16 px.
# Hoja izquierda: x 26..137  ·  Hoja derecha: x 151..262
# El marcador azul ocupa la parte de arriba de la hoja derecha (hasta y≈44),
# por eso el texto de la derecha empieza en y=48.

const FILA := 16
const TINTA := Color("3b2218")          # café oscuro, como los renglones
const TINTA_SUAVE := Color("3b2218", 0.55)
const RESALTE := Color("ac3232", 0.22)  # rojo de la portada, transparente
const ROJO := Color("ac3232")

var pagina_izq: VBoxContainer
var pagina_der: VBoxContainer
var detalle: RichTextLabel
var boton_eliminar: Button
var flecha_arriba: Button
var flecha_abajo: Button
var seleccion_id := ""
var linea_actual := 0                    # primera línea visible del texto de la derecha
const FILAS_TEXTO := 7                   # renglones disponibles para el texto
const TAM_TEXTO := 7                     # tamaño de letra del texto (cabe mejor en el renglón)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Por encima del diálogo (capa 1), que tiene un Control a pantalla completa
	# y se "comería" los clics; por debajo del PanelAmpliado (capa 10).
	layer = 5
	visible = false
	Global.libreta_abierta = false

	_preparar_paginas()
	_crear_oscuro()
	_crear_detalle()
	_crear_boton_eliminar()
	_crear_flechas()

	Libreta.libreta_cambio.connect(_refrescar)
	_refrescar()


# ---------- construcción ----------

func _preparar_paginas() -> void:
	pagina_izq = find_child("PaginaIzq", true, false) as VBoxContainer
	pagina_der = find_child("PaginaDer", true, false) as VBoxContainer
	if pagina_izq != null and pagina_der != null:
		_acomodar_paginas()
		return

	push_warning("libreta_ui: no encontré PaginaIzq/PaginaDer en '%s'; creo unas de reemplazo." % name)
	var fondo := find_child("Fondo", true, false) as Control
	if fondo == null:
		fondo = Control.new()
		fondo.name = "Fondo"
		fondo.set_anchors_preset(Control.PRESET_CENTER)
		fondo.position = Vector2(170, 85)
		fondo.size = Vector2(300, 190)
		add_child(fondo)
		var cuaderno := ColorRect.new()
		cuaderno.color = Color(0.93, 0.88, 0.75)
		cuaderno.set_anchors_preset(Control.PRESET_FULL_RECT)
		cuaderno.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fondo.add_child(cuaderno)
	if pagina_izq == null:
		pagina_izq = VBoxContainer.new()
		pagina_izq.name = "PaginaIzq"
		fondo.add_child(pagina_izq)
	if pagina_der == null:
		pagina_der = VBoxContainer.new()
		pagina_der.name = "PaginaDer"
		fondo.add_child(pagina_der)
	_acomodar_paginas()


func _acomodar_paginas() -> void:
	# Las páginas se acomodan por código para que los renglones coincidan con el dibujo.
	pagina_izq.position = Vector2(30, FILA)
	pagina_izq.size = Vector2(104, FILA * 10)
	pagina_izq.add_theme_constant_override("separation", 0)
	pagina_izq.clip_contents = true

	pagina_der.position = Vector2(155, FILA * 3)      # debajo del marcador
	pagina_der.size = Vector2(92, FILA * FILAS_TEXTO)
	pagina_der.add_theme_constant_override("separation", 0)
	pagina_der.clip_contents = true


func _crear_oscuro() -> void:
	# Oscurece el juego detrás de la libreta
	var oscuro := ColorRect.new()
	oscuro.color = Color(0, 0, 0, 0.5)
	oscuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	oscuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(oscuro)
	move_child(oscuro, 0)


func _crear_detalle() -> void:
	detalle = RichTextLabel.new()
	detalle.bbcode_enabled = true
	detalle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Sin scroll por píxeles (cortaba las letras con los renglones):
	# el texto avanza de a una línea completa con la rueda o las flechitas.
	detalle.scroll_active = false
	detalle.add_theme_font_size_override("normal_font_size", TAM_TEXTO)
	detalle.add_theme_font_size_override("bold_font_size", TAM_TEXTO)
	detalle.add_theme_color_override("default_color", TINTA)
	detalle.add_theme_constant_override("line_separation", _separacion_para_renglon())
	detalle.gui_input.connect(_rueda_en_texto)
	pagina_der.add_child(detalle)


func _separacion_para_renglon() -> int:
	# Mide cuánto ocupa de verdad una línea de texto y calcula el espacio extra
	# para que cada línea caiga justo en un renglón (16 px).
	var medidor := RichTextLabel.new()
	medidor.size = Vector2(200, 100)
	medidor.add_theme_font_size_override("normal_font_size", TAM_TEXTO)
	medidor.text = "A\nA\nA\nA"
	add_child(medidor)
	var paso := medidor.get_content_height() / 4.0
	medidor.queue_free()
	if paso <= 0.0:
		return 4
	return clampi(FILA - roundi(paso), -4, 8)


func _crear_boton_eliminar() -> void:
	boton_eliminar = Button.new()
	boton_eliminar.text = "Eliminar"
	boton_eliminar.focus_mode = Control.FOCUS_NONE
	boton_eliminar.clip_text = true
	boton_eliminar.custom_minimum_size = Vector2(46, 14)
	boton_eliminar.size = Vector2(46, 14)
	boton_eliminar.position = Vector2(212, 161)       # dentro de la hoja derecha, sobre el último renglón
	boton_eliminar.add_theme_font_size_override("font_size", 7)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		boton_eliminar.add_theme_color_override(c, Color.WHITE)
	var normal := _estilo_boton(ROJO)
	boton_eliminar.add_theme_stylebox_override("normal", normal)
	boton_eliminar.add_theme_stylebox_override("hover", _estilo_boton(Color("c94f5d")))
	boton_eliminar.add_theme_stylebox_override("pressed", _estilo_boton(Color("8e2c38")))
	boton_eliminar.add_theme_stylebox_override("focus", normal)
	boton_eliminar.pressed.connect(_eliminar_seleccion)
	boton_eliminar.visible = false
	pagina_izq.get_parent().add_child(boton_eliminar)


func _estilo_boton(color: Color) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = color
	e.set_corner_radius_all(2)
	e.content_margin_left = 3
	e.content_margin_right = 3
	e.content_margin_top = 0
	e.content_margin_bottom = 0
	return e


func _crear_flechas() -> void:
	flecha_arriba = _crear_flecha(true, Vector2(249, FILA * 3))
	flecha_abajo = _crear_flecha(false, Vector2(249, FILA * 3 + FILA * FILAS_TEXTO - 12))


func _crear_flecha(hacia_arriba: bool, pos: Vector2) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(12, 12)
	b.size = Vector2(12, 12)
	b.position = pos
	var vacio := StyleBoxEmpty.new()
	for estado in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(estado, vacio)
	var tri := Polygon2D.new()
	tri.color = TINTA
	tri.polygon = PackedVector2Array([Vector2(2, 9), Vector2(10, 9), Vector2(6, 3)]) if hacia_arriba \
		else PackedVector2Array([Vector2(2, 3), Vector2(10, 3), Vector2(6, 9)])
	b.add_child(tri)
	b.pressed.connect(_desplazar.bind(-1 if hacia_arriba else 1))
	b.visible = false
	pagina_izq.get_parent().add_child(b)
	return b


# ---------- entrada ----------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("libreta"):
		_alternar()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		_alternar()
		get_viewport().set_input_as_handled()


func _alternar() -> void:
	# No abrir la libreta encima de un documento ampliado
	var panel := get_tree().get_first_node_in_group("panel_ampliado")
	if not visible and panel and panel.visible:
		return
	visible = not visible
	Global.libreta_abierta = visible     # idle.gd y walk.gd frenan al jugador
	if visible:
		_refrescar()


# ---------- contenido ----------

func _refrescar() -> void:
	for hijo in pagina_izq.get_children():
		hijo.queue_free()

	# Fila 0: título de la hoja
	var titulo := Label.new()
	if Libreta.limite_activo:
		titulo.text = "Datos  %d/%d" % [Libreta.items.size(), Libreta.max_espacios]
	else:
		titulo.text = "Datos"
	titulo.custom_minimum_size = Vector2(0, FILA)
	titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 9)
	titulo.add_theme_color_override("font_color", TINTA)
	pagina_izq.add_child(titulo)

	if not Libreta.tiene(seleccion_id):
		seleccion_id = ""

	# Sin datos: solo se avisa en la hoja izquierda; la derecha queda vacía
	if Libreta.items.is_empty():
		var vacio := Label.new()
		vacio.text = "No hay datos guardados"
		vacio.custom_minimum_size = Vector2(0, FILA)
		vacio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		vacio.add_theme_font_size_override("font_size", 8)
		vacio.add_theme_color_override("font_color", TINTA_SUAVE)
		vacio.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pagina_izq.add_child(vacio)

	for it in Libreta.items:
		pagina_izq.add_child(_crear_fila(it))

	_actualizar_detalle()


func _actualizar_detalle() -> void:
	detalle.text = ""
	boton_eliminar.visible = false
	flecha_arriba.visible = false
	flecha_abajo.visible = false
	if seleccion_id == "":
		return
	for it in Libreta.items:
		if it.id == seleccion_id:
			# El valor del dato nunca se muestra
			detalle.text = "[b]%s[/b]\n%s" % [it.titulo, it.texto]
			linea_actual = 0
			# Una vez cerrada la misión 1, los datos ya no se pueden eliminar
			boton_eliminar.visible = not Libreta.mision_1_cerrada
			_aplicar_desplazamiento()
			return


func _max_linea() -> int:
	return maxi(detalle.get_line_count() - FILAS_TEXTO, 0)


func _desplazar(pasos: int) -> void:
	linea_actual = clampi(linea_actual + pasos, 0, _max_linea())
	_aplicar_desplazamiento()


func _aplicar_desplazamiento() -> void:
	detalle.scroll_to_line(linea_actual)
	var maximo := _max_linea()
	flecha_arriba.visible = seleccion_id != "" and linea_actual > 0
	flecha_abajo.visible = seleccion_id != "" and linea_actual < maximo


func _rueda_en_texto(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_desplazar(-1)
			detalle.accept_event()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_desplazar(1)
			detalle.accept_event()


func _crear_fila(it: ItemInfo) -> Button:
	var b := Button.new()
	b.text = it.titulo
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, FILA)
	b.add_theme_font_size_override("font_size", 8)
	for color_nombre in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(color_nombre, TINTA)

	# Sin fondo gris: solo un resalte suave al pasar el mouse o al elegir
	var vacio := StyleBoxEmpty.new()
	var resalte := StyleBoxFlat.new()
	resalte.bg_color = RESALTE
	resalte.content_margin_left = 4
	vacio.content_margin_left = 4
	b.add_theme_stylebox_override("normal", resalte if it.id == seleccion_id else vacio)
	b.add_theme_stylebox_override("hover", resalte)
	b.add_theme_stylebox_override("pressed", resalte)
	b.add_theme_stylebox_override("focus", vacio)

	b.pressed.connect(_elegir.bind(it))
	return b


func _elegir(it: ItemInfo) -> void:
	seleccion_id = it.id
	_refrescar()


func _eliminar_seleccion() -> void:
	if seleccion_id == "":
		return
	# quitar() emite libreta_cambio y la libreta se redibuja sola
	Libreta.quitar(seleccion_id)
