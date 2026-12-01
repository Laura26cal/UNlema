extends CanvasLayer

signal respuesta_confirmada(puntuacion: int, indice_opcion: int)

@onready var interview_panel: Control = $InterviewPanel
@onready var title_label: Label = $InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Header/TitleLabel
@onready var progress_label: Label = $InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Header/ProgressLabel
@onready var question_label: RichTextLabel = $InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/QuestionPanel/QuestionLabel
@onready var instructions_label: Label = $InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/InstructionsLabel

@onready var answer_buttons: Array[Button] = [
	$InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AnswersGrid/AnswerA,
	$InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AnswersGrid/AnswerB,
	$InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AnswersGrid/AnswerC,
	$InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AnswersGrid/AnswerD
]

@onready var answer_labels: Array[Label] = [
	$InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AnswersGrid/AnswerA/MarginContainer/Label,
	$InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AnswersGrid/AnswerB/MarginContainer/Label,
	$InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AnswersGrid/AnswerC/MarginContainer/Label,
	$InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AnswersGrid/AnswerD/MarginContainer/Label
]

var selected_index: int = 0
var question_active: bool = false
var current_question: Dictionary = {}


func _ready() -> void:
	interview_panel.hide()

	for i in range(answer_buttons.size()):
		answer_buttons[i].pressed.connect(_on_answer_clicked.bind(i))


# Recibe los datos de una pregunta y los muestra.
func mostrar_pregunta(datos: Dictionary, numero: int, total: int) -> void:
	current_question = datos
	selected_index = 0

	title_label.text = "ENTREVISTA LABORAL"
	progress_label.text = "Pregunta %d de %d" % [numero, total]
	question_label.text = datos["pregunta"]

	var opciones: Array = datos["opciones"]

	for i in range(4):
		answer_labels[i].text = opciones[i]["texto"]

	question_active = true
	interview_panel.show()
	actualizar_seleccion()


# Procesa la navegación y confirmación mediante teclado.
func _unhandled_input(event: InputEvent) -> void:
	if not question_active:
		return

	if event.is_action_pressed("interview_up"):
		if selected_index >= 2:
			selected_index -= 2

	elif event.is_action_pressed("interview_down"):
		if selected_index < 2:
			selected_index += 2

	elif event.is_action_pressed("interview_left"):
		if selected_index % 2 == 1:
			selected_index -= 1

	elif event.is_action_pressed("interview_right"):
		if selected_index % 2 == 0:
			selected_index += 1

	elif event.is_action_pressed("interact"):
		confirmar_respuesta()

	else:
		return

	actualizar_seleccion()
	get_viewport().set_input_as_handled()


# Actualiza visualmente la opción seleccionada.
func actualizar_seleccion() -> void:
	for i in range(answer_buttons.size()):
		if i == selected_index:
			answer_buttons[i].modulate = Color(0.65, 0.85, 1.0)
		else:
			answer_buttons[i].modulate = Color.WHITE


# Se ejecuta cuando el jugador hace clic sobre una respuesta.
func _on_answer_clicked(indice: int) -> void:
	if not question_active:
		return

	selected_index = indice
	actualizar_seleccion()
	confirmar_respuesta()


# Registra la respuesta y devuelve su puntuación.
func confirmar_respuesta() -> void:
	if not question_active:
		return

	question_active = false

	var opciones: Array = current_question["opciones"]
	var puntuacion: int = opciones[selected_index]["valor"]

	respuesta_confirmada.emit(puntuacion, selected_index)


# Oculta la interfaz cuando termina la actividad.
func cerrar_entrevista() -> void:
	question_active = false
	interview_panel.hide()
	
	
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and not question_active:
		var pregunta_prueba = {
			"pregunta": "¿Cómo actuarías si recibes una tarea urgente que no sabes realizar?",
			"opciones": [
				{"texto": "Intentaría resolverla sin pedir ayuda.", "valor": 0},
				{"texto": "Buscaría recursos y orientación de un compañero con experiencia.", "valor": 2},
				{"texto": "Esperaría hasta que mi supervisor estuviera disponible.", "valor": 1},
				{"texto": "Delegaría la tarea para evitar cometer errores.", "valor": 1}
			]
		}

		mostrar_pregunta(pregunta_prueba, 1, 3)
