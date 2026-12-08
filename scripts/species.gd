class_name Species
extends Resource
## Dữ liệu một loài cá. Thêm loài mới chỉ cần thêm một dòng trong SpeciesDB.

@export var display_name := ""
@export var radius := 20.0
@export var color := Color.WHITE
@export var belly := Color.WHITE
@export var wander_speed := 100.0
@export var flee_speed := 260.0
@export var chase_speed := 260.0
@export var sight := 380.0
@export var hunts := false  # true: chủ động săn cá nhỏ hơn
@export var school_size := 1  # số con sinh ra cùng một bầy
@export var min_depth_m := 0.0
@export var max_depth_m := 160.0
@export var spawn_weight := 1.0
@export var gene: StringName = &""  # gen nhận được khi ăn loài này
@export var fragility := 0.1  # mức quần thể tụt mỗi lần bị ăn
@export var boss := false
@export var final_boss := false
