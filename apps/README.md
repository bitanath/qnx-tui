# qnx-tui components

A termcn-style component set for the QNX terminal, rendered by the Zig `interface` registry and authored **in plain HTML**:

```html
<Badge variant="success">Active</Badge>
<Alert variant="warning" title="Heads up">disk is almost full</Alert>
<progress-bar value="72" label="syncing"/>
```

Tags are case-insensitive (`<Badge>` and `<badge>` are the same) and every component is a pure state renderer: the app supplies the value, the component draws the frame. Each screenshot links to its source in [`examples/`](examples/); [`examples/kitchen-sink.html`](examples/kitchen-sink.html) puts them all on one screen.

## Gallery

### Typography

| Component | Screenshot |
|---|---|
| [Badge](examples/badge.html) | ![Badge](examples/screenshots/badge.png) |
| [Tag](examples/tag.html) | ![Tag](examples/screenshots/tag.png) |
| [Link](examples/link.html) | ![Link](examples/screenshots/link.png) |
| [Big Text](examples/big-text.html) | ![Big Text](examples/screenshots/big-text.png) |

### Charts

| Component | Screenshot |
|---|---|
| [Bar Chart](examples/bar-chart.html) | ![Bar Chart](examples/screenshots/bar-chart.png) |
| [Line Chart](examples/line-chart.html) | ![Line Chart](examples/screenshots/line-chart.png) |
| [Pie Chart](examples/pie-chart.html) | ![Pie Chart](examples/screenshots/pie-chart.png) |
| [Gauge](examples/gauge.html) | ![Gauge](examples/screenshots/gauge.png) |
| [Heat Map](examples/heatmap.html) | ![Heat Map](examples/screenshots/heatmap.png) |
| [Sparkline](examples/sparkline.html) | ![Sparkline](examples/screenshots/sparkline.png) |
| [Grouped Bars](examples/grouped-bars.html) | ![Grouped Bars](examples/screenshots/grouped-bars.png) |
| [Dither Area](examples/dither-area-chart.html) | ![Dither Area](examples/screenshots/dither-area-chart.png) |
| [Dither Bar](examples/dither-bar-chart.html) | ![Dither Bar](examples/screenshots/dither-bar-chart.png) |
| [Dither Line](examples/dither-line-chart.html) | ![Dither Line](examples/screenshots/dither-line-chart.png) |
| [Dither Pie](examples/dither-pie-chart.html) | ![Dither Pie](examples/screenshots/dither-pie-chart.png) |
| [Dither Radar](examples/dither-radar-chart.html) | ![Dither Radar](examples/screenshots/dither-radar-chart.png) |
| [Dither Sparkline](examples/dither-sparkline.html) | ![Dither Sparkline](examples/screenshots/dither-sparkline.png) |

### Input

| Component | Screenshot |
|---|---|
| [Text Input](examples/text-input.html) | ![Text Input](examples/screenshots/text-input.png) |
| [Text Area](examples/text-area.html) | ![Text Area](examples/screenshots/text-area.png) |

### Selection

| Component | Screenshot |
|---|---|
| [Checkbox](examples/checkbox.html) | ![Checkbox](examples/screenshots/checkbox.png) |
| [Checkbox Group](examples/checkbox-group.html) | ![Checkbox Group](examples/screenshots/checkbox-group.png) |
| [Radio Group](examples/radio-group.html) | ![Radio Group](examples/screenshots/radio-group.png) |

### Data

| Component | Screenshot |
|---|---|
| [Card](examples/card.html) | ![Card](examples/screenshots/card.png) |
| [Key Value](examples/key-value.html) | ![Key Value](examples/screenshots/key-value.png) |
| [Table](examples/table.html) | ![Table](examples/screenshots/table.png) |
| [Diff View](examples/diff-view.html) | ![Diff View](examples/screenshots/diff-view.png) |
| [Directory Tree](examples/directory-tree.html) | ![Directory Tree](examples/screenshots/directory-tree.png) |

### Feedback

| Component | Screenshot |
|---|---|
| [Alert](examples/alert.html) | ![Alert](examples/screenshots/alert.png) |
| [Banner](examples/banner.html) | ![Banner](examples/screenshots/banner.png) |
| [Toast](examples/toast.html) | ![Toast](examples/screenshots/toast.png) |
| [Progress Bar](examples/progress-bar.html) | ![Progress Bar](examples/screenshots/progress-bar.png) |
| [Progress Circle](examples/progress-circle.html) | ![Progress Circle](examples/screenshots/progress-circle.png) |
| [Spinner](examples/spinner.html) | ![Spinner](examples/screenshots/spinner.png) |

### Navigation

| Component | Screenshot |
|---|---|
| [Command Palette](examples/command-palette.html) | ![Command Palette](examples/screenshots/command-palette.png) |

### Overlays

| Component | Screenshot |
|---|---|
| [Modal](examples/modal.html) | ![Modal](examples/screenshots/modal.png) |
| [Dialog](examples/dialog.html) | ![Dialog](examples/screenshots/dialog.png) |
| [Drawer](examples/drawer.html) | ![Drawer](examples/screenshots/drawer.png) |
| [Popover](examples/popover.html) | ![Popover](examples/screenshots/popover.png) |
| [Tooltip](examples/tooltip.html) | ![Tooltip](examples/screenshots/tooltip.png) |

### AI

| Component | Screenshot |
|---|---|
| [Chat Message](examples/chat-message.html) | ![Chat Message](examples/screenshots/chat-message.png) |
| [Chat Thread](examples/chat-thread.html) | ![Chat Thread](examples/screenshots/chat-thread.png) |
| [Thinking Block](examples/thinking-block.html) | ![Thinking Block](examples/screenshots/thinking-block.png) |
| [Tool Approval](examples/tool-approval.html) | ![Tool Approval](examples/screenshots/tool-approval.png) |
| [Tool Call](examples/tool-call.html) | ![Tool Call](examples/screenshots/tool-call.png) |
| [File Change](examples/file-change.html) | ![File Change](examples/screenshots/file-change.png) |
| [Model Selector](examples/model-selector.html) | ![Model Selector](examples/screenshots/model-selector.png) |
| [Streaming Text](examples/streaming-text.html) | ![Streaming Text](examples/screenshots/streaming-text.png) |
| [Token Usage](examples/token-usage.html) | ![Token Usage](examples/screenshots/token-usage.png) |

### Layout

| Component | Screenshot |
|---|---|
| [Box](examples/box.html) | ![Box](examples/screenshots/box.png) |
| [Center](examples/center.html) | ![Center](examples/screenshots/center.png) |
| [Columns](examples/columns.html) | ![Columns](examples/screenshots/columns.png) |
| [Stack](examples/stack.html) | ![Stack](examples/screenshots/stack.png) |
| [Grid](examples/grid.html) | ![Grid](examples/screenshots/grid.png) |
| [Aspect Ratio](examples/aspect-ratio.html) | ![Aspect Ratio](examples/screenshots/aspect-ratio.png) |
| [Scroll View](examples/scroll-view.html) | ![Scroll View](examples/screenshots/scroll-view.png) |
| [Divider](examples/divider.html) | ![Divider](examples/screenshots/divider.png) |

## Coverage

Everything above is implemented and has an example. Deliberately out of scope for now: forms (Confirm, Date/Time/File Picker, Form, Form Field, Wizard), utility (Clipboard, Clock, Embedded Terminal, Error Boundary, Image, Keyboard Shortcuts, Log, QR Code, Stopwatch, Timer, Toggle), navigation (Breadcrumb, Menu, Pagination, Sidebar, Tabs, Tabbed Content), selection (Color Picker, Multi Select, Select, Tag Input, Tree Select), data (Data Grid, Git Status, JSON, List, Virtual List), feedback (Skeleton, Status Message), typography (Code, Digits, Gradient, Heading), and the extra input variants.

Two are impractical on this target: **Clipboard** (no QNX backend in OpenTUI) and **Error Boundary** (a React-only concept).

