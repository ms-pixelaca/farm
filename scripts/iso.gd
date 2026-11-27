extends RefCounted
## 쿼터뷰(아이소메트릭) 좌표 변환.
## 격자 좌표(밭 몇 번째 칸)를 화면 좌표로, 화면 좌표를 격자 좌표로 바꿔요.
## 칸 하나는 화면에서 가로 128, 세로 64 픽셀 마름모예요.

const HALF_W := 64.0
const HALF_H := 32.0


static func to_screen(g: Vector2) -> Vector2:
	return Vector2((g.x - g.y) * HALF_W, (g.x + g.y) * HALF_H)


static func to_grid(p: Vector2) -> Vector2:
	return Vector2((p.x / HALF_W + p.y / HALF_H) * 0.5, (p.y / HALF_H - p.x / HALF_W) * 0.5)


static func tile_center(t: Vector2i) -> Vector2:
	return to_screen(Vector2(t) + Vector2(0.5, 0.5))


static func tile_of(g: Vector2) -> Vector2i:
	return Vector2i(floori(g.x), floori(g.y))
