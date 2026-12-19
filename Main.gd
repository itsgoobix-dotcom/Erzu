
extends Node3D

# MOBILE 3D STUDIO
# Version 0.2 - Object and Edit Mode foundation

var camera: Camera3D
var objects_root: Node3D
var selected: MeshInstance3D
var status_label: Label

var object_count := 0
var orbit_y := 0.65
var orbit_x := -0.35
var camera_distance := 7.0
var dragging := false
var touch_start := Vector2.ZERO
var edit_mode := false

const BG := Color("#171a22")
const PANEL := Color("#242936")
const ACCENT := Color("#55c7a5")
const TEXT_COLOR := Color("#edf1f7")


func _ready():
    setup_world()
    build_interface()
    update_camera()
    set_status("Welcome to Mobile 3D Studio")


# WORLD

func setup_world():
    var world = WorldEnvironment.new()
    var environment = Environment.new()

    environment.background_mode = Environment.BG_COLOR
    environment.background_color = BG
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.8, 0.8, 0.9)
    environment.ambient_light_energy = 0.7

    world.environment = environment
    add_child(world)

    var light = DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-48, -32, 0)
    light.light_energy = 1.3
    add_child(light)

    objects_root = Node3D.new()
    objects_root.name = "Objects"
    add_child(objects_root)

    var floor = MeshInstance3D.new()
    var plane = PlaneMesh.new()
    plane.size = Vector2(30, 30)
    floor.mesh = plane
    floor.position.y = -1.05

    var floor_material = StandardMaterial3D.new()
    floor_material.albedo_color = Color("#252b37")
    floor.material_override = floor_material

    add_child(floor)

    camera = Camera3D.new()
    camera.current = true
    add_child(camera)


# INTERFACE

func build_interface():
    var layer = CanvasLayer.new()
    add_child(layer)

    var root = Control.new()
    root.set_anchors_and_offsets_preset(
        Control.PRESET_FULL_RECT
    )
    root.mouse_filter = Control.MOUSE_FILTER_PASS
    layer.add_child(root)

    var title = Label.new()
    title.text = "◈ MOBILE 3D STUDIO"
    title.position = Vector2(15, 15)
    title.add_theme_font_size_override("font_size", 20)
    title.add_theme_color_override(
        "font_color", TEXT_COLOR
    )
    root.add_child(title)

    var add_menu = OptionButton.new()
    add_menu.position = Vector2(15, 60)
    add_menu.size = Vector2(170, 45)

    add_menu.add_item("+ Add Object", 0)
    add_menu.add_item("Cube", 1)
    add_menu.add_item("Sphere", 2)
    add_menu.add_item("Cylinder", 3)
    add_menu.add_item("Capsule", 4)

    add_menu.item_selected.connect(add_object)
    root.add_child(add_menu)

    make_button(root, "MOVE", Vector2(15, 120),
        Vector2(85, 45), move_object)

    make_button(root, "ROTATE", Vector2(110, 120),
        Vector2(85, 45), rotate_object)

    make_button(root, "SCALE", Vector2(205, 120),
        Vector2(85, 45), scale_object)

    make_button(root, "DELETE", Vector2(300, 120),
        Vector2(85, 45), delete_object)

    make_button(root, "OBJECT MODE", Vector2(15, 180),
        Vector2(175, 45), object_mode)

    make_button(root, "EDIT MODE", Vector2(200, 180),
        Vector2(175, 45), edit_mode_button)

    status_label = Label.new()
    status_label.position = Vector2(15, 240)
    status_label.add_theme_color_override(
        "font_color", ACCENT
    )
    status_label.text = "Ready"
    root.add_child(status_label)

    var help = Label.new()
    help.text = "Drag to rotate camera | Scroll to zoom"
    help.position = Vector2(15, 280)
    help.add_theme_font_size_override("font_size", 12)
    root.add_child(help)


func make_button(parent, text, position, size, callback):
    var button = Button.new()
    button.text = text
    button.position = position
    button.size = size

    button.add_theme_font_size_override(
        "font_size", 12
    )

    button.pressed.connect(callback)
    parent.add_child(button)


# OBJECT CREATION

func add_object(index):
    match index:
        1:
            create_object(BoxMesh.new(), "Cube")
        2:
            create_object(SphereMesh.new(), "Sphere")
        3:
            create_object(CylinderMesh.new(), "Cylinder")
        4:
            create_object(CapsuleMesh.new(), "Capsule")


func create_object(mesh, object_name):
    object_count += 1

    var object = MeshInstance3D.new()
    object.mesh = mesh
    object.name = object_name + "_" + str(object_count)

    object.position = Vector3(
        float((object_count - 1) % 3) * 1.4 - 1.4,
        0,
        0
    )

    var material = StandardMaterial3D.new()

    var colors = [
        Color("#55c7a5"),
        Color("#6e9cff"),
        Color("#f0b35b"),
        Color("#d58bea")
    ]

    material.albedo_color = colors[
        (object_count - 1) % colors.size()
    ]

    object.material_override = material

    objects_root.add_child(object)

    selected = object

    set_status("Created " + object.name)


# OBJECT TRANSFORMS

func move_object():
    if not is_instance_valid(selected):
        set_status("Select an object first")
        return

    selected.position.x += 0.25
    set_status("Object moved")


func rotate_object():
    if not is_instance_valid(selected):
        set_status("Select an object first")
        return

    selected.rotate_y(deg_to_rad(15))
    set_status("Object rotated")


func scale_object():
    if not is_instance_valid(selected):
        set_status("Select an object first")
        return

    selected.scale *= 1.1
    set_status("Object scaled")


func delete_object():
    if not is_instance_valid(selected):
        set_status("Nothing selected")
        return

    selected.queue_free()
    selected = null

    set_status("Object deleted")


# EDIT MODE

func edit_mode_button():
    if not is_instance_valid(selected):
        set_status("Select an object first")
        return

    edit_mode = true
    set_status("EDIT MODE - mesh tools coming next")


func object_mode():
    edit_mode = false
    set_status("OBJECT MODE")


# CAMERA

func update_camera():
    if not is_instance_valid(camera):
        return

    var direction = Vector3(
        sin(orbit_y) * cos(orbit_x),
        sin(orbit_x),
        cos(orbit_y) * cos(orbit_x)
    )

    camera.position = direction * camera_distance
    camera.look_at(Vector3.ZERO, Vector3.UP)


func _input(event):
    if event is InputEventScreenDrag:
        if event.position.y > 320:
            orbit_y -= event.relative.x * 0.008
            orbit_x -= event.relative.y * 0.008

            orbit_x = clamp(
                orbit_x, -1.35, 1.35
            )

            update_camera()

    elif event is InputEventMouseButton:
        if event.pressed:
            if event.button_index == MOUSE_BUTTON_WHEEL_UP:
                camera_distance = max(
                    2.0, camera_distance - 0.5
                )
                update_camera()

            elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
                camera_distance = min(
                    18.0, camera_distance + 0.5
                )
                update_camera()


# STATUS

func set_status(message):
    if is_instance_valid(status_label):
        status_label.text = message
