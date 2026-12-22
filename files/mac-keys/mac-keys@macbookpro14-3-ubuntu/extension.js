// Tells mac-keys-focus whether a terminal is in front: `t` or `a`, nothing else.
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const SOCKET = '/run/mac-keys/focus.sock';
const REFRESH_SECONDS = 10; // recovers by itself after a keyd restart

// Parts of window classes, in lower case.
const TERMINALS = [
    'ptyxis', 'terminal', 'console', 'kgx', 'konsole', 'kitty', 'alacritty',
    'ghostty', 'wezterm', 'xterm', 'tilix', 'terminator', 'guake', 'foot',
];

export default class MacKeysExtension extends Extension {
    enable() {
        this._address = Gio.UnixSocketAddress.new(SOCKET);
        this._focusId = global.display.connect('notify::focus-window', () => this._update());
        this._timer = GLib.timeout_add_seconds(GLib.PRIORITY_LOW, REFRESH_SECONDS, () => {
            this._update();
            return GLib.SOURCE_CONTINUE;
        });
        this._update();
    }

    disable() {
        global.display.disconnect(this._focusId);
        GLib.source_remove(this._timer);
        this._focusId = this._timer = null;
        this._send('t'); // the safe rules when nobody is watching
        this._address = null;
    }

    _update() {
        const window = global.display.focus_window;
        const name = `${window?.get_wm_class() ?? ''} ${window?.get_sandboxed_app_id() ?? ''}`.toLowerCase();
        this._send(TERMINALS.some(t => name.includes(t)) ? 't' : 'a');
    }

    _send(mode) {
        try {
            const socket = Gio.Socket.new(Gio.SocketFamily.UNIX,
                Gio.SocketType.DATAGRAM, Gio.SocketProtocol.DEFAULT);
            socket.set_blocking(false);
            socket.send_to(this._address, new TextEncoder().encode(mode), null);
            socket.close();
        } catch {
            // The service is not running: keyd then keeps its last rules.
        }
    }
}
