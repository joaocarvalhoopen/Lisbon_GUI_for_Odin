# How LisbonGUI works

This guide follows one frame from application data to pixels. The [accessibility guide](ACCESSIBILITY.md) covers keyboard operation, assistive clients and the settings panel. The [reference manual](reference_manual.md) lists declarations and examples. The [studio](examples/demo/main.odin) shows how the pieces fit together in a larger application.

## Contents

1. [What persists in an immediate-mode application](#1-what-persists-in-an-immediate-mode-application)
2. [A frame in order](#2-a-frame-in-order)
3. [Memory, ownership and steady-state cost](#3-memory-ownership-and-steady-state-cost)
4. [IDs and identity](#4-ids-and-identity)
5. [Input, navigation and occlusion](#5-input-navigation-and-occlusion)
6. [Layout and constraint resolution](#6-layout-and-constraint-resolution)
7. [Text from UTF-8 to a texture](#7-text-from-utf-8-to-a-texture)
8. [Geometry, shaders and batching](#8-geometry-shaders-and-batching)
9. [Animation and motion](#9-animation-and-motion)
10. [Editing text](#10-editing-text)
11. [Scrolling and large data sets](#11-scrolling-and-large-data-sets)
12. [Windows and docking](#12-windows-and-docking)
13. [Platform and backend contracts](#13-platform-and-backend-contracts)
14. [Building a new control](#14-building-a-new-control)

## 1. What persists in an immediate-mode application

Suppose a volume control changes the track's gain. In a retained interface an application might create a slider object once, register an event handler, then update the object again when the audio engine changes its gain. Each extra copy of the value needs an update protocol.

In LisbonGUI the audio application stores a floating-point number and passes its address to the slider. The slider can update the number during the call. A label below it reads the new value in the same frame. If an external source updates the value between frames, the next call reads that value directly.

```odin
if lg.slider_f32(c, "Gain", &gain, 0, 1) {
    apply_gain(gain)
}
lg.label_fmt(c, "Gain %.2f", gain)
```

Several kinds of history still matter. A thumb stays captured during a drag. A button can still be fading out after the pointer leaves it. A docked panel needs to remember its neighbors. The context owns short-lived interaction history, while application variables and explicit objects such as a dockspace hold longer-lived data. A stable widget ID connects consecutive calls to the same history.

Declaration order is meaningful. Put a theme switch before the widgets it affects. If a widget must cover a control declared later, raise its drawing layer. Layout and interaction happen as calls arrive. Rendering waits until the application has described the frame.

## 2. A frame in order

1. The application opens a Raylib window, initializes a context and creates persistent data such as text buffers. With a custom backend the application supplies function tables and an opaque pointer.
2. `begin_frame` resets transient memory and the ID stack. It increments the frame index and evicts expired state. Commands, scissor entries and layout cursors start fresh while retaining capacity.
3. The platform backend returns one input snapshot and a delta in seconds. A null context accepts these directly from the caller. The Raylib path also refreshes window dimensions and DPI.
4. A focused shortcut recorder gets the next chord before traversal, accessibility shortcuts or editor commands. Accessibility handles shortcuts, pending actions and the inverse zoom transform. The completion popup checks pointer input against its previous bounds. Raylib may refresh raster atlases before layout. Input processing updates click counts, repeat timers, time and the navigation target. Last frame's completed regions decide which surface receives the pointer. The previous focus list provides a complete traversal order even before the first widget is declared.
5. The root column spans the logical viewport. Every child obtains a rectangle, hashes an ID when needed and runs its behavior. Behavior updates the context and may modify application data. Drawing routines append commands with a copy of the current clip, layer and depth.
6. Menus and dialogs save the previous drawing scope. They install another clip and layer while their contents are declared. A popup can extend outside the card that opened it. Its commands are deferred in the same buffer as the rest of the interface.
7. `end_frame` checks scope balance, discards a popup whose editor lost focus or disappeared, builds any accessibility surfaces, finishes the drag preview and advances notifications. It finalizes semantic state, draws the focus or reading outline, publishes events, releases pointer capture, sorts commands when necessary, transforms zoomed output and applies the cursor.
8. `end_frame_and_render` runs the preceding step and then calls the renderer. For Raylib, place this between `BeginDrawing` and `EndDrawing`. A null recording is available directly after `end_frame`.
9. The next frame invalidates transient data, including all borrowed accessibility strings and completion results. Destroy text buffers, graphs, browsers and the context while the resources they depend on are still available. Close the window last.

A common nesting error is a deferred close in the wrong scope. Put `defer lg.end_panel(c)` inside the block entered after `begin_panel` returns true. The same rule applies to floating windows and modals. For sibling rows, use separate blocks or explicit pairs.

## 3. Memory, ownership and steady-state cost

### Three storage lifetimes

| Storage | Examples | End of lifetime |
| --- | --- | --- |
| Frame arena | Formatted text, command strings, track rectangles, search matches | Next frame reset |
| Reusable context buffers | Command list, layout and clip stacks, hit regions, navigation order | Context destruction |
| Persistent allocations | State entries, font indices, notification strings, history and cached sort indices | Explicit release, eviction or destruction |

The frame arena uses a static virtual reservation of 128 MiB. An address reservation is larger than the initially committed storage. The allocator commits pages as use grows. Reset rewinds the allocation cursor in constant time. The fixed reservation imposes a real per-frame limit. Design a virtualized view before generating a million strings. Measuring `frame_arena.total_used` near the end of the frame reveals the transient footprint.

Odin dynamic arrays preserve their allocation when cleared. After the command and focus lists reach a stable size, the next frame reuses their backing storage. The model still permits allocations when opening a previously unseen widget, changing fonts, editing text, posting a notification or growing a data set. The zero-allocation tests exercise already initialized workloads.

### Ownership at the API boundary

| Value | Owner | How to keep it valid |
| --- | --- | --- |
| Context and loaded font handles | The application owns the context. The context owns the atlases. | Call `destroy` before closing the graphics window. Reacquire handles for a new context. |
| Text buffer, node graph and file browser | Application | Initialize outside the loop. Pair each with `text_buffer_destroy`, `graph_destroy` or `file_browser_destroy`. |
| Texture passed to `image`, `image_view` or `image_button` | Application | Keep the texture alive through rendering. Unload it before closing the window. |
| Canvas points and strokes | Application | Keep the point array, selected index and stroke data outside the frame loop. Delete dynamic arrays at teardown. |
| Chart samples and row callbacks | Application | Supply valid data on each call. Preserve series visibility and model selection between frames. |
| Result of `text_buffer_string` | Text buffer | Copy it before an edit that can change or move the bytes. |
| Commands, accessible names and completion lists | Context or borrowed source | Read them in the current frame. Deep-copy anything retained by another system. |
| Drag payload | The context copies the value | Keep memory referenced by pointers or slices valid until the drop completes. |

### Persistent lookup

The state map stores pointers so a rehash cannot invalidate a state pointer being used by a nested control. Each entry also belongs to an intrusive doubly linked list ordered by last access. A first lookup in a new frame unlinks the entry and appends it to the newest end. Additional accesses in that frame return immediately.

At frame start the oldest entry expires when `current_frame - last_touched_frame > state_ttl_frames`. The default threshold is 300. Eviction stops at the first unexpired entry. This makes cleanup proportional to the number removed. The map offers expected constant-time lookup. The release callback receives the stored pointer and the allocator before the entry itself is freed.

A change in widget role clears role-specific input and animation fields while preserving the state record’s list links and application payload. Use a separate ID for each different state representation. In particular, avoid putting a user pointer on the very ID a built-in editor uses for a text cache. The application owns the objects it passes to widgets. All slices inside nodes, chart series and user callbacks must stay alive for their use. If a slice will be needed after a constructor returns, back it with caller-owned or allocated storage. The [graph example](examples/widgets/23_node_graph/main.odin) keeps its pin array in the caller.

### What the benchmark proves

The test harness supplies a tracking allocator and checks its outstanding allocation map and bad-free records after teardown. The benchmark measures the change in total allocation count, which also catches an allocation immediately followed by a free. Five initialization frames precede each run of 100 timed frames. The workloads include a grid of 1,000 buttons, a mixed control grid with an editor and table, and scrolling million-row tables, lists and trees. A second tree run warms up for 350 frames to cross the default eviction threshold. The null renderer isolates CPU layout, interaction and command emission. Arena use and operating-system page commitment are different from ordinary allocator traffic. GPU driver allocations are outside the tracker.

## 4. IDs and identity

The root seed is 14695981039346656037. For each UTF-8 byte in the identity string, FNV-1a applies these operations in order.

```text
hash = hash XOR byte
hash = hash * 1099511628211 modulo 2 to the power 64
```

Hashing is linear in the number of bytes processed. Reusing the current stack seed bounds the work to the new component, irrespective of how many parent scopes contributed to it. Integer IDs hash eight bytes. For a long stable scope, compute `seed := lg.get_id(c, label)` once under its parent. On later frames, `lg.push_id(c, seed)` enters that exact scope in constant time. Pop it with `lg.pop_id(c)`. Recompute the seed if its parent or identity changes. Pointer IDs use the numeric address, which requires stable storage.

| Label | Visible part | Identity |
| --- | --- | --- |
| Save | Save | Current seed followed by Save |
| Save##left | Save | Current seed followed by the full string |
| Frames 120###fps | Frames 120 | Root seed followed by fps |

Radio groups, tab bars, sidebars, wizard steps and table headers distinguish repeated titles by occurrence within the group. The first occurrence keeps the original ID. If the items can move independently, give each a stable suffix such as `Notes##project_42` to keep focus with the same object.

Use `push_id_int` with a stable row key around repeated controls. A visual index can change when a table is sorted. An object key stays attached to the same object. Triple-hash identities intentionally escape the stack. Use them sparingly, for example on a window whose visible title changes. No finite hash makes collisions impossible.

## 5. Input, navigation and occlusion

The input record separates the current button state from transitions. A press can start capture, successive frames can hold it and release can complete a click. A synthetic click may set both transition bits in the same snapshot. The pointer delta is relative movement, and wheel components are independent of pixel movement. Up to 32 typed runes arrive separately from key codes. This separation lets a keyboard shortcut and a composed accented character use different paths.

Each mouse button has its own previous position, time and count. A subsequent press within 0.35 seconds and six logical pixels increments the count. The fourth press begins another sequence. Held keys repeat after a 0.4 second delay, then at 0.045 second intervals.

### Three independent IDs

- `hot_id` identifies the eligible hovered control. The point must fall inside the widget, effective clip and frontmost input scope.
- `active_id` captures the primary pointer. A slider continues to receive motion outside the rectangle. Releasing a button outside cancels its click.
- `focus_id` receives keyboard input. Keyboard traversal enables focus styling. A mouse press switches back to pointer styling.

The previous frame's region list resolves floating windows, popups and modal barriers before base widgets run. Later depth wins within a layer. A trapping surface can own the pointer even outside its visible bounds. A modal first draws a dimmed background and then its panel. Plain and rich tooltips register their visible rectangles so pointer events cannot activate a covered button. Using completed geometry prevents click-through on already visible overlays. A newly moved or newly opened surface can take one frame to establish its input region.

Tab and Shift+Tab traverse the previous focus order, wrapping around its ends. The traversal ignores disabled widgets and skips scopes outside a trap. The code editor claims Tab while focused for indentation. Text controls distinguish the platform shortcut modifier from the word-navigation modifier. Each trapping surface remembers its opener. Escape closes the innermost trap. Finalization removes closed traps and restores an eligible opener. Dismissal exits a dialog before its body can handle the same Enter press. The palette runs a result only when its query field owned Enter or the result was explicitly activated. A query with no enabled match keeps focus. A dropdown under a modal cannot commit the key used to dismiss that modal. A tab close action requires Delete, or a pointer press and release on its close target. Enter or Space selects the tab even when the pointer rests above that target.

## 6. Layout and constraint resolution

A rectangle stores its top-left position and extent. Point tests use closed left and top edges and open right and bottom edges. A shared border therefore belongs to one of two adjacent controls. Padding removes edge distances, with negative results clamped to zero.

### Immediate flow

A column advances downward. An automatic width takes the inner width. A row advances horizontally and uses the widget's measured width. A trailing `grow()` consumes the remaining distance. Cross alignment uses the difference between the available and allocated cross sizes. Center takes half the difference, end takes all of it and stretch fills the available size.

The flow path knows previously declared siblings. In a two-child Space_Between row the first control starts at the leading edge and the last uses the trailing edge from its first hit test. A nonzero count identifies the last child of a longer row. If the children overflow, the natural gap is preserved. For content-dependent alignment and container fit it caches the measured extent and child count. A non-start alignment records a mark for each child. When the scope closes the library translates its command range and accessible bounds using the final measured size. This aligns visible output on the first frame. Streaming calls have already returned their rectangles, so input can still use the previous geometry during the first frame after a content change. For exact first-frame input and layout with an arbitrary set of siblings, supply tracks or the measurement callback. Wrapped labels, headings and chip groups preview the available slot width before requesting their height, so the following control clears the final line.

### Measuring content before placing it

Give a row or column a count, a pure measure callback and optionally measure_data. The callback runs once per child before input processing of those children. It returns two size specifications and a natural extent. LisbonGUI resolves the main-axis tracks together and uses the largest measured cross size for a fit container. Declare the widgets in the measured order. This avoids replaying application actions during measurement.

```odin
measure_button :: proc(c: ^lg.Context, index: int, data: rawptr) -> lg.Layout_Item {
    text := index == 0 ? "Cancel" : "Apply changes"
    width := lg.measure_text(c, text).x + 26
    height := max(36, lg.text_line_height(c) + 10)
    return {width = lg.fit(), height = lg.px(height), natural = {width, height}}
}
```

```odin
if lg.begin_row(c, "Decisions", {
    count = 2,
    measure = measure_button,
    align_main = .Space_Between,
    height = lg.fit(),
}) {
    defer lg.end_row(c)
    lg.button(c, "Cancel", {variant = .Outline})
    lg.button(c, "Apply changes")
}
```

The [layout example](examples/modules/02_layout_engine/main.odin) mixes a model-supplied width with weighted grow tracks. The callback can call measure_text. It should leave state, input and drawing untouched.

### Two-pass tracks

```odin
height := max(36, lg.text_line_height(c) + 12)
slots := lg.layout_columns(c, {lg.px(160), lg.grow(2), lg.grow(1, 80, 200)}, height, 8)
lg.label(c, "Source", {rect = slots[0]})
lg.text_input(c, "Path", &path, {rect = slots[1]})
lg.button(c, "Browse", {rect = slots[2]})
```

For N tracks, subtract padding and `gap * max(0, N - 1)`. Fixed, percentage and measured tracks resolve first. Percentage tracks take a fraction of the full inner dimension. Fit uses the supplied natural measurement. Divide the remainder by the sum of unfrozen weights.

```text
unit = free_space / sum_of_weights
proposal[i] = weight[i] * unit
bounded[i] = clamp(proposal[i], min_size[i], max_size[i])
violation = sum(bounded[i] - proposal[i])
```

An unspecified maximum has no upper cap. If the combined violation is positive, freeze tracks that need their minimum. If negative, freeze those hitting their maximum. Recompute the free space and weights and repeat. This matters when lower and upper limits compete. For 300 pixels and three equal tracks, a first minimum of 180 and a second maximum of 94 produce widths 180, 60 and 60. Freezing both constraints on the first pass would give an unnecessary imbalance.

The remaining positive free space determines the initial offset and extra gap. Space-between divides by N minus one when there is more than one child. Space-around divides by N and begins at half a gap. Space-evenly divides by N plus one and starts at one gap. Track boundaries round cumulative endpoints so rounding error does not accumulate from one child to the next.

### Grids, wraps and stacks

An auto-fit grid chooses `max(1, floor((width + gap) / (minimum_width + gap)))` columns. Each track gets `(width - (columns - 1) * gap) / columns`. The row advances by the tallest item or the configured row height. Wrap starts a new line when the next natural width would overflow. Stack shares a parent box and applies alignment independently to each child. An explicit `rect` bypasses normal flow. Allocate a slot for it first if later siblings should reserve that space.

For a wrapping button group in a streaming column, use `height = lg.fit()`. On closing the group, the parent advances to the measured bottom plus its gap. The next sibling can use the current height immediately, including when a larger font has pushed actions onto another line. Explicit tracks keep their allocated extents.

## 7. Text from UTF-8 to a texture

Font discovery checks platform-specific common locations and the Linux user font directory. The caller can supply a file path or a byte slice loaded at compile time. The context owns the resulting font and glyph lookup map. Use trusted TTF or compatible OpenType data. Explicit loads return handle zero on failure. During initialization each missing face falls back to one of the five compile-time TTF subsets under [fonts](lisbongui/fonts/README.md). These are renamed Noto subsets under the SIL Open Font License. Body and Body_Small use regular, Caption uses medium, H2, H3 and Display use semibold, H1 uses bold and Mono uses a monospaced face. If loading fails again, handle zero maps to the Raylib bitmap face. Set no_system_fonts to test the embedded path or bitmap_only for the last fallback.

The default request covers printable ASCII, Latin-1, Latin Extended-A, general punctuation, currency symbols and selected arrows and mathematical characters. The loader checks the Unicode character map before submitting glyphs to Raylib. It supports character map formats 4, 12 and 13. A missing standard glyph in a system font selects the embedded face for that role. The same `font_for_rune` lookup supplies measurement and rendering. The integration test checks all 481 supported code points for each role. Extra code points can be added during loading. UTF-8 decoding is independent of glyph availability. An emoji can be edited even if the selected font uses a fallback glyph for it.

### Independent font sizing

The context starts with a font multiplier of one. `set_font_scale` changes the multiplier for subsequent calls. Apply it before `begin_frame` for uniform metrics across the frame. The text size used for layout is `(explicit_size or role_size) * font_scale`. Letter spacing scales the same way. Wrapping, ellipsis, editor hit testing, caret placement and drawing share the same advances. A renderer receives the final command size, including interface zoom. It must apply the advance for that size directly.

`role_size` and `line_height` return the base design values. Use `font_size(c, role)` and `text_line_height(c, role)` for custom positioning. Text-bearing controls use their normal minimum height until a larger line plus padding needs more room. User-specified rectangles, pixel heights and positive data row heights remain fixed. On small screens an application can wrap labels, switch a row to a column or enclose the contents in a scroll area. Text scaling leaves viewport dimensions, scissor coordinates, images and pointer mapping independent of the multiplier.

For example, 150% font size turns the 14-pixel Body role into 21 logical pixels. `measure_text` measures a single line at 29.4 pixels high. `text_line_height` returns the role’s 30.45-pixel line box. The text editor uses the latter for cursor movement, selection rectangles and visible rows. Refer to the [font table](lisbongui/fonts/README.md#roles-and-sizes) for all roles.

### Signed distances and raster atlases

Raylib generates SDF glyphs at a base size of 48. Atlas packing uses six pixels of padding, then the texture receives bilinear filtering. Each texel records signed edge distance in its alpha channel. The fragment program estimates how fast the sampled value changes across a screen pixel.

```text
distance = sampled_alpha
smoothing = clamp(fwidth(distance) * 0.75, 0.02, 0.25)
coverage = smoothstep(0.5 - smoothing, 0.5 + smoothing, distance)
output_alpha = vertex_alpha * coverage
```

Raster mode requests `2 * nominal_size * font_scale * dpi_scale * interface_zoom` at load time, clamped to 16 through 128 pixels. The context keeps a copy of each raster face's source bytes. At frame start, if the requested resolution exceeds 1.5 times the current one, the renderer grows that atlas in steps up to the cap. A successful replacement keeps the same handle. Smaller sizes reuse the available resolution. This can add a one-time cost when enlarging text. The SDF and bitmap faces keep their original textures.

Glyph positions are rounded in raster mode. The default configuration uses oversampled small captions and monospaced text. The cap height of H calibrates font scale so a face with generous vertical metrics remains legible at the chosen role size. A cached glyph stores its atlas position, advance and bearing. The advance controls the next pen position. The bearing offsets the current quad. If neither atlas has the requested glyph, the renderer uses Raylib’s fallback lookup.

### Measurement and line breaking

The null backend uses an advance of `0.55 * size` and a line step of `1.4 * size`. The real backend uses scaled glyph advances. A frame-stamped direct-mapped cache stores 512 measurements keyed by text hash, font handle, size and spacing. Collisions overwrite individual entries. Wrap greedily tracks the most recent space, honors explicit newlines and falls back to rune boundaries for oversized words. Ellipsis reserves space for the ellipsis glyph before taking the longest fitting prefix.

## 8. Geometry, shaders and batching

A [draw command](reference_manual.md#draw_cmd) stores a kind, geometry, color, clip and ordering key. A box can also carry radii, a border, a shadow and a gradient. Visible text is copied into frame memory so a developer can reuse a formatting buffer immediately after the call. Lines store a start position and signed delta. Arcs and cubic curves emit line segments.

A nested clip is the intersection of its parent and the requested rectangle. For each axis take the larger beginning and the smaller end. The clipped length is the maximum of zero and end minus beginning. Commands outside the effective clip are culled. Popup rendering can replace the clip with a viewport-relative one, then restore the enclosing clip on close.

The stable order is base, floating, popup, modal, toast and tooltip. A monotonic stream costs no sorting pass. Out-of-order commands request a stable sort by layer and depth. The renderer remembers its active program and scissor and changes them only when necessary. The renderer packs up to twenty consecutive compatible shape commands into an array of 220 four-component uniform vectors. A program, texture, layer, depth or clip change ends the run. There is one parameter upload per run. Each vertex receives a U coordinate between twice its slot number and twice that number plus one. The fragment program subtracts twice the decoded slot to recover a local coordinate. A half-unit guard band keeps samples used for edge derivatives in the correct slot.

Lines use rotated capsule quads. A circle uses a square quad with its radius set to half the width. A ring uses an inner border over transparent fill. Solid strips with square corners use the rasterized silhouette directly. Fading the shared boundary of two adjacent strips would produce a visible seam in area charts. Textured glyphs sharing a program and atlas can remain in the Raylib batch. The diagnostic counters in Raylib_Data report packed primitives and shader batches separately from command count.

### Rounded-box distance

The quad can extend beyond the box to leave room for its shadow. The shader works in interpolated texture coordinates. This avoids dependence on the lower-left origin of OpenGL fragment coordinates.

```text
half_size = box_size / 2
p = (uv - 0.5) * (box_size + 2 * margin)
radius = corner selected by the signs of p.x and p.y
q = abs(p) - half_size + radius
distance = length(max(q, 0)) + min(max(q.x, q.y), 0) - radius
aa = max(fwidth(distance) / 2, 0.25 / dpi_scale)
fill_mask = 1 - smoothstep(-aa, aa, distance)
```

Negative distance is inside. The inner border blends toward its stroke color near distance equal to negative border width. The shadow evaluates distance again at `p - offset`. Its opacity is `1 - smoothstep(-blur, blur, shadow_distance)`, weighted by shadow alpha and the uncovered part of the foreground. This is a smooth analytic approximation. An ambient shadow is composited behind the contact shadow. Its default blur is 1.35 times the contact blur and its displacement is about one third of the contact displacement. An optional highlight tints the top two logical pixels. The Shimmer gradient uses a moving smooth band. Reduced motion selects a stationary fill for loading placeholders. Horizontal and vertical gradients interpolate by one coordinate, radial gradients by twice the distance from the normalized center.

The native path computes left and right intersections with the four corner arcs at each scanline. Texture coordinates preserve the original source rectangle while clipping image edges. Separate inner spans draw borders. The renderer samples the gradient along the spans, overlays the top highlight and accumulates eight translucent silhouettes per shadow layer. Simpler solid shapes use a faster path. The default image and box shader can clip a sampled texture with the same mask as a solid fill.

### Theme and contrast

The two [theme palettes](plan_odin_gui.md#49-design-system) provide the canvas, surface, ink, accent and status colors. Controls can use a semantic fill and resolve a separate foreground for legibility. For a translucent label, the contrast calculation first composites the foreground over the background. The color cache stores the requested ink, background and resolved ink together. An accent that works on white can still need a different ink over a selected row.

Use `push_style_color` and `push_radius` for temporary changes. They save complete themes on the same stack. Pop in reverse order. Theme mode changes rebuild the built-in palette. Applications with a custom palette should reapply their choices when switching modes. The [studio inspector](examples/demo/main.odin) demonstrates coordinated accent, hover, selection and focus colors.

### Images and canvas coordinates

The [interactive image controls](lisbongui/widget_image.odin) and [passive image](lisbongui/widget_display.odin) share one placement calculation. It returns a destination in logical pixels and a source in texture pixels. `Contain` scales by the smaller dimension ratio and centers the result. `Cover` divides the slot dimensions by the larger ratio to find a centered source crop. `Stretch` maps the full texture onto the slot.

For example, fitting a 400 × 200 texture into a 100 × 100 slot produces a 100 × 50 image and two inactive 25-pixel margins. Covering the slot instead displays the middle 200 source columns. The center in either mode maps to source pixel (200, 100). The view subtracts the displayed origin, multiplies by the source extent, divides by the displayed size and adds the crop origin. It uses double precision for this calculation so that an exact pixel boundary at native size stays on the correct pixel. It rounds down to a pixel and clamps to the visible crop. A stationary mouse allows keyboard movement to persist across redraws.

The [canvas](lisbongui/widget_canvas.odin) uses two coordinate systems. A custom canvas reports `board.mouse` in logical pixels relative to the board. `canvas_to_screen` adds the origin for the draw list and `canvas_to_local` reverses the translation. A point editor stores normalized coordinates in the application. A point at (0.25, 0.5) on a 400 × 200 canvas starts 100 pixels from the left and 100 from the top. On an 800 × 300 canvas the same point appears at (200, 150). Interface zoom is applied once at frame end.

A press chooses the nearest marker within reach or appends a new one. The context remembers the initial point, grab position, point index and previous selection. Capture keeps the same point active outside the clip. Escape restores the prior selection and cancels that edit. The caller can change the array between interactions. Avoid reordering it during a drag.

`begin_canvas` pushes a clip and an ID scope on every call. Always pair it with `end_canvas`. The [sketch example](examples/workbench/image_canvas.odin) records a start flag for each new stroke, then draws a line only between samples in the same stroke. This keeps drawings visible on an idle frame and prevents separate strokes from joining. The GPU uses ordinary line, circle, box and image commands. [API and examples](reference_manual.md#41-images-and-canvases)

### Interactive plots

The [plotting API](reference_manual.md#32-plots-and-charts) uses the same layout, clipping, focus and accessibility machinery as other controls. A plot reserves one rectangle, measures the labels and exposes its data region as a chart. The series keys are independent toggle controls. The cursor index lives in the chart state. Data and labels stay with the caller. A wheel or arrow action in the outer scroll area must preserve that identity.

Cartesian ticks use a double-precision range rounded to multiples of 1, 2, 2.5, 5 or 10 times a power of ten. Hiding a series recomputes the range. Stacked columns maintain separate positive and negative totals. A smoothed line uses cubic interpolation with zero slopes at extrema and harmonic means elsewhere. The area fill fades toward the zero baseline. XY plots measure proximity in screen coordinates. Bubble radius varies with the square root of the weight, so relative area represents the input.

Pie and donut slices each occupy one sector command. Its bounding square and inner radius scale with zoom. The shader measures distance to the two circles and the radial edges using the slice bisector and half-angle. The native fallback uses Raylib rings. Pointer angles are measured clockwise from the top of the plot. A temporary index array maps each displayed slice or bubble back to its original input after filtering invalid weights.

## 9. Animation and motion

For a fixed target, exponential decay replaces a fraction of the remaining error in each step.

```text
alpha = 1 - exp(-speed * dt)
next = current + (target - current) * alpha
```

Two steps leave the original error multiplied by `exp(-speed * dt1) * exp(-speed * dt2)`. Combining the exponents produces the result for a single step of length `dt1 + dt2`. This is why changing the frame rate preserves the response. The color version retains floating-point components to avoid rounding to a standstill near the target.

A moving thumb also needs velocity. A damped spring accelerates toward its target and opposes its velocity. Evaluating the restoring and damping forces at the next state gives a coupled pair of linear equations. Eliminating the next velocity gives the implicit update used in the code.

```text
omega = 2 * pi * frequency
f = 1 + 2 * dt * damping * omega
k = dt * omega * omega
inverse = 1 / (f + dt * k)
next_velocity = (velocity + k * (target - position)) * inverse
next_position = position + dt * next_velocity
```

Updating velocity first keeps a stationary panel exactly at its target even when the frame interval varies. Damping of one selects critical damping. The positive denominator keeps a delayed frame stable. The step is an implicit approximation, so its trajectory can differ slightly at different sample rates. Reduced motion snaps context-driven animations to their target and clears their velocity.

## 10. Editing text

A text buffer stores UTF-8 bytes in a dynamic array. Cursor and anchor are byte offsets. The selected interval starts at the lower endpoint and excludes the upper endpoint. Moving an endpoint onto a continuation byte backs it up to a rune start. Forward and backward movement decode complete runes. Word movement groups letters, digits and underscores.

The internal replacement operation takes an explicit byte range. It validates UTF-8, counts the runes outside the range, preserves aliased input, moves the tail and copies the new bytes. A deletion without a selection computes an adjacent rune or word range without moving the anchor first. Undo therefore restores the original caret. Accepting a completion uses the same approach, so typing after undo extends the old prefix.

Ordinary insertion takes as many complete runes as the length limit permits. Block indentation and completion require room for the entire change. Shift+Tab with no selection keeps the caret at the same place in the remaining text. When Enter replaces a selection, indentation comes from its start in either selection direction. Indenting a selection that ends at column zero leaves the next line alone and preserves the direction of the selection. Copy and Cut require a selection. Paste leaves the selection unchanged when the clipboard is empty or the filter rejects every rune.

Left and Right without Shift collapse a selection to its corresponding endpoint, even if the caret is already there. Undo saves a text snapshot and both endpoints. Consecutive typed insertions at the previous end coalesce. Explicit selection, movement or replacement separates edits. Undo transfers the current state to redo and restores the most recent prior snapshot. New edits clear the redo branch. Each history has a 128-snapshot limit. Editing a very large file can therefore cost memory proportional to its length and history depth.

Mouse positioning compares x with glyph midpoints. A double-click selects a word and a triple-click selects the buffer. Shift extends a selection. The single-line editor follows the caret horizontally. Multi-line editors translate line and column to byte offsets and keep the active line visible. Escape restores a single-line edit snapshot even if a newer length limit would reject the original value. A writable search field clears instead. The password widget masks glyphs and suppresses copying while hidden. The application still owns plaintext bytes.

### Completion and tokenization

The editor hashes the current UTF-8 bytes under a separate editor state ID. When a document changes, the Odin core tokenizer scans it with error logging disabled. This permits incomplete input while typing. The cache retains token kinds and byte extents. It holds no string into the mutable text buffer. Multiline comments, nested comments, quoted runes and raw strings retain their token context across visible lines. The renderer finds the first token overlapping a byte offset by binary search. Bracket matching visits token starts and ignores delimiters inside strings and comments.

A custom highlighter receives one line, a starting byte and the current theme. Return an exclusive byte end and color. The editor checks forward progress, bounds and UTF-8 alignment before using that result. The public odin_highlight function also works as a standalone single-token classifier. Within the editor the built-in path uses the document cache.

Completion first finds the identifier span around the caret and checks whether the cursor is inside a comment, number or quoted token. Candidate sources include a custom provider, extra unqualified snippets, document declarations, language keywords, types, built-ins and other identifiers. A dot restricts the search to a member context. The tokenizer resolves explicit import aliases for fmt, strings, math, Raylib and LisbonGUI. The editor embeds `api_words.txt` for LisbonGUI member lookup. Run `./scripts/check_reference.sh --update-index` after adding exports. A prefix narrows the list before the 128-result limit applies. The provider may add application-specific members. This is local lexical completion. It does not infer a complete type graph, launch a language server or read unrelated project files.

Each frame rebuilds the candidate list in the frame arena. The context retains the editor ID, selected index, visible range and popup bounds across redraws. Holding the shortcut modifier after Ctrl+Space keeps the popup open. Tab accepts the selection even on the first frame after releasing Ctrl. Primary+Tab or F6 moves focus away from the editor. The focused editor renews Tab ownership each frame. If the application switches pages and stops submitting that editor, frame finalization discards its popup. The old rectangle can no longer consume clicks on the new page.

Entries use a case-insensitive prefix comparison and duplicate labels are removed. A popup displays up to seven matches at once and keeps the selected item visible. It positions itself near the caret and flips upward at the viewport edge. The current editor keeps keyboard focus and announces the selected suggestion. Pointer selection maps through the previous popup rectangle. Accepting a suggestion replaces the whole identifier as one undoable edit, preserving the qualifier to the left of the dot. Input filters and maximum length also apply to insertion. Escape closes suggestions before it can cancel the editor.

```odin
if lg.button(c, "Complete") {
    lg.show_completions(c, "Source")
}
lg.code_editor(c, "Source", &source, {
    height = lg.px(300),
    completion = {
        min_prefix = 2,
        extra = {
            {label = "print_city", insert = "fmt.println(city)", detail = "Snippet"},
        },
    },
})
```

A provider is synchronous. Keep expensive project indexing outside the frame loop and return a slice backed by stable model storage or the frame arena. Its cursor parameter is a UTF-8 byte index. For a qualified expression, return the member name and insertion without the qualifier. For an explicit query call `odin_completions`. The [standalone editor](examples/widgets/08_text_area_and_code_editor/main.odin) shows focus management, undo and a custom snippet.

## 11. Scrolling and large data sets

### Viewport and scrollbar geometry

When content size is automatic, a scroll area uses the previous measurement to handle input before its children run. Once layout finishes, the current content extent determines which thumbs to draw. Only enabled axes can display a thumb. Input, focus and drawing ignore overflow smaller than 0.01 logical pixels to prevent rounding noise from making a scrollbar flash.

Once a panel detects vertical overflow, it reserves 12 logical pixels at the right for the scrollbar. The child layout, clipping and pointer targets use the remaining width. The gutter stays the same width while the thumb fades. Automatic content measurement establishes this on the next frame. Panels narrower than 24 logical pixels keep their width and use wheel or keyboard scrolling.

Wheel input, dragging, keyboard scrolling and moving the pointer along the scrollbar edge reveal the thumb. Holding a drag keeps it visible. After one second without activity the thumb fades for 0.3 seconds. A stationary pointer inside the panel lets the timer expire. Reduced motion skips the transition and hides the thumb when the timer runs out. A hidden thumb cannot start a drag.

Use the scroll area’s own remaining width. This keeps the label and the action aligned with the gutter as the available width changes.

```odin
if lg.begin_scroll_area(c, "Actions", {height = lg.px(160), gap = 8}) {
    defer lg.end_scroll_area(c)
    for i in 0 ..< 12 {
        lg.push_id_int(c, i)
        defer lg.pop_id(c)
        if lg.button(c, lg.frame_fmt(c, "Action %d", i+1), {full_width = true}) {
            lg.toast_push(c, "Action", lg.frame_fmt(c, "Selected %d", i+1))
        }
    }
}
```

[View the scrollbar in the studio](docs/scrolling.png) · [See the interaction tests](tests/test_scroll_and_virtual.odin)

### Momentum and virtualization

The scroll state stores offset and speed per axis. A wheel impulse adds velocity. With a decay rate of 12, `decay = exp(-12 * dt)`. The integrated displacement is `speed * (1 - decay) / 12`. Velocity becomes `speed * decay`. Bounds stop momentum in the logical scroll coordinates. A separate displacement and velocity describe the small visual rebound. The overshoot is limited by the viewport extent and a 42-pixel upper bound. An implicit spring returns it to zero. The visible range always uses the legal offset, so a rebound cannot index rows outside the data. A keyboard focus transition reveals a clipped control in its owning scroll area. F7 review uses the previous nodes’ scroll owner and bounds to reveal the next text item before laying out the viewport. An overflowing area without focusable children supplies its own keyboard target. Nested views remember the previous wheel target to avoid applying one wheel impulse to both the list and its outer panel. A thumb's proportional length is `viewport_size * viewport_size / content_size`, clamped to a minimum of 24 and a maximum of the track. Thumb travel maps linearly to content travel.

For a fixed row height, scroll offset and view height, compute the half-open visible range.

```text
top = clamp(offset, 0, max(0, count * row_height - view_height))
first = max(0, floor(top / row_height) - overscan)
last = min(count, ceil((top + view_height) / row_height) + overscan)
offset_y = first * row_height - top
```

Only indices from first through last minus one are visited. An offset of 15,000,010 with a row height of 20 and a 100-pixel viewport produces first 750,000, last 750,006 and offset minus 10 when overscan is zero. Calculating these bounds takes constant time. Drawing costs work proportional to visible rows and columns. Single precision eventually limits the smallest distinguishable movement at large offsets.

### Row identity and selection

The table handles header activation before it computes the row order, so the sort indicator, accessible value and visible rows agree in the activation frame. Table headers remain outside the body scissor. Horizontal offset shifts both headers and cells. Sorting builds an index permutation, preserving source row identity. A custom comparison callback avoids formatting keys for the whole data set. Without a comparator the table uses the text callback for lexical ordering. Change `revision` after external changes to sort keys. A new sort has a separate full-data cost. The next frame reuses the permutation.

A row index describes a position in the current model. A stable `row_key` describes the object. If a filter puts a different object at position 3, the row and its custom cell controls now receive that object’s key. A queued action can follow an existing key or expire if the key disappears. The host still owns the selected index. Remap it after replacing or filtering the underlying data. The [file browser](lisbongui/widget_advanced.odin) does this using the source entry and full path.

A sorted table caches both display order and the inverse mapping from model index to visible position. Keyboard movement starts at the current application selection and converts back to model indices on commit. A tree caches a depth-first sequence of visible model indices, depths and inverse positions. Each visible row borrows a reusable interaction slot. Scrolling reassigns slots to new IDs and clears the previous animation without inserting a persistent state entry for every row. A rebuild computes child and sibling links from parent indices, then skips collapsed descendants. Expansion, reparenting, count or revision changes invalidate the cache. Use minus one for root parents.

The browser uses the same table engine over filtered file indices. It preserves a selected source entry across filter changes and clears it when the entry disappears. File rows use the full path as the source for `row_key`. A queued activation for a hidden file cannot apply to the entry now occupying its old row. Directory entries and returned paths belong to the browser. Navigating replaces its listing. Selecting a save path leaves disk writes to the application.

## 12. Windows and docking

Floating geometry lives under a derived state key. A title drag adds pointer delta to its origin. Resize hit testing examines four edges and their combinations. Resizing the left or top edge holds the opposite edge fixed as the minimum dimension is applied. Clamping keeps the window inside the viewport. A rising depth counter promotes a clicked window. A collapsed window retains its full rectangle for restoration.

Dockspace slot zero is a sentinel. A leaf owns tab IDs and an active tab. An internal node owns two children, a divider direction and a ratio. Dropping at the center appends a tab. An edge drop allocates a parent split and a new leaf, reconnects the old parent and assigns the children in spatial order. Left and right divide width. Top and bottom divide height.

The layout pass recursively splits the current rectangle. The splitter reserves its handle before applying the ratio and clamps against both minimum pane sizes. Removing the last tab frees the empty leaf and its parent. The surviving sibling reconnects directly to the grandparent or becomes the root. Removing the last root leaf leaves an empty dockspace. Reusing a cleared slot avoids allocation during interactive docking.

A drag preview follows the leaf under the cursor. The outer 24 percent on either side selects left or right, then the vertical edges select top or bottom. The center merges tabs. Pulling a tab farther than 12 pixels transfers capture to the floating title. The application must continue declaring each window while it is available, even when another dock tab is active.

## 13. Platform and backend contracts

Layout, input and clipping use logical pixels. The Raylib adapter reads window dimensions and the logical pointer position. DPI affects atlas resolution and the program's anti-aliasing floor. Scissor bounds round outward in logical coordinates and Raylib applies its platform conversion. Supplying a scale override is useful for calibration and offscreen testing.

The [example sizing helper](examples/workbench/display.odin) converts the monitor size into window units using the framebuffer ratio. It divides the shorter desktop dimension by 1080, rounds to the nearest quarter step and limits zoom to 1 through 3. The `LISBONGUI_SCALE` environment variable can override that result. The separate `LISBONGUI_FONT_SCALE` preference defaults to 1. The [workbench](examples/workbench/workbench.odin) reads both once. Invalid example preferences fall back to their defaults. The library itself takes explicit options. The examples enlarge the starting window within the monitor bounds and pass the initial zoom through `Init_Opts.ui_scale`. Subsequent zoom changes belong to the user. Other LisbonGUI applications still start at 100% unless they supply a scale.

The primary modifier is Control on Linux and Windows and Command on macOS. Word movement uses Control on Linux and Windows and Option on macOS. The cursor enumeration maps to Raylib pointer, text, move, disabled and resize shapes. The platform callback copies clipboard contents into the frame allocator. The null backend keeps an owned copy between frames.

A custom renderer receives a slice of final commands. Read it synchronously or deep-copy any data that must outlive the frame. An optional advance callback maps a font handle and rune to a width in logical pixels. A custom platform poll returns a snapshot and delta and may update the viewport. Leave polling absent to inject snapshots directly. The opaque backend pointer can refer to an application-owned renderer or input adapter.

### Renderer checklist

1. Consume `Draw_Cmd` values in their supplied order. Respect each clip, including a popup that replaced an enclosing clip.
2. Use the final geometry, font size and spacing directly. A custom `advance` callback receives the effective size used during layout. Applying the font multiplier again shifts the caret away from the glyphs.
3. Handle boxes, lines, circles, text, images and sectors. Line extents are signed deltas. A sector uses the outer square, the inner radius in `size`, and clockwise start and sweep in `angles`. Zoom leaves the angles unchanged.
4. If rendering asynchronously, retain resources and copy borrowed text before the frame resets. Close the renderer while the window and graphics context are still available.

See [the recording API](reference_manual.md#3-headless-recording), [the callback tables](reference_manual.md#4-custom-backends) and [the pixel checks](tests/render/main_linux.odin).

### Exact numbers and keyboard actions

Sliders, scrubbers and steppers share a generic value path. Integer arithmetic and exact text entry use double-precision intermediates before rounding and converting to the bounded i32 value. In a range control, a drag starting on overlapping thumbs picks the endpoint that can move in the drag direction. Repeated presses on a step button remain increments or decrements. A double-click in the editable center starts exact entry. Keyboard and assistive actions follow the same bounds. The semantic snapshot preserves double precision, including values above 16,777,216.

### Accessible state and event delivery

The semantic snapshot is built alongside interaction. A control publishes its ID, bounds, role, name and action set. After it commits an edit, its value, caret and selection flags are updated. Static headings and meaningful images enter reading order without becoming Tab stops. Protected text is filtered at publication time. A modal excludes outside nodes from the active native tree. The context records the previous focus and restores it when the surface closes.

The reader and inspector share the snapshot. A host backend may read it after frame finalization. A requested action is checked against the current node's advertised actions, copied into context storage and delivered to the matching ID during the following frame. The receiving control checks its enabled state and input scope. The one-request queue prevents two assistive clients from overwriting one another's pending operation.

Native adapters are isolated in files ending in linux, windows or darwin. The Linux adapter loads the desktop D-Bus library dynamically, publishes a window and accessible children and pumps a bounded number of requests per frame. The Windows adapter presents direct IAccessible methods on the client window. The macOS adapter maintains AppKit elements and retires handles for removed controls. See [desktop adapters](ACCESSIBILITY.md#desktop-adapters) for the actual verification boundary.

### Zoom and motion

Zoom is independent of DPI. The logical viewport narrows until reaching its minimum usable dimensions. Beyond that point the magnified view pans. The input mapping is logical_pointer = window_pointer / zoom + pan. Output uses window_position = (logical_position - pan) * zoom. Font size, line width, radii, shadow blur and scissor geometry use matching units. Applications reading accessible bounds can apply the same transform before screen-space integration.

Native monitor scaling is handled separately during polling and raster atlas creation. On the high-contrast palette the primary text and the surface use opposing black and white endpoints. Buttons check the resulting color against the fill, including custom tints. Semantic labels and selected rows resolve their text colors against the relevant background. Palette tokens used for strokes or fills may need adjustment when used directly as text. A small context cache retains resolved foreground and background pairs. Keyboard alternatives and shape markers supplement visual color changes. See [accessible application design](ACCESSIBILITY.md#building-an-accessible-application).

## 14. Building a new control

This meter stores its durable value in the caller. It uses a second ID for the transition so the interaction record can evolve independently.

```odin
meter :: proc(c: ^lg.Context, name: string, value: ^f32) -> bool {
    r := lg.allocate_rect(c, lg.grow(), lg.px(36))
    id := lg.get_id(c, name)
    b := lg.widget_behavior(c, id, r, name = name, role = .Button)
    previous := value^
    if b.clicked && .Left not_in c.input.released {value^ = 1 - value^}
    if b.held || b.pressed {
        value^ = clamp((c.input.mouse.x - r.x) / max(1, r.w), 0, 1)
    }
    if b.focused {
        value^ = clamp(value^ + f32(lg.arrow_step(c)) * 0.01, 0, 1)
    }
    state := lg.get_state(c, lg.hash_id("transition", id))
    state.value = lg.smooth_to(c, state.value, value^)
    lg.draw_rect(c, r, c.theme.bg_surface_alt, 7)
    fill := r
    fill.w *= state.value
    lg.draw_rect(c, fill, c.theme.accent, 7)
    lg.describe_item(c, b, lg.frame_fmt(c, "%.0f percent", value^ * 100), "Arrows adjust the meter")
    return value^ != previous
}
```

Keep these invariants during extension.

1. Reserve space once, even when the control is clipped. Siblings depend on the cursor advance.
2. Give every independent interaction a stable identity. Avoid saving slices into frame memory in persistent state.
3. Route pointer checks through behavior or hit testing so a covering modal wins.
4. Make keyboard edits work without a mouse. Treat disabled state consistently for every input path.
5. Use semantic theme tokens. Exercise both themes and reduced motion.
6. Record synthetic press, hold and release frames. Check the returned value and emitted geometries. Measure allocations again after the control has warmed up.

The focused [custom widget example](examples/modules/09_custom_widget_and_draw_list/main.odin) adds a gradient, independent corner radii, a clipped curve and keyboard activation.
