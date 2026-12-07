extends Area2D

@export var tipo: String = ""        # "folleto", "cartel" o "noticia"
@export var punto_id: String = ""    # lo usaremos después para la libreta

@onready var aviso: Label = $Aviso
var jugador_cerca := false

func _ready() -> void:
	aviso.text = "E"
	aviso.visible = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("jugador"):
		jugador_cerca = true
		aviso.visible = true

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("jugador"):
		jugador_cerca = false
		aviso.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if jugador_cerca and not Global.libreta_abierta and event.is_action_pressed("interact"):
		var panel = get_tree().get_first_node_in_group("panel_ampliado")
		if panel and not panel.visible:
			get_viewport().set_input_as_handled()
			if panel.abrir(tipo):
				Libreta.registrar_visita(punto_id)   # cuenta para cerrar la misión 1
