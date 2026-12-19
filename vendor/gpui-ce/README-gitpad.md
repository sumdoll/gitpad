# Vendored gpui-ce

Source: `https://github.com/Havunen/gpui-ce.git` at
`f5ea706bf28ba180b2790533b22e1a50990843e9` (version 0.4.0), which is the revision
`Cargo.toml` pins for `gpui`, `gpui_platform`, `gpui_wgpu`, `gpui_parley`,
`gpui_render`, `gpui_shared_string` and `gpui_sum_tree`.

It is vendored for one change in `crates/gpui_linux/src/linux/x11/client.rs`:
`check_gtk_frame_extents_supported` also accepts KWin, recognized by the
`_NET_SUPPORTING_WM_CHECK` window name, when `_GTK_FRAME_EXTENTS` is missing
from `_NET_SUPPORTED`.

## Why

The X11 backend only enables client-side decorations when the window manager
lists `_GTK_FRAME_EXTENTS` in `_NET_SUPPORTED`. KWin reads that property (it
derives the shadow of client-decorated windows from it) but never advertises
it, so on a KWin X11 session Gitpad requested server-side decorations and got a
window-manager titlebar stacked above its own chrome.

With the patch, `Decorations::Client` is reported on KWin X11, the window asks
for no server-side decorations (`_MOTIF_WM_HINTS` decorations=0) and Gitpad
draws its own frame, as it already does on Wayland.

Everything else is unmodified upstream source. `~/.cargo` caches the original
checkout; this directory holds no git metadata. Drop the
`[patch."https://github.com/Havunen/gpui-ce.git"]` table from `Cargo.toml` and
delete this directory to return to the pinned upstream revision.
