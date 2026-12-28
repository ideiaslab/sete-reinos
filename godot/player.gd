extends CharacterBody3D

const SPEED = 8.0
const GRAVITY = 9.8

func _physics_process(delta):
    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    var input = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
    var dir = Vector3(input.x, 0, input.y)
    if dir != Vector3.ZERO:
        velocity.x = dir.x * SPEED
        velocity.z = dir.z * SPEED
    else:
        velocity.x = move_toward(velocity.x, 0, SPEED)
        velocity.z = move_toward(velocity.z, 0, SPEED)
    move_and_slide()
EOF