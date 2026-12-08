class_name Gene
extends Resource
## Dữ liệu một gen. Gen "chủ động" có nút bấm và hồi chiêu; gen "bị động" chạy tự động.

@export var id: StringName = &""
@export var display_name := ""
@export var label := ""  # chữ ngắn hiện trên ô gen
@export var desc := ""
@export var active := false
@export var cooldown := 0.0
@export var duration := 0.0
@export var color := Color.WHITE
