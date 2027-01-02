import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import St from 'gi://St';

import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';

const A11Y_SCHEMA = 'org.gnome.desktop.a11y.applications';
const OSK_KEY = 'screen-keyboard-enabled';

const NON_TYPING_DEVICE_TOKENS = [
    'virtual',
    'power button',
    'sleep button',
    'video bus',
    'lid switch',
    'wmi',
    'consumer control',
    'headset',
    'avrcp',
    'mouse',
    'touchpad',
];

const IGNORED_MODIFIER_KEYSYMS = new Set([
    Clutter.KEY_Shift_L,
    Clutter.KEY_Shift_R,
    Clutter.KEY_Control_L,
    Clutter.KEY_Control_R,
    Clutter.KEY_Alt_L,
    Clutter.KEY_Alt_R,
    Clutter.KEY_Super_L,
    Clutter.KEY_Super_R,
    Clutter.KEY_Meta_L,
    Clutter.KEY_Meta_R,
    Clutter.KEY_Caps_Lock,
    Clutter.KEY_Num_Lock,
    Clutter.KEY_Scroll_Lock,
]);

export default class ButtLinuxOskButtonExtension extends Extension {
    enable() {
        this._a11ySettings = new Gio.Settings({schema_id: A11Y_SCHEMA});
        this._pendingOpenId = 0;

        // dontCreateMenu=true disables PanelMenu.Button's ClickGesture on GNOME 50/51
        this._button = new PanelMenu.Button(0.0, 'Butt Linux On-Screen Keyboard', true);
        this._button.can_focus = false;

        this._icon = new St.Icon({
            icon_name: 'input-keyboard-symbolic',
            style_class: 'system-status-icon',
        });
        this._button.add_child(this._icon);

        this._updateIconState();
        this._settingsChangedId = this._a11ySettings.connect(
            `changed::${OSK_KEY}`,
            () => this._updateIconState()
        );

        this._buttonPressId = this._button.connect('button-press-event', (_actor, event) => {
            const btn = event.get_button();
            if (btn === Clutter.BUTTON_PRIMARY) {
                this._toggleKeyboard();
                return Clutter.EVENT_STOP;
            }
            if (btn === Clutter.BUTTON_SECONDARY) {
                const cur = this._a11ySettings.get_boolean(OSK_KEY);
                this._a11ySettings.set_boolean(OSK_KEY, !cur);
                if (cur && Main.keyboard?.visible)
                    Main.keyboard.close();
                return Clutter.EVENT_STOP;
            }
            return Clutter.EVENT_PROPAGATE;
        });

        this._capturedEventId = global.stage.connect('captured-event', (_actor, event) => {
            this._handleCapturedEvent(event);
            return Clutter.EVENT_PROPAGATE;
        });

        Main.panel.addToStatusArea(this.uuid, this._button, 1, 'right');
    }

    _isPhysicalTypingKeyEvent(event) {
        if (!event || event.type() !== Clutter.EventType.KEY_PRESS)
            return false;

        if ((event.get_flags() & Clutter.EventFlags.FLAG_SYNTHETIC) !== 0)
            return false;

        const device = event.get_source_device?.() ?? event.get_device?.();
        if (!device)
            return false;

        if (device.get_device_type?.() !== Clutter.InputDeviceType.KEYBOARD_DEVICE)
            return false;

        const node = device.get_device_node?.() || '';
        if (!node.startsWith('/dev/input/event'))
            return false;

        const name = (device.get_name?.() || '').toLowerCase();
        if (NON_TYPING_DEVICE_TOKENS.some(token => name.includes(token)))
            return false;

        const keysym = event.get_key_symbol?.() ?? 0;
        if (keysym >= 0x10080000 && keysym <= 0x1008ffff)
            return false;

        if (IGNORED_MODIFIER_KEYSYMS.has(keysym))
            return false;

        return true;
    }

    _handleCapturedEvent(event) {
        if (!this._a11ySettings || !this._isPhysicalTypingKeyEvent(event))
            return;

        const enabled = this._a11ySettings.get_boolean(OSK_KEY);
        const visible = Boolean(Main.keyboard?.visible);
        if (!enabled && !visible)
            return;

        this._clearPendingOpen();
        if (enabled)
            this._a11ySettings.set_boolean(OSK_KEY, false);
        if (visible)
            Main.keyboard.close();
    }

    _updateIconState() {
        if (!this._icon || !this._a11ySettings)
            return;
        const enabled = this._a11ySettings.get_boolean(OSK_KEY);
        this._icon.opacity = enabled ? 255 : 135;
    }

    _clearPendingOpen() {
        if (this._pendingOpenId) {
            GLib.Source.remove(this._pendingOpenId);
            this._pendingOpenId = 0;
        }
    }

    _toggleKeyboard() {
        if (!Main.keyboard)
            return;

        if (Main.keyboard.visible) {
            this._clearPendingOpen();
            Main.keyboard.close();
            return;
        }

        const monitor = Main.layoutManager.focusIndex;
        const wasEnabled = this._a11ySettings.get_boolean(OSK_KEY);
        if (!wasEnabled)
            this._a11ySettings.set_boolean(OSK_KEY, true);

        this._clearPendingOpen();
        this._pendingOpenId = GLib.idle_add(GLib.PRIORITY_DEFAULT_IDLE, () => {
            this._pendingOpenId = 0;
            if (!Main.keyboard)
                return GLib.SOURCE_REMOVE;
            Main.layoutManager.keyboardIndex = monitor;
            if (Main.keyboard.keyboardActor)
                Main.keyboard.keyboardActor.open(true);
            else
                Main.keyboard.open(monitor);
            return GLib.SOURCE_REMOVE;
        });
    }

    disable() {
        this._clearPendingOpen();
        if (this._capturedEventId) {
            global.stage.disconnect(this._capturedEventId);
            this._capturedEventId = 0;
        }
        if (this._settingsChangedId && this._a11ySettings) {
            this._a11ySettings.disconnect(this._settingsChangedId);
            this._settingsChangedId = 0;
        }
        if (this._buttonPressId && this._button) {
            this._button.disconnect(this._buttonPressId);
            this._buttonPressId = 0;
        }
        if (this._button) {
            this._button.destroy();
            this._button = null;
        }
        this._icon = null;
        this._a11ySettings = null;
    }
}
