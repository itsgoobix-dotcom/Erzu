
extends Node3D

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

const BG := Color("#171a22")
const PANEL := Color("#242936")
const ACCENT := Color("#55c7a5")
const TEXT := Color("#edf1f7")

func _ready():
    setup_world()
    build_interface()
    
var edit_button = Button.new()
edit_button.text = "EDIT MODE"
edit_button.position = Vector2(15, 250)
edit_button.size = Vector2(140, 45)
root.add_child(edit_button)
edit_button.pressed.connect(enter_edit_mode)

var object_button = Button.new()
object_button.text = "OBJECT MODE"
object_button.position = Vector2(165, 250)
object_button.size = Vector2(140, 45)
root.add_child(object_button)
object_button.pressed.connect(exit_edit_mode)

    update_camera()
    set_status("Ready - Add an object!")

func setup_world():
    var env = WorldEnvironment.new()
    var environment = Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = BG
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.72, 0.76, 0.88)
    env.environment = environment
    add_child(env)

    var light = DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-48, -32, 0)
    light.light_energy = 1.25
    add_child(light)

    objects_root = Node3D.new()
    add_child(objects_root)

    var grid = GridMap.new()
    # The viewport uses a simple floor grid.
    var floor = MeshInstance3D.new()
    var plane = PlaneMesh.new()
    plane.size = Vector2(20, 20)
    floor.mesh = plane
    floor.position.y = -1.05
    var mat = StandardMaterial3D.new()
    mat.albedo_color = Color("#292f3b")
    floor.material_override = mat
    add_child(floor)

    camera = Camera3D.new()
    camera.current = true
    add_child(camera)

func build_interface():
    var layer = CanvasLayer.new()
    add_child(layer)

    var root = Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(root)

    var title = Label.new()
    title.text = "◈ MOBILE 3D STUDIO"
    title.position = Vector2(15, 15)
    title.add_theme_font_size_override("font_size", 22)
    title.add_theme_color_override("font_color", TEXT)
    root.add_child(title)

    var add_button = Button.new()
    add_button.text = "+ ADD CUBE"
    add_button.position = Vector2(15, 65)
    add_button.size = Vector2(150, 50)
    root.add_child(add_button)
    add_button.pressed.connect(add_cube)

    var sphere_button = Button.new()
    sphere_button.text = "+ ADD SPHERE"
    sphere_button.position = Vector2(175, 65)
    sphere_button.size = Vector2(150, 50)
    root.add_child(sphere_button)
    sphere_button.pressed.connect(add_sphere)

    var move_button = Button.new()
    move_button.text = "MOVE"
    move_button.position = Vector2(15, 130)
    move_button.size = Vector2(90, 45)
    root.add_child(move_button)
    move_button.pressed.connect(move_selected)

    var rotate_button = Button.new()
    rotate_button.text = "ROTATE"
    rotate_button.position = Vector2(115, 130)
    rotate_button.size = Vector2(90, 45)
    root.add_child(rotate_button)
    rotate_button.pressed.connect(rotate_selected)

    var scale_button = Button.new()
    scale_button.text = "SCALE"
    scale_button.position = Vector2(215, 130)
    scale_button.size = Vector2(90, 45)
    root.add_child(scale_button)
    scale_button.pressed.connect(scale_selected)

    status_label = Label.new()
    status_label.text = "Ready"
    status_label.position = Vector2(15, 190)
    status_label.add_theme_color_override("font_color", ACCENT)
    root.add_child(status_label)

func add_cube():
    var mesh = BoxMesh.new()
    create_object(mesh, "Cube")

func add_sphere():
    var mesh = SphereMesh.new()
    create_object(mesh, "Sphere")

func create_object(mesh, object_name):
    object_count += 1

    var obj = MeshInstance3D.new()
    obj.mesh = mesh
    obj.name = object_name + str(object_count)
    obj.position = Vector3(object_count % 3, 0, 0)

    var material = StandardMaterial3D.new()
    material.albedo_color = Color(
        randf_range(0.2, 1.0),
        randf_range(0.2, 1.0),
        randf_range(0.2, 1.0)
    )
    obj.material_override = material

    objects_root.add_child(obj)
    selected = obj

    set_status("Created " + obj.name)

func move_selected():
    if selected:
        selected.position.x += 0.5
        set_status("Object moved")

func rotate_selected():
    if selected:
        selected.rotate_y(deg_to_rad(15))
        set_status("Object rotated")

func scale_selected():
    if selected:
        selected.scale *= 1.15
        set_status("Object scaled")

func update_camera():
    if not camera:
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
        orbit_y -= event.relative.x * 0.008
        orbit_x -= event.relative.y * 0.008
        orbit_x = clamp(orbit_x, -1.35, 1.35)
        update_camera()

    elif event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP:
            camera_distance = max(2.0, camera_distance - 0.5)
            update_camera()
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            camera_distance = min(18.0, camera_distance + 0.5)
            update_camera()

func set_status(message):
    if status_label:
        status_label.text = message
        
# =================================
# MOBILE 3D STUDIO - EDIT MODE
# =================================

enum EditMode {
    OBJECT,
    VERTEX,
    EDGE,
    FACE
}

var edit_mode = EditMode.OBJECT
var edit_mesh: MeshInstance3D
var vertex_positions: PackedVector3Array = []
var selected_vertex := -1

func enter_edit_mode():
    if not selected:
        set_status("Select an object first")
        return

    if not selected.mesh is ArrayMesh:
        set_status("Preparing mesh for editing")
        convert_to_editable_mesh()

    edit_mesh = selected
    edit_mode = EditMode.VERTEX
    load_vertices()
    set_status("Edit Mode: Vertex")

func convert_to_editable_mesh():
    var arrays = selected.mesh.surface_get_arrays(0)
    var editable = ArrayMesh.new()
    editable.add_surface_from_arrays(
        Mesh.PRIMITIVE_TRIANGLES,
        arrays
    )
    selected.mesh = editable

func load_vertices():
    vertex_positions.clear()

    if not edit_mesh:
        return

    var arrays = edit_mesh.mesh.surface_get_arrays(0)
    var vertices = arrays[Mesh.ARRAY_VERTEX]

    if vertices:
        vertex_positions = vertices

func set_edit_mode(mode):
    edit_mode = mode

    match mode:
        EditMode.VERTEX:
            set_status("Vertex selection mode")
        EditMode.EDGE:
            set_status("Edge selection mode")
        EditMode.FACE:
            set_status("Face selection mode")

func move_selected_vertex(offset: Vector3):
    if selected_vertex < 0:
        set_status("Select a vertex first")
        return

    vertex_positions[selected_vertex] += offset
    rebuild_edit_mesh()

func delete_selected_vertex():
    if selected_vertex < 0:
        set_status("Select a vertex first")
        return

    set_status("Vertex deletion requires rebuilding connected faces")

func rebuild_edit_mesh():
    var arrays = edit_mesh.mesh.surface_get_arrays(0)
    arrays[Mesh.ARRAY_VERTEX] = vertex_positions

    var new_mesh = ArrayMesh.new()
    new_mesh.add_surface_from_arrays(
        Mesh.PRIMITIVE_TRIANGLES,
        arrays
    )

    edit_mesh.mesh = new_mesh
    set_status("Mesh updated")

func exit_edit_mode():
    edit_mode = EditMode.OBJECT
    selected_vertex = -1
    edit_mesh = null
    set_status("Object Mode")


