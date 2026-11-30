extends Node2D

@onready var dialogue_panel = $DialogueLayer/DialogueUI/DialoguePanel
@onready var name_label = $DialogueLayer/DialogueUI/DialoguePanel/MarginContainer/VBoxContainer/NameLabel
@onready var dialogue_text = $DialogueLayer/DialogueUI/DialoguePanel/MarginContainer/VBoxContainer/DialogueText
@onready var continue_label = $DialogueLayer/DialogueUI/DialoguePanel/MarginContainer/VBoxContainer/ContinueLabel

var dialogue_active := false
var dialogue_index := 0

var current_npc = null
var dialogue_lines: Array[String] = []


func _ready() -> void:
	dialogue_panel.hide()

	# Buscar todos los NPC de esta escena y conectar sus señales.
	var npcs = get_tree().get_nodes_in_group("npcs")

	for npc in npcs:
		if not npc.iniciar_conversacion.is_connected(_on_npc_iniciar_conversacion):
			npc.iniciar_conversacion.connect(_on_npc_iniciar_conversacion)

	# Ubicar al jugador en el punto de entrada correspondiente.
	if get_tree().has_meta("punto_entrada"):
		var nombre_punto: String = get_tree().get_meta("punto_entrada")
		get_tree().remove_meta("punto_entrada")

		var marcador = find_child(nombre_punto, true, false)

		if marcador and has_node("Player"):
			$Player.global_position = marcador.global_position


func _on_npc_iniciar_conversacion(npc) -> void:
	if dialogue_active:
		return

	current_npc = npc
	dialogue_lines = npc.dialogos
	dialogue_index = 0

	if dialogue_lines.is_empty():
		return

	dialogue_active = true
	name_label.text = npc.nombre_npc
	continue_label.text = "Presiona E para continuar"

	dialogue_panel.show()
	mostrar_dialogo()


func mostrar_dialogo() -> void:
	dialogue_text.text = dialogue_lines[dialogue_index]


func avanzar_dialogo() -> void:
	dialogue_index += 1

	if dialogue_index < dialogue_lines.size():
		mostrar_dialogo()
	else:
		finalizar_dialogo()


func finalizar_dialogo() -> void:
	dialogue_active = false
	dialogue_panel.hide()
	current_npc = null
	dialogue_lines.clear()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and dialogue_active:
		avanzar_dialogo()
		get_viewport().set_input_as_handled()
