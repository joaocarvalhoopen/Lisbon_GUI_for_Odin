# LisbonGUI 0.3.0 API reference

[Overview](README.md) · [Accessibility](ACCESSIBILITY.md) · [Architecture](HOW_IT_ALL_WORKS.md) · [Complete example](examples/demo/main.odin)

Import the package as `lg`. Signatures below use local names inside the package. Qualify those names at your call site. Snippets show individual calls with a live context `c` and application-owned variables of the indicated types. Action handlers in the snippets stand for your application code.

## Find a task

The reference covers 458 declarations across the package and its platform adapters. Use the contents below for the full list, or start with a task.

| Task | Entry points | Working example |
| --- | --- | --- |
| Open a window or inject input | [init_raylib](#init_raylib), [init_null](#init_null), [begin_frame](#begin_frame), [destroy](#destroy) | [Minimal app](examples/modules/01_minimal_app/main.odin) |
| Grow text independently of images | [set_font_scale](#set_font_scale), [font_size](#font_size), [text_line_height](#text_line_height) | [Typography](examples/modules/03_typography_and_fonts/main.odin) |
| Place controls and keep the scrollbar clear | [layout_columns](#layout_columns), [begin_scroll_area](#begin_scroll_area), [remaining_rect](#remaining_rect) | [Layout](examples/modules/02_layout_engine/main.odin) |
| Change color or motion | [lisbon_theme](#lisbon_theme), [set_custom_theme](#set_custom_theme), [animate](#animate) | [Theme preview](examples/modules/04_themes_light_dark/main.odin) |
| Edit a UTF-8 document | [text_buffer_make](#text_buffer_make), [code_editor](#code_editor), [Completion_Opts](#completion_opts) | [Text and code](examples/widgets/08_text_area_and_code_editor/main.odin) |
| Keep table identity through filtering | [Data_Opts](#data_opts), [data_table](#data_table), [file_browser](#file_browser) | [Virtual table](examples/widgets/19_data_table/main.odin) |
| Select a chart | [Chart_Opts](#chart_opts), [plot types](#choose-a-plot), [Series](#series) | [Plot gallery](examples/workbench/plots.odin) |
| Pick a pixel or activate a thumbnail | [image_view](#image_view), [image_button](#image_button) | [Image controls](examples/workbench/image_canvas.odin) |
| Edit a path or draw a custom tool | [canvas](#canvas), [begin_canvas](#begin_canvas), [end_canvas](#end_canvas) | [Points and sketch](examples/widgets/25_image_and_canvas/main.odin) |
| Integrate a custom renderer | [Render_Backend](#render_backend), [Draw_Cmd](#draw_cmd), [draw_sector](#draw_sector) | [Raylib backend](lisbongui/backend_raylib.odin) |
| Expose an accessible control | [widget_behavior](#widget_behavior), [describe_item](#describe_item), [access_request](#access_request) | [Custom meter](examples/modules/09_custom_widget_and_draw_list/main.odin) |

## Reading the declarations

- All coordinates and sizes are logical pixels unless a different unit is stated. Time is in seconds. List, selection, column and model indices are zero-based.
- A pointer to a mutable value must refer to live storage during the call. A slice is borrowed. Preserve the backing storage of persistent models. A result allocated from the frame arena lasts until the next `begin_frame`.
- Option literals default to Odin zero values. Numbers start at zero, flags at false, strings empty, pointers and slices nil and enums at their zero member. The chapter introductions describe the behavior selected by those values. An explicit `rect` bypasses normal flow. Set `disabled` to suppress control input.
- Pair every successful conditional begin with its matching end in the same scope. An action returns true for activation. A mutable value editor normally returns true on change. Exceptions and index results are described with each call.
- Source links point to the exact declaration. Use the code snippets with the lifecycle in the [quick start](README.md#first-window).

## Contents

1. [Lifecycle](#1-lifecycle)
2. [Raylib integration](#2-raylib-integration)
3. [Headless recording](#3-headless-recording)
4. [Custom backends](#4-custom-backends)
5. [State and frame storage](#5-state-and-frame-storage)
6. [Geometry and basic values](#6-geometry-and-basic-values)
7. [Scalar and color math](#7-scalar-and-color-math)
8. [Identity and scoping](#8-identity-and-scoping)
9. [Input snapshots](#9-input-snapshots)
10. [Platform choices](#10-platform-choices)
11. [Focus and interaction](#11-focus-and-interaction)
12. [Motion](#12-motion)
13. [Themes and scoped styles](#13-themes-and-scoped-styles)
14. [Font handles and measurement](#14-font-handles-and-measurement)
15. [Vector icons](#15-vector-icons)
16. [Drawing and clipping](#16-drawing-and-clipping)
17. [Shader sources](#17-shader-sources)
18. [Layout and tracks](#18-layout-and-tracks)
19. [Scroll areas and virtual ranges](#19-scroll-areas-and-virtual-ranges)
20. [Typed drag and drop](#20-typed-drag-and-drop)
21. [Editable UTF-8 storage](#21-editable-utf-8-storage)
22. [Display and feedback](#22-display-and-feedback)
23. [Buttons and selection](#23-buttons-and-selection)
24. [Numeric inputs](#24-numeric-inputs)
25. [Text and code widgets](#25-text-and-code-widgets)
26. [Pickers and recorders](#26-pickers-and-recorders)
27. [Surfaces and navigation](#27-surfaces-and-navigation)
28. [Floating windows](#28-floating-windows)
29. [Dockspace trees](#29-dockspace-trees)
30. [Menus, dialogs and notifications](#30-menus-dialogs-and-notifications)
31. [Lists, trees, tables and properties](#31-lists-trees-tables-and-properties)
32. [Plots and charts](#32-plots-and-charts)
33. [Curves, graph and file browser](#33-curves-graph-and-file-browser)
34. [Accessibility and assistive actions](#34-accessibility-and-assistive-actions)
35. [Spoken feedback and settings](#35-spoken-feedback-and-settings)
36. [Odin code completion](#36-odin-code-completion)
37. [Linux desktop accessibility](#37-linux-desktop-accessibility)
38. [Windows desktop accessibility](#38-windows-desktop-accessibility)
39. [macOS desktop accessibility](#39-macos-desktop-accessibility)
40. [Per-glyph fallback](#40-per-glyph-fallback)
41. [Images and canvases](#41-images-and-canvases)

## 1. Lifecycle

[Source](lisbongui/lisbongui.odin)

Initialize one context per independent UI. Keep it alive across frames and release it before the graphics window closes. The [first window](README.md#first-window) and [headless example](README.md#test-a-control-without-a-window) show both frame endings.

| Initializer | Input | Frame ending |
| --- | --- | --- |
| `init_raylib` | Polls the open Raylib window. | Call `end_frame_and_render` between Raylib’s drawing calls. |
| `init_null` | Pass `Input_State` and elapsed seconds directly. | Call `end_frame` and read `recording`. |
| `init_custom` | Uses `platform.poll` when supplied, otherwise the arguments to `begin_frame`. | Choose `end_frame_and_render` to invoke the callback or `end_frame` to submit the recording yourself. |

Call exactly one frame ending per `begin_frame`. A successful conditional container must close before finalization. A callback consuming data after the next frame reset needs a deep copy of the borrowed strings.

### [VERSION](lisbongui/lisbongui.odin#L5)

```odin
VERSION :: "0.3.0"
```

### [Init_Opts](lisbongui/lisbongui.odin#L6)

```odin
Init_Opts :: struct {
    theme: Theme_Mode,
    high_contrast, large_targets, steady_caret: bool,
    ui_scale: f32,
    access_backend: Access_Backend,
    disable_native_access, bitmap_only: bool,
    application_name: string,
    width, height, dpi_scale: f32,
    reduced_motion, no_shaders, no_system_fonts: bool,
    state_ttl_frames: u64,
    backend_data: rawptr,
    font_scale: f32,
}
```

| Field or group | Default and behavior |
| --- | --- |
| `theme`, `high_contrast` | Light with standard contrast. High contrast replaces the palette while enabled. |
| `font_scale` | 1. Positive finite values clamp to 0.75–3. Other values restore 1. Set before the frame for consistent measurements. |
| `ui_scale` | 1. Range 1–3. Changes take effect during input preparation at the next frame boundary. |
| `width`, `height` | 1024 × 768 until set or replaced by the platform. Each positive dimension overrides the corresponding default. |
| `dpi_scale` | Automatic with Raylib. A positive override clamps to 1–4. |
| `large_targets`, `steady_caret`, `reduced_motion` | All off. These settings affect natural target sizes, cursor blinking and animation. |
| `no_shaders`, `no_system_fonts`, `bitmap_only` | All off. The last option bypasses initial TrueType atlas creation. See [font selection](lisbongui/fonts/README.md#select-a-face). |
| `application_name`, `disable_native_access` | A ready Raylib window attempts the native adapter by default. Linux and Windows use LisbonGUI if the name is empty. |
| `access_backend` | Optional host callbacks can coexist with the native adapter. |
| `state_ttl_frames` | Zero selects 300 frames. A positive value overrides the maximum idle age. |
| `backend_data` | Optional, caller-owned pointer passed through the context. |

The example launcher reads `LISBONGUI_SCALE` and `LISBONGUI_FONT_SCALE` to fill these options. Applications outside the workbench can choose their own preference source.

### [init_custom](lisbongui/lisbongui.odin#L20)

```odin
init_custom :: proc(
    renderer: Render_Backend,
    platform: Platform_Backend,
    opts: Init_Opts = {},
    allocator := context.allocator,
) -> ^Context
```

Create a context from two callback tables. Set backend_data in the options to expose application state to callbacks.

```odin
c := lg.init_custom(renderer, platform)
defer lg.destroy(c)
```

### [begin_frame](lisbongui/lisbongui.odin#L49)

```odin
begin_frame :: proc(c: ^Context, input: Input_State = {}, dt: f32 = 1.0 / 60)
```

Reset frame memory and collect input. With a custom poll function its return values replace the supplied snapshot and step.

```odin
lg.begin_frame(c)
```

### [end_frame](lisbongui/lisbongui.odin#L86)

```odin
end_frame :: proc(c: ^Context)
```

Finish recording, order commands and update the cursor. Use for manual submission or tests.

```odin
lg.end_frame(c)
```

### [end_frame_and_render](lisbongui/lisbongui.odin#L111)

```odin
end_frame_and_render :: proc(c: ^Context)
```

Finalize once and submit the ordered commands to the configured renderer.

```odin
lg.end_frame_and_render(c)
```

## 2. Raylib integration

[Source](lisbongui/backend_raylib.odin)

Open a Raylib window first. Copy the entire library directory, including shaders, api_words.txt and fonts. Raylib owns the default font. The context owns all additional font atlases, the white texture and the shader programs. The adapter exposes its resource structure for diagnostics. Keep these handles read-only.

### [Raylib_Data](lisbongui/backend_raylib.odin#L9)

```odin
Raylib_Data :: struct {
    text, box: rl.Shader,
    location: i32,
    white: rl.Texture2D,
    cursor: Cursor_Kind,
    box_batches, box_instances: int,
    refresh_fonts: proc(c: ^Context),
}
```

### [to_raylib_color](lisbongui/backend_raylib.odin#L18)

```odin
to_raylib_color :: proc(c: Color) -> rl.Color
```

Convert byte channels directly into a Raylib color.

### [init_raylib](lisbongui/backend_raylib.odin#L33)

```odin
init_raylib :: proc(opts: Init_Opts = {}, allocator := context.allocator) -> ^Context
```

Load GPU programs and available system fonts for the current Raylib window.

```odin
c := lg.init_raylib({theme = .Dark})
defer lg.destroy(c)
```

### [box_batch_length](lisbongui/backend_raylib.odin#L220)

```odin
box_batch_length :: proc(commands: []Draw_Cmd) -> int
```

Count up to twenty consecutive compatible primitives. Text, a clip change, a depth change or a different texture ends a batch.

## 3. Headless recording

[Source](lisbongui/backend_null.odin)

Supply snapshots and a fixed time step to begin_frame. The clipboard and command list live on the context. No window is needed. The accessibility snapshot is available here too. The default width per glyph is font size times 0.55 and the line advance is font size times 1.4.

### [init_null](lisbongui/backend_null.odin#L4)

```odin
init_null :: proc(opts: Init_Opts = {}, allocator := context.allocator) -> ^Context
```

Create an independent context for deterministic injected frames.

```odin
c := lg.init_null({width = 800, height = 600})
defer lg.destroy(c)
```

### [recording](lisbongui/backend_null.odin#L8)

```odin
recording :: proc(c: ^Context) -> []Draw_Cmd
```

Borrow the current command slice. Read it after end_frame for final ordering.

## 4. Custom backends

[Source](lisbongui/backend.odin)

A renderer consumes the final sorted command list synchronously. Its advance callback returns logical pixels for one glyph. Its destroy callback releases renderer resources while the context is still valid. The platform poll function returns a snapshot and elapsed seconds. It may update viewport and scale. Leave poll nil for direct injection. The callback tables default to nil entries. Clipboard operations fall back to context storage and drawing remains recorded even without a render callback.

### [Render_Backend](lisbongui/backend.odin#L3)

```odin
Render_Backend :: struct {
    render: proc(c: ^Context, commands: []Draw_Cmd),
    destroy: proc(c: ^Context),
    advance: proc(c: ^Context, font: Font_Handle, ch: rune, size: f32) -> f32,
}
```

### [Platform_Backend](lisbongui/backend.odin#L9)

```odin
Platform_Backend :: struct {
    poll: proc(c: ^Context) -> (Input_State, f32),
    set_cursor: proc(c: ^Context, kind: Cursor_Kind),
    get_clipboard: proc(c: ^Context) -> string,
    set_clipboard: proc(c: ^Context, text: string),
}
```

### [set_clipboard](lisbongui/backend.odin#L16)

```odin
set_clipboard :: proc(c: ^Context, s: string)
```

Write UTF-8 text through the platform interface or into the context clipboard.

### [get_clipboard](lisbongui/backend.odin#L25)

```odin
get_clipboard :: proc(c: ^Context) -> string
```

Read a borrowed clipboard view. Copy it for longer retention.

### [set_dpi_scale](lisbongui/backend.odin#L32)

```odin
set_dpi_scale :: proc(c: ^Context, scale: f32)
```

Clamp a positive override to one through four. A nonpositive value restores automatic scale on the next platform poll.

## 5. State and frame storage

[Source](lisbongui/memory.odin)

The context owns all stacks, command storage, state maps and the frame arena. Most applications change only the theme, reduced_motion and backend settings. Treat internal pointers as borrowed. Frame-allocated results expire at the next begin_frame. Use an application allocator for data that must survive that boundary. In a custom State entry, install release if data needs explicit destruction. The callback receives data and the context allocator.

### [State](lisbongui/memory.odin#L7)

```odin
State :: struct {
    id: Widget_ID,
    last_touched_frame: u64,
    older, newer: ^State,
    data: rawptr,
    release: proc(_: rawptr, _: mem.Allocator),
    value, velocity, hover, press, focus, elapsed: f32,
    offset, speed, origin: Vec2,
    overscroll, rebound: Vec2,
    rect: Rect,
    index, anchor: int,
    open, initialized, flag: bool,
    color: Color,
    rgba: [4]f32,
    digits: [40]u8,
    scrub_value: f64,
    role: Access_Role,
    role_set: bool,
}
```

### [State_Store](lisbongui/memory.odin#L27)

```odin
State_Store :: struct {
    items: map[Widget_ID]^State,
    oldest, newest: ^State,
}
```

### [Context](lisbongui/memory.odin#L32)

```odin
Context :: struct {
    access: Accessibility,
    completion: Completion_View,
    key_listener: Widget_ID,
    recorded_key: Keybind,
    toasts: [dynamic]Toast,
    toast_corner: Toast_Corner,
    toast_serial: int,
    wheel_target, next_wheel_target: Widget_ID,
    notified_frame: u64,
    menu_bounds: Rect,
    surfaces: [dynamic]Surface,
    top_z: int,
    dockspace: ^Dockspace,
    menu_open: Widget_ID,
    layouts: [dynamic]Layout,
    scrolls: [dynamic]Scroll_Frame,
    drag: Drag,
    renderer: Render_Backend,
    platform: Platform_Backend,
    backend_data: rawptr,
    gpu: ^Raylib_Data,
    dpi_scale, dpi_override: f32,
    clipboard: [dynamic]u8,
    commands: [dynamic]Draw_Cmd,
    clips: [dynamic]Rect,
    needs_sort: bool,
    fonts: [dynamic]Font_Data,
    faces: [Text_Role]Font_Handle,
    font_scale: f32,
    cache: [512]Measurement,
    cache_hits: int,
    theme: Theme,
    styles: [dynamic]Theme,
    input: Input_State,
    dt: f32,
    time: f64,
    reduced_motion, keyboard_focus, disabled: bool,
    hot_id, active_id, focus_id, trap, tab_owner: Widget_ID,
    focus_order: [dynamic]Focus_Item,
    regions: [dynamic]Region,
    focus_traps: [dynamic]Focus_Trap,
    layer: Layer,
    z: int,
    scope, hover_scope: Widget_ID,
    clip, viewport: Rect,
    cursor: Cursor_Kind,
    last: Interaction,
    clicks: [Mouse_Button]int,
    click_pos: [Mouse_Button]Vec2,
    click_time: [Mouse_Button]f64,
    repeat_time: [512]f32,
    hold_time: f32,
    allocator, frame_allocator: mem.Allocator,
    frame_arena: vm.Arena,
    frame_index, state_ttl_frames: u64,
    states: State_Store,
    id_stack: [dynamic]Widget_ID,
}
```

### [create_context](lisbongui/memory.odin#L92)

```odin
create_context :: proc(allocator := context.allocator, ttl: u64 = 300) -> ^Context
```

Allocate storage with a chosen allocator and state lifetime. Prefer the backend initializers in applications.

### [get_state](lisbongui/memory.odin#L141)

```odin
get_state :: proc(c: ^Context, id: Widget_ID) -> ^State
```

Look up or create a stable state record and refresh its lifetime.

```odin
state := lg.get_state(c, lg.get_id(c, "Preview"))
```

### [forget_state](lisbongui/memory.odin#L165)

```odin
forget_state :: proc(c: ^Context, id: Widget_ID)
```

Evict an entry immediately and invoke its release callback if present.

### [reset_frame](lisbongui/memory.odin#L176)

```odin
reset_frame :: proc(c: ^Context)
```

Clear transient memory, increment the frame index and evict old state. Called by begin_frame.

### [frame_fmt](lisbongui/memory.odin#L185)

```odin
frame_fmt :: proc(c: ^Context, format: string, args: ..any) -> string
```

Format directly into frame memory. Consume the string before the next frame.

### [destroy](lisbongui/memory.odin#L189)

```odin
destroy :: proc(c: ^Context)
```

Release all context-owned data and invoke backend cleanup. A nil pointer is accepted.

## 6. Geometry and basic values

[Source](lisbongui/types.odin)

Positions and lengths are logical pixels. Rect uses a top-left origin and nonnegative extents. A Vec2 supports array arithmetic and x and y selectors. Color uses straight alpha and eight bits per channel. Edges run clockwise from the top. Corner radii run clockwise from the top left. Widget ID zero is reserved.

### [Vec2](lisbongui/types.odin#L3)

```odin
Vec2 :: [2]f32
```

### [Rect](lisbongui/types.odin#L4)

```odin
Rect :: struct {
    x, y, w, h: f32,
}
```

### [Edges](lisbongui/types.odin#L8)

```odin
Edges :: struct {
    top, right, bottom, left: f32,
}
```

### [Corner_Radii](lisbongui/types.odin#L12)

```odin
Corner_Radii :: struct {
    top_left, top_right, bottom_right, bottom_left: f32,
}
```

### [Color](lisbongui/types.odin#L16)

```odin
Color :: struct {
    r, g, b, a: u8,
}
```

### [Widget_ID](lisbongui/types.odin#L20)

```odin
Widget_ID :: distinct u64
```

### [INVALID_ID](lisbongui/types.odin#L21)

```odin
INVALID_ID :: Widget_ID(0)
```

### [edges_all](lisbongui/types.odin#L23)

```odin
edges_all :: proc(n: f32) -> Edges
```

Apply the same logical distance to all edges.

### [edges_xy](lisbongui/types.odin#L27)

```odin
edges_xy :: proc(x, y: f32) -> Edges
```

Use x on the left and right and y on the top and bottom.

### [corners](lisbongui/types.odin#L31)

```odin
corners :: proc(n: f32) -> Corner_Radii
```

Create four equal radii.

### [center](lisbongui/types.odin#L35)

```odin
center :: proc(r: Rect) -> Vec2
```

Return the rectangle midpoint.

### [contains](lisbongui/types.odin#L39)

```odin
contains :: proc(r: Rect, p: Vec2) -> bool
```

Test a half-open rectangle against a point.

### [inset](lisbongui/types.odin#L43)

```odin
inset :: proc(r: Rect, e: Edges) -> Rect
```

Remove four edge distances and clamp negative extents to zero.

### [pad](lisbongui/types.odin#L47)

```odin
pad :: proc(r: Rect, n: f32) -> Rect
```

Apply a uniform inset. A negative value expands the rectangle.

### [intersect](lisbongui/types.odin#L51)

```odin
intersect :: proc(a, b: Rect) -> Rect
```

Return the geometric overlap, with zero extent where disjoint.

### [rect_union](lisbongui/types.odin#L56)

```odin
rect_union :: proc(a, b: Rect) -> Rect
```

Return the smallest enclosing rectangle.

### [clamp_corners](lisbongui/types.odin#L61)

```odin
clamp_corners :: proc(r: Rect, s: Corner_Radii) -> Corner_Radii
```

Constrain each radius to half of the smaller dimension.

## 7. Scalar and color math

[Source](lisbongui/math_util.odin)

Hue, saturation, lightness, value and color interpolation fractions use the range zero through one. RGB inputs to conversion functions are byte colors. Alpha is supplied separately when converting back. Relative luminance is 0.2126 times linear red plus 0.7152 times linear green plus 0.0722 times linear blue. Contrast is (lighter + 0.05) divided by (darker + 0.05). Use opaque or previously composited colors for a contrast check.

### [finite](lisbongui/math_util.odin#L6)

```odin
finite :: proc(x: f32, fallback: f32 = 0) -> f32
```

Replace NaN and infinity with a finite fallback.

### [lerp](lisbongui/math_util.odin#L10)

```odin
lerp :: proc(a, b, t: f32) -> f32
```

Evaluate a + (b - a) * t. Values outside zero through one extrapolate.

### [distance](lisbongui/math_util.odin#L14)

```odin
distance :: proc(a, b: Vec2) -> f32
```

Compute the Euclidean distance between two points.

### [rgb](lisbongui/math_util.odin#L19)

```odin
rgb :: proc(v: u32, alpha: u8 = 255) -> Color
```

Decode a packed 24-bit RGB value and optional alpha.

```odin
ink := lg.rgb(0x1e6bff, 200)
```

### [channel](lisbongui/math_util.odin#L23)

```odin
channel :: proc(n: f32) -> u8
```

Clamp a normalized component and round to the nearest byte.

### [fade](lisbongui/math_util.odin#L27)

```odin
fade :: proc(c: Color, t: f32) -> Color
```

Multiply the existing alpha by a factor.

### [mix_color](lisbongui/math_util.odin#L31)

```odin
mix_color :: proc(a, b: Color, t: f32) -> Color
```

Linearly interpolate all four byte channels with a clamped factor.

### [blend](lisbongui/math_util.odin#L41)

```odin
blend :: proc(bg, fg: Color) -> Color
```

Composite foreground over background in straight alpha. The new alpha is fg + bg * (1 - fg) in normalized units.

### [rgb_to_hsv](lisbongui/math_util.odin#L52)

```odin
rgb_to_hsv :: proc(c: Color) -> (h, s, v: f32)
```

Return normalized hue, saturation and value. Value is the maximum component. Saturation is the component range divided by value when nonzero.

### [hsv_to_rgb](lisbongui/math_util.odin#L73)

```odin
hsv_to_rgb :: proc(h, s, v: f32, a: u8 = 255) -> Color
```

Wrap hue into one turn and interpolate the appropriate one of six hue sectors.

### [rgb_to_hsl](lisbongui/math_util.odin#L92)

```odin
rgb_to_hsl :: proc(c: Color) -> (h, s, l: f32)
```

Return hue, saturation and lightness. Lightness is the average of the minimum and maximum components.

### [hsl_to_rgb](lisbongui/math_util.odin#L101)

```odin
hsl_to_rgb :: proc(h, s, l: f32, a: u8 = 255) -> Color
```

Compute value as lightness plus saturation times the smaller of lightness and one minus lightness, then convert through HSV.

### [srgb_to_linear](lisbongui/math_util.odin#L106)

```odin
srgb_to_linear :: proc(t: f32) -> f32
```

Divide by 12.92 below the transfer threshold 0.04045. Otherwise raise (t + 0.055) / 1.055 to 2.4.

### [linear_to_srgb](lisbongui/math_util.odin#L110)

```odin
linear_to_srgb :: proc(t: f32) -> f32
```

Multiply by 12.92 through 0.0031308. Otherwise return 1.055 times t to the power 1 / 2.4 minus 0.055.

### [luminance](lisbongui/math_util.odin#L114)

```odin
luminance :: proc(c: Color) -> f32
```

Return relative luminance using linear RGB weights.

### [contrast](lisbongui/math_util.odin#L122)

```odin
contrast :: proc(a, b: Color) -> f32
```

Return the ratio of the two relative luminances after adding 0.05 to each.

### [color_hex](lisbongui/math_util.odin#L127)

```odin
color_hex :: proc(c: Color, buf: []u8) -> string
```

Write uppercase RGBA hex with a leading number sign. Supply at least nine bytes. The result aliases buf.

### [parse_hex](lisbongui/math_util.odin#L131)

```odin
parse_hex :: proc(text: string) -> (Color, bool)
```

Accept six or eight hex digits, optionally prefixed with a number sign. The second result reports validity.

### [readable_color](lisbongui/math_util.odin#L159)

```odin
readable_color :: proc(preferred, background: Color, minimum: f32 = 4.5) -> Color
```

Use the requested foreground if it meets the minimum ratio over the given background. Otherwise return the higher-contrast black or white endpoint.

## 8. Identity and scoping

[Source](lisbongui/id_stack.odin)

Use a stable seed for each repeated row or object. The display portion ends before two number signs. The normal hash includes that hidden suffix. Three number signs select a root-relative identity from the suffix alone. Every push must have a matching pop in the same frame.

### [FNV_BASIS](lisbongui/id_stack.odin#L5)

```odin
FNV_BASIS :: Widget_ID(14695981039346656037)
```

### [hash_id](lisbongui/id_stack.odin#L6)

```odin
hash_id :: proc(s: string, seed := FNV_BASIS) -> Widget_ID
```

Compute 64-bit FNV-1a using an optional seed.

### [display_label](lisbongui/id_stack.odin#L14)

```odin
display_label :: proc(s: string) -> string
```

Borrow the visible prefix of a control label.

### [id_seed](lisbongui/id_stack.odin#L21)

```odin
id_seed :: proc(c: ^Context) -> Widget_ID
```

Obtain the top scope hash or the initial basis.

### [get_id](lisbongui/id_stack.odin#L25)

```odin
get_id :: proc(c: ^Context, s: string) -> Widget_ID
```

Resolve a label against the current stack, including the triple-hash escape.

### [push_id](lisbongui/id_stack.odin#L33)

```odin
push_id :: proc(c: ^Context, seed: Widget_ID)
```

Enter a scope using an already scoped seed. Compute it once with get_id under the intended parent. Rebuild the seed when the identity or parent changes. Pop once per push.

```odin
seed := lg.get_id(c, "Preview")
lg.push_id(c, seed)
defer lg.pop_id(c)
```

### [push_id_str](lisbongui/id_stack.odin#L37)

```odin
push_id_str :: proc(c: ^Context, s: string)
```

Enter a named scope.

### [push_id_int](lisbongui/id_stack.odin#L41)

```odin
push_id_int :: proc(c: ^Context, n: int)
```

Enter a scope derived from eight bytes of an integer.

### [push_id_ptr](lisbongui/id_stack.odin#L49)

```odin
push_id_ptr :: proc(c: ^Context, p: rawptr)
```

Enter a scope derived from an address. The address must be stable.

### [pop_id](lisbongui/id_stack.odin#L53)

```odin
pop_id :: proc(c: ^Context)
```

Remove the innermost scope.

## 9. Input snapshots

[Source](lisbongui/input.odin)

Key codes use the Raylib keyboard enumeration. Index the key arrays with a qualified key such as lg.Key.ENTER. Mouse button sets use Left, Right and Middle. Down describes the current state, pressed and released describe transitions. Set count to the number of valid typed runes. Repeat begins after 400 ms and repeats at 45 ms intervals.

### [Key](lisbongui/input.odin#L5)

```odin
Key :: rl.KeyboardKey
```

### [Mouse_Button](lisbongui/input.odin#L6)

```odin
Mouse_Button :: enum {Left, Right, Middle}
```

### [Buttons](lisbongui/input.odin#L12)

```odin
Buttons :: bit_set[Mouse_Button]
```

### [Input_State](lisbongui/input.odin#L13)

```odin
Input_State :: struct {
    mouse, delta, wheel: Vec2,
    down, pressed, released: Buttons,
    keys, hit, repeated: [512]bool,
    mods: Modifiers,
    text: [32]rune,
    count: int,
}
```

### [key_pressed](lisbongui/input.odin#L22)

```odin
key_pressed :: proc(c: ^Context, k: Key) -> bool
```

Check a key transition or repeat pulse.

### [key_down](lisbongui/input.odin#L26)

```odin
key_down :: proc(c: ^Context, k: Key) -> bool
```

Check whether a key is held or newly pressed.

### [arrow_step](lisbongui/input.odin#L30)

```odin
arrow_step :: proc(c: ^Context) -> int
```

Return positive one for right or up and negative one for left or down. Opposed inputs cancel.

### [feed_input](lisbongui/input.odin#L38)

```odin
feed_input :: proc(c: ^Context, input: Input_State, dt: f32)
```

Update time, repeat, pointer transitions, focus and previous-frame occlusion. Usually called by begin_frame.

### [navigation_delta](lisbongui/input.odin#L79)

```odin
navigation_delta :: proc(c: ^Context) -> Vec2
```

Compute a signed two-axis arrow vector in screen coordinates. Up decreases y. Simultaneous opposed keys cancel.

## 10. Platform choices

[Source](lisbongui/platform.odin)

Primary_Mod is Super on macOS and Ctrl on Windows and Linux. Word_Mod is Alt on macOS and Ctrl elsewhere. Pass the selected modifier directly into a Modifiers bit set. Cursor changes are applied once at frame end.

### [Cursor_Kind](lisbongui/platform.odin#L6)

```odin
Cursor_Kind :: enum {Default, Pointer, Text, Resize_H, Resize_V, Resize_NESW, Resize_NWSE, Move, Not_Allowed, Crosshair}
```

The Raylib adapter maps `Pointer` to a hand, `Text` to an insertion bar, `Move` to a four-way arrow and `Crosshair` to the precision cursor. A custom platform receives the final choice through `set_cursor` at frame end. In headless tests, read `c.cursor`.

### [Modifier](lisbongui/platform.odin#L19)

```odin
Modifier :: enum {Ctrl, Shift, Alt, Super}
```

### [Modifiers](lisbongui/platform.odin#L26)

```odin
Modifiers :: bit_set[Modifier]
```

### [Primary_Mod](lisbongui/platform.odin#L27)

```odin
Primary_Mod :: Modifier.Super when ODIN_OS == .Darwin else Modifier.Ctrl
```

### [Word_Mod](lisbongui/platform.odin#L28)

```odin
Word_Mod :: Modifier.Alt when ODIN_OS == .Darwin else Modifier.Ctrl
```

### [system_font](lisbongui/platform.odin#L31)

```odin
system_font :: proc(mono := false, bold := false, allocator := context.allocator, weight: int = 0) -> string
```

Search platform paths. Return an allocated path or the empty string. Release a nonempty result with the supplied allocator. Use weight 500 for medium or 600 for semibold when looking up a sans face.

## 11. Focus and interaction

[Source](lisbongui/focus.odin)

Tab and Shift+Tab traverse enabled focus targets. Enter and Space activate a focused action. Pointer presses capture controls until release, even if a drag leaves the bounds. A click completes inside the control. Queries refer to the latest behavior or item declaration. Composite controls can leave an inner control as the latest item. Read the result before declaring another widget.

### [Layer](lisbongui/focus.odin#L3)

```odin
Layer :: enum {Base, Floating, Popup, Modal, Toast, Tooltip}
```

### [Region](lisbongui/focus.odin#L12)

```odin
Region :: struct {
    id: Widget_ID,
    rect: Rect,
    layer: Layer,
    z: int,
    trap: bool,
}
```

### [Focus_Trap](lisbongui/focus.odin#L20)

```odin
Focus_Trap :: struct {
    id, opener: Widget_ID,
}
```

Scope and opener saved on entry to a trapping surface. Context management restores an eligible opener on dismissal.

### [Focus_Item](lisbongui/focus.odin#L24)

```odin
Focus_Item :: struct {
    id, scope: Widget_ID,
}
```

### [Interaction](lisbongui/focus.odin#L28)

```odin
Interaction :: struct {
    id: Widget_ID,
    rect: Rect,
    hovered, pressed, held, clicked, focused, right_clicked: bool,
    state: ^State,
    node: int,
}
```

### [register_region](lisbongui/focus.odin#L36)

```odin
register_region :: proc(c: ^Context, r: Rect, trap := false)
```

Record the active scope, layer, rectangle and depth for the next frame. A trap also captures outside interaction. Traps save their focus owner and nest in opening order. Escape dismisses the innermost active surface.

### [hit_test](lisbongui/focus.odin#L95)

```odin
hit_test :: proc(c: ^Context, r: Rect) -> bool
```

Check point containment, effective clipping, disabled state and owning surface.

### [widget_behavior](lisbongui/focus.odin#L105)

```odin
widget_behavior :: proc(
    c: ^Context,
    id: Widget_ID,
    r: Rect,
    disabled := false,
    focusable := true,
    cursor := Cursor_Kind.Pointer,
    name: string = "",
    role: Access_Role = .Button,
) -> Interaction
```

Register a focus target with a stable ID, an accessible name and role. Read hover, focus, click, capture and semantic index from the result. A name supplied through accessible_name takes precedence.

```odin
action := lg.widget_behavior(c, lg.get_id(c, "Tile"), rect)
```

### [last_item_hovered](lisbongui/focus.odin#L197)

```odin
last_item_hovered :: proc(c: ^Context) -> bool
```

Query the last recorded hover flag.

### [last_item_clicked](lisbongui/focus.odin#L201)

```odin
last_item_clicked :: proc(c: ^Context) -> bool
```

Query the last recorded activation.

### [last_item_active](lisbongui/focus.odin#L205)

```odin
last_item_active :: proc(c: ^Context) -> bool
```

Check the last widget’s held pointer capture.

### [last_item_focused](lisbongui/focus.odin#L209)

```odin
last_item_focused :: proc(c: ^Context) -> bool
```

Check the last widget’s keyboard focus.

### [last_item_rect](lisbongui/focus.odin#L213)

```odin
last_item_rect :: proc(c: ^Context) -> Rect
```

Read the recorded rectangle for anchoring another control.

### [set_focus](lisbongui/focus.odin#L217)

```odin
set_focus :: proc(c: ^Context, id: Widget_ID)
```

Set keyboard focus explicitly. Pass zero to clear it.

## 12. Motion

[Source](lisbongui/animation.odin)

Durations and time steps are seconds. Speed is a nonnegative decay rate. Frequency is in cycles per second. Damping of one is critical. Use distinct IDs for independent transitions. Context-driven transitions respect reduced_motion.

### [smooth](lisbongui/animation.odin#L5)

```odin
smooth :: proc(x, target, speed, dt: f32) -> f32
```

Take one exponential smoothing step using an explicit time interval.

### [smooth_to](lisbongui/animation.odin#L9)

```odin
smooth_to :: proc(c: ^Context, x, target: f32, speed: f32 = 16) -> f32
```

Use the frame time and honor reduced motion.

### [spring](lisbongui/animation.odin#L13)

```odin
spring :: proc(x, v: ^f32, target, dt: f32, frequency: f32 = 5, damping: f32 = 1)
```

Update both position and velocity in place using implicit integration.

### [animate](lisbongui/animation.odin#L23)

```odin
animate :: proc(c: ^Context, id: Widget_ID, target: f32, frequency: f32 = 5) -> f32
```

Track a scalar spring under the supplied ID. First use initializes at the target.

### [animate_color](lisbongui/animation.odin#L35)

```odin
animate_color :: proc(c: ^Context, id: Widget_ID, target: Color, speed: f32 = 15) -> Color
```

Track four floating-point channels and return a rounded color.

## 13. Themes and scoped styles

[Source](lisbongui/theme.odin)

Light and Dark are complete semantic token sets. The default radii are 5, 9, 14 and 9999 pixels. Spacing steps are 4, 8, 12, 16 and 24. Control heights are 26, 34 and 42. A custom theme replaces the whole structure. Start with lisbon_theme and change the fields you need. Style pushes share a last-in-first-out stack. A pop restores the entire saved theme.

### [Theme_Mode](lisbongui/theme.odin#L3)

```odin
Theme_Mode :: enum {Light, Dark}
```

### [Shadow](lisbongui/theme.odin#L8)

```odin
Shadow :: struct {
    blur: f32,
    offset: Vec2,
    color: Color,
}
```

### [Style_Color](lisbongui/theme.odin#L14)

```odin
Style_Color :: enum {
    bg_canvas,
    bg_surface,
    bg_surface_alt,
    bg_elevated,
    bg_hover,
    bg_active,
    border_subtle,
    border_strong,
    text_primary,
    text_secondary,
    text_disabled,
    accent,
    accent_hover,
    accent_subtle,
    on_accent,
    success,
    warning,
    danger,
    focus_ring,
}
```

### [Theme](lisbongui/theme.odin#L36)

```odin
Theme :: struct {
    mode: Theme_Mode,
    bg_canvas, bg_surface, bg_surface_alt, bg_elevated, bg_hover, bg_active, border_subtle, border_strong, text_primary, text_secondary, text_disabled, accent, accent_hover, accent_subtle, on_accent, success, warning, danger, focus_ring: Color,
    radius_sm, radius_md, radius_lg, radius_pill: f32,
    space_xs, space_sm, space_md, space_lg, space_xl: f32,
    control_sm, control_md, control_lg: f32,
    shadow_sm, shadow_md, shadow_lg: Shadow,
}
```

### [lisbon_theme](lisbongui/theme.odin#L45)

```odin
lisbon_theme :: proc(mode: Theme_Mode) -> Theme
```

Construct a complete palette and geometry token set.

### [set_theme_mode](lisbongui/theme.odin#L86)

```odin
set_theme_mode :: proc(c: ^Context, mode: Theme_Mode)
```

Replace the current theme with a built-in palette.

### [toggle_theme](lisbongui/theme.odin#L90)

```odin
toggle_theme :: proc(c: ^Context)
```

Switch between the two built-in themes.

### [set_custom_theme](lisbongui/theme.odin#L94)

```odin
set_custom_theme :: proc(c: ^Context, t: Theme)
```

Install an application-provided theme by value.

### [push_style_color](lisbongui/theme.odin#L98)

```odin
push_style_color :: proc(c: ^Context, key: Style_Color, value: Color)
```

Save the whole theme and replace one semantic color.

```odin
lg.push_style_color(c, .accent, c.theme.success)
defer lg.pop_style_color(c)
```

### [pop_style_color](lisbongui/theme.odin#L142)

```odin
pop_style_color :: proc(c: ^Context)
```

Restore the most recent theme snapshot.

### [push_radius](lisbongui/theme.odin#L146)

```odin
push_radius :: proc(c: ^Context, n: f32)
```

Temporarily change the medium radius.

### [pop_radius](lisbongui/theme.odin#L151)

```odin
pop_radius :: pop_style_color
```

Restore the previous theme after a radius override.

## 14. Font handles and measurement

[Source](lisbongui/font.odin)

A handle belongs to its creating context. Zero selects the built-in bitmap face. Font loading requires the Raylib backend and trusted font bytes. It returns zero on failure. Default SDF loading uses 48-pixel sources. Raster loading uses twice the requested size times the font scale, DPI scale and interface zoom at load time, clamped to 16 through 128. The context owns a copy of the raster source and can rebuild a larger atlas at frame start, preserving the handle. Role sizes in logical pixels are Display 28, H1 22, H2 18, H3 15, Body 14, Body_Small 12.5, Caption 11 and Mono 13. Zero size in a drawing or measurement call selects the role size.

### [Text_Role](lisbongui/font.odin#L10)

```odin
Text_Role :: enum {Body, Display, H1, H2, H3, Body_Small, Caption, Mono}
```

### [Font_Handle](lisbongui/font.odin#L21)

```odin
Font_Handle :: distinct int
```

### [Font_Mode](lisbongui/font.odin#L22)

```odin
Font_Mode :: enum {SDF, Raster}
```

### [Font_Data](lisbongui/font.odin#L27)

```odin
Font_Data :: struct {
    font: rl.Font,
    mode: Font_Mode,
    scale: f32,
    glyphs: map[rune]int,
    fallback: Font_Handle,
    raster_source: []byte,
    nominal_size: f32,
}
```

### [Measurement](lisbongui/font.odin#L37)

```odin
Measurement :: struct {
    stamp: u64,
    key: Widget_ID,
    size, spacing: f32,
    font: Font_Handle,
    result: Vec2,
}
```

### [role_size](lisbongui/font.odin#L45)

```odin
role_size :: proc(role: Text_Role) -> f32
```

Return the base semantic size. Use `font_size` for the effective size in a specific context.

### [line_height](lisbongui/font.odin#L50)

```odin
line_height :: proc(role: Text_Role) -> f32
```

Return the base line box height. Use `text_line_height` for the effective line height.

### [set_font_scale](lisbongui/font.odin#L56)

```odin
set_font_scale :: proc(c: ^Context, scale: f32)
```

Set the context's text multiplier from 0.75 through 3. Positive values are clamped. Zero, negative and nonfinite values restore 1. This also applies to `Init_Opts.font_scale`. The setting affects subsequent measurements and drawing, including explicit sizes and letter spacing. Change it before the frame for consistent layout. Interface zoom remains independent. Read the current setting from `c.font_scale`.

```odin
lg.set_font_scale(c, 1.5)
```

### [font_size](lisbongui/font.odin#L61)

```odin
font_size :: proc(c: ^Context, role: Text_Role = .Body, size: f32 = 0) -> f32
```

Return the logical size after applying the font multiplier. A positive size overrides the base role size. Use this result for positioning. Pass the original nominal size to `measure_text` and `draw_text` so they apply the multiplier once.

### [text_line_height](lisbongui/font.odin#L65)

```odin
text_line_height :: proc(c: ^Context, role: Text_Role = .Body) -> f32
```

Return the role's line height times the font multiplier. Low-level multiline draw commands use a separate fixed line step of 1.4 times the effective size. Use `measure_text` for those bounds.

```odin
height := max(34, lg.text_line_height(c) + 10)
```

### [set_font](lisbongui/font.odin#L75)

```odin
set_font :: proc(c: ^Context, role: Text_Role, handle: Font_Handle)
```

Associate one semantic role with a context-local font handle.

### [load_font_from_file](lisbongui/font.odin#L79)

```odin
load_font_from_file :: proc(
    c: ^Context,
    path: string,
    mode: Font_Mode = .SDF,
    extra: []rune = nil,
    size: f32 = 16,
) -> Font_Handle
```

Load a trusted font path. The file read buffer is released after atlas creation. The renderer retains its own copy for raster faces.

```odin
face := lg.load_font_from_file(c, "assets/Body.ttf")
if face != 0 {lg.set_font(c, .Body, face)}
```

### [load_font_from_memory](lisbongui/font.odin#L94)

```odin
load_font_from_memory :: proc(
    c: ^Context,
    bytes: []u8,
    mode: Font_Mode = .SDF,
    extra: []rune = nil,
    size: f32 = 16,
) -> Font_Handle
```

Build an atlas from application bytes. Extra runes extend the standard requested set.

```odin
face := lg.load_font_from_memory(c, #load("assets/Body.ttf"), .Raster)
```

### [glyph_width](lisbongui/font.odin#L239)

```odin
glyph_width :: proc(c: ^Context, font: Font_Handle, ch: rune, size: f32) -> f32
```

Return a single advance using the nominal size multiplied by the context font scale. Tab advances four spaces.

### [measure_text](lisbongui/font.odin#L255)

```odin
measure_text :: proc(c: ^Context, s: string, role: Text_Role = .Body, size: f32 = 0, spacing: f32 = 0) -> Vec2
```

Measure one or more lines with optional letter spacing. Uses the per-frame cache.

### [wrap_text](lisbongui/font.odin#L283)

```odin
wrap_text :: proc(c: ^Context, s: string, width: f32, role: Text_Role = .Body) -> []string
```

Return a frame-allocated slice of lines borrowing bytes from the input string.

### [ellipsis](lisbongui/font.odin#L320)

```odin
ellipsis :: proc(c: ^Context, s: string, width: f32, role: Text_Role = .Body, size: f32 = 0) -> string
```

Return a fitting prefix with an ellipsis. Very narrow bounds can produce an empty string.

### [embedded_font](lisbongui/font.odin#L338)

```odin
embedded_font :: proc(role: Text_Role = .Body) -> []byte
```

Borrow immutable embedded TTF bytes. H1 uses bold. Display, H2 and H3 use semibold. Caption uses medium. Mono selects a monospaced face. The remaining roles use regular.

```odin
face := lg.load_font_from_memory(c, lg.embedded_font(.Mono), .Raster)
```

## 15. Vector icons

[Source](lisbongui/icons.odin)

Icons use normalized 24-unit paths and scale to the smaller side of the destination rectangle. None intentionally emits no strokes. These icons require no external font.

### [Icon](lisbongui/icons.odin#L3)

```odin
Icon :: enum {
    None,
    Check,
    Cross,
    Chevron_Up,
    Chevron_Down,
    Chevron_Left,
    Chevron_Right,
    Plus,
    Minus,
    Search,
    Settings,
    Folder,
    File,
    Save,
    Copy,
    Paste,
    Trash,
    Edit,
    Eye,
    Eye_Off,
    Sun,
    Moon,
    Info,
    Warning,
    Error,
    Success,
    Lock,
    Unlock,
    Play,
    Pause,
    Refresh,
    Calendar,
    Clock,
    Filter,
    Sort_Asc,
    Sort_Desc,
    Menu,
    More_H,
    More_V,
    Pin,
    Maximize,
    Minimize,
    Link,
    Code,
    Home,
    Star,
    Heart,
    Download,
    Upload,
    Sliders,
    Layers,
    Grid,
    List,
    Terminal,
    Palette,
    Keyboard,
    Bell,
    External_Link,
    Undo,
    Redo,
    Zoom_In,
    Zoom_Out,
    User,
    Chart,
    Nodes,
    Table,
    Mail,
    Arrow_Right,
    Arrow_Left,
}
```

### [draw_icon](lisbongui/icons.odin#L75)

```odin
draw_icon :: proc(c: ^Context, kind: Icon, r: Rect, color: Color)
```

Emit vector strokes and circles inside a supplied rectangle.

```odin
lg.draw_icon(c, .Folder, rect, c.theme.accent)
```

## 16. Drawing and clipping

[Source](lisbongui/draw_list.odin)

All primitives inherit the active clip, depth and layer. Widths and radii are logical pixels. A zero border width omits the stroke. When shadow blur is positive and ambient_shadow is unset, a second shadow and a top highlight are derived automatically. Set shimmer to the position of a moving highlight in Shimmer mode. Clear colors are transparent. The default gradient is solid. Zero blur on both shadows disables soft shadows. The command recorder keeps a copy of text. Texture handles remain borrowed. Scissors are represented by each command’s effective clip.

### [Texture_Handle](lisbongui/draw_list.odin#L7)

```odin
Texture_Handle :: rl.Texture2D
```

### [Gradient](lisbongui/draw_list.odin#L8)

```odin
Gradient :: enum {Solid, Vertical, Horizontal, Radial, Shimmer}
```

### [Box_Style](lisbongui/draw_list.odin#L16)

```odin
Box_Style :: struct {
    radii: Corner_Radii,
    border_width: f32,
    border_color: Color,
    shadow, ambient_shadow: Shadow,
    highlight: Color,
    shimmer: f32,
    gradient: Gradient,
    end_color: Color,
}
```

### [Draw_Kind](lisbongui/draw_list.odin#L27)

```odin
Draw_Kind :: enum {Box, Text, Line, Circle, Image, Sector}
```

### [Draw_Cmd](lisbongui/draw_list.odin#L36)

```odin
Draw_Cmd :: struct {
    kind: Draw_Kind,
    layer: Layer,
    z: int,
    clip, rect: Rect,
    color: Color,
    box: Box_Style,
    text: string,
    font: Font_Handle,
    size, spacing: f32,
    texture: Texture_Handle,
    source: Rect,
    angles: Vec2,
}
```

| Kind | Geometry and units |
| --- | --- |
| `Box` | `rect` holds the outer bounds. Read the border, corner radii, gradient and shadows from `box`. |
| `Text` | Start at `rect.x, rect.y`. Use the supplied font handle, effective `size` and `spacing`. The string is valid until the next frame. |
| `Line` | Start at `rect.x, rect.y` and add the signed `rect.w, rect.h` to get the endpoint. `size` is the stroke width. |
| `Circle` | `rect` is the bounding square. Zero `size` fills the disk. A positive value sets the ring width. |
| `Image` | `rect` is the destination. `source` uses texture coordinates in pixels. The application owns the texture. |
| `Sector` | `rect` bounds the outer circle. `size` is the inner radius. `angles` holds the start and clockwise sweep in radians. |

After finalization, command geometry and clips already include zoom and pan. The accessibility snapshot retains logical coordinates. A renderer must preserve the order of the finalized commands.

### [push_clip](lisbongui/draw_list.odin#L51)

```odin
push_clip :: proc(c: ^Context, r: Rect, replace := false)
```

Save the current scissor and intersect with the new box. Set replace to intersect against the viewport instead.

### [pop_clip](lisbongui/draw_list.odin#L56)

```odin
pop_clip :: proc(c: ^Context)
```

Restore the previous scissor.

### [visible](lisbongui/draw_list.odin#L75)

```odin
visible :: proc(c: ^Context, r: Rect) -> bool
```

Return true for a positive-area rectangle overlapping the active scissor.

### [draw_box](lisbongui/draw_list.odin#L94)

```odin
draw_box :: proc(c: ^Context, r: Rect, color: Color, style: Box_Style = {})
```

Emit a box with independent corners, an optional border, gradient and shadow.

```odin
lg.draw_box(c, rect, c.theme.bg_surface, {radii = lg.corners(12), shadow = c.theme.shadow_md})
```

### [draw_rect](lisbongui/draw_list.odin#L108)

```odin
draw_rect :: proc(c: ^Context, r: Rect, color: Color, radius: f32 = 0, border: f32 = 0, stroke: Color = {})
```

Emit a solid or uniformly rounded rectangle with optional outline.

### [draw_line](lisbongui/draw_list.odin#L112)

```odin
draw_line :: proc(c: ^Context, a, b: Vec2, color: Color, width: f32 = 1)
```

Draw a segment between two endpoints at the requested width.

### [draw_circle](lisbongui/draw_list.odin#L122)

```odin
draw_circle :: proc(c: ^Context, p: Vec2, radius: f32, color: Color, stroke: f32 = 0)
```

Fill a disk or use a positive stroke to draw a ring.

### [draw_sector](lisbongui/draw_list.odin#L130)

```odin
draw_sector :: proc(c: ^Context, p: Vec2, inner, outer, start, sweep: f32, color: Color)
```

Draw a disk or ring segment. The start and sweep use clockwise radians from the right. A sweep of one full turn draws a complete circle. For a custom renderer, a Sector command carries the outer bounding square in rect, the inner radius in size, and the start and sweep in angles. Zoom transforms the square and radii, preserving angles.

```odin
lg.draw_sector(c, {100, 100}, 38, 60, 0, 1.57, c.theme.accent)
```

### [draw_arc](lisbongui/draw_list.odin#L141)

```odin
draw_arc :: proc(c: ^Context, p: Vec2, radius, from, to: f32, col: Color, width: f32 = 2)
```

Draw a circular arc. Angles are in radians, increasing clockwise in screen coordinates.

### [bezier_point](lisbongui/draw_list.odin#L152)

```odin
bezier_point :: proc(a, b, d, e: Vec2, t: f32) -> Vec2
```

Evaluate a cubic curve at the supplied parameter.

### [draw_bezier](lisbongui/draw_list.odin#L157)

```odin
draw_bezier :: proc(c: ^Context, a, b, d, e: Vec2, color: Color, width: f32 = 2)
```

Emit a cubic curve through the first and last points with two inner handles.

### [draw_text](lisbongui/draw_list.odin#L166)

```odin
draw_text :: proc(c: ^Context, pos: Vec2, text: string, color: Color, role: Text_Role = .Body, size: f32 = 0, spacing: f32 = 0)
```

Copy and draw UTF-8 text from a top-left position. Supply unscaled size and spacing. The position stays in logical coordinates.

### [draw_image](lisbongui/draw_list.odin#L196)

```odin
draw_image :: proc(
    c: ^Context,
    tex: Texture_Handle,
    dest: Rect,
    source: Rect = {},
    radius: f32 = 0,
    tint: Color = {255, 255, 255, 255},
)
```

Draw a borrowed texture. A zero source width uses the full texture. The default tint is opaque white.

## 17. Shader sources

[Source](lisbongui/shaders.odin)

These compile-time strings contain the GLSL 330 fragment programs. The box program receives eleven four-component vectors per primitive and up to twenty primitives per batch. The text program uses the alpha channel of a signed-distance atlas. See the architecture guide for the distance and coverage formulas.

### [BOX_SHADER](lisbongui/shaders.odin#L3)

```odin
BOX_SHADER :: #load("box.frag", string)
```

### [TEXT_SHADER](lisbongui/shaders.odin#L4)

```odin
TEXT_SHADER :: #load("text.frag", string)
```

## 18. Layout and tracks

[Source](lisbongui/layout.odin)

A zero Size_Spec selects Auto. A zero maximum leaves the size unbounded. Defaults use a column, start alignment, no padding, zero internal gap and one grid column. The root column has an eight-pixel gap. A row defaults to at least the medium control height and grows for larger body text. A positive min_column_width selects auto-fit. Row and column gap overrides fall back to gap. The measures slice supplies natural sizes to Fit tracks. For a computed first layout set count, measure and optional measure_data. The measurement callback supplies each child’s natural size and constraints before the first widget runs. cross_extent provides a custom intrinsic cross size. An explicit rectangle bypasses parent allocation. Keep all track slices alive until the layout closes. For a conditional container call its matching end only when begin returned true.

### [Size_Mode](lisbongui/layout.odin#L5)

```odin
Size_Mode :: enum {Auto, Pixels, Grow, Percent, Fit}
```

### [Size_Spec](lisbongui/layout.odin#L13)

```odin
Size_Spec :: struct {
    mode: Size_Mode,
    value, min_size, max_size: f32,
}
```

### [px](lisbongui/layout.odin#L18)

```odin
px :: proc(v: f32) -> Size_Spec
```

Create an absolute pixel size.

### [grow](lisbongui/layout.odin#L22)

```odin
grow :: proc(weight: f32 = 1, min_size: f32 = 0, max_size: f32 = 0) -> Size_Spec
```

Create a weighted flexible track with optional minimum and maximum.

### [percent](lisbongui/layout.odin#L26)

```odin
percent :: proc(p: f32) -> Size_Spec
```

Create a fraction of the inner parent dimension. Use 0.5 for half.

### [fit](lisbongui/layout.odin#L30)

```odin
fit :: proc() -> Size_Spec
```

Use the supplied natural content measurement.

### [Direction](lisbongui/layout.odin#L34)

```odin
Direction :: enum {Column, Row, Grid, Wrap_Row, Stack}
```

### [Alignment](lisbongui/layout.odin#L42)

```odin
Alignment :: enum {Start, Center, End, Space_Between, Space_Around, Space_Evenly, Stretch}
```

### [Layout_Opts](lisbongui/layout.odin#L52)

```odin
Layout_Opts :: struct {
    dir: Direction,
    width, height: Size_Spec,
    padding: Edges,
    gap, row_gap, col_gap: f32,
    columns: int,
    min_column_width, row_height: f32,
    align_main, align_cross: Alignment,
    tracks: []Size_Spec,
    count: int,
    measure: Measure_Proc,
    measure_data: rawptr,
    cross_extent: f32,
    measures: []f32,
    rect: Rect,
}
```

### [Layout](lisbongui/layout.odin#L69)

```odin
Layout :: struct {
    bounds: Rect,
    opts: Layout_Opts,
    cursor: Vec2,
    line_height: f32,
    count: int,
    slots: []Rect,
    measured: Vec2,
    state: ^State,
    marks: [dynamic]Flow_Mark,
}
```

### [resolve_size](lisbongui/layout.odin#L81)

```odin
resolve_size :: proc(spec: Size_Spec, full, remaining, natural: f32) -> f32
```

Resolve a size spec against the full dimension, remaining dimension and intrinsic size.

### [layout_compute](lisbongui/layout.odin#L127)

```odin
layout_compute :: proc(c: ^Context, r: Rect, specs: []Size_Spec, opts: Layout_Opts = {}, natural: []f32 = nil) -> []Rect
```

Allocate a frame-local array of exact track rectangles. The default direction is Column. Use col_gap for a row or row_gap for a column to override gap.

```odin
tracks := lg.layout_compute(c, rect, {lg.px(120), lg.grow()}, {dir = .Row, gap = 8})
```

### [current_layout](lisbongui/layout.odin#L198)

```odin
current_layout :: proc(c: ^Context) -> ^Layout
```

Borrow the current stack entry. A nested layout may grow the stack and invalidate this pointer.

### [remaining_rect](lisbongui/layout.odin#L202)

```odin
remaining_rect :: proc(c: ^Context) -> Rect
```

Return the unused area from the current cursor to the far corner.

### [layout_columns](lisbongui/layout.odin#L208)

```odin
layout_columns :: proc(c: ^Context, specs: []Size_Spec, height: f32 = -1, gap: f32 = 8, align: Alignment = .Start) -> []Rect
```

Consume one parent slot and return exact horizontal track bounds. The automatic height is at least 34 and grows with body text. Supply a nonnegative height to fix it.

```odin
cells := lg.layout_columns(c, {lg.grow(), lg.px(96)})
```

### [layout_row](lisbongui/layout.odin#L223)

```odin
layout_row :: layout_columns
```

Alias of layout_columns with the same argument order and result.

### [allocate_rect](lisbongui/layout.odin#L224)

```odin
allocate_rect :: proc(c: ^Context, width: Size_Spec = {}, height: Size_Spec = {}, natural: Vec2 = {100, 34}) -> Rect
```

Consume the next slot using width and height specs plus optional natural dimensions.

```odin
rect := lg.allocate_rect(c, lg.grow(), lg.px(36))
```

### [begin_layout](lisbongui/layout.odin#L310)

```odin
begin_layout :: proc(c: ^Context, name: string, options: Layout_Opts = {}) -> bool
```

Open a named scope with the supplied direction and optionally precomputed tracks.

### [end_layout](lisbongui/layout.odin#L358)

```odin
end_layout :: proc(c: ^Context)
```

Cache measured bounds and pop the layout and ID.

### [spacer](lisbongui/layout.odin#L394)

```odin
spacer :: proc(c: ^Context, n: f32)
```

Advance along the current flow axis by the given pixel distance.

### [begin_row](lisbongui/layout.odin#L402)

```odin
begin_row :: proc(c: ^Context, name: string, opts: Layout_Opts = {}) -> bool
```

Open horizontal flow. A tracks slice resolves exact widths before children execute.

```odin
if lg.begin_row(c, "Actions", {gap = 8}) {
    defer lg.end_row(c)
    lg.button(c, "Apply")
}
```

### [end_row](lisbongui/layout.odin#L408)

```odin
end_row :: end_layout
```

Close the current row.

### [begin_column](lisbongui/layout.odin#L409)

```odin
begin_column :: proc(c: ^Context, name: string, opts: Layout_Opts = {}) -> bool
```

Open vertical flow and enter a named ID scope.

```odin
if lg.begin_column(c, "Fields", {gap = 12}) {
    defer lg.end_column(c)
    lg.heading(c, "Profile", .H2)
    lg.label(c, "Edit your contact information")
}
```

### [end_column](lisbongui/layout.odin#L415)

```odin
end_column :: end_layout
```

Close the current column.

### [begin_wrap](lisbongui/layout.odin#L416)

```odin
begin_wrap :: proc(c: ^Context, name: string, opts: Layout_Opts = {}) -> bool
```

Lay out successive items on a new line when their widths overflow.

```odin
if lg.begin_wrap(c, "Tags", {gap = 6}) {
    defer lg.end_wrap(c)
    tags := []string{"Design", "Engineering", "Research"}
    for tag in tags {
        lg.tag(c, tag)
    }
}
```

### [end_wrap](lisbongui/layout.odin#L422)

```odin
end_wrap :: end_layout
```

Close the wrap container.

### [begin_grid](lisbongui/layout.odin#L423)

```odin
begin_grid :: proc(c: ^Context, name: string, opts: Layout_Opts = {}) -> bool
```

Open a grid using a column count or minimum column width.

```odin
if lg.begin_grid(c, "Grid", {columns = 3, gap = 8}) {
    defer lg.end_grid(c)
    names := []string{"Home", "Projects", "Settings"}
    for name in names {
        lg.button(c, name)
    }
}
```

### [end_grid](lisbongui/layout.odin#L429)

```odin
end_grid :: end_layout
```

Close the grid.

### [begin_stack](lisbongui/layout.odin#L430)

```odin
begin_stack :: proc(c: ^Context, name: string, opts: Layout_Opts = {}) -> bool
```

Share one box across multiple children for layering.

```odin
if lg.begin_stack(c, "Cover", {height = lg.px(120)}) {
    defer lg.end_stack(c)
    lg.image(c, texture, {aspect = .Cover})
    lg.badge(c, "Preview")
}
```

### [end_stack](lisbongui/layout.odin#L436)

```odin
end_stack :: end_layout
```

Close the stack.

### [Layout_Item](lisbongui/layout.odin#L440)

```odin
Layout_Item :: struct {
    width, height: Size_Spec,
    natural: Vec2,
}
```

### [Measure_Proc](lisbongui/layout.odin#L445)

```odin
Measure_Proc :: #type proc(c: ^Context, index: int, data: rawptr) -> Layout_Item
```

## 19. Scroll areas and virtual ranges

[Source](lisbongui/scroll.odin)

Scrolling defaults to vertical. Enable horizontal and optionally set no_vertical. Supply the content size when known or allow the previous frame’s measurement to determine it. A zero initial extent uses the available viewport. The default natural size is 280 by 220. The wheel applies momentum and Shift redirects it horizontally. A separate spring applies a visual rebound while keeping the logical offset legal. Drag the thumb for direct positioning. Offsets and row heights are in pixels. The last visible row is exclusive.

### [Virtual_Range](lisbongui/scroll.odin#L6)

```odin
Virtual_Range :: struct {
    first_visible, last_visible: int,
    offset_y: f32,
}
```

### [virtual_range](lisbongui/scroll.odin#L11)

```odin
virtual_range :: proc(count: int, row_height, offset, height: f32, overscan: int = 1) -> Virtual_Range
```

Return a half-open range and the signed top offset of its first row. The default overscan is one row on either side.

```odin
rows := lg.virtual_range(1_000_000, 28, offset, rect.h)
```

### [Scroll_Frame](lisbongui/scroll.odin#L21)

```odin
Scroll_Frame :: struct {
    scope: Widget_ID,
    name: string,
    focus_start: int,
    state: ^State,
    view: Rect,
    content: Vec2,
    axes: [2]bool,
}
```

### [Scroll_Opts](lisbongui/scroll.odin#L31)

```odin
Scroll_Opts :: struct {
    width, height: Size_Spec,
    content: Vec2,
    horizontal, no_vertical: bool,
    gap: f32,
    rect: Rect,
}
```

| Desired scroll behavior | Options |
| --- | --- |
| Vertical with measured content | Use the defaults. |
| Horizontal only | `horizontal = true, no_vertical = true` |
| Both axes | `horizontal = true` |
| A known canvas from the first frame | Set `content = {1200, 800}` and enable the required axes. |

The content origin moves with the scroll offset. Use the inner layout to position controls. A positive `rect` specifies the outer viewport, and `width` and `height` otherwise size the viewport in the parent flow. With automatic sizing the first pass measures the content, and the next pass can reserve the right gutter. The available width stays fixed during the fade. Panels narrower than 24 logical pixels keep their width and omit the vertical thumb.

### [scroll_thumb](lisbongui/scroll.odin#L74)

```odin
scroll_thumb :: proc(view: Rect, content, offset: f32, horizontal := false) -> Rect
```

Compute the proportional handle or an empty rectangle when the content fits.

### [scroll_update](lisbongui/scroll.odin#L88)

```odin
scroll_update :: proc(c: ^Context, id: Widget_ID, r: Rect, content: Vec2, axes: [2]bool = {false, true}) -> ^State
```

Apply wheel input, inertia, bounds and handle dragging. The axes are horizontal first and vertical second. Return the persistent scroll state. For custom scroll views, call this once per frame before laying out children and paint the thumbs after restoring the outer clip.

### [draw_scrollbars](lisbongui/scroll.odin#L164)

```odin
draw_scrollbars :: proc(c: ^Context, s: ^State, r: Rect, content: Vec2)
```

Render the current scrollbar thumbs. Pass zero content extent for disabled axes. The thumb stays visible for one second after activity and fades over 0.3 seconds. With reduced motion it disappears at the end of the timer.

### [begin_scroll_area](lisbongui/scroll.odin#L178)

```odin
begin_scroll_area :: proc(c: ^Context, name: string, opts: Scroll_Opts = {}) -> bool
```

Open a clipped, translated column. A vertical area can measure its content automatically. Vertical overflow reserves 12 logical pixels on the right when the area is at least 24 pixels wide. Use `remaining_rect` inside the area to place custom controls clear of the scrollbar. Fading keeps the layout and hit targets in place. An overflowing area of noninteractive content has its own keyboard target. Use arrows, Page keys, Home and End.

```odin
if lg.begin_scroll_area(c, "Feed", {height = lg.px(180)}) {
    defer lg.end_scroll_area(c)
    for i in 0 ..< 20 {
        lg.push_id_int(c, i)
        defer lg.pop_id(c)
        lg.button(c, lg.frame_fmt(c, "Update %d", i+1), {full_width = true})
    }
}
```

### [end_scroll_area](lisbongui/scroll.odin#L229)

```odin
end_scroll_area :: proc(c: ^Context)
```

Cache the measured content extent, restore the clip and paint the scrollbars.

## 20. Typed drag and drop

[Source](lisbongui/drag_drop.odin)

Declare a source immediately after the source control. The payload is a shallow byte copy of at most 256 bytes. Pointers inside a payload must remain valid through release. Use stable IDs for complex objects. The preview copies up to 128 bytes of label. A drag starts after five pixels of travel and Escape cancels it.

### [Drag](lisbongui/drag_drop.odin#L3)

```odin
Drag :: struct {
    source: Widget_ID,
    keyboard: bool,
    kind: typeid,
    payload: [256]u8,
    label: [128]u8,
    length: int,
}
```

### [drag_source](lisbongui/drag_drop.odin#L12)

```odin
drag_source :: proc(c: ^Context, value: $T, label: string = "") -> bool
```

Attach a typed payload to the latest behavior. Drag with the pointer or press the primary modifier plus Shift+D on the focused source, then Tab to the target. Returns true while it owns a drag.

```odin
lg.button(c, "Drag me")
lg.drag_source(c, row_id, "Move row")
```

### [drop_target](lisbongui/drag_drop.odin#L28)

```odin
drop_target :: proc(c: ^Context, r: Rect, out: ^$T) -> bool
```

Highlight matching payloads. Release over the destination or activate a focused keyboard destination. Returns true only after copying the matched value.

```odin
if lg.drop_target(c, rect, &row_id) {selected = row_id}
```

## 21. Editable UTF-8 storage

[Source](lisbongui/text_buffer.odin)

Initialize with text_buffer_make and pair with text_buffer_destroy. The caller owns the buffer. Positions are UTF-8 byte offsets at rune boundaries. Lines and columns start at zero and column counts runes. max_length limits rune count, with zero meaning unlimited. Each history has room for 128 snapshots. Text views are borrowed until the next mutation.

### [Text_Snapshot](lisbongui/text_buffer.odin#L8)

```odin
Text_Snapshot :: struct {
    text: string,
    cursor, anchor: int,
}
```

### [Text_Buffer](lisbongui/text_buffer.odin#L13)

```odin
Text_Buffer :: struct {
    data: [dynamic]u8,
    cursor, anchor, max_length: int,
    before, after: [dynamic]Text_Snapshot,
    allocator: mem.Allocator,
    merging: bool,
    last_end: int,
}
```

### [text_buffer_make](lisbongui/text_buffer.odin#L22)

```odin
text_buffer_make :: proc(initial: string = "", allocator := context.allocator) -> Text_Buffer
```

Allocate a buffer and place both endpoints at the end of the initial string.

```odin
buf := lg.text_buffer_make("Lisbon")
defer lg.text_buffer_destroy(&buf)
```

### [text_buffer_string](lisbongui/text_buffer.odin#L32)

```odin
text_buffer_string :: proc(b: ^Text_Buffer) -> string
```

Borrow all bytes as a string.

### [text_buffer_destroy](lisbongui/text_buffer.odin#L44)

```odin
text_buffer_destroy :: proc(b: ^Text_Buffer)
```

Release bytes, snapshots and history arrays.

### [text_set](lisbongui/text_buffer.odin#L53)

```odin
text_set :: proc(b: ^Text_Buffer, s: string)
```

Replace all text and clear history. Invalid UTF-8 is ignored.

### [text_undo](lisbongui/text_buffer.odin#L98)

```odin
text_undo :: proc(b: ^Text_Buffer) -> bool
```

Restore the preceding snapshot and return false when none is available.

### [text_redo](lisbongui/text_buffer.odin#L102)

```odin
text_redo :: proc(b: ^Text_Buffer) -> bool
```

Restore a previously undone snapshot and return false at the end of history.

### [safe_index](lisbongui/text_buffer.odin#L106)

```odin
safe_index :: proc(text: string, at: int) -> int
```

Clamp a byte offset and retreat to a valid rune start.

### [text_select](lisbongui/text_buffer.odin#L114)

```odin
text_select :: proc(b: ^Text_Buffer, anchor, cursor: int)
```

Set anchor and cursor to safe positions. Equal positions remove the selection.

### [text_selection](lisbongui/text_buffer.odin#L120)

```odin
text_selection :: proc(b: ^Text_Buffer) -> string
```

Borrow the selected text in increasing byte order.

### [text_insert](lisbongui/text_buffer.odin#L124)

```odin
text_insert :: proc(b: ^Text_Buffer, value: string, merge := false) -> bool
```

Replace the selection or insert at the caret. Return whether an edit took place. Enable merge for adjacent typed runs.

### [text_step](lisbongui/text_buffer.odin#L187)

```odin
text_step :: proc(s: string, at: int, forward: bool, word := false) -> int
```

Return a neighboring rune boundary or a word boundary when word is true.

### [text_delete](lisbongui/text_buffer.odin#L211)

```odin
text_delete :: proc(b: ^Text_Buffer, backward := true, word := false) -> bool
```

Delete the selection, previous rune or following rune. The optional word flag expands deletion to a word.

### [line_col](lisbongui/text_buffer.odin#L217)

```odin
line_col :: proc(s: string, at: int) -> (line, col: int)
```

Map a byte position to a zero-based line and rune column.

### [line_index](lisbongui/text_buffer.odin#L229)

```odin
line_index :: proc(s: string, line, col: int) -> int
```

Return the byte position of a line and rune column, clamped to available text.

### [matching_bracket](lisbongui/text_buffer.odin#L251)

```odin
matching_bracket :: proc(s: string, at: int) -> int
```

Find the paired parenthesis, square bracket or brace at a byte offset. Returns minus one on failure.

## 22. Display and feedback

[Source](lisbongui/widget_display.odin)

Opts is shared by display and selection controls. Zero width and height use the control’s natural dimensions or the enclosing track. A positive rect places the item directly. The optional alt string describes images, progress and loading indicators. Defaults are enabled, Primary tone, Medium size, Body role, Start alignment, no icons, no tooltip, Contain aspect and no presence indicator. Optional colors use theme tokens when their alpha is zero. wrap, loading, vertical, full_width, round, closable, indeterminate and show_value are false by default. Display-only controls have no keyboard action. Links and close targets follow button activation rules.

### [Tone](lisbongui/widget_display.odin#L7)

```odin
Tone :: enum {Primary, Secondary, Accent, Success, Warning, Danger, Neutral, Outline, Ghost}
```

### [Size](lisbongui/widget_display.odin#L19)

```odin
Size :: enum {Medium, Small, Large}
```

### [Aspect](lisbongui/widget_display.odin#L25)

```odin
Aspect :: enum {Contain, Cover, Stretch}
```

### [Presence](lisbongui/widget_display.odin#L31)

```odin
Presence :: enum {None, Online, Busy, Away}
```

### [Opts](lisbongui/widget_display.odin#L38)

```odin
Opts :: struct {
    width, height: Size_Spec,
    rect: Rect,
    disabled, full_width, loading, round, wrap, vertical, closable, indeterminate, show_value: bool,
    variant: Tone,
    size: Size,
    role: Text_Role,
    align: Alignment,
    icon, trailing: Icon,
    color, border: Color,
    radius, thickness: f32,
    tooltip, alt: string,
    texture: Texture_Handle,
    aspect: Aspect,
    status: Presence,
}
```

### [tone_color](lisbongui/widget_display.odin#L55)

```odin
tone_color :: proc(c: ^Context, t: Tone) -> Color
```

Resolve a tone to its theme foreground.

### [label](lisbongui/widget_display.odin#L164)

```odin
label :: proc(c: ^Context, text: string, opts: Opts = {})
```

Place text using the role and alignment. Enable wrap for word wrapping. Long single lines use an ellipsis. Explicit line breaks and wrapped text reserve the resulting line heights in flow layouts.

```odin
lg.label(c, "Ready", {variant = .Success})
```

### [label_fmt](lisbongui/widget_display.odin#L168)

```odin
label_fmt :: proc(c: ^Context, format: string, args: ..any)
```

Format and display a body label using the frame allocator.

```odin
lg.label_fmt(c, "Page %d", page + 1)
```

### [heading](lisbongui/widget_display.odin#L172)

```odin
heading :: proc(c: ^Context, text: string, role: Text_Role = .H1, opts: Opts = {})
```

Add a heading with vertical spacing. H1 is the default. Wrapped headings reserve all measured lines. Set wrap and the desired width.

```odin
lg.heading(c, "Dashboard", .Display)
```

### [Span](lisbongui/widget_display.odin#L178)

```odin
Span :: struct {
    text: string,
    color, background: Color,
    bold, mono, link: bool,
}
```

### [rich_text](lisbongui/widget_display.odin#L184)

```odin
rich_text :: proc(c: ^Context, spans: []Span, opts: Opts = {}) -> int
```

Draw inline spans with optional color, background, bold, mono or link styling. Return the activated span index or minus one.

```odin
link := lg.rich_text(c, {{text = "Read "}, {text = "more", link = true}})
```

### [badge](lisbongui/widget_display.odin#L215)

```odin
badge :: proc(c: ^Context, text: string, opts: Opts = {})
```

Show a compact status pill. Outline draws a border in place of the tinted fill.

```odin
lg.badge(c, "Published", {variant = .Success})
```

### [tag](lisbongui/widget_display.odin#L227)

```odin
tag :: proc(c: ^Context, name: string, opts: Opts = {}) -> bool
```

Draw a pill with optional icon and close affordance. A true result requests removal by the caller.

```odin
if lg.tag(c, "Design", {closable = true}) {visible = false}
```

### [divider](lisbongui/widget_display.odin#L248)

```odin
divider :: proc(c: ^Context, text: string = "", opts: Opts = {})
```

Draw a thin separator, optionally vertical or with a centered caption.

```odin
lg.divider(c, "OR")
```

### [icon](lisbongui/widget_display.odin#L274)

```odin
icon :: proc(c: ^Context, kind: Icon, opts: Opts = {})
```

Allocate an icon-sized slot and draw a procedural icon in it.

```odin
lg.icon(c, .Settings, {variant = .Accent})
```

### [image](lisbongui/widget_display.odin#L280)

```odin
image :: proc(c: ^Context, tex: Texture_Handle, opts: Opts = {})
```

Display a borrowed texture with contain, cover or stretch sizing. Optional radius and border apply to the image box. For interaction use [image_view](#image_view) or [image_button](#image_button).

```odin
lg.image(c, texture, {aspect = .Cover, radius = 8})
```

### [avatar](lisbongui/widget_display.odin#L294)

```odin
avatar :: proc(c: ^Context, name: string, opts: Opts = {})
```

Show a circular image or initials with a deterministic color and optional presence indicator.

```odin
lg.avatar(c, "Ana Costa", {status = .Online})
```

### [spinner](lisbongui/widget_display.odin#L340)

```odin
spinner :: proc(c: ^Context, opts: Opts = {})
```

Draw an animated rotating arc. Reduced motion fixes its angle.

```odin
lg.spinner(c)
```

### [skeleton](lisbongui/widget_display.odin#L354)

```odin
skeleton :: proc(c: ^Context, opts: Opts = {})
```

Animate a moving highlight across a rectangle or rounded placeholder. Reduced motion selects a stationary solid shape.

```odin
lg.skeleton(c, {width = lg.px(160)})
```

### [progress_bar](lisbongui/widget_display.odin#L368)

```odin
progress_bar :: proc(c: ^Context, value: f32, opts: Opts = {})
```

Clamp a normalized value and draw its fill. Options enable an indeterminate sweep or percentage label.

```odin
lg.progress_bar(c, 0.72, {show_value = true})
```

### [radial_gauge](lisbongui/widget_display.odin#L398)

```odin
radial_gauge :: proc(c: ^Context, value: f32, opts: Opts = {})
```

Render a normalized arc and centered percentage. The default thickness is seven pixels.

```odin
lg.radial_gauge(c, 0.84, {thickness = 9})
```

### [heading_fmt](lisbongui/widget_display.odin#L415)

```odin
heading_fmt :: proc(c: ^Context, role: Text_Role, format: string, args: ..any)
```

Format heading text with an explicit role.

```odin
lg.heading_fmt(c, .H2, "Step %d", step + 1)
```

### [badge_fmt](lisbongui/widget_display.odin#L419)

```odin
badge_fmt :: proc(c: ^Context, tone: Tone, format: string, args: ..any)
```

Format a status badge with a supplied tone.

```odin
lg.badge_fmt(c, .Accent, "%d tasks", count)
```

## 23. Buttons and selection

[Source](lisbongui/widget_buttons.odin)

Button_Opts is an alias of Opts. Set alt for image and status descriptions. The default button is a medium primary action with content width. Secondary, Ghost, Outline, Success and Danger select alternative treatments. Set full_width for a trailing grow control. A loading button shows a spinner and blocks activation. Click with the primary button or focus with Tab and activate with Enter or Space. A true action result means activation. A true value-control result means a change.

### [Button_Opts](lisbongui/widget_buttons.odin#L4)

```odin
Button_Opts :: Opts
```

### [Check_State](lisbongui/widget_buttons.odin#L5)

```odin
Check_State :: enum {Unchecked, Checked, Indeterminate}
```

### [button](lisbongui/widget_buttons.odin#L41)

```odin
button :: proc(c: ^Context, name: string, opts: Opts = {}) -> bool
```

Return true when activated. Supply icon, trailing, size, variant and loading to customize the action.

```odin
if lg.button(c, "Save", {icon = .Save}) {save()}
```

### [icon_button](lisbongui/widget_buttons.odin#L128)

```odin
icon_button :: proc(c: ^Context, name: string, kind: Icon, opts: Opts = {}) -> bool
```

Use an icon in a square or circular action. The visible name supplies its default tooltip.

```odin
lg.icon_button(c, "Refresh", .Refresh, {round = true})
```

### [toggle_button](lisbongui/widget_buttons.odin#L143)

```odin
toggle_button :: proc(c: ^Context, name: string, val: ^bool, opts: Opts = {}) -> bool
```

Invert a boolean and return true when activated. The pressed value uses the selected tone.

```odin
lg.toggle_button(c, "Pin", &pinned)
```

### [checkbox](lisbongui/widget_buttons.odin#L217)

```odin
checkbox :: proc(c: ^Context, name: string, val: ^bool, opts: Opts = {}) -> bool
```

Toggle a boolean with a check indicator.

```odin
lg.checkbox(c, "Visible", &visible)
```

### [checkbox_tri](lisbongui/widget_buttons.odin#L226)

```odin
checkbox_tri :: proc(c: ^Context, name: string, val: ^Check_State, opts: Opts = {}) -> bool
```

Cycle Unchecked, Checked and Indeterminate, returning true on a transition.

```odin
lg.checkbox_tri(c, "All", &check_state)
```

### [switch_toggle](lisbongui/widget_buttons.odin#L238)

```odin
switch_toggle :: proc(c: ^Context, name: string, val: ^bool, opts: Opts = {}) -> bool
```

Invert the supplied boolean and animate the thumb to the corresponding end.

```odin
lg.switch_toggle(c, "Notifications", &enabled)
```

### [radio_button](lisbongui/widget_buttons.odin#L247)

```odin
radio_button :: proc(c: ^Context, name: string, selected: ^int, index: int, opts: Opts = {}) -> bool
```

Set the selected integer to index and return true when it changes.

```odin
lg.radio_button(c, "Manual", &mode, 2)
```

### [radio_group](lisbongui/widget_buttons.odin#L256)

```odin
radio_group :: proc(c: ^Context, name: string, selected: ^int, options: []string, opts: Opts = {}) -> bool
```

Provide one choice per label. Arrows wrap around the group. Set vertical to stack the choices.

```odin
lg.radio_group(c, "Output", &mode, {"Web", "Print"})
```

### [segmented_control](lisbongui/widget_buttons.odin#L299)

```odin
segmented_control :: proc(c: ^Context, name: string, selected: ^int, options: []string, opts: Opts = {}) -> bool
```

Animate an indicator to the chosen segment. Pointer position selects a segment and arrows change the active index.

```odin
lg.segmented_control(c, "View", &view, {"Day", "Week", "Month"})
```

### [chip_group](lisbongui/widget_buttons.odin#L343)

```odin
chip_group :: proc(c: ^Context, name: string, selected: []bool, labels: []string, opts: Opts = {}) -> bool
```

Present wrapping multi-select chips. The shorter of the two slices determines the number displayed. Rows wrap within the assigned width and the group reserves the resulting height.

```odin
lg.chip_group(c, "Tags", flags[:], {"Design", "Code"})
```

## 24. Numeric inputs

[Source](lisbongui/widget_numeric.odin)

Pass an increasing inclusive range and a mutable value. An unset format displays two decimals for floats and whole numbers for integers. A zero display_scale uses one. A positive step quantizes a slider. The default floating slider arrow increment is one percent of its span. Spinboxes and scrubbers step by one. Zero speed chooses span divided by 180 per pixel. Default reset is zero, no ticks are shown and tint comes from the theme. Shift applies fine adjustment. The primary modifier accelerates scrubbing. A true result reports a changed value.

### [Numeric_Opts](lisbongui/widget_numeric.odin#L6)

```odin
Numeric_Opts :: struct {
    rect: Rect,
    width, height: Size_Spec,
    disabled: bool,
    format: string,
    step, display_scale, default_value, speed: f32,
    ticks: int,
    color: Color,
}
```

### [slider_f32](lisbongui/widget_numeric.odin#L159)

```odin
slider_f32 :: proc(c: ^Context, name: string, v: ^f32, lo, hi: f32, opts: Numeric_Opts = {}) -> bool
```

Click to jump, drag a thumb or use arrows. The format and display multiplier affect the label.

```odin
lg.slider_f32(c, "Gain", &gain, 0, 1, {format = "%.0f%%", display_scale = 100})
```

### [range_slider](lisbongui/widget_numeric.odin#L163)

```odin
range_slider :: proc(c: ^Context, name: string, a, b: ^f32, lo, hi: f32, opts: Numeric_Opts = {}) -> bool
```

Control two ordered endpoints. Press near the desired thumb, or use Space to switch the keyboard target. Drag a shared thumb toward the endpoint that should move.

```odin
lg.range_slider(c, "Limits", &low, &high, 0, 1)
```

### [vertical_slider](lisbongui/widget_numeric.odin#L167)

```odin
vertical_slider :: proc(c: ^Context, name: string, v: ^f32, lo, hi: f32, opts: Numeric_Opts = {}) -> bool
```

Use an upward-increasing vertical track. Up and right increase the value.

```odin
lg.vertical_slider(c, "Channel", &gain, 0, 1)
```

### [drag_f32](lisbongui/widget_numeric.odin#L289)

```odin
drag_f32 :: proc(c: ^Context, name: string, v: ^f32, lo, hi: f32, opts: Numeric_Opts = {}) -> bool
```

Scrub horizontally. Double-click or press Enter to start exact input. Enter commits and Escape cancels.

```odin
lg.drag_f32(c, "Angle", &angle, -180, 180)
```

### [spinbox_f32](lisbongui/widget_numeric.odin#L293)

```odin
spinbox_f32 :: proc(c: ^Context, name: string, v: ^f32, lo, hi: f32, opts: Numeric_Opts = {}) -> bool
```

Click or hold a step button. The center supports scrubbing and exact entry. Repeated clicks on a step button continue stepping. Double-click the center for exact entry.

```odin
lg.spinbox_f32(c, "Scale", &scale, 0, 4, {step = 0.1})
```

### [knob](lisbongui/widget_numeric.odin#L297)

```odin
knob :: proc(c: ^Context, name: string, v: ^f32, lo, hi: f32, opts: Numeric_Opts = {}) -> bool
```

Drag vertically or use arrows. Double-click resets to default_value.

```odin
lg.knob(c, "Trim", &trim, 0, 1, {default_value = 0.5})
```

### [slider_i32](lisbongui/widget_numeric.odin#L309)

```odin
slider_i32 :: proc(c: ^Context, name: string, v: ^i32, lo, hi: i32, opts: Numeric_Opts = {}) -> bool
```

Drag or step an integer slider. The default step is one. Keyboard steps and assistive value requests preserve the full signed 32-bit integer range.

```odin
lg.slider_i32(c, "Count", &count, 1, 100)
```

### [drag_i32](lisbongui/widget_numeric.odin#L313)

```odin
drag_i32 :: proc(c: ^Context, name: string, v: ^i32, lo, hi: i32, opts: Numeric_Opts = {}) -> bool
```

Scrub and round to an integer. The same direct-entry keys apply. Keyboard steps and assistive value requests preserve the full signed 32-bit integer range.

```odin
lg.drag_i32(c, "Offset", &offset, -50, 50)
```

### [spinbox_i32](lisbongui/widget_numeric.odin#L317)

```odin
spinbox_i32 :: proc(c: ^Context, name: string, v: ^i32, lo, hi: i32, opts: Numeric_Opts = {}) -> bool
```

Use integer step buttons with hold-to-repeat or edit the center. Keyboard steps and assistive value requests preserve the full signed 32-bit integer range. Repeated clicks on a step button continue stepping. Double-click the center for exact entry.

```odin
lg.spinbox_i32(c, "Samples", &samples, 1, 128)
```

### [vec2_input](lisbongui/widget_numeric.odin#L321)

```odin
vec2_input :: proc(c: ^Context, name: string, v: ^[2]f32, lo: f32 = -1000, hi: f32 = 1000, opts: Numeric_Opts = {}) -> bool
```

Draw two axis-colored scrubbers. Returns true if either component changes.

```odin
lg.vec2_input(c, "Position", &position)
```

### [vec3_input](lisbongui/widget_numeric.odin#L332)

```odin
vec3_input :: proc(c: ^Context, name: string, v: ^[3]f32, lo: f32 = -1000, hi: f32 = 1000, opts: Numeric_Opts = {}) -> bool
```

Edit X, Y and Z individually with the scrubber shortcuts.

```odin
lg.vec3_input(c, "Rotation", &rotation, -180, 180)
```

### [vec4_input](lisbongui/widget_numeric.odin#L343)

```odin
vec4_input :: proc(c: ^Context, name: string, v: ^[4]f32, lo: f32 = -1000, hi: f32 = 1000, opts: Numeric_Opts = {}) -> bool
```

Edit X, Y, Z and W with a common range.

```odin
lg.vec4_input(c, "Tint", &rgba, 0, 1)
```

## 25. Text and code widgets

[Source](lisbongui/widget_text.odin)

Editors require an initialized buffer and return true when its contents change. Default options are editable, enabled, no error border, no placeholder, no extra icons and no input filter. A positive max_length sets the buffer limit. The completion field selects editor suggestion behavior. A filter accepts individual typed or pasted runes. Pasting an empty or fully rejected value preserves the current selection. Copy and Cut leave the clipboard unchanged without a selection. Use the primary modifier with A, C, X, V, Z and Shift+Z for select all, copy, cut, paste, undo and redo. Use the word modifier with Left or Right to jump. Shift extends a selection. Double-click selects a word and triple-click selects the buffer.

### [Syntax_Highlighter_Proc](lisbongui/widget_text.odin#L8)

```odin
Syntax_Highlighter_Proc :: #type proc(line: string, at: int, theme: ^Theme) -> (end: int, color: Color)
```

### [Text_Opts](lisbongui/widget_text.odin#L9)

```odin
Text_Opts :: struct {
    rect: Rect,
    width, height: Size_Spec,
    placeholder: string,
    disabled, read_only, error: bool,
    max_length: int,
    icon, trailing: Icon,
    filter: proc(ch: rune) -> bool,
    highlighter: Syntax_Highlighter_Proc,
    completion: Completion_Opts,
}
```

### [odin_highlight](lisbongui/widget_text.odin#L21)

```odin
odin_highlight :: proc(line: string, at: int, theme: ^Theme) -> (end: int, color: Color)
```

Classify the next token in a supplied line. The code editor recognizes the built-in handler and uses a document-wide token cache so multiline syntax survives line breaks.

### [text_input](lisbongui/widget_text.odin#L488)

```odin
text_input :: proc(c: ^Context, name: string, b: ^Text_Buffer, opts: Text_Opts = {}) -> bool
```

Edit one line. Enter releases focus and Escape restores the initial edit value. The default height is 36. Restoring a saved value on Escape preserves the entire value even if the current length limit is shorter.

```odin
lg.text_input(c, "Name", &buf, {placeholder = "Display name"})
```

### [password_input](lisbongui/widget_text.odin#L492)

```odin
password_input :: proc(c: ^Context, name: string, b: ^Text_Buffer, opts: Text_Opts = {}) -> bool
```

Mask the buffer with bullets and toggle visibility via the eye. Hidden selection copying is suppressed.

```odin
lg.password_input(c, "Passphrase", &secret)
```

### [search_input](lisbongui/widget_text.odin#L496)

```odin
search_input :: proc(c: ^Context, name: string, b: ^Text_Buffer, opts: Text_Opts = {}) -> bool
```

Show a search icon and, for a writable nonempty query, a clear button. Activating that button returns focus to the field. Escape clears a writable query.

```odin
lg.search_input(c, "Search", &query)
```

### [text_area](lisbongui/widget_text.odin#L500)

```odin
text_area :: proc(c: ^Context, name: string, b: ^Text_Buffer, opts: Text_Opts = {}) -> bool
```

Edit multiple lines. Use Up, Down, Home, End, Page Up and Page Down to navigate. Enter inserts a line.

```odin
lg.text_area(c, "Notes", &notes, {height = lg.px(180)})
```

### [code_editor](lisbongui/widget_text.odin#L504)

```odin
code_editor :: proc(c: ^Context, name: string, b: ^Text_Buffer, opts: Text_Opts = {}) -> bool
```

Use the cached Odin tokenizer for multiline comments, raw strings, numbers, keywords and bracket highlighting. A custom syntax callback can override token colors. Ctrl+Space opens completions, Tab or Enter accepts and Escape dismisses. Tab otherwise indents, Shift+Tab outdents and F6 leaves the editor. Block indentation preserves selection direction and excludes a following line when the selection ends at its start. A block edit that would exceed the length limit leaves the text unchanged. Returns true when the source changes.

```odin
lg.code_editor(c, "Source", &code, {highlighter = lg.odin_highlight})
```

## 26. Pickers and recorders

[Source](lisbongui/widget_pickers.odin)

Pickers return true for changed values. Defaults use normal flow, enabled interaction, no live filtering, no option icons, popup date selection, 24-hour time and the theme swatch palette. Month and day start at one. Store clock values as 24-hour units even when the presentation uses AM and PM. Dates are calendar values without a time zone.

### [Picker_Opts](lisbongui/widget_pickers.odin#L7)

```odin
Picker_Opts :: struct {
    rect: Rect,
    width: Size_Spec,
    disabled, searchable, inline_picker, twelve_hour: bool,
    icons: []Icon,
    presets: []Color,
}
```

### [Date](lisbongui/widget_pickers.odin#L15)

```odin
Date :: struct {
    year, month, day: int,
}
```

### [Clock_Time](lisbongui/widget_pickers.odin#L19)

```odin
Clock_Time :: struct {
    hour, minute, second: i32,
}
```

### [Keybind](lisbongui/widget_pickers.odin#L23)

```odin
Keybind :: struct {
    key: Key,
    mods: Modifiers,
}
```

### [dropdown](lisbongui/widget_pickers.odin#L239)

```odin
dropdown :: proc(c: ^Context, name: string, selected: ^int, items: []string, opts: Picker_Opts = {}) -> bool
```

Select one index in an anchored list. Use Up, Down and Enter to choose and Escape to dismiss.

```odin
lg.dropdown(c, "Mode", &choice, {"Auto", "Manual"})
```

### [combo_box](lisbongui/widget_pickers.odin#L243)

```odin
combo_box :: proc(c: ^Context, name: string, selected: ^int, items: []string, opts: Picker_Opts = {}) -> bool
```

Use a dropdown with filtering enabled. Typing filters the option list.

```odin
lg.combo_box(c, "City", &choice, cities)
```

### [multi_select](lisbongui/widget_pickers.odin#L249)

```odin
multi_select :: proc(c: ^Context, name: string, selected: []bool, items: []string, opts: Picker_Opts = {}) -> bool
```

Toggle flags in a dropdown. Use the close targets on selected chips to deselect them.

```odin
lg.multi_select(c, "Filters", flags[:], cities, {searchable = true})
```

### [color_picker](lisbongui/widget_pickers.odin#L258)

```odin
color_picker :: proc(c: ^Context, name: string, value: ^Color, opts: Picker_Opts = {}) -> bool
```

Edit saturation and value in two dimensions, hue and alpha on separate tracks, or type a hex color. Channel tabs switch RGB and HSV. Click the original swatch to restore it.

```odin
lg.color_picker(c, "Palette", &color, {width = lg.px(320)})
```

### [color_button](lisbongui/widget_pickers.odin#L413)

```odin
color_button :: proc(c: ^Context, name: string, value: ^Color, opts: Picker_Opts = {}) -> bool
```

Activate a compact swatch to open the full picker. The result reports a color change.

```odin
lg.color_button(c, "Tint", &color)
```

### [today](lisbongui/widget_pickers.odin#L430)

```odin
today :: proc() -> Date
```

Read the calendar date from the system clock using the core time package.

### [month_days](lisbongui/widget_pickers.odin#L435)

```odin
month_days :: proc(year, month: int) -> int
```

Return the length of a Gregorian month including leap-year rules.

### [date_picker](lisbongui/widget_pickers.odin#L464)

```odin
date_picker :: proc(c: ^Context, name: string, date: ^Date, opts: Picker_Opts = {}) -> bool
```

Open a calendar or set inline_picker. Arrows move by day or week. The double arrows change years and single arrows change months. Home and End select the first and last day. Page keys step months, or years with Shift. Changes take effect immediately. Enter or Escape closes the popup. Years range from 1 through 9999.

```odin
lg.date_picker(c, "Launch", &date, {inline_picker = true})
```

### [time_picker](lisbongui/widget_pickers.odin#L620)

```odin
time_picker :: proc(c: ^Context, name: string, value: ^Clock_Time, opts: Picker_Opts = {}) -> bool
```

Use three numeric editors for hours, minutes and seconds. The optional fourth button toggles AM and PM and keeps keyboard focus as its label changes.

```odin
lg.time_picker(c, "Alarm", &clock, {twelve_hour = true})
```

### [keybind_recorder](lisbongui/widget_pickers.odin#L663)

```odin
keybind_recorder :: proc(c: ^Context, name: string, value: ^Keybind, opts: Picker_Opts = {}) -> bool
```

Activate to listen for a key plus modifiers. Escape cancels and Backspace clears. The focused recorder receives the chord before navigation and global shortcuts. Modified Escape and Backspace are recordable.

```odin
lg.keybind_recorder(c, "Record shortcut", &binding)
```

## 27. Surfaces and navigation

[Source](lisbongui/widget_containers.odin)

Panels use a theme surface, subtle border, 14-pixel padding and an eight-pixel gap when unset. Their height grows by default. Headers, elevation, hover elevation and disabled state are optional. A card enables both elevation options. Tabs have no icons, close buttons, addition or reordering until enabled. Tab, page and step indices are zero-based. Buttons inside these controls accept keyboard activation.

### [Panel_Opts](lisbongui/widget_containers.odin#L3)

```odin
Panel_Opts :: struct {
    layout: Layout_Opts,
    width, height: Size_Spec,
    rect: Rect,
    header: string,
    elevated, no_border, hover_elevation, disabled: bool,
    color: Color,
}
```

### [Side](lisbongui/widget_containers.odin#L12)

```odin
Side :: enum {Bottom, Top, Left, Right, Center}
```

### [Surface](lisbongui/widget_containers.odin#L20)

```odin
Surface :: struct {
    scope: Widget_ID,
    layer: Layer,
    z: int,
    disabled: bool,
    rect: Rect,
    open: ^bool,
}
```

### [clamp_rect](lisbongui/widget_containers.odin#L60)

```odin
clamp_rect :: proc(r, view: Rect) -> Rect
```

Shrink oversized extents and reposition the box within the supplied viewport.

### [anchored_rect](lisbongui/widget_containers.odin#L65)

```odin
anchored_rect :: proc(c: ^Context, anchor: Rect, size: Vec2, side: Side = .Bottom) -> Rect
```

Compute a viewport-clamped popover rectangle with edge flipping near the viewport limits.

### [begin_panel](lisbongui/widget_containers.odin#L140)

```odin
begin_panel :: proc(c: ^Context, name: string, opts: Panel_Opts = {}) -> bool
```

Begin a styled and clipped surface. Returns false if there is no usable area.

```odin
if lg.begin_panel(c, "Form") {
    defer lg.end_panel(c)
    lg.label(c, "Account")
}
```

### [end_panel](lisbongui/widget_containers.odin#L190)

```odin
end_panel :: proc(c: ^Context)
```

Restore the prior panel clip, ID, disabled state and layout.

### [begin_card](lisbongui/widget_containers.odin#L195)

```odin
begin_card :: proc(c: ^Context, name: string, opts: Panel_Opts = {}) -> bool
```

Begin an elevated surface with hover elevation.

```odin
if lg.begin_card(c, "Sales", {height = lg.px(140)}) {
    defer lg.end_card(c)
    lg.heading(c, "Sales", .H3)
}
```

### [end_card](lisbongui/widget_containers.odin#L202)

```odin
end_card :: end_panel
```

Close a card.

### [collapsing_header](lisbongui/widget_containers.odin#L203)

```odin
collapsing_header :: proc(c: ^Context, name: string, open: ^bool, opts: Opts = {}) -> bool
```

Toggle open and return its current value. Enter or Space toggles and arrow keys choose a state.

```odin
if lg.collapsing_header(c, "Details", &open) {lg.label(c, "Visible")}
```

### [begin_collapse](lisbongui/widget_containers.odin#L227)

```odin
begin_collapse :: proc(c: ^Context, name: string, open: ^bool, height: f32, opts: Opts = {}) -> bool
```

Animate a clipped child region up to the supplied height. Declare children while the region remains visible.

```odin
if lg.begin_collapse(c, "Details", &open, 90) {
    defer lg.end_collapse(c)
    lg.label(c, "Settings")
}
```

### [end_collapse](lisbongui/widget_containers.odin#L238)

```odin
end_collapse :: proc(c: ^Context)
```

Close the animated region.

### [accordion](lisbongui/widget_containers.odin#L243)

```odin
accordion :: proc(c: ^Context, name: string, expanded: []bool, index: int, multiple := false, opts: Opts = {}) -> bool
```

Use one index in a shared boolean slice. Opening a section closes its siblings unless multiple is true. Returns visibility.

```odin
if lg.accordion(c, "Tools", expanded[:], 0) {lg.label(c, "Tools")}
```

### [Tab_Opts](lisbongui/widget_containers.odin#L265)

```odin
Tab_Opts :: struct {
    rect: Rect,
    icons: []Icon,
    closable, add, reorder, disabled: bool,
}
```

### [Tab_Event](lisbongui/widget_containers.odin#L271)

```odin
Tab_Event :: struct {
    changed, add: bool,
    closed: int,
}
```

### [tab_bar](lisbongui/widget_containers.odin#L276)

```odin
tab_bar :: proc(c: ^Context, name: string, active: ^int, tabs: []string, opts: Tab_Opts = {}) -> Tab_Event
```

Returns a selection change, add request and close index. Minus one means no close request. Arrow keys move selection and focus. Home and End reach the boundaries, Shift+arrows reorder, and Delete closes when enabled. Supply mutable titles and icons for reordering.

```odin
event := lg.tab_bar(c, "Pages", &page, tabs[:], {closable = true, reorder = true})
```

### [breadcrumbs](lisbongui/widget_containers.odin#L375)

```odin
breadcrumbs :: proc(c: ^Context, name: string, parts: []string, opts: Opts = {}) -> int
```

Activate a path segment. Returns its index or minus one.

```odin
part := lg.breadcrumbs(c, "Location", {"Home", "Projects", "Studio"})
```

### [pagination](lisbongui/widget_containers.odin#L397)

```odin
pagination :: proc(c: ^Context, name: string, page: ^int, count: int, window := 5, opts: Opts = {}) -> bool
```

Select a page with persistent first and last entries, clickable ellipses and previous and next buttons. The strip uses at least five numbered or gap slots when enough pages exist. Home, End and arrows move the selection. Keyboard navigation follows the selected page when the window of numbers moves.

```odin
lg.pagination(c, "Pages", &page, 100, 7)
```

### [stepper_wizard](lisbongui/widget_containers.odin#L468)

```odin
stepper_wizard :: proc(c: ^Context, name: string, step: ^int, steps: []string, opts: Opts = {}) -> bool
```

Select a step and indicate previous steps with checkmarks. Returns true on change.

```odin
lg.stepper_wizard(c, "Flow", &step, {"Choose", "Review", "Send"})
```

### [splitter](lisbongui/widget_containers.odin#L508)

```odin
splitter :: proc(
    c: ^Context,
    name: string,
    r: Rect,
    ratio: ^f32,
    vertical := false,
    minimum: f32 = 48,
    reset: f32 = 0.5,
    disabled := false,
) -> (
    a, b: Rect,
)
```

Return two panel bounds and update the fractional ratio. Set vertical for top and bottom panes. Drag, use arrows or double-click to reset.

```odin
left, right := lg.splitter(c, "Split", rect, &ratio)
```

### [Sidebar_Item](lisbongui/widget_containers.odin#L563)

```odin
Sidebar_Item :: struct {
    title: string,
    icon: Icon,
    section: string,
}
```

### [sidebar](lisbongui/widget_containers.odin#L569)

```odin
sidebar :: proc(
    c: ^Context,
    name: string,
    r: Rect,
    collapsed: ^bool,
    selected: ^int,
    items: []Sidebar_Item,
    disabled := false,
) -> f32
```

Return the current animated width. The menu button collapses the rail. Clicking or using arrows updates the selected item.

```odin
width := lg.sidebar(c, "Navigation", rect, &collapsed, &selected, items)
```

## 28. Floating windows

[Source](lisbongui/window_manager.odin)

Window_Opts defaults to a visible resizable window that can dock. A nil open pointer omits the close action. A zero initial rectangle places a 380 by 320 window at 70,70. The default minimum is 160 by 84. Pass the initial rectangle once or on every call. Dragging, resizing and collapse use persistent geometry. Successful begins require end_window. A closed, inactive or collapsed window returns false.

### [Window_Opts](lisbongui/window_manager.odin#L3)

```odin
Window_Opts :: struct {
    rect: Rect,
    min_size: Vec2,
    open: ^bool,
    disabled, no_resize, no_dock: bool,
}
```

### [window_state](lisbongui/window_manager.odin#L10)

```odin
window_state :: proc(c: ^Context, name: string) -> ^State
```

Borrow the persistent geometry record for a name in the current ID scope.

### [begin_window](lisbongui/window_manager.odin#L63)

```odin
begin_window :: proc(c: ^Context, name: string, opts: Window_Opts = {}) -> bool
```

Begin a floating or docked window. Drag the title to move it. Use the chevron or double-click to collapse. Drag an edge or corner to resize.

```odin
if lg.begin_window(c, "Inspector", {open = &open}) {
    defer lg.end_window(c)
    lg.label(c, "Properties")
}
```

### [end_window](lisbongui/window_manager.odin#L242)

```odin
end_window :: proc(c: ^Context)
```

Close a visible window and restore the previous drawing surface.

## 29. Dockspace trees

[Source](lisbongui/docking.odin)

A zero-initialized Dockspace is empty. Keep the structure in application storage. Slot zero is the sentinel, leaving 63 node slots and 32 tab positions per leaf. The supplied IDs must match those produced for the windows at declaration time. Closing the final tab removes its leaf and promotes its sibling. Split ratios are fractions, with a default of one half.

### [Dock_Node](lisbongui/docking.odin#L3)

```odin
Dock_Node :: struct {
    used, vertical: bool,
    parent, left, right: int,
    ratio: f32,
    rect: Rect,
    tabs: [32]Widget_ID,
    count, active: int,
}
```

### [Dockspace](lisbongui/docking.odin#L12)

```odin
Dockspace :: struct {
    nodes: [64]Dock_Node,
    root: int,
    bounds: Rect,
}
```

### [dock_find](lisbongui/docking.odin#L32)

```odin
dock_find :: proc(d: ^Dockspace, id: Widget_ID) -> (int, int)
```

Return the leaf index and tab position. A missing window gives zero and minus one.

### [undock](lisbongui/docking.odin#L47)

```odin
undock :: proc(d: ^Dockspace, id: Widget_ID) -> bool
```

Remove a tab by widget ID, rebalance the tree and report whether it existed.

### [dock_window](lisbongui/docking.odin#L80)

```odin
dock_window :: proc(d: ^Dockspace, id: Widget_ID, target: int = 0, side: Side = .Center, ratio: f32 = 0.5) -> int
```

Add a window to the target leaf or split it on the requested side. Zero target starts at the root. Return the destination leaf or zero on failure.

```odin
leaf := lg.dock_window(&dock, lg.get_id(c, "Scene"))
lg.dock_window(&dock, lg.get_id(c, "Tools"), leaf, .Right, 0.7)
```

### [begin_dockspace](lisbongui/docking.odin#L158)

```odin
begin_dockspace :: proc(c: ^Context, d: ^Dockspace, r: Rect = {})
```

Resolve split rectangles and make the tree active for subsequent window declarations. The default region is the remaining layout area.

```odin
lg.begin_dockspace(c, &dock)
defer lg.end_dockspace(c)
```

### [end_dockspace](lisbongui/docking.odin#L166)

```odin
end_dockspace :: proc(c: ^Context)
```

End docking for the current region.

### [dock_target](lisbongui/docking.odin#L170)

```odin
dock_target :: proc(d: ^Dockspace, p: Vec2) -> (index: int, side: Side, preview: Rect)
```

Return the leaf, side and preview rectangle at a pointer position. A zero rectangle indicates no destination.

## 30. Menus, dialogs and notifications

[Source](lisbongui/widget_overlays.odin)

Surface begins return true when their body should be declared. Always close a successful begin inside its block. Escape dismisses menus, popovers and dialogs. Outside clicks dismiss popovers. Menu options default to no icon, shortcut, check state or disabling. Shortcut labels are visual hints. Handle application shortcuts separately. The default toast corner is bottom right. Notifications own copies of their text.

### [Menu_Opts](lisbongui/widget_overlays.odin#L8)

```odin
Menu_Opts :: struct {
    icon: Icon,
    shortcut: string,
    checked: ^bool,
    disabled: bool,
}
```

### [Dialog_Result](lisbongui/widget_overlays.odin#L15)

```odin
Dialog_Result :: enum {Pending, Accepted, Cancelled}
```

### [Toast_Corner](lisbongui/widget_overlays.odin#L21)

```odin
Toast_Corner :: enum {Bottom_Right, Bottom_Left, Top_Right, Top_Left}
```

### [Toast](lisbongui/widget_overlays.odin#L28)

```odin
Toast :: struct {
    title, body: string,
    tone: Tone,
    duration, left: f32,
    serial: int,
    announced: bool,
}
```

### [Command](lisbongui/widget_overlays.odin#L36)

```odin
Command :: struct {
    title, category, shortcut: string,
    icon: Icon,
    run: proc(_: rawptr),
    data: rawptr,
    disabled: bool,
}
```

### [Command_Match](lisbongui/widget_overlays.odin#L44)

```odin
Command_Match :: struct {
    index, score: int,
}
```

### [begin_menu_bar](lisbongui/widget_overlays.odin#L48)

```odin
begin_menu_bar :: proc(c: ^Context, name: string = "Menu bar", rect: Rect = {}) -> bool
```

Begin a horizontal desktop menu strip. Hover another menu name to switch an open menu.

```odin
if lg.begin_menu_bar(c) {
    defer lg.end_menu_bar(c)
    if lg.begin_menu(c, "File") {
        defer lg.end_menu(c)
        if lg.menu_item(c, "Save") {save()}
    }
}
```

### [end_menu_bar](lisbongui/widget_overlays.odin#L61)

```odin
end_menu_bar :: end_row
```

Close the horizontal strip.

### [begin_menu](lisbongui/widget_overlays.odin#L86)

```odin
begin_menu :: proc(c: ^Context, name: string, width: f32 = -1, disabled := false) -> bool
```

Declare a menu trigger or submenu. Returns visibility. The automatic width starts at 228 and expands with the font. A nonnegative width fixes the requested size. Hover or Right opens a submenu. Up and Down skip separators and disabled items. Escape dismisses.

```odin
if lg.begin_menu(c, "File") {
    defer lg.end_menu(c)
    lg.menu_item(c, "Open")
}
```

### [end_menu](lisbongui/widget_overlays.odin#L147)

```odin
end_menu :: proc(c: ^Context)
```

Measure the menu for the following frame and restore its parent.

### [menu_item](lisbongui/widget_overlays.odin#L155)

```odin
menu_item :: proc(c: ^Context, name: string, opts: Menu_Opts = {}) -> bool
```

Return true when activated, optionally toggle checked and close the menu. Use divider between groups.

```odin
if lg.menu_item(c, "Save", {icon = .Save, shortcut = "Ctrl+S"}) {save()}
```

### [begin_context_menu](lisbongui/widget_overlays.odin#L184)

```odin
begin_context_menu :: proc(c: ^Context, name: string, region: Rect, size: Vec2 = {210, 150}) -> bool
```

A right press inside the region or Shift+F10 opens the context menu. It is constrained to the viewport.

```odin
if lg.begin_context_menu(c, "Actions", rect) {
    defer lg.end_context_menu(c)
    lg.menu_item(c, "Copy")
}
```

### [end_context_menu](lisbongui/widget_overlays.odin#L204)

```odin
end_context_menu :: end_menu
```

Close the current context-menu declaration.

### [begin_popover](lisbongui/widget_overlays.odin#L205)

```odin
begin_popover :: proc(c: ^Context, name: string, open: ^bool, anchor: Rect, size: Vec2, side: Side = .Bottom) -> bool
```

Position a floating surface beside an anchor. Escape and an outside press clear open.

```odin
if lg.begin_popover(c, "Color", &open, anchor, {240, 160}) {
    defer lg.end_popover(c)
    lg.label(c, "Choices")
}
```

### [end_popover](lisbongui/widget_overlays.odin#L216)

```odin
end_popover :: proc(c: ^Context)
```

Close the current popover body.

### [tooltip](lisbongui/widget_overlays.odin#L220)

```odin
tooltip :: proc(c: ^Context, text: string, delay: f32 = 0.35)
```

Show text after hovering over the previous item for the requested delay in seconds. The visible tooltip blocks input to covered controls.

```odin
lg.tooltip(c, "Click to apply", 0.35)
```

### [begin_tooltip](lisbongui/widget_overlays.odin#L247)

```odin
begin_tooltip :: proc(c: ^Context, name: string, size: Vec2, delay: f32 = 0.35) -> bool
```

Declare a custom delayed tooltip body after an interactive item. Returns true when visible.

```odin
if lg.begin_tooltip(c, "Help", {200, 80}) {
    defer lg.end_tooltip(c)
    lg.heading(c, "Details", .H3)
}
```

### [end_tooltip](lisbongui/widget_overlays.odin#L260)

```odin
end_tooltip :: proc(c: ^Context)
```

Close the custom tooltip.

### [begin_modal_dialog](lisbongui/widget_overlays.odin#L299)

```odin
begin_modal_dialog :: proc(c: ^Context, name: string, open: ^bool, size: Vec2 = {420, 230}) -> bool
```

Begin an animated centered surface with a dim backdrop and trapped focus. The title close action or Escape clears open.

```odin
if lg.begin_modal_dialog(c, "Settings", &open) {
    defer lg.end_modal_dialog(c)
    lg.checkbox(c, "Enabled", &enabled)
}
```

### [end_modal_dialog](lisbongui/widget_overlays.odin#L317)

```odin
end_modal_dialog :: end_window
```

Close the current modal declaration.

### [dialog_body_rect](lisbongui/widget_overlays.odin#L319)

```odin
dialog_body_rect :: proc(c: ^Context, footer_height: f32 = -1) -> Rect
```

Get the portion of the current modal remaining above a bottom action row and divider. The automatic footer height starts at 36 and grows with body text. Pass the same explicit height to both footer helpers for a fixed layout.

```odin
body := lg.dialog_body_rect(c)
```

### [begin_dialog_footer](lisbongui/widget_overlays.odin#L324)

```odin
begin_dialog_footer :: proc(c: ^Context, tracks: []Size_Spec = nil, height: f32 = -1) -> bool
```

Anchor an action row to the bottom of the current modal. The footer copies the width tracks into frame memory, so the caller can reuse the array immediately. Returns false if the surface is empty.

```odin
if lg.begin_dialog_footer(c, {lg.grow(), lg.grow()}) {
    defer lg.end_dialog_footer(c)
    if lg.button(c, "Close") {open = false}
    if lg.button(c, "Save") {save()}
}
```

### [end_dialog_footer](lisbongui/widget_overlays.odin#L333)

```odin
end_dialog_footer :: end_row
```

Finish a successful footer declaration.

### [confirm_dialog](lisbongui/widget_overlays.odin#L346)

```odin
confirm_dialog :: proc(c: ^Context, title, body: string, open: ^bool, accept: string = "Confirm") -> Dialog_Result
```

Return Pending until the accept action or cancellation. Accepted and Cancelled both clear open.

```odin
result := lg.confirm_dialog(c, "Remove", "Remove this item?", &open, "Remove")
```

### [begin_drawer](lisbongui/widget_overlays.odin#L367)

```odin
begin_drawer :: proc(c: ^Context, title: string, open: ^bool, side: Side = .Right, size: f32 = 340, dim := true) -> bool
```

Slide a modal sheet from an edge. Set dim to false for an undimmed background. Escape closes it.

```odin
if lg.begin_drawer(c, "Details", &open, .Right, 320) {
    defer lg.end_drawer(c)
    lg.label(c, "Information")
}
```

### [end_drawer](lisbongui/widget_overlays.odin#L404)

```odin
end_drawer :: end_window
```

Finish the drawer body.

### [toast_push](lisbongui/widget_overlays.odin#L405)

```odin
toast_push :: proc(c: ^Context, title, body: string, tone: Tone = .Accent, duration: f32 = 4)
```

Queue an owned notification. Duration is in seconds. Hover pauses its timer.

```odin
lg.toast_push(c, "Saved", "Changes applied.", .Success)
```

### [toast_manager](lisbongui/widget_overlays.odin#L421)

```odin
toast_manager :: proc(c: ^Context)
```

Advance and draw notifications at most once per frame. Frame completion invokes it automatically. Hover or focus pauses a timer. Activate the Dismiss button or press Delete with that button focused.

```odin
c.toast_corner = .Top_Right
lg.toast_manager(c)
```

### [fuzzy_score](lisbongui/widget_overlays.odin#L478)

```odin
fuzzy_score :: proc(query, title: string, matched: []bool = nil) -> int
```

Score ordered rune matches with bonuses for adjacent characters and word starts. Minus one indicates no match. Optional match flags are indexed by byte offset.

### [command_palette](lisbongui/widget_overlays.odin#L505)

```odin
command_palette :: proc(c: ^Context, open: ^bool, commands: []Command) -> int
```

The primary modifier plus K toggles the palette. Type to filter, use arrows to navigate and Enter to run. Returns the original command index or minus one and invokes an optional callback. Enter in the query runs the selected result. If no enabled result can run, the query keeps focus. Dismissing returns minus one without invoking a command.

```odin
index := lg.command_palette(c, &open, {{title = "Open", category = "File", icon = .Folder}})
```

### [tooltip_fmt](lisbongui/widget_overlays.odin#L605)

```odin
tooltip_fmt :: proc(c: ^Context, format: string, args: ..any)
```

Format a tooltip with the default delay.

```odin
lg.tooltip_fmt(c, "Item %d", index)
```

### [tooltip_on_hover](lisbongui/widget_overlays.odin#L609)

```odin
tooltip_on_hover :: tooltip
```

Alias of tooltip for the last declared item.

```odin
lg.tooltip_on_hover(c, "Open settings")
```

## 31. Lists, trees, tables and properties

[Source](lisbongui/widget_data.odin)

The natural region is 420 by 260, with rows at least 30 pixels high by default. Rows adapt to the font. A positive row_height overrides the automatic height in lists, tables and trees. Selection indices refer to original model rows. Optional multi is a caller-owned boolean slice. The default is single selection. A stable row_key callback can identify an item across filtering. With multi, the primary modifier toggles and Shift selects an interval. Optional draw receives a clipped cell rectangle. Optional compare returns a negative, zero or positive integer. Without it an active sort uses text keys. Supply an optional sort pointer to observe or set the ordering. Increment revision after externally changing sort keys or tree structure. All callback data is borrowed.

### [Cell_Text](lisbongui/widget_data.odin#L6)

```odin
Cell_Text :: #type proc(c: ^Context, row, column: int, data: rawptr) -> string
```

### [Cell_Draw](lisbongui/widget_data.odin#L7)

```odin
Cell_Draw :: #type proc(c: ^Context, r: Rect, row, column: int, data: rawptr)
```

### [Cell_Compare](lisbongui/widget_data.odin#L8)

```odin
Cell_Compare :: #type proc(a, b, column: int, data: rawptr) -> int
```

### [Sort_Order](lisbongui/widget_data.odin#L9)

```odin
Sort_Order :: enum {None, Ascending, Descending}
```

### [Table_Column](lisbongui/widget_data.odin#L15)

```odin
Table_Column :: struct {
    title: string,
    width: f32,
    no_sort: bool,
}
```

### [Table_Sort](lisbongui/widget_data.odin#L21)

```odin
Table_Sort :: struct {
    column: int,
    order: Sort_Order,
}
```

### [Data_Opts](lisbongui/widget_data.odin#L26)

```odin
Data_Opts :: struct {
    rect: Rect,
    width, height: Size_Spec,
    disabled: bool,
    row_height: f32,
    data: rawptr,
    draw: Cell_Draw,
    compare: Cell_Compare,
    sort: ^Table_Sort,
    revision: int,
    multi: []bool,
    // Optional stable identity when the model itself is filtered or reordered.
    row_key: proc(row: int, data: rawptr) -> Widget_ID,
}
```

Use row_key for a stable, unique key per model row when identity can change at an index. The callback receives the original row index and data. By default the index identifies the row. Continue to increment revision on changes to sort keys or hierarchy.

### [Tree_Item](lisbongui/widget_data.odin#L41)

```odin
Tree_Item :: struct {
    title: string,
    parent: int,
    expanded: bool,
    icon: Icon,
}
```

### [Property](lisbongui/widget_data.odin#L48)

```odin
Property :: struct {
    label, category: string,
    toggle: ^bool,
    number: ^f32,
    text: ^Text_Buffer,
    color: ^Color,
    minimum, maximum: f32,
}
```

### [list_view](lisbongui/widget_data.odin#L342)

```odin
list_view :: proc(c: ^Context, name: string, count: int, selected: ^int, text: Cell_Text = nil, opts: Data_Opts = {}) -> bool
```

Draw visible rows, optionally using a text or draw callback. Up and Down navigate. True reports row activation or changed keyboard selection.

```odin
lg.list_view(c, "List", 1_000_000, &selected)
```

### [data_table](lisbongui/widget_data.odin#L363)

```odin
data_table :: proc(
    c: ^Context,
    name: string,
    count: int,
    columns: []Table_Column,
    selected: ^int,
    text: Cell_Text,
    opts: Data_Opts = {},
) -> bool
```

Draw a sticky header and virtualized body. Click sortable titles to cycle ascending, descending and none. The visible rows and header reflect the new order in the same frame. Repeated titles have independent resize handles and keyboard targets. Drag dividers to change column widths. Return row activation or keyboard selection change. Selection stores model indices. Arrow and Page keys follow visible order. Hold Shift to extend a selection. Use row_key to distinguish entries after a filter change. Custom cell controls also use the row key in their ID scope.

```odin
lg.data_table(c, "Orders", count, columns, &selected, cell_text, {compare = compare_rows, sort = &order})
```

### [data_grid](lisbongui/widget_data.odin#L457)

```odin
data_grid :: data_table
```

Alias of data_table with identical arguments.

```odin
lg.data_grid(c, "Jobs", count, columns, &selected, cell_text)
```

### [tree_reparent](lisbongui/widget_data.odin#L458)

```odin
tree_reparent :: proc(items: []Tree_Item, source, target: int) -> bool
```

Change one parent index after rejecting cycles and invalid indices. A parent of minus one makes a root.

### [tree_view](lisbongui/widget_data.odin#L516)

```odin
tree_view :: proc(c: ^Context, name: string, items: []Tree_Item, selected: ^int, opts: Data_Opts = {}) -> bool
```

Up and Down select visible items. Left and Right collapse or expand. Drop onto a parent to reparent or Shift-drop on a sibling to swap. With the keyboard, press Space on the source, select the new parent and press Space again. Escape cancels. Home, End and Page keys move through visible entries. A viewport-sized pool stores row animation state.

```odin
lg.tree_view(c, "Project", nodes, &selected)
```

### [property_inspector](lisbongui/widget_data.odin#L639)

```odin
property_inspector :: proc(c: ^Context, name: string, properties: []Property, opts: Data_Opts = {}) -> bool
```

Display category headers and paired property editors. Supply one value pointer per property. Returns true when an editor changes data.

```odin
lg.property_inspector(c, "Object", {{category = "General", label = "Visible", toggle = &visible}})
```

## 32. Plots and charts

[Source](lisbongui/widget_charts.odin)

[Explore the gallery](examples/workbench/plots.odin) or run `make run EXAMPLE=widgets/21_charts_and_plots`. The normal natural size is 320 by 216 at 100% text size. The height grows for larger fonts. A sparkline is 46 pixels high. Supply a unique name per chart within a scope.

Each plot returns the zero-based highlighted input index or -1 when nothing is highlighted. Hover to inspect a value or focus the plot and use the arrows, Home and End. The current value is also available on the chart's accessibility node. Enter or Space toggles a focused series legend. Keep the mutable Series slice or save each hidden flag between frames. The chart borrows sample data for the current call.

Empty inputs produce no selection. Nonfinite coordinates are treated as zero. Circular plots and bubbles skip nonpositive or nonfinite weights and retain the original input indices. Cartesian series include zero in the scale. XY and range plots fit their axes to the data. A series color takes priority over automatic color selection.

### Choose a plot

| Data | Calls | Highlighted index |
| --- | --- | --- |
| One or more sequences | [Line and area](#plot_line), [step](#plot_step), [sparkline](#sparkline) | Sample |
| Grouped or signed categories | [Bar](#plot_bar), [stacked bar](#plot_stacked_bar), [lollipop](#plot_lollipop), [horizontal bar](#plot_horizontal_bar) | Category |
| Raw observations or summaries | [Histogram](#plot_histogram), [box and whisker](#plot_box) | Bin or summary |
| Lower and upper bounds | [Band](#plot_band) | Bound pair |
| Numeric coordinates | [Scatter](#plot_scatter), [bubble](#plot_bubble) | Original point |
| A grid stored as a flat slice | [Heatmap](#plot_heatmap) | Row times column count plus column |
| Proportions or profiles | [Pie](#plot_pie), [donut](#plot_donut), [radar](#plot_radar) | Original slice or axis |
| Open, high, low and close | [Candlestick](#plot_candlestick), [OHLC](#plot_ohlc) | Observation |
| Signed changes | [Waterfall](#plot_waterfall) | Change |

The gallery has 20 examples. The area example calls `plot_line` with `area = true`. `histogram` computes bins without drawing them and `plot_color` supplies palette colors. [See the sample data and calls](examples/workbench/plots.odin).

### [Series](lisbongui/widget_charts.odin#L5)

```odin
Series :: struct {
    title: string,
    values: []f32,
    color: Color,
    hidden: bool,
}
```

The series slice is mutable. An enabled legend writes to `hidden` when activated. Keep the slice alive across frames or copy each flag back to your model. The `values` slice is borrowed. The library stores histogram visibility in context state because `plot_histogram` accepts raw values.

### [Chart_Opts](lisbongui/widget_charts.odin#L12)

```odin
Chart_Opts :: struct {
    rect: Rect,
    width, height: Size_Spec,
    area, no_legend, disabled: bool,
    bins: int,
    color: Color,
    labels, row_labels: []string,
    palette: []Color,
    smooth, no_markers, no_grid, no_frame: bool,
}
```

All flags default to false. Supply options by name.

| Field | Behavior |
| --- | --- |
| `rect`, `width`, `height` | Place directly with a rectangle or use the enclosing layout. |
| `labels`, `row_labels` | Category, point or column names and heatmap row names. A missing label uses its index. |
| `color`, `palette` | Default ink or an ordered palette. The palette cycles over series or categories and defines heatmap gradient stops. A nontransparent series color takes precedence. |
| `area`, `smooth` | Fill line, step and sparkline charts. Smooth curves apply to lines and sparklines. |
| `no_markers` | Hide ordinary point markers on line, step, band or radar plots. Selected samples remain distinguishable. |
| `no_legend`, `no_grid`, `no_frame` | Hide the key, hide grid lines while retaining ticks, or omit the chart background and border for use inside a card. |
| `bins` | Positive histogram bin count, capped at 4096. Zero selects an automatic count. |
| `disabled` | Suppress pointer and keyboard interaction, including legend toggles. |

### [plot_line](lisbongui/widget_charts.odin#L469)

```odin
plot_line :: proc(c: ^Context, name: string, series: []Series, opts: Chart_Opts = {}) -> int
```

Draw one or more lines with optional area fill and legend. Return the highlighted sample.

```odin
point := lg.plot_line(c, "Traffic", series, {area = true})
```

### [plot_bar](lisbongui/widget_charts.odin#L477)

```odin
plot_bar :: proc(c: ^Context, name: string, series: []Series, opts: Chart_Opts = {}) -> int
```

Group bars at each sample index. Return the highlighted category.

```odin
category := lg.plot_bar(c, "Counts", series)
```

### [histogram](lisbongui/widget_charts.odin#L492)

```odin
histogram :: proc(c: ^Context, values: []f32, bins: int = 0) -> []f32
```

Count values in equally spaced bins in frame storage. A zero bin count selects the integer square root of the sample count, clamped to one through 4096.

### [plot_histogram](lisbongui/widget_charts.odin#L509)

```odin
plot_histogram :: proc(c: ^Context, name: string, values: []f32, opts: Chart_Opts = {}) -> int
```

Draw binned sample counts and return the highlighted bin.

```odin
bin := lg.plot_histogram(c, "Latency", values, {bins = 12})
```

### [sparkline](lisbongui/widget_charts.odin#L518)

```odin
sparkline :: proc(c: ^Context, name: string, values: []f32, opts: Chart_Opts = {}) -> int
```

Draw a compact single line without axes or legend. Return the highlighted sample.

```odin
lg.sparkline(c, "Trend", values, {color = c.theme.success})
```


### [plot_color](lisbongui/theme.odin#L154)

```odin
plot_color :: proc(c: ^Context, index: int) -> Color
```

Return one of eight theme-aware chart colors. The palette repeats for higher indices and respects high contrast.

```odin
ink := lg.plot_color(c, 1)
```

### [plot_step](lisbongui/widget_charts.odin#L473)

```odin
plot_step :: proc(c: ^Context, name: string, series: []Series, opts: Chart_Opts = {}) -> int
```

Hold each value until the next sample. The optional area fill follows the horizontal steps.

```odin
lg.plot_step(c, "Capacity", series, {area = true})
```

### [plot_stacked_bar](lisbongui/widget_charts.odin#L481)

```odin
plot_stacked_bar :: proc(c: ^Context, name: string, series: []Series, opts: Chart_Opts = {}) -> int
```

Sum visible series by sample. Positive and negative values stack independently above and below zero. Shorter series contribute nothing after their final sample.

```odin
lg.plot_stacked_bar(c, "Sources", series)
```

### [plot_lollipop](lisbongui/widget_charts.odin#L485)

```odin
plot_lollipop :: proc(c: ^Context, name: string, series: []Series, opts: Chart_Opts = {}) -> int
```

Draw stems from zero with a dot at each value. Series are grouped within each category.

```odin
lg.plot_lollipop(c, "Deltas", series)
```

### [plot_horizontal_bar](lisbongui/chart_points.odin#L157)

```odin
plot_horizontal_bar :: proc(c: ^Context, name: string, values: []f32, opts: Chart_Opts = {}) -> int
```

Display one bar per row, retaining input order. Negative values extend left. Use Up and Down to move between rows.

```odin
lg.plot_horizontal_bar(c, "Cities", {42, 28}, {labels = {"Lisbon", "Porto"}})
```

### [plot_band](lisbongui/chart_ranges.odin#L167)

```odin
plot_band :: proc(c: ^Context, name: string, bounds: []Vec2, opts: Chart_Opts = {}) -> int
```

Fill between the two bounds at each sample. Each Vec2 holds a low and high value. Reversed pairs are normalized.

```odin
lg.plot_band(c, "Forecast", {{10, 17}, {12, 21}, {11, 18}})
```

### [plot_scatter](lisbongui/chart_points.odin#L89)

```odin
plot_scatter :: proc(c: ^Context, name: string, points: []Vec2, opts: Chart_Opts = {}) -> int
```

Map Vec2 coordinates to independent numeric axes. The closest point within the pointer target is highlighted. Keyboard traversal follows input order.

```odin
lg.plot_scatter(c, "Samples", {{1, 4}, {3, 5}, {2, 8}})
```

### [Bubble_Point](lisbongui/chart_points.odin#L5)

```odin
Bubble_Point :: struct {
    pos: Vec2,
    weight: f32,
}
```

Position in data coordinates and a positive weight proportional to the circle area.

### [plot_bubble](lisbongui/chart_points.odin#L93)

```odin
plot_bubble :: proc(c: ^Context, name: string, points: []Bubble_Point, opts: Chart_Opts = {}) -> int
```

Size the circle radius by the square root of its relative weight. Palette entries use original input indices.

```odin
lg.plot_bubble(c, "Reach", {{{1, 3}, 4}, {{5, 2}, 12}})
```

### [plot_heatmap](lisbongui/chart_points.odin#L100)

```odin
plot_heatmap :: proc(c: ^Context, name: string, values: []f32, columns: int, opts: Chart_Opts = {}) -> int
```

Draw row-major values using the given column count. The last row may be incomplete. All four arrows navigate cells. The returned index refers to the flat slice. Nonpositive column counts have no selection.

```odin
lg.plot_heatmap(c, "Schedule", {3, 4, 1, 9, 2, 5}, 3, {row_labels = {"AM", "PM"}})
```

### [plot_pie](lisbongui/chart_polar.odin#L183)

```odin
plot_pie :: proc(c: ^Context, name: string, values: []f32, opts: Chart_Opts = {}) -> int
```

Draw proportional slices clockwise from the top. Inspect a slice or its legend row. The legend adapts to the available space.

```odin
lg.plot_pie(c, "Mix", {3, 2, 1}, {labels = {"A", "B", "C"}})
```

### [plot_donut](lisbongui/chart_polar.odin#L187)

```odin
plot_donut :: proc(c: ^Context, name: string, values: []f32, opts: Chart_Opts = {}) -> int
```

Draw a ring with a total or the highlighted value in the center when space allows. The hole is outside the pointer targets.

```odin
lg.plot_donut(c, "Shares", {36, 64}, {labels = {"Direct", "Search"}})
```

### [plot_radar](lisbongui/widget_charts.odin#L489)

```odin
plot_radar :: proc(c: ^Context, name: string, series: []Series, opts: Chart_Opts = {}) -> int
```

Compare three or more axes on one scale. Each series forms a polygon. Negative and missing values use zero. The top axis is index zero, followed by clockwise traversal.

```odin
lg.plot_radar(c, "Profile", series, {labels = {"Speed", "Reach", "Quality"}})
```

### [OHLC](lisbongui/chart_ranges.odin#L5)

```odin
OHLC :: struct {
    open, high, low, close: f32,
}
```

Each observation holds the opening, high, low and closing values in this order. A wick always includes the open and close.

### [plot_candlestick](lisbongui/chart_ranges.odin#L149)

```odin
plot_candlestick :: proc(c: ^Context, name: string, prices: []OHLC, opts: Chart_Opts = {}) -> int
```

Draw a high-low wick with an open-close body. Rising candles are hollow and falling candles are solid. The first two palette colors override the rising and falling inks.

```odin
lg.plot_candlestick(c, "Prices", {{8, 14, 7, 11}, {11, 12, 6, 8}})
```

### [plot_ohlc](lisbongui/chart_ranges.odin#L153)

```odin
plot_ohlc :: proc(c: ^Context, name: string, prices: []OHLC, opts: Chart_Opts = {}) -> int
```

Draw a high-low stem with the opening tick on the left and the closing tick on the right.

```odin
lg.plot_ohlc(c, "Session", {{8, 14, 7, 11}, {11, 12, 6, 8}})
```

### [plot_waterfall](lisbongui/chart_ranges.odin#L179)

```odin
plot_waterfall :: proc(c: ^Context, name: string, changes: []f32, opts: Chart_Opts = {}) -> int
```

Accumulate signed changes from zero. Each bar starts at the preceding total. Inspection reports the change and running total.

```odin
lg.plot_waterfall(c, "Balance", {12, -3, 5, -2})
```

### [Box_Summary](lisbongui/chart_ranges.odin#L9)

```odin
Box_Summary :: struct {
    minimum, q1, median, q3, maximum: f32,
}
```

A five-number summary supplied by the caller in ascending order. Q1 and Q3 bound the middle half of the distribution.

### [plot_box](lisbongui/chart_ranges.odin#L157)

```odin
plot_box :: proc(c: ^Context, name: string, summaries: []Box_Summary, opts: Chart_Opts = {}) -> int
```

Plot a box and whiskers for each summary, with an internal median line. Supply precomputed statistics.

```odin
lg.plot_box(c, "Response", {{1, 3, 6, 7, 12}, {2, 4, 5, 8, 10}})
```

## 33. Curves, graph and file browser

[Source](lisbongui/widget_advanced.odin)

The editors accept the common Opts dimensions, rect and disabled state. Curve control positions are normalized and tangent vectors are offsets from their point. Graph positions use world pixels. A zero-initialized Node_Graph acquires zoom one on first use. Call graph_destroy for graph arrays. Node titles and pin slices remain application-owned. A File_Browser owns its listing, current directory, text buffers and result. Destroy it before its allocator goes away.

### [Curve_Mode](lisbongui/widget_advanced.odin#L10)

```odin
Curve_Mode :: enum {Bezier, Catmull_Rom}
```

### [Curve_Point](lisbongui/widget_advanced.odin#L15)

```odin
Curve_Point :: struct {
    pos, in_tangent, out_tangent: Vec2,
}
```

### [curve_evaluate](lisbongui/widget_advanced.odin#L19)

```odin
curve_evaluate :: proc(points: []Curve_Point, t: f32, mode: Curve_Mode = .Bezier) -> f32
```

Return y at normalized x for sorted control points. Outside endpoints use their nearest y. Empty curves return zero. Cubic mode solves x by bisection.

### [curve_editor](lisbongui/widget_advanced.odin#L62)

```odin
curve_editor :: proc(
    c: ^Context,
    name: string,
    points: ^[dynamic]Curve_Point,
    mode: Curve_Mode = .Bezier,
    opts: Opts = {},
) -> bool
```

Click to add points, drag points or handles and right-click to remove. Page keys select points. Space cycles handles. Arrows move the selected point or handle, Shift accelerates, Insert adds and Delete removes. Returns true after an edit.

```odin
lg.curve_editor(c, "Ease", &points, .Bezier)
```

### [Pin_Type](lisbongui/widget_advanced.odin#L230)

```odin
Pin_Type :: enum {Number, Vector, Color, Boolean, Any}
```

### [Pin](lisbongui/widget_advanced.odin#L238)

```odin
Pin :: struct {
    title: string,
    kind: Pin_Type,
}
```

### [Node](lisbongui/widget_advanced.odin#L243)

```odin
Node :: struct {
    title: string,
    pos: Vec2,
    inputs, outputs: []Pin,
    color: Color,
    selected: bool,
}
```

### [Wire](lisbongui/widget_advanced.odin#L251)

```odin
Wire :: struct {
    source, output, target, input: int,
}
```

### [Node_Graph](lisbongui/widget_advanced.odin#L255)

```odin
Node_Graph :: struct {
    nodes: [dynamic]Node,
    wires: [dynamic]Wire,
    pan: Vec2,
    zoom: f32,
    mode: Graph_Mode,
    source, pin: int,
    origin: Vec2,
}
```

### [Graph_Mode](lisbongui/widget_advanced.odin#L265)

```odin
Graph_Mode :: enum {Idle, Pan, Move, Connect, Select}
```

### [graph_destroy](lisbongui/widget_advanced.odin#L273)

```odin
graph_destroy :: proc(g: ^Node_Graph)
```

Free node and wire arrays and clear the graph. The caller retains pin and string storage.

### [graph_connect](lisbongui/widget_advanced.odin#L279)

```odin
graph_connect :: proc(g: ^Node_Graph, w: Wire) -> bool
```

Connect compatible pins. An input may have one incoming wire. A new valid connection replaces that wire. Invalid endpoints and incompatible kinds return false.

### [node_graph](lisbongui/widget_advanced.odin#L337)

```odin
node_graph :: proc(c: ^Context, name: string, g: ^Node_Graph, opts: Opts = {}) -> bool
```

Pan and zoom with the pointer. Use Page keys to select a node, brackets to choose a pin, Enter to wire, Delete to disconnect and arrows to move selected nodes. Alt+arrows pan. The plus and minus keys zoom. Home resets the view. Returns true for a geometry, selection, camera or wiring change.

```odin
lg.node_graph(c, "Material", &graph, {height = lg.px(360)})
```

### [File_Mode](lisbongui/widget_advanced.odin#L548)

```odin
File_Mode :: enum {Open_File, Save_File, Select_Folder}
```

### [File_Browser](lisbongui/widget_advanced.odin#L554)

```odin
File_Browser :: struct {
    directory, result: string,
    entries: []os.File_Info,
    filtered: [dynamic]int,
    search, filename: Text_Buffer,
    mode: File_Mode,
    columns: [3]Table_Column,
    selected, revision: int,
    sort: Table_Sort,
    error: os.Error,
    allocator: mem.Allocator,
}
```

### [file_browser_make](lisbongui/widget_advanced.odin#L567)

```odin
file_browser_make :: proc(directory: string = ".", mode: File_Mode = .Open_File, allocator := context.allocator) -> File_Browser
```

Create a persistent browser and read the initial directory. Inspect error when a listing fails.

```odin
browser := lg.file_browser_make(".", .Open_File)
defer lg.file_browser_destroy(&browser)
```

### [file_browser_destroy](lisbongui/widget_advanced.odin#L586)

```odin
file_browser_destroy :: proc(b: ^File_Browser)
```

Release all owned names, listing and editing storage.

### [browse_directory](lisbongui/widget_advanced.odin#L596)

```odin
browse_directory :: proc(b: ^File_Browser, path: string) -> bool
```

Read and replace the listing. On failure retain the previous listing, set error and return false.

### [file_browser](lisbongui/widget_advanced.odin#L662)

```odin
file_browser :: proc(c: ^Context, name: string, b: ^File_Browser, extensions: []string = nil, opts: Opts = {}) -> bool
```

Filter by extensions including their leading dots. Double-click to enter directories, type a search and sort columns. True means result holds a chosen path. Save mode returns a destination without creating a file. File identity follows the full path. Filtering out a selected file clears its selection. Enter accepts an existing selection or commits a typed save name.

```odin
if lg.file_browser(c, "Files", &browser, {".odin"}) {use_path(browser.result)}
```

## 34. Accessibility and assistive actions

[Source](lisbongui/accessibility.odin)

Every frame builds an ordered, context-owned snapshot. Read it after end_frame and before the next begin_frame. It holds logical rectangles, IDs, roles, names, current values, flags, layer information and supported actions. The native adapters and a custom Access_Backend can coexist. An action is a request for the next frame. The receiving control rechecks interaction eligibility. See the [accessibility guide](ACCESSIBILITY.md) for a complete navigation map and lifecycle examples.

Use high_contrast, large_targets, steady_caret, font_scale and ui_scale in Init_Opts for startup defaults. Zero ui_scale selects 1.0. The optional scan_interval is in seconds. Zero turns off automatic traversal. Set access.disable_shortcuts to reserve function keys for the application. The remaining fields on Accessibility, such as pending requests and voice resources, support the implementation and should be treated as read-only.

### [Access_Role](lisbongui/accessibility.odin#L8)

```odin
Access_Role :: enum {
    Button,
    Toggle,
    Check_Box,
    Radio,
    Switch,
    Slider,
    Spin_Button,
    Text_Field,
    Password,
    Search,
    Editor,
    Combo_Box,
    Option,
    Color,
    Calendar,
    Shortcut,
    Tab,
    Link,
    Disclosure,
    Splitter,
    Menu,
    Menu_Item,
    List,
    List_Item,
    Tree,
    Tree_Item,
    Table,
    Row,
    Column_Header,
    Chart,
    Curve,
    Graph,
    Window,
    Dialog,
    Group,
    Heading,
    Label,
    Image,
    Progress,
    Status,
    Canvas,
}
```

### [Access_State](lisbongui/accessibility.odin#L52)

```odin
Access_State :: enum {
    Disabled,
    Focusable,
    Focused,
    Selected,
    Checked,
    Mixed,
    Expanded,
    Collapsed,
    Read_Only,
    Required,
    Invalid,
    Protected,
    Multiline,
    Offscreen,
    Busy,
    Inert,
    Modal,
    Live,
}
```

### [Access_Flags](lisbongui/accessibility.odin#L73)

```odin
Access_Flags :: bit_set[Access_State]
```

### [Access_Action](lisbongui/accessibility.odin#L74)

```odin
Access_Action :: enum {Focus, Activate, Increment, Decrement, Set_Value, Set_Text, Expand, Collapse, Dismiss}
```

### [Access_Actions](lisbongui/accessibility.odin#L86)

```odin
Access_Actions :: bit_set[Access_Action]
```

### [Accessible_Node](lisbongui/accessibility.odin#L87)

```odin
Accessible_Node :: struct {
    id, parent, scope, scroll_owner: Widget_ID,
    role: Access_Role,
    name, value, description: string,
    states: Access_Flags,
    actions: Access_Actions,
    bounds, clip: Rect,
    layer: Layer,
    z: int,
    number, minimum, maximum, step: f64,
    caret, anchor: int,
}
```

Numeric values, bounds and steps use f64. The node and its strings belong to a frame. Check states and actions again before dispatching an assistive request.

### [Access_Request](lisbongui/accessibility.odin#L100)

```odin
Access_Request :: struct {
    id: Widget_ID,
    action: Access_Action,
    number: f64,
    text: string,
}
```

### [Access_Backend](lisbongui/accessibility.odin#L107)

```odin
Access_Backend :: struct {
    data: rawptr,
    publish: proc(c: ^Context, nodes: []Accessible_Node, data: rawptr),
    announce: proc(c: ^Context, message: string, data: rawptr),
    close: proc(c: ^Context, data: rawptr),
}
```

### [Accessibility](lisbongui/accessibility.odin#L114)

```odin
Accessibility :: struct {
    backend: Access_Backend,
    native: Access_Backend,
    screen_origin: Vec2,
    nodes: [dynamic]Accessible_Node,
    disabled_stack: [dynamic]bool,
    inks: [128]Ink_Pair,
    pending, current: Access_Request,
    requested_text: [dynamic]u8,
    next_name, next_description: string,
    high_contrast, large_targets, steady_caret, always_focus, disable_shortcuts, show_settings: bool,
    zoom: f32,
    pan: Vec2,
    voice: Narration,
    last_zoom: f32,
    unscaled, logical: Rect,
    saved_theme: Theme,
    last_focus, return_focus, previous_trap: Widget_ID,
    last_message, last_suggestion: Widget_ID,
    live_message: string,
    reading: bool,
    read_index: int,
    new_focus: bool,
    scan_interval, scan_time: f32,
    inspector: bool,
    inspected: int,
}
```

### [set_access_backend](lisbongui/accessibility.odin#L142)

```odin
set_access_backend :: proc(c: ^Context, backend: Access_Backend)
```

Install a callback table by value. Closes the previous custom adapter. The caller owns backend.data and its lifetime.

```odin
lg.set_access_backend(c, {publish = publish_ui, data = &adapter})
```

### [access_nodes](lisbongui/accessibility.odin#L149)

```odin
access_nodes :: proc(c: ^Context) -> []Accessible_Node
```

Borrow the current frame's semantic nodes in declaration order. The slice can move as new controls are appended.

```odin
nodes := lg.access_nodes(c)
```

### [accessible_name](lisbongui/accessibility.odin#L151)

```odin
accessible_name :: proc(c: ^Context, name: string, description: string = "")
```

Give the next semantic element an explicit name and optional description. The context copies both strings.

```odin
lg.accessible_name(c, "Save drawing", "Write changes to the current document")
lg.icon_button(c, "Save", .Save)
```

### [access_node](lisbongui/accessibility.odin#L156)

```odin
access_node :: proc(c: ^Context, id: Widget_ID) -> ^Accessible_Node
```

Find a node by ID or return nil. Reacquire after declaring more widgets.

```odin
node := lg.access_node(c, lg.get_id(c, "Save"))
```

### [access_request](lisbongui/accessibility.odin#L163)

```odin
access_request :: proc(c: ^Context, id: Widget_ID, action: Access_Action, number: f32 = 0, text: string = "") -> bool
```

Queue one supported action by ID. Returns false for unavailable, obscured, unsupported or already queued requests. The number is clamped and a text replacement is copied. For exact integers outside single-precision range call access_set_value.

```odin
queued := lg.access_request(c, id, .Set_Value, 0.75)
```

### [access_set_value](lisbongui/accessibility.odin#L192)

```odin
access_set_value :: proc(c: ^Context, id: Widget_ID, number: f64) -> bool
```

Queue a numeric value with double precision. Requires an enabled target supporting Set_Value. The argument must be finite. Values are clamped to the advertised range. Returns false if unavailable or another action is queued.

```odin
queued := lg.access_set_value(c, id, 16_777_217)
```

### [announce](lisbongui/accessibility.odin#L200)

```odin
announce :: proc(c: ^Context, message: string)
```

Publish short status feedback during this frame. Only the last message in a frame is retained. Avoid secrets in message text.

```odin
lg.announce(c, "Export complete")
```

### [set_ui_scale](lisbongui/accessibility.odin#L205)

```odin
set_ui_scale :: proc(c: ^Context, zoom: f32)
```

Choose zoom from 1.0 through 3.0. The new transform applies at the next frame boundary.

```odin
lg.set_ui_scale(c, 1.5)
```

### [set_high_contrast](lisbongui/accessibility.odin#L207)

```odin
set_high_contrast :: proc(c: ^Context, enabled: bool)
```

Enable the contrast palette while retaining a theme to restore. Disabling restores that saved theme.

```odin
lg.set_high_contrast(c, true)
```

### [contrast_theme](lisbongui/accessibility.odin#L216)

```odin
contrast_theme :: proc(mode: Theme_Mode) -> Theme
```

Construct a high-contrast palette for Light or Dark.

### [describe_item](lisbongui/accessibility.odin#L549)

```odin
describe_item :: proc(c: ^Context, b: Interaction, value: string, description: string = "", states: Access_Flags = {})
```

Set a custom behavior's current value, help and additional flags. A Protected flag suppresses the value. Call after applying edits.

```odin
lg.describe_item(c, behavior, "75 percent", "Press Enter to reset")
```

### [push_disabled](lisbongui/accessibility.odin#L567)

```odin
push_disabled :: proc(c: ^Context, disabled := true)
```

Temporarily disable interaction across descendant controls. A false argument preserves inherited restrictions.

```odin
lg.push_disabled(c, busy)
defer lg.pop_disabled(c)
```

### [pop_disabled](lisbongui/accessibility.odin#L572)

```odin
pop_disabled :: proc(c: ^Context)
```

Restore the prior interaction state.

## 35. Spoken feedback and settings

[Source](lisbongui/access_settings.odin)

F1 opens settings and F8 opens the state inspector. Speech and scanning are opt-in. The built-in voice uses the local OS speech facility. An application can also handle announcements through its own access backend. Values for protected controls are omitted, including when a password is visibly revealed.

### [set_narration](lisbongui/access_settings.odin#L24)

```odin
set_narration :: proc(c: ^Context, enabled: bool)
```

Turn the local spoken focus and status reader on or off. A missing engine disables playback and posts a notification.

```odin
lg.set_narration(c, true)
```

### [narration_enabled](lisbongui/access_settings.odin#L255)

```odin
narration_enabled :: proc(c: ^Context) -> bool
```

Return the local narration switch state. This does not detect third-party screen readers.

### [native_access_ready](lisbongui/access_settings.odin#L258)

```odin
native_access_ready :: proc(c: ^Context) -> bool
```

Report whether a native adapter has been initialized. A Linux disconnect clears readiness. This is separate from assistive client availability.

## 36. Odin code completion

[Source](lisbongui/completion.odin)

Code editors enable completion by default. Ctrl+Space and the platform primary modifier plus Space open suggestions. Typing two identifier runes or a member dot also opens the menu. A positive min_prefix changes the automatic threshold. manual_only suppresses typing triggers. disabled disables the feature. extra contains unqualified project snippets. A provider receives the complete source, a UTF-8 byte cursor, an identifier prefix and the user data pointer. Borrow the returned slice only for the current frame. The first matching label wins. At most 128 suggestions are retained and up to seven are visible at once.

Supply a nonempty label, optional insert text and optional detail. Empty insert uses the label. The editor replaces the whole current identifier, preserves its qualifier and records a single undoable replacement. Up and Down select, Page Up and Page Down jump, Tab or Enter accepts, and Escape dismisses. For member completion a provider should return just the portion after the dot. Completion_View stores the popup's frame state. Applications normally use show_completions and the options on Text_Opts.

### [Completion_Item](lisbongui/completion.odin#L8)

```odin
Completion_Item :: struct {
    label, insert, detail: string,
}
```

### [Completion_Provider](lisbongui/completion.odin#L12)

```odin
Completion_Provider :: #type proc(
    c: ^Context,
    source: string,
    cursor: int,
    prefix: string,
    data: rawptr,
) -> []Completion_Item
```

### [Completion_Opts](lisbongui/completion.odin#L19)

```odin
Completion_Opts :: struct {
    disabled, manual_only: bool,
    min_prefix: int,
    extra: []Completion_Item,
    provider: Completion_Provider,
    data: rawptr,
}
```

Set `manual_only` to require a shortcut or `show_completions`. Set `disabled` to turn suggestions off. The provider receives a UTF-8 byte offset and a borrowed prefix. Return results from storage that remains valid until the editor finishes processing them. A frame-allocated slice is sufficient. Keep indexing and other expensive project work outside the callback.

### [Completion_View](lisbongui/completion.odin#L27)

```odin
Completion_View :: struct {
    editor: Widget_ID,
    bounds: Rect,
    first, visible, count, index: int,
    accepted, cancelled: bool,
}
```

Treat this as a snapshot of the active menu. The owning editor ID, highlighted index and visible range persist between submissions. The candidate strings can be rebuilt each frame. Use [the completion guide](HOW_IT_ALL_WORKS.md#completion-and-tokenization) for a complete editor setup.

### [odin_completions](lisbongui/completion.odin#L361)

```odin
odin_completions :: proc(c: ^Context, source: string, cursor: int, opts: Completion_Opts = {}) -> []Completion_Item
```

Return matching candidates for a source string and byte position. Results use the frame arena and may borrow source strings. This call requests suggestions explicitly. Explicit import aliases are recognized. Prefixes after lg. search the package’s public declarations.

```odin
items := lg.odin_completions(c, "fmt.pr", 6)
```

### [show_completions](lisbongui/completion.odin#L542)

```odin
show_completions :: proc(c: ^Context, name: string)
```

Focus the named editor and request a suggestion menu. Call this once when the command fires, immediately before submitting the editor in the same ID scope. Continue submitting the editor each frame. Reissuing the request every frame resets the selection. Closing or omitting the editor clears pending popup interaction.

```odin
if lg.button(c, "Complete") {lg.show_completions(c, "Source")}
lg.code_editor(c, "Source", &code)
```

## 37. Linux desktop accessibility

[Source](lisbongui/atspi_linux.odin)

Linux Raylib contexts try to connect to the system AT-SPI bus when the window is ready. Set disable_native_access to opt out. The dynamic library is optional. Give application_name a meaningful window title. The program can still use the in-process semantic API and keyboard settings without a bus. See [platform coverage](ACCESSIBILITY.md#desktop-adapters).

### [connect_atspi](lisbongui/atspi_linux.odin#L208)

```odin
connect_atspi :: proc(c: ^Context, title: string = "LisbonGUI") -> bool
```

Linux only. Connect or reconnect to AT-SPI. Returns true after the bridge queues its registration request. The desktop completes registration asynchronously.

## 38. Windows desktop accessibility

[Source](lisbongui/access_windows.odin)

The Windows adapter serves Microsoft Active Accessibility requests through the window’s client object. It provides simple child identities, role and state information, focus changes, value access, hit testing, navigation and default actions through IAccessible. The implementation uses the system window and automation libraries. Use access_backend for an additional host-specific integration.

## 39. macOS desktop accessibility

[Source](lisbongui/access_darwin.odin)

The Cocoa adapter maps the snapshot to AppKit accessibility elements on the content view and posts focus, value and layout notifications. It provides callbacks for focus, press and stepping. Native initialization is tied to the window lifecycle. Destroy the context before closing the window.

## 40. Per-glyph fallback

[Source](lisbongui/font_coverage.odin)

Use the role’s face for the glyphs it supports. During loading, the Unicode character map identifies unsupported code points. A matching embedded face supplies missing standard symbols. The fallback handles and glyph maps belong to the context. Reacquire them when changing contexts.

See [roles and sizes](lisbongui/fonts/README.md#roles-and-sizes) for the default mappings and [font selection](lisbongui/fonts/README.md#select-a-face) for a custom font example.

### [font_for_rune](lisbongui/font_coverage.odin#L89)

```odin
font_for_rune :: proc(c: ^Context, face: Font_Handle, ch: rune) -> Font_Handle
```

Return the handle used to measure and draw this character. A missing character may resolve to an embedded face. Invalid input handles return zero.

```odin
face := lg.font_for_rune(c, c.faces[.Body], 'ã')
```

## 41. Images and canvases

[Images](lisbongui/widget_image.odin) · [Canvas](lisbongui/widget_canvas.odin) · [Studio walkthrough](README.md#images-and-drawing) · [Keyboard controls](ACCESSIBILITY.md#work-with-images-and-points) · [Tests](tests/test_image_canvas.odin)

| Goal | Use | Application state |
| --- | --- | --- |
| Display artwork | `image` | A borrowed texture |
| Choose a source pixel | `image_view` | A texture and any saved selections |
| Trigger an action with a thumbnail | `image_button` | A texture and the action’s result |
| Edit a path or several markers | `canvas` | A dynamic array of normalized points and a selected index |
| Draw freely or build a custom tool | `begin_canvas` and `end_canvas` | The drawing model, such as a list of strokes |

### Image interaction

Load a Raylib texture once after opening the graphics window. Keep it alive until the last frame using it has rendered. Unload the texture before closing the window. A headless test can pass a nonzero synthetic ID and dimensions. Never send a synthetic texture to the GPU.

### [image_view](lisbongui/widget_image.odin#L33)

```odin
image_view :: proc(c: ^Context, name: string, tex: Texture_Handle, opts: Opts = {}) -> Image_View
```

The result exposes `hovered`, `pressed`, `held`, `clicked`, `right_clicked` and `focused` through its embedded `Interaction`. The image view uses a crosshair. Moving the pointer updates the inspected pixel. Arrows move it by one source pixel, or ten with Shift. A stationary mouse preserves keyboard adjustments. Release over the image, Enter, Space or an assistive activation sets `clicked`.

```odin
view := lg.image_view(c, "Preview", texture, {
    width = lg.grow(), height = lg.px(220), aspect = .Contain,
    alt = "Panorama of the lake", radius = 10,
})
if view.clicked {
    lg.label_fmt(c, "Picked pixel %d, %d", view.pixel.x, view.pixel.y)
}
```

### [Image_View](lisbongui/widget_image.odin#L26)

```odin
Image_View :: struct {
    using interaction: Interaction,
    source: Rect,
    pixel: [2]int,
}
```

`rect` is the displayed image in logical window coordinates. `source` is the visible rectangle in texture pixels. `pixel` contains zero-based integers measured from the texture’s top left. It starts at the crop center and remains available across redraws with the same ID. An invalid handle, nonpositive texture size or empty destination returns `{-1, -1}` and disables activation. Use `hovered` to distinguish a live pointer reading from a retained position.

| `Opts.aspect` | Destination | Texture samples |
| --- | --- | --- |
| `.Contain` (default) | Centered inside the slot. Unused margins do not take clicks. | Full image |
| `.Cover` | Entire slot | Center crop in the original texture |
| `.Stretch` | Entire slot | Full image with independent horizontal and vertical scales |

### [image_button](lisbongui/widget_image.odin#L37)

```odin
image_button :: proc(c: ^Context, name: string, tex: Texture_Handle, opts: Opts = {}) -> bool
```

The button uses the same visible image bounds and exposes a button role. Its hand cursor, activation, capture, disabled state and focus follow the ordinary button contract. Use `alt` to label the action or supply a meaningful `name`. The interactive image calls also accept `color` for a tint, `border`, `radius` and `tooltip`. A zero-alpha tint selects white, leaving the texture colors intact.

```odin
if lg.image_button(c, "Choose cover", texture, {
    width = lg.px(96), height = lg.px(60), radius = 6, aspect = .Cover,
}) {
    lg.announce(c, "Cover selected")
}
```

### Editable points

### [canvas](lisbongui/widget_canvas.odin#L96)

```odin
canvas :: proc(     c: ^Context,     name: string,     points: ^[dynamic]Vec2,     selected: ^int,     opts: Canvas_Opts = {}, ) -> bool
```

The return value reports changes to either the points or the selection. The caller owns both pointers. Start with `selected = -1` and keep the same array between frames. Each coordinate runs from 0 to 1 from the top left. The canvas redraws the points at their current size. It connects them in array order unless `hide_lines` is set.

```odin
// Once, before the frame loop
path := make([dynamic]lg.Vec2)
defer delete(path)
append(&path, lg.Vec2{0.15, 0.6}, lg.Vec2{0.72, 0.35})
selected := -1

// In each frame
if lg.canvas(c, "Route", &path, &selected, {grid = 24, max_points = 64}) {
    lg.label_fmt(c, "%d points", len(path))
}
```

Click empty space to append. Press near a marker to select it and drag with the same grab offset. The handle follows outside the clip until release and clamps to the edges. Escape during a drag restores the previous point and selection or removes the newly inserted point. Right-click a marker to delete it. In a tie, the last point wins. Avoid reordering the array during a drag.

Page Up and Page Down select neighboring points. Home and End select the endpoints. Arrows move the selected point by one logical pixel or ten with Shift. Enter, Space or Insert appends a point. Delete removes the selection. Assistive clients can activate to add, increment to select the next point and decrement to select the previous one.

### [Canvas_Opts](lisbongui/widget_canvas.odin#L5)

```odin
Canvas_Opts :: struct {
    width, height: Size_Spec,
    rect: Rect,
    disabled: bool,
    cursor: Cursor_Kind,
    background, border, grid_color, ink: Color,
    grid: f32,
    max_points: int,
    hide_lines: bool,
}
```

| Field | Default and behavior |
| --- | --- |
| `rect`, `width`, `height` | An explicit rectangle bypasses flow. The natural size is 360 × 240 with automatic width filling a column. |
| `disabled` | Suppresses interaction, including capture and focus. The parent’s disabled state applies too. |
| `cursor` | `.Default` selects the crosshair. A point under the pointer shows a hand. A dragged point shows the move cursor. A full board shows the unavailable cursor over empty space. |
| `background`, `border`, `grid_color` | Zero alpha selects the theme’s alternate surface, strong border and a translucent version of that border, respectively. |
| `grid` | Spacing in logical pixels. Nonpositive or nonfinite values hide the grid. Positive spacing has a minimum of eight. The grid is a visual aid. |
| `ink`, `hide_lines` | The point editor uses the theme accent and joins adjacent points by default. |
| `max_points` | A positive value caps additions in the point editor. Existing points remain editable. Zero or negative values allow growth. |

### Custom drawing

### [begin_canvas](lisbongui/widget_canvas.odin#L32)

```odin
begin_canvas :: proc(c: ^Context, name: string, opts: Canvas_Opts = {}) -> Canvas
```

This call always opens an ID scope and intersects the current clip with the canvas rectangle. Pair every call with `end_canvas`, even when clipped. One canvas receives input as a single control. Use draw commands for its contents. Keep the application model outside the frame loop and redraw the complete model each frame. See the [sketch implementation](examples/workbench/image_canvas.odin) for storing and replaying distinct strokes.

```odin
{
    board := lg.begin_canvas(c, "Probe", {grid = 20, cursor = .Crosshair})
    defer lg.end_canvas(c)
    if board.hovered || board.held {
        p := lg.canvas_to_screen(board, board.mouse)
        lg.draw_line(c, lg.center(board.rect), p, c.theme.accent, 2)
        lg.draw_circle(c, p, 5, c.theme.accent)
    }
}
```

### [Canvas](lisbongui/widget_canvas.odin#L16)

```odin
Canvas :: struct {
    using interaction: Interaction,
    mouse, delta: Vec2,
    released, middle_pressed: bool,
}
```

`mouse` is local to the top left in logical pixels. It can leave the rectangle during capture. `delta` reports logical motion while hovered, held or receiving a left release. `released` reports the end of a captured left press even outside the canvas. `clicked` also supports keyboard and assistive activation. `right_clicked` and `middle_pressed` report secondary and middle presses over the board. Gate edits on these interaction flags. A raw mouse position alone does not imply a hit.

### [canvas_to_screen](lisbongui/widget_canvas.odin#L22)

```odin
canvas_to_screen :: proc(board: Canvas, local: Vec2) -> Vec2
```

Add the board origin to a local point to get logical draw coordinates. Interface zoom is applied later by the context.

### [canvas_to_local](lisbongui/widget_canvas.odin#L26)

```odin
canvas_to_local :: proc(board: Canvas, screen: Vec2) -> Vec2
```

Subtract the origin from a logical window coordinate. Input from `c.input.mouse` has already been adjusted for interface zoom.

### [end_canvas](lisbongui/widget_canvas.odin#L73)

```odin
end_canvas :: proc(c: ^Context)
```

Restore the parent clip and ID scope before submitting another control or ending the frame. Use a scoped `defer` as shown above.
