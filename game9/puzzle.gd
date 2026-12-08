extends Node2D # 2D空間の基準となるNode2Dの機能を継承

const GRID_SIZE := 8   # 8×8 マスの数（定数なのでゲーム中変わらない）
const CELL_SIZE := 56  # 1マスの幅（8マス × 56px ＝ 448px）

@onready var board: Node2D = $Board # シーン準備完了時に子ノードのBoardを変数boardに格納
@onready var piece_slots: Node2D = $PieceSlots # 手札ピースを置く親ノードPieceSlotsを変数に格納

# ドラッグ中のピースを覚えておく変数
var dragging_piece: Node2D = null # マウスが何もつかんでいないときはnull（空）
var drag_offset: Vector2 = Vector2.ZERO # ピースをつかんだ時の左上基準点とマウスカーソルの位置との差分

var grid: Array = []          # 盤面のデータ（0 = 空き, 1 = ブロックあり）を保存する2次元配列
var cell_visuals: Array = []  # 盤面の四角形(ColorRect)を後から色変えするために保存する2次元配列

# テスト用のピース形状リスト（各ピースのブロック配置を基準点からの相対座標で定義）
const SHAPES := [
	[Vector2i(0, 0), 
	Vector2i(0,1), 
	Vector2i(0,2),Vector2i(1,2)], # L字型（3マス）
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], # 横一直線（3マス）
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], # 正方形（2×2の4マス）
	
	[Vector2i(0,0),Vector2i(2,1),Vector2i(2,1),
	Vector2i(2,1),				Vector2i(2,1),
	Vector2i(2,1),Vector2i(2,1),Vector2i(2,1)] # 穴あき正方形
]

func _ready() -> void: # シーン実行時に一度だけ自動で呼ばれる関数
	# 画面全体のサイズから盤面のサイズを引き、2で割ることで上下左右に均等な余白を作って中央に配置
	board.position = (get_viewport_rect().size - Vector2(GRID_SIZE * CELL_SIZE, GRID_SIZE * CELL_SIZE)) / 2.0
	draw_empty_board() # 8×8の空の盤面を生成して描画する
	
	# L字ピースを1個、画面左側 (X:150, Y:300) に作る。左上を(0,0)として相対座標を使ってピースを作成
	var l_shape: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]
	spawn_piece(l_shape, Color(1.0, 0.5, 0.2), Vector2(150, 300)) # オレンジ色のL字ピースを出現させる

func draw_empty_board() -> void: # 盤面のデータ配列と見た目のマス目を初期化する関数
	grid.clear()         # 既存の盤面データを空にリセット
	cell_visuals.clear() # 既存の見た目リストを空にリセット
	for y in range(GRID_SIZE): # 縦方向（0〜7行目）のループ
		var row_data: Array[int] = []         # 横1行分のデータ（0か1）を入れる一時配列
		var row_visuals: Array[ColorRect] = [] # 横1行分の四角形ノードを入れる一時配列
		for x in range(GRID_SIZE): # 横方向（0〜7列目）のループ
			row_data.append(0) # 最初はすべて0（空きマス）としてデータに追加
			var cell := ColorRect.new() # 単色の四角形ノードをコードから新規作成
			cell.size = Vector2(CELL_SIZE - 4, CELL_SIZE - 4) # 1マスより4px小さくして隣り合うマスと隙間を空ける
			cell.position = Vector2(x * CELL_SIZE, y * CELL_SIZE) # 列番号・行番号にマス幅を掛けて配置座標を決定
			cell.color = Color(0.2, 0.2, 0.25) # 空マスの色（濃いグレー）を設定
			board.add_child(cell) # Boardの子ノードとして登録することでメモリ上につくられるだけでなく画面に表示
			row_visuals.append(cell) # 後から色を変えられるように四角形ノードを1行リストへ保存
		grid.append(row_data) # 完成した1行分のデータを2次元配列gridへ追加
		cell_visuals.append(row_visuals) # 完成した1行分の四角形リストを2次元配列cell_visualsへ追加

# ピースを1個作って指定の場所に置く関数
func spawn_piece(shape: Array[Vector2i], color: Color, start_pos: Vector2) -> void:
	var piece := Node2D.new() # 複数ブロックを1つの塊としてまとめて動かすための親ノード
	piece.position = start_pos # 指定された初期位置に親ノードを配置
	piece.set_meta("start_pos", start_pos) # 置けなかった時に戻れるよう、元の場所をノードのメモ(メタデータ)に保存
	piece.set_meta("shape", shape)         # 盤面へはめ込む判定で使うため、自分の形データもメモに保存
	piece_slots.add_child(piece) # PieceSlotsの子ノードとして追加し、画面に表示させる
	
	for offset in shape: # shape(L字などの形状）のマス数だけループして親ノードのpiece内にColorRectを並べる
		var cell := ColorRect.new() # ピースを構成する1マス分の四角形を作成
		cell.size = Vector2(CELL_SIZE - 4, CELL_SIZE - 4) # 盤面のマスと同じサイズ（隙間4px分引いた大きさ）にする
		cell.position = Vector2(offset.x * CELL_SIZE, offset.y * CELL_SIZE) # 基準点からの相対位置を計算して配置
		cell.color = color # 引数で渡されたピースの色を設定
		# ブロックの四角をクリックしたときのイベントを接続。ピースのどこに触れても親ノードを引数として渡す
		cell.gui_input.connect(_on_piece_gui_input.bind(piece))
		piece.add_child(cell) # 作った1マスをピース親ノードの子としてくっつける

# ピースがクリックされた／離されたときの処理
func _on_piece_gui_input(event: InputEvent, piece: Node2D) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT: # マウス左ボタンの入力か判定
		if event.pressed: # 左ボタンが押された（掴んだ）瞬間
			dragging_piece = piece # 掴んでいるピースとして記録
			drag_offset = piece.global_position - get_global_mouse_position() # ピース左上とマウスカーソルの差分を記録
			piece.z_index = 10 # 描画順を手前にして、ドラッグ中に盤面の下へ潜り込まないようにする
		else: # 左ボタンが離された瞬間
			if dragging_piece == piece: # 今掴んでいたピースと一致していれば
				try_place_piece(piece) # 盤面に置けるか判定して配置（または元の位置へ戻す）
				dragging_piece = null # 掴んでいる状態を解除して空にする

# 毎フレーム（1秒間に約60回）自動で呼ばれる処理
func _process(_delta: float) -> void: 
	if dragging_piece != null: # 何かピースを掴んでいる最中なら
		dragging_piece.global_position = get_global_mouse_position() + drag_offset # 最初の差分を保ったままマウスに追従させる

# 離した位置のマスに置けるか判定して配置する関数
func try_place_piece(piece: Node2D) -> void:
	# 画面全体でのピースの左上座標を、Board（盤面）の左上を(0,0)としたローカル座標に変換
	var local_pos := board.to_local(piece.global_position)
	# ピースの左上がどのマス目(0〜7)に一番近いかを計算（半マス分足してから割ることで吸いつきやすくする）
	var anchor := Vector2i(
		floori((local_pos.x + CELL_SIZE * 0.5) / CELL_SIZE),
		floori((local_pos.y + CELL_SIZE * 0.5) / CELL_SIZE)
	)
	var shape: Array[Vector2i] = piece.get_meta("shape") # ピースにメモしておいた形状データを取り出す
	
	# 計算したマス位置にピース全体が置けるかチェック
	if can_place(shape, anchor):
		for offset in shape: # ピースを構成する全マス分ループ
			var target := anchor + offset # 基準マス＋相対座標で、実際に埋まる盤面上のマス座標を計算
			grid[target.y][target.x] = 1 # 盤面データの該当マスを「ブロックあり(1)」に書き換える
		
		piece.queue_free()   # 盤面に置いたので、手札側のピースノードをメモリから削除する
		clear_lines()        # 縦または横で1列揃ったラインがあれば消去する
		refresh_visuals()    # 書き換わったgridデータに合わせて盤面の色を塗り直す
		spawn_random_piece() # テスト用に次のランダムなピースを1個補充する
	else:
		# 盤面の外や既にブロックがある場所なら、メモしておいた元の待機位置へ戻す
		piece.position = piece.get_meta("start_pos")
		piece.z_index = 0 # 描画順を元の標準値に戻す

# 指定した基準マス(anchor)に全ブロックが収まるかチェックする関数（置けるならtrue、ダメならfalse）
func can_place(shape: Array[Vector2i], anchor: Vector2i) -> bool:
	for offset in shape: # ピースの各ブロックについて1つずつ確認
		var target := anchor + offset # 配置予定の盤面座標を計算
		# XまたはYが0未満、あるいは8以上なら盤面の外にはみ出しているのでNG
		if target.x < 0 or target.x >= GRID_SIZE or target.y < 0 or target.y >= GRID_SIZE:
			return false
		# 盤面データが0以外（すでにブロックが埋まっている）なら重なるのでNG
		if grid[target.y][target.x] != 0:
			return false
	return true # すべてのブロックが盤面内かつ空きマスに収まればOK

# 縦・横で1列揃ったラインを探して消す関数
func clear_lines() -> void:
	var full_rows: Array[int] = [] # 全部埋まっている行番号(Y)をメモするリスト
	var full_cols: Array[int] = [] # 全部埋まっている列番号(X)をメモするリスト
	
	# 横一列（行）のチェック
	for y in range(GRID_SIZE): # 0〜7行目を上から順に確認
		var is_full := true # いったん「全部埋まっている」と仮定するフラグ
		for x in range(GRID_SIZE): # その行の左端(0)から右端(7)まで確認
			if grid[y][x] == 0: # 1つでも空きマス(0)が見つかったら
				is_full = false # 揃っていないのでフラグをfalseにする
				break # この行の残りを見る必要はないのでループを抜ける
		if is_full: # 最後まで空きマスがなければ
			full_rows.append(y) # 消去対象リストに行番号を追加
	
	# 縦一列（列）のチェック
	for x in range(GRID_SIZE): # 0〜7列目を左から順に確認
		var is_full := true # いったん「全部埋まっている」と仮定するフラグ
		for y in range(GRID_SIZE): # その列の上端(0)から下端(7)まで確認
			if grid[y][x] == 0: # 1つでも空きマス(0)が見つかったら
				is_full = false # 揃っていないのでフラグをfalseにする
				break # この列の残りを見る必要はないのでループを抜ける
		if is_full: # 最後まで空きマスがなければ
			full_cols.append(x) # 消去対象リストに列番号を追加
	
	# 縦横の同時消しに対応するため、判定がすべて終わってからまとめて0（空き）に戻す
	for y in full_rows: # 揃った行をすべて走査
		for x in range(GRID_SIZE): # その行の横8マスすべてを
			grid[y][x] = 0 # 0（空きマス）にリセット
	for x in full_cols: # 揃った列をすべて走査
		for y in range(GRID_SIZE): # その列の縦8マスすべてを
			grid[y][x] = 0 # 0（空きマス）にリセット

# grid配列のデータ通りに盤面の四角形の色を塗り直す関数
func refresh_visuals() -> void:
	for y in range(GRID_SIZE): # 縦0〜7のループ
		for x in range(GRID_SIZE): # 横0〜7のループ
			if grid[y][x] == 0: # データが0（空き）なら
				cell_visuals[y][x].color = Color(0.2, 0.2, 0.25) # 空マスの濃いグレーに塗る
			else: # データが1（ブロックあり）なら
				cell_visuals[y][x].color = Color(0.2, 0.7, 1.0)  # 配置済みブロックの水色に塗る

# テスト用にランダムなピースを1個生成する関数
func spawn_random_piece() -> void:
	var raw_shape: Array = SHAPES.pick_random() # SHAPESリストの中からランダムに1つ形を選ぶ
	var shape: Array[Vector2i] = [] # 型指定されたVector2i配列を用意
	for pos in raw_shape: # 選んだ形の座標を1つずつコピーして型を揃える
		shape.append(pos)
	spawn_piece(shape, Color(1.0, 0.5, 0.2), Vector2(150, 300)) # 画面左側の定位置にオレンジ色で生成する
