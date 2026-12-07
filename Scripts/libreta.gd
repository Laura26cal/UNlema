extends Node

signal item_agregado(item: ItemInfo)
signal libreta_llena
signal libreta_cambio
signal mision_1_completada

const PUNTOS_MISION_1 := ["carteles", "folletos", "noticias"]

var max_espacios := 3      # misión 1: la libreta tiene 3 espacios (según el documento de mecánicas)
var limite_activo := true
var items: Array[ItemInfo] = []

var puntos_visitados: Array[String] = []
var mision_1_cerrada := false
var bonus_hoja_de_vida := 0

func tiene(id: String) -> bool:
	for it in items:
		if it.id == id:
			return true
	return false

func agregar(item: ItemInfo) -> bool:
	if tiene(item.id):
		return false
	if limite_activo and items.size() >= max_espacios:
		libreta_llena.emit()
		return false
	items.append(item)
	item_agregado.emit(item)
	libreta_cambio.emit()
	return true

func quitar(id: String) -> bool:
	if mision_1_cerrada:
		return false
	for i in items.size():
		if items[i].id == id:
			items.remove_at(i)
			libreta_cambio.emit()
			return true
	return false

func items_de_tipo(tipos: Array) -> Array[ItemInfo]:
	var r: Array[ItemInfo] = []
	for it in items:
		if it.tipo in tipos:
			r.append(it)
	return r

func registrar_visita(punto: String) -> void:
	if punto != "" and punto not in puntos_visitados:
		puntos_visitados.append(punto)

func mision_1_lista() -> bool:
	for p in PUNTOS_MISION_1:
		if p not in puntos_visitados:
			return false
	return true

func cerrar_mision_1() -> void:
	var total := 0
	for it in items_de_tipo(["cartel", "folleto", "noticia"]):
		total += it.valor
	if total >= 6:
		bonus_hoja_de_vida = 2
	elif total >= 3:
		bonus_hoja_de_vida = 1
	else:
		bonus_hoja_de_vida = 0
	limite_activo = false
	mision_1_cerrada = true
	libreta_cambio.emit()
	mision_1_completada.emit()
