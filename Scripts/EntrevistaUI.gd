extends CanvasLayer

signal respuesta_confirmada(
	puntuacion: int,
	indice_opcion: int,
	retroalimentacion: String
)

signal continuar_solicitado
signal iniciar_minijuego_respiracion

@onready var score_label: Label = $InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Header/ScoreLabel
@onready var answers_grid: GridContainer = $InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AnswersGrid

var esperando_retroalimentacion: bool = false
var esperando_continuar: bool = false

@onready var interview_panel: Control = $InterviewPanel
@onready var title_label: Label = $InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Header/TitleLabel
@onready var progress_label: Label = $InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Header/ProgressLabel
@onready var question_label: RichTextLabel = $InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/QuestionPanel/QuestionLabel
@onready var instructions_label: Label = $InterviewPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/InstructionsLabel

@onready var respirar_button: Button = $InterviewPanel/RespirarButton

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
	respirar_button.pressed.connect(_on_respirar_button_pressed)

	for i in range(answer_buttons.size()):
		answer_buttons[i].pressed.connect(_on_answer_clicked.bind(i))


# Recibe los datos de una pregunta y los muestra.
func mostrar_pregunta(datos: Dictionary, numero: int, total: int) -> void:
	current_question = datos
	selected_index = 0
	
	esperando_retroalimentacion = false

	answers_grid.show()

	instructions_label.text = "Selecciona una respuesta y presiona E para confirmar"
	
	title_label.text = "ENTREVISTA LABORAL"
	progress_label.text = "Pregunta %d de %d" % [numero, total]
	question_label.text = datos["pregunta"]

	var opciones: Array = datos["opciones"].duplicate()
	opciones.shuffle()

	current_question["opciones"] = opciones

	for i in range(4):
		answer_labels[i].text = opciones[i]["texto"]
		answer_buttons[i].show()
		answer_buttons[i].disabled = false

	esperando_continuar = false
	question_active = true

	instructions_label.text = "Selecciona una respuesta y presiona E para confirmar"

	answers_grid.show()
	interview_panel.show()

	actualizar_seleccion()


# Procesa la navegación y confirmación mediante teclado.
func _unhandled_input(event: InputEvent) -> void:

	# Si estamos mostrando retroalimentación,
	# E permite avanzar a la siguiente pregunta.
	if esperando_retroalimentacion:

		if event.is_action_pressed("interact"):
			esperando_retroalimentacion = false
			continuar_solicitado.emit()
			get_viewport().set_input_as_handled()

			return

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
	var retroalimentacion: String = opciones[selected_index]["retroalimentacion"]

	respuesta_confirmada.emit(
		puntuacion,
		selected_index,
		retroalimentacion
	)

# Oculta la interfaz cuando termina la actividad.
func cerrar_entrevista() -> void:
	question_active = false
	esperando_continuar = false
	interview_panel.hide()
	

func actualizar_puntuacion(puntos: int, ultima_puntuacion: int) -> void:
	score_label.text = "%d/10" % puntos

	if ultima_puntuacion == 2:
		score_label.add_theme_color_override("font_color", Color.GREEN)
	elif ultima_puntuacion == 1:
		score_label.add_theme_color_override("font_color", Color.YELLOW)
	else:
		score_label.add_theme_color_override("font_color", Color.RED)
		
func reiniciar_puntuacion() -> void:
	score_label.text = "0/10"
	score_label.add_theme_color_override("font_color", Color.BLACK)

func mostrar_retroalimentacion(mensaje: String) -> void:

	answers_grid.hide()

	question_label.text = mensaje

	instructions_label.text = "Presiona E para continuar"

	esperando_retroalimentacion = true

func _on_respirar_button_pressed() -> void:
	iniciar_minijuego_respiracion.emit()
