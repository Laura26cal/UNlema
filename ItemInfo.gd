class_name ItemInfo
extends Resource

@export var id: String = ""
@export var tipo: String = ""          # "cartel", "folleto", "noticia", "nota", "pista"...
@export var titulo: String = ""
@export_multiline var texto: String = ""
@export var valor: int = 0             # SOLO misión 1 (el jugador no lo ve)
@export var imagen: Texture2D
