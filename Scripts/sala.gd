extends Node2D

@onready var dialogue_panel = $DialogueLayer/DialogueUI/DialoguePanel
@onready var name_label = $DialogueLayer/DialogueUI/DialoguePanel/MarginContainer/VBoxContainer/NameLabel
@onready var dialogue_text = $DialogueLayer/DialogueUI/DialoguePanel/MarginContainer/VBoxContainer/DialogueText
@onready var continue_label = $DialogueLayer/DialogueUI/DialoguePanel/MarginContainer/VBoxContainer/ContinueLabel
@onready var player_state_machine: StateMachine = $Player/StateMachine
@onready var start_interview_dialog: ConfirmationDialog = get_node_or_null("StartInterviewDialog")

var dialogue_active := false
var dialogue_index := 0

var current_npc = null
var dialogue_lines: Array[String] = []

var tecla_a_anterior := false
var tecla_d_anterior := false
var tecla_e_anterior := false

var esperar_soltar_e := false
var opcion_seleccionada := "aceptar"

func _ready() -> void:
	dialogue_panel.hide()
	
	if start_interview_dialog != null:
		start_interview_dialog.confirmed.connect(_on_start_interview_confirmed)
		start_interview_dialog.canceled.connect(_on_start_interview_canceled)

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

	player_state_machine.change_to("Interactuar")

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

	# Comprobar si el diálogo que acaba de terminar
	# pertenece al entrevistador.
	if start_interview_dialog != null and current_npc != null and current_npc.nombre_npc == "Entrevistador":
		start_interview_dialog.title = "Entrevista laboral"
		start_interview_dialog.dialog_text = "¿Desea comenzar la entrevista?"
		start_interview_dialog.ok_button_text = "Aceptar"
		start_interview_dialog.cancel_button_text = "Rechazar"
		
		opcion_seleccionada = "aceptar"
		esperar_soltar_e = true
		
		start_interview_dialog.popup_centered()
		start_interview_dialog.get_ok_button().grab_focus()
		return

	# Si no es el entrevistador, finalizar normalmente.
	player_state_machine.change_to(
		player_state_machine.default_state.name
	)

	current_npc = null

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and dialogue_active:
		avanzar_dialogo()
		get_viewport().set_input_as_handled()

func _on_start_interview_confirmed() -> void:
	print("El jugador aceptó comenzar la entrevista.")

	# Por ahora, solamente restauramos el movimiento.
	# En el siguiente paso conectaremos aquí la interfaz de entrevista.
	player_state_machine.change_to(
		player_state_machine.default_state.name
	)

	current_npc = null


func _on_start_interview_canceled() -> void:
	print("El jugador rechazó comenzar la entrevista.")

	player_state_machine.change_to(
		player_state_machine.default_state.name
	)

	current_npc = null

func _process(_delta: float) -> void:
	if start_interview_dialog == null or not start_interview_dialog.visible:
		tecla_a_anterior = false
		tecla_d_anterior = false
		tecla_e_anterior = false
		return

	var tecla_a = Input.is_physical_key_pressed(KEY_A)
	var tecla_d = Input.is_physical_key_pressed(KEY_D)
	var tecla_e = Input.is_physical_key_pressed(KEY_E)

	# Evitar que la E que terminó el diálogo
	# confirme inmediatamente la entrevista.
	if esperar_soltar_e:
		if not tecla_e:
			esperar_soltar_e = false

		tecla_a_anterior = tecla_a
		tecla_d_anterior = tecla_d
		tecla_e_anterior = tecla_e
		return

	# A: seleccionar Aceptar.
	if tecla_a and not tecla_a_anterior:
		opcion_seleccionada = "aceptar"
		start_interview_dialog.get_ok_button().grab_focus()
		print("Seleccionando: Aceptar")

	# D: seleccionar Rechazar.
	if tecla_d and not tecla_d_anterior:
		opcion_seleccionada = "rechazar"
		start_interview_dialog.get_cancel_button().grab_focus()
		print("Seleccionando: Rechazar")

	# E: ejecutar la opción seleccionada.
	if tecla_e and not tecla_e_anterior:
		print("Confirmando selección: ", opcion_seleccionada)

		start_interview_dialog.hide()

		if opcion_seleccionada == "aceptar":
			_on_start_interview_confirmed()
		else:
			_on_start_interview_canceled()

	tecla_a_anterior = tecla_a
	tecla_d_anterior = tecla_d
	tecla_e_anterior = tecla_e
