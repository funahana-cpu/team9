extends Node2D

const GRID_SIZE := 8   # 8×8 マスの数
const CELL_SIZE := 56  # 1マスの幅（8マスで448px）

@onready var board: Node2D = $Board #子ノードのBoardを変数boardに格納
@onready var piece_slots: Node2D = $PieceSlots

# ドラッグ中のピースを覚えておく変数
var dragging_piece: Node2D = null #マウスが何もつかんでいないとNULL
var drag_offset: Vector2 = Vector2.ZERO #ピースをつかんだ時の左上基準点とマウスカーソルのいちとの差分

func _ready() -> void: #シーン実行で一度だけ呼ばれる
	board.position = (get_viewport_rect().size - Vector2(GRID_SIZE * CELL_SIZE, GRID_SIZE * CELL_SIZE)) / 2.0 #全体のサイズを入手しそこから盤面のサイズを引いて半分によって均等な余白を作る
	draw_empty_board()
	
	#L字ピースを1個、画面左側 (X:150, Y:300) に作る。左上を0,0として相対座標を使ってピースを作成
	var l_shape: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]
	spawn_piece(l_shape, Color(1.0, 0.5, 0.2), Vector2(150, 300)) 

func draw_empty_board() -> void:
	for y in range(GRID_SIZE):
		for x in range(GRID_SIZE):
			var cell := ColorRect.new() #淡色の四角形ノード作成
			cell.size = Vector2(CELL_SIZE - 4, CELL_SIZE - 4) #サイズを小さめにして隣り合うピースと幅を空ける
			cell.position = Vector2(x * CELL_SIZE, y * CELL_SIZE) #
			cell.color = Color(0.2, 0.2, 0.25)
			board.add_child(cell) #Boardの子ノードとして登録することでメモリ上につくられるたけでなく画面に表示

# ピースを1個作って指定の場所に置く関数
func spawn_piece(shape: Array[Vector2i], color: Color, start_pos: Vector2) -> void:
	var piece := Node2D.new() #複数ブロックを塊とする親ノード
	piece.position = start_pos 
	# 離したときに戻れるよう、初期位置をピース自身に覚えさせておく
	piece.set_meta("start_pos", start_pos) #ノードにメモを残せる。元の場所を覚えさせる
	piece_slots.add_child(piece) 
	
	for offset in shape: #shape(L字などの形状）の数だけ親ノードのpiece内にcolorRectを並べる
		var cell := ColorRect.new()
		cell.size = Vector2(CELL_SIZE - 4, CELL_SIZE - 4)
		cell.position = Vector2(offset.x * CELL_SIZE, offset.y * CELL_SIZE)
		cell.color = color
		# ブロックの四角をクリックしたときのイベントを接続
		cell.gui_input.connect(_on_piece_gui_input.bind(piece)) #ピースのどこに触れても親ノードを引数ととして渡す
		piece.add_child(cell)

# ピースがクリックされた／離されたときの処理
func _on_piece_gui_input(event: InputEvent, piece: Node2D) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT: #マウス左ボタンが押されたか
		if event.pressed:
			# 掴んだ瞬間
			dragging_piece = piece
			drag_offset = piece.global_position - get_global_mouse_position() #ピース左上とマウスカーソルの差分
			piece.z_index = 10 # 盤面より手前に表示する # 盤面より手間に表示（前面）
		else:
			# 離した瞬間（今はまだ元の位置に戻すだけ）
			if dragging_piece == piece:
				dragging_piece.position = dragging_piece.get_meta("start_pos")
				dragging_piece.z_index = 0
				dragging_piece = null

# 毎フレーム、掴んでいる間はマウスについてこさせる
func _process(_delta: float) -> void: 
	if dragging_piece != null:
		dragging_piece.global_position = get_global_mouse_position() + drag_offset
