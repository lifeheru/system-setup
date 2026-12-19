use gpui::*;
use gpui::prelude::FluentBuilder;
use gpui_platform::application;
use std::{
    fs,
    io::Write,
    path::PathBuf,
    process::{Command, Stdio},
    time::{SystemTime, UNIX_EPOCH},
};

struct QuietShot {
    status: String,
    busy: bool,
}

impl QuietShot {
    fn new() -> Self {
        Self {
            status: "Ready when you are".into(),
            busy: false,
        }
    }

    fn capture(&mut self, mode: CaptureMode, cx: &mut Context<Self>) {
        if self.busy {
            return;
        }
        self.busy = true;
        self.status = "Capturing…".into();
        cx.notify();

        let result = capture_image(mode);
        self.status = match result {
            Ok(path) => format!("Saved · {}", path.display()),
            Err(error) => format!("Couldn't capture · {error}"),
        };
        self.busy = false;
        cx.notify();
    }
}

#[derive(Clone, Copy)]
enum CaptureMode {
    Region,
    Screen,
    Window,
}

fn output_path() -> Result<PathBuf, String> {
    let home = std::env::var_os("HOME").ok_or("HOME is not set")?;
    let dir = PathBuf::from(home).join("Pictures").join("QuietShot");
    fs::create_dir_all(&dir).map_err(|e| e.to_string())?;
    let stamp = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map_err(|e| e.to_string())?
        .as_secs();
    Ok(dir.join(format!("Screenshot-{stamp}.png")))
}

fn capture_image(mode: CaptureMode) -> Result<PathBuf, String> {
    let path = output_path()?;

    let geometry = match mode {
        CaptureMode::Region => {
            let output = Command::new("slurp")
                .output()
                .map_err(|_| "slurp is missing (install the slurp package)")?;
            if !output.status.success() {
                return Err("selection cancelled".into());
            }
            Some(String::from_utf8_lossy(&output.stdout).trim().to_string())
        }
        CaptureMode::Window => {
            let output = Command::new("hyprctl")
                .args(["activewindow", "-j"])
                .output()
                .map_err(|_| "hyprctl is missing")?;
            if !output.status.success() {
                return Err("could not read the active window".into());
            }
            let value: serde_json::Value =
                serde_json::from_slice(&output.stdout).map_err(|e| e.to_string())?;
            let x = value["at"][0].as_i64().ok_or("invalid window position")?;
            let y = value["at"][1].as_i64().ok_or("invalid window position")?;
            let w = value["size"][0].as_i64().ok_or("invalid window size")?;
            let h = value["size"][1].as_i64().ok_or("invalid window size")?;
            Some(format!("{x},{y} {w}x{h}"))
        }
        CaptureMode::Screen => None,
    };

    let mut command = Command::new("grim");
    if let Some(region) = geometry {
        command.args(["-g", &region]);
    }
    let status = command.arg(&path).status()
        .map_err(|_| "grim is missing (install the grim package)")?;
    if !status.success() {
        return Err("grim failed to capture the image".into());
    }

    // Copy the PNG to the Wayland clipboard when wl-copy is available.
    if let Ok(mut child) = Command::new("wl-copy")
        .args(["--type", "image/png"])
        .stdin(Stdio::piped())
        .spawn()
    {
        if let Some(mut stdin) = child.stdin.take() {
            if let Ok(bytes) = fs::read(&path) {
                let _ = stdin.write_all(&bytes);
            }
        }
        let _ = child.wait();
    }

    Ok(path)
}

impl Render for QuietShot {
    fn render(&mut self, _window: &mut Window, cx: &mut Context<Self>) -> impl IntoElement {
        let disabled = self.busy;
        div()
            .size_full()
            .bg(rgb(0x111318))
            .text_color(rgb(0xf4f5f7))
            .font_family("Inter")
            .flex()
            .flex_col()
            .items_center()
            .justify_center()
            .gap_5()
            .p_7()
            .child(
                div()
                    .flex()
                    .flex_col()
                    .items_center()
                    .gap_1()
                    .child(
                        div()
                            .text_size(px(25.))
                            .font_weight(FontWeight::SEMIBOLD)
                            .child("QuietShot"),
                    )
                    .child(
                        div()
                            .text_size(px(12.))
                            .text_color(rgb(0x9298a5))
                            .child("A small screenshot tool for Hyprland"),
                    ),
            )
            .child(
                div()
                    .w_full()
                    .flex()
                    .flex_col()
                    .gap_2()
                    .child(action_button(
                        "Select area",
                        "Drag to capture a region",
                        "⌖",
                        disabled,
                        cx.listener(|this, _, _, cx| this.capture(CaptureMode::Region, cx)),
                    ))
                    .child(action_button(
                        "Full screen",
                        "Capture every output",
                        "▣",
                        disabled,
                        cx.listener(|this, _, _, cx| this.capture(CaptureMode::Screen, cx)),
                    ))
                    .child(action_button(
                        "Active window",
                        "Capture the focused window",
                        "▢",
                        disabled,
                        cx.listener(|this, _, _, cx| this.capture(CaptureMode::Window, cx)),
                    )),
            )
            .child(
                div()
                    .w_full()
                    .border_t_1()
                    .border_color(rgb(0x292d36))
                    .pt_3()
                    .flex()
                    .items_center()
                    .justify_center()
                    .child(
                        div()
                            .text_size(px(11.))
                            .text_color(rgb(0x9ba1ad))
                            .child(self.status.clone()),
                    ),
            )
    }
}

fn action_button(
    title: &'static str,
    subtitle: &'static str,
    symbol: &'static str,
    disabled: bool,
    on_click: impl Fn(&ClickEvent, &mut Window, &mut App) + 'static,
) -> Div {
    div()
        .id(title)
        .w_full()
        .h(px(68.))
        .px_4()
        .rounded_xl()
        .border_1()
        .border_color(rgb(0x303540))
        .bg(rgb(0x1b1f27))
        .flex()
        .items_center()
        .gap_3()
        .hover(|style| style.bg(rgb(0x242a35)).border_color(rgb(0x4a5363)))
        .cursor_pointer()
        .when(disabled, |this| this.opacity(0.55))
        .on_click(on_click)
        .child(
            div()
                .size(px(36.))
                .rounded_lg()
                .bg(rgb(0x2a3445))
                .text_color(rgb(0x9fc1ff))
                .text_size(px(19.))
                .flex()
                .items_center()
                .justify_center()
                .child(symbol),
        )
        .child(
            div()
                .flex()
                .flex_col()
                .gap(px(3.))
                .child(div().text_size(px(14.)).font_weight(FontWeight::MEDIUM).child(title))
                .child(
                    div()
                        .text_size(px(11.))
                        .text_color(rgb(0x9298a5))
                        .child(subtitle),
                ),
        )
}

fn main() {
    application()
        .with_quit_mode(QuitMode::LastWindowClosed)
        .run(|cx: &mut App| {
            let bounds = Bounds::centered(None, size(px(390.), px(410.)), cx);
            cx.open_window(
                WindowOptions {
                    window_bounds: Some(WindowBounds::Windowed(bounds)),
                    ..Default::default()
                },
                |_, cx| cx.new(|_| QuietShot::new()),
            )
            .detach_and_log_err(cx);
            cx.activate(true);
        });
}
