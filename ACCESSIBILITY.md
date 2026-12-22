# Using LisbonGUI with a keyboard or assistive technology

[Run the demo](README.md#run-the-studio) · [API reference](reference_manual.md) · [Verification record](VERIFICATION.md)

## Set up the interface

Press **F1** in any example to open Accessibility. If your keyboard uses the function row for media controls, hold Fn or use the on-screen Access button. Settings belong to the current context. An application can save the preferences it wants to keep between sessions.

| Goal | Setting | Example |
| --- | --- | --- |
| Increase text while keeping images at their original scale | **Font size**, 75%–300% | At 150%, body text grows from 14 to 21 logical pixels. |
| Magnify controls, icons, images and text together | **Interface zoom**, 100%–300% | At 200%, a 34-pixel button occupies 68 window pixels. |
| Enlarge hit targets while keeping the text size | **Larger targets** | Eligible naturally sized controls grow toward 44 logical pixels. |
| Read or operate a control without pointing | **F7** or **F8** | Review items in order or select a specific action from the state inspector. |

On an unscaled 4K monitor the examples start with 200% interface zoom. For larger text alone, launch `make run LISBONGUI_SCALE=1 LISBONGUI_FONT_SCALE=2`. Font size and interface zoom multiply. [Compare the two controls](README.md#choose-the-scale-for-your-application). Set `Init_Opts.font_scale` and `Init_Opts.ui_scale` for application defaults. Read `c.font_scale` and `c.access.zoom` to save a user’s choices.

![Accessibility settings with independent Font size and Interface zoom controls](docs/accessibility.png)

## Keyboard map

**Primary** means Ctrl on Linux and Windows and Command on macOS. Alt corresponds to Option on macOS. The equals key is often shared with plus. Keypad Add and Subtract also work. If the desktop or a screen reader reserves a shortcut, use F1 to reach the settings panel.

| Input | Effect |
| --- | --- |
| Tab or Shift+Tab | Move to the next or previous enabled target in the current surface |
| F6 or Shift+F6 | Traverse focus even when a code editor owns Tab |
| Enter or Space | Activate a focused button or toggle |
| Escape | Dismiss completion, a popup, dialog or drag, or leave reading mode |
| F1 | Open or close settings |
| F2 | Toggle the high-contrast palette |
| F3 | Toggle reduced motion |
| F4 | Toggle local spoken feedback |
| F7 | Enter or leave reading mode |
| F8 | Inspect controls and invoke available actions |
| Primary plus the equals or minus key | Zoom in or out in 12.5 percentage point steps |
| Primary plus zero | Reset zoom to 100 percent |
| Primary+Alt with equals or minus | Change font size by 12.5 percentage points between 75% and 300% |
| Primary+Alt+0 | Reset only the font size to 100% |
| Ctrl+Alt+arrows | Pan a magnified view |
| Alt and middle drag | Pan a magnified view with the pointer |
| Shift+F10 | Open a declared context menu |
| Primary+K | Open a command palette in applications that declare one |

### Scrolling and focus

For text-only panels, Tab to the panel, then use Up, Down, Page Up, Page Down, Home or End. When a panel contains controls, Tab through them. The panel follows keyboard focus. In a two-axis panel, Shift+wheel scrolls horizontally. With interface zoom active, Ctrl+Alt+arrows or Alt+middle drag pans the magnified view.

Scrollbars appear when you scroll or move the pointer along the scrollbar edge. They disappear after about 1.3 seconds of inactivity, even when the pointer stays over a control. Dragging keeps the scrollbar visible. Reduced motion turns off the fade. A hidden thumb cannot intercept a click. Overflowing vertical panels at least 24 logical pixels wide leave a 12-pixel strip for the thumb. [View the gutter beside the controls](docs/scrolling.png).

### Reading mode and spoken feedback

Use **F7** to review text and controls in their declaration order. Navigate with the arrows. A scroll area follows the reading target, including plain text without interactive children. Enter transfers focus to an eligible item without activating it. Escape returns to ordinary editing. Within stacked dialogs and popups, Escape closes the innermost surface first and focus returns to its opener. The visual description of the current element is available even when speech is off. To hear descriptions through the built-in narrator, turn on **F4** first. A screen reader connected to an operating system adapter is independent of this narrator.

The built-in narrator uses an installed eSpeak NG or eSpeak on Linux, say on macOS, and Windows PowerShell with the local SAPI voice on Windows. The helper receives text through standard input. Speech is off by default. Rapid changes interrupt the previous utterance. A missing helper or launch failure produces a notification. No voice service is contacted over the network.

Password fields publish a protected flag. Their text and caret positions are withheld from the semantic snapshot, the inspector and spoken feedback, including while the reveal button is active. The application's own text buffer remains readable by the application. Avoid placing private text in a label, tooltip, status notification or announcement.

### Low vision, motion and motor access

- **High contrast** uses black and white surfaces, stronger dividers and distinct focus colors. Use the same switch to restore the saved theme. The default dark theme uses dark foreground ink on blue actions. Charts use point shapes as well as color, and a hidden series has a strike through its legend.
- **Zoom** ranges from 100 to 300 percent. The layout first reflows into a narrower logical viewport. Once it reaches its minimum usable size, panning makes the remaining area reachable. Focus changes reposition the magnified view. Pointer input is mapped through the inverse transform.
- **Larger targets** expands controls with natural sizing toward 44 logical pixels. Explicit rectangles and fixed layout tracks remain under the control of the host application. Leave enough space for the larger controls.
- **Always show focus** preserves a focus outline after pointer interaction. **Steady text cursor** stops caret blinking independently of the motion preference.
- **Reduce motion** snaps transitions, suppresses the loading sweep, removes scroll momentum and elastic rebound, and keeps the text cursor steady.
- **Automatically cycle focus** advances through enabled controls on a timer. The interval can be set from 0.5 to 6 seconds in settings. A switch configured to send Enter or Space can activate the current control. Disable scanning before doing uninterrupted text entry.

![High-contrast code editor](docs/high-contrast.png)

### State inspector

**F8** opens a live inspector of the accessible controls. The separate **View → Inspector** panel in the studio changes appearance and shows performance measurements. Select Previous or Next or press Up and Down. Each entry shows its name, role, state, position, dimensions, and value or help. Use Focus, Activate, Decrease or Increase when supported. The action is queued for the next application frame and the inspector closes. When an underlying modal owns the interface, the inspector restricts candidates to that surface.

![State inspector showing the Font size slider and its available actions](docs/inspector.png)

## Widget-specific operation

### Edit code without a pointer

1. Open **Text & code** and Tab to the source editor. On an empty code line, type `fmt.pr` or press Ctrl+Space. The primary modifier plus Space works too.
2. Use Up and Down to select a result or Page Up and Page Down to move by a page of results. Tab or Enter inserts it. Undo restores the previous text and caret. Escape dismisses the suggestions while keeping the editor focused.
3. When the popup is closed, Tab indents and Shift+Tab outdents. Use **F6** or **Primary+Tab** to leave the editor. Add Shift to traverse backward.
4. Copy and Cut require a selection. Pasting an empty string or a fully rejected value leaves the selection intact. Block indentation leaves the source unchanged when the entire edit cannot fit the length limit.

### Work with images and points

Open the [Image & canvas example](examples/widgets/25_image_and_canvas/main.odin) or choose the same page in the studio. The two thumbnail buttons select the reference landscape. The large image reports the current source pixel. The editable path reports the selected point, number of points and local coordinates.

| Focus target | Keyboard path |
| --- | --- |
| Image button | Enter or Space activates the thumbnail. Use Tab to move to the next picture. |
| Image view | Move the pixel marker with the arrows. Hold Shift to step ten source pixels. Enter or Space adds that position to the example path. |
| Points | Page Up and Page Down select the previous and next point. Home and End select the endpoints. Arrows move by one logical pixel or ten with Shift. Insert, Enter or Space adds a point. Delete removes the selected point. Escape cancels an active drag. |
| Sketch | Move the pen with arrows. Press Space to start a stroke and hold it while moving. Release Space before starting a separate stroke. Enter places a dot. |
| Toolbar | Use arrows on the mode selector, Enter to open the pointer list, and Tab to reach Grid, Clear and Restore sample path. |

A selected marker has a double ring. Larger targets increases the hit radius from 11 to 22 logical pixels. The pointer selector changes the cursor over empty space. A hand marks nearby points, a move cursor indicates dragging, and an unavailable cursor indicates a configured point limit. The limit applies only to additions.

For assistive tools, `image_button` exposes a button, `image_view` an image with an activation action, and `canvas` a drawing area. In the point editor, increment and decrement change the selection. Activate appends a point while capacity allows. In a [custom drawing area](reference_manual.md#begin_canvas), supply an equivalent keyboard action and call `describe_item` with `board.interaction` after changing your model. [See the sketch](docs/sketch.png).

### Controls and navigation

| Widget | Keyboard path |
| --- | --- |
| Checkbox, switch, radio, segmented control and chips | Activate with Enter or Space. Use arrows to change the current radio or segment. |
| Sliders | Use arrows to adjust. Home and End reach the limits. Space switches the active range thumb. |
| Numeric fields | Enter starts exact entry and Enter commits it. Escape cancels. Shift makes a finer adjustment. |
| Text inputs | Shift extends a selection. Use the primary modifier with A, C, X, V, Z and Shift+Z. Use Ctrl+Left or Right for word movement, or Option on macOS. |
| Password and search | Tab to the reveal or clear button and use Enter or Space. Focus returns to the field. A read-only search field has no clear button. Escape clears writable search text. |
| Multiline text | Page Up and Page Down move by a viewport. Primary+Home and Primary+End reach document boundaries. |
| Code editor | Ctrl+Space opens completions. Arrows select, Tab or Enter accepts, and Escape dismisses. Tab otherwise indents, Shift+Tab outdents, and F6 leaves. |
| Dropdown and multi-select | Enter opens. Type to filter when enabled. A changed filter reveals the first match. Up and Down select, Enter confirms, and Escape closes. A dialog above a picker owns its keys. |
| Color picker | Use arrows in the two-dimensional field, hue and opacity tracks. Use the hex editor or per-channel numeric controls for precise values. |
| Calendar | Enter opens the calendar. Arrows change the date by day or week. Home and End reach month boundaries. Page Up and Page Down move by month. Hold Shift to change years. Enter closes the popup. Each change updates the date immediately. |
| Scroll area with plain text | Tab to the area. Arrows move by 32 logical pixels. The Page keys move by a viewport. Home and End reach the limits. |
| Notifications | Tab to Dismiss to pause the timer. Enter, Space or Delete closes that notification. Hover also pauses the timer. |
| Command palette | Primary+K opens the palette. Type and use the arrows to choose a result. Enter in the search field runs that command. Tab to Dismiss and press Enter to close without running a command. |
| Shortcut recorder | Activate, then press the desired combination. The recorder takes priority over LisbonGUI shortcuts, including Ctrl+Tab. Unmodified Escape cancels and unmodified Backspace clears. The reader receives one combined shortcut such as Ctrl+Shift+P. |
| Tabs and sidebar | Arrows move selection and focus. Home and End jump to boundaries. Shift+arrows reorder enabled tabs. Enter or Space selects the focused tab even when the pointer rests above its close icon. Delete requests closure on a closable tab. |
| Pagination | Home and End reach the first and last pages. Arrows continue moving the selection when the page numbers shift. |
| Time picker | Use the spin buttons or type each component. In 12-hour mode, Enter or Space on the period button toggles AM and PM and keeps focus there. |
| Splitter | Focus the handle and use arrows to resize. |
| Window | Focus the title and use arrows to move, Shift+arrows to resize, and Enter to collapse or expand. The close button is a separate target. |
| Dockspace | On a floating title press Alt+1, 2, 3, 4 or 5 for left, right, top, bottom or center. On a dock tab Alt+U detaches and Delete closes a closable tab. |
| Drag and drop | Focus a source and press Primary+Shift+D. Tab to a matching destination and press Enter. Escape cancels. |
| List and table | Up and Down follow the displayed sort order. Shift extends a selection across visible rows. Page keys jump one viewport. Home and End reach the first and last rows. Left and Right scroll horizontally. Use Enter on a sortable column header to sort. Left and Right resize the focused column. Headers with the same visible title remain separate keyboard targets. |
| Tree | Use Up and Down to move in visible order, Left to collapse and Right to expand. Home, End and Page keys jump. Space marks an item. Move to the desired parent and press Space again. Escape cancels. |
| Charts | Focus a series legend and press Space to toggle it. Use arrows to inspect data, or Home and End to jump to the first and last samples. Heatmaps use four directions. Up and Down follow the rows of horizontal bars. Pie, donut and bubble plots skip nonpositive weights. The chart value announces the inspected data. |
| Curve editor | Use Page keys to select a point, Space to cycle between it and its handles, arrows to move, Insert to add and Delete to remove. |
| Node graph | Page keys select nodes. Shift extends selection. Space toggles a node. Arrows move selected nodes, Alt+arrows pan and plus or minus zoom. Brackets cycle pins. Press Enter at an output, select an input on another node and press Enter again. Delete disconnects a pin. Home resets the view. |
| File browser | Tab visits folder shortcuts, filters and file actions. Use arrows in the listing and Enter to enter a folder or accept a file. If filtering hides the selected file, choose another entry before opening it. Save mode returns a path to the host application. |

## Building an accessible application

1. Give controls stable IDs and meaningful visible labels. Hidden suffixes help disambiguate repeated actions. Use `accessible_name` immediately before an icon, unlabeled editor or custom widget when the visual text alone is insufficient.
2. Describe meaningful images using `Opts.alt`. On an image button, name the action the user will invoke. Repeat essential color or status information in text. Use headings for sections. Check both themes and the largest supported zoom.
3. Use `widget_behavior` for pointer capture, focus and activation. Give the control a role, and update its value and description with `describe_item` after applying the action. Provide a keyboard path for any drag gesture.
4. Use `push_disabled` and `pop_disabled` around temporarily unavailable controls. Disabled state is inherited. Use `announce` for a concise status change. One live message is retained per frame.
5. Present a modal with a clear title and route secondary and primary actions through its footer. Keep controls in their natural reading order. Restore focus to a sensible surviving target if removing the opener.
6. If the application handles the function keys itself, set `c.access.disable_shortcuts = true` and provide on-screen access to the settings and inspector.

```odin
lg.accessible_name(c, "Save current document", "Save changes to the chosen path")
if lg.icon_button(c, "Save", .Save) {
    save_document()
    lg.announce(c, "Document saved")
}

lg.image(c, preview, {alt = "Preview of the selected project"})
```

### Engine and test integration

A completed frame exposes an ordered slice through `access_nodes`. A node includes ID, scope, role, name, value, description, flags, supported actions, bounds, clip and optional range and caret information. A parent field carries a scope or control ID. Some scopes do not create a separate visible element. Native bridges expose a window with accessible children. Modal barriers mark other elements inert.

Read the slice synchronously after `end_frame` or in the custom publish callback. Any operation that grows the array can move it. Copy fields that need to survive the next frame. Queue an action by stable ID on the UI thread. The queue accepts one request at a time. A true result means queued. Recheck the next snapshot for the resulting state. The receiving control must be declared again and remain enabled.

```odin
if item := lg.access_node(c, field_id); item != nil {
    if .Set_Value in item.actions {
        lg.access_request(c, field_id, .Set_Value, 0.75)
    }
}
```

For whole-number controls use `lg.access_set_value(c, field_id, 16_777_217)`. The numeric value, range and step in the semantic snapshot use double precision. Rectangle coordinates use single-precision logical pixels. For a changing list, table or tree, supply a stable `Data_Opts.row_key` for each model entry. This keeps a queued action from activating a different row that moved into the same position. Custom table cell controls use the same row identity. Give each cell control a stable ID within its cell.

Applications can install `Access_Backend` callbacks for publishing the snapshot, delivering speech or braille announcements and closing host resources. These callbacks can run alongside the default native adapter. Use `Init_Opts.disable_native_access` to reserve platform integration for the host. A null context supports the same semantic calls and action dispatch.

### Check your integration

Run `make test TEST_FLAGS=-define:ODIN_TEST_NAMES=tests.accessible_action_delivery` for an example of next-frame action delivery. The [interaction tests](tests/test_interaction_regressions.odin) also check duplicate choices, table row identity, disabled controls and current selection flags. Use the [desktop acceptance checklist](VERIFICATION.md#live-desktop-acceptance-checklist) with a real screen reader before relying on native announcements.

## Desktop adapters

| Platform | Integration and verification boundary |
| --- | --- |
| Linux | The optional [AT-SPI adapter](lisbongui/atspi_linux.odin) loads the desktop D-Bus library dynamically. It registers a window and accessible objects, handles properties, roles, actions, text and values, and emits state, focus and child changes. The test suite checks real D-Bus message construction and dispatch in memory. Live registration and Orca still need a desktop session. The implementation follows GNOME's [Accessible](https://gnome.pages.gitlab.gnome.org/at-spi2-core/devel-docs/doc-org.a11y.atspi.Accessible.html), [Socket](https://gnome.pages.gitlab.gnome.org/at-spi2-core/devel-docs/doc-org.a11y.atspi.Socket.html) and [Action](https://gnome.pages.gitlab.gnome.org/at-spi2-core/devel-docs/doc-org.a11y.atspi.Action.html) interfaces. |
| Windows | The [MSAA adapter](lisbongui/access_windows.odin) handles the window's client accessibility object and exposes simple children, focus, values and actions through [IAccessible](https://learn.microsoft.com/en-us/windows/win32/api/oleacc/nn-oleacc-iaccessible). This path uses the direct COM interface. Late-bound Automation and a separate UI Automation provider are outside its scope. Object generation passed. Live NVDA and Narrator checks remain outstanding. |
| macOS | The [AppKit adapter](lisbongui/access_darwin.odin) publishes [NSAccessibilityElement](https://developer.apple.com/documentation/appkit/nsaccessibilityelement) children on the content view, with labels, values, actions and notifications. Object generation passed for Intel and Apple silicon. VoiceOver validation remains outstanding. |

No platform adapter can infer the meaning of arbitrary custom artwork. The current text editor supports UTF-8 rune boundaries. Complex shaping, IME composition and extended grapheme-cluster navigation remain limitations. The [verification record](VERIFICATION.md) describes the checks performed and the remaining manual evaluation.
