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

        this._lastDeviceChangedId = global.backend.connect(
            'last-device-changed',
            (_backend, device) => {
                this._handleLastDeviceChanged(device);
            }
        );

        Main.panel.addToStatusArea(this.uuid, this._button, 1, 'right');
    }

    _isPhysicalKeyboardDevice(device) {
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

        return true;
    }

    _handleLastDeviceChanged(device) {
        if (!this._a11ySettings || !this._isPhysicalKeyboardDevice(device))
            return;

        const enabled = this._a11ySettings.get_boolean(OSK_KEY);
        const visible = Boolean(Main.keyboard?.visible);
        if (!enabled && !visible)
            return;

        this._clearPendingOpen();
        if (visible) {
            if (Main.keyboard.keyboardActor)
                Main.keyboard.keyboardActor.close(true);
            else
                Main.keyboard.close();
        }
        if (enabled)
            this._a11ySettings.set_boolean(OSK_KEY, false);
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
        if (this._lastDeviceChangedId) {
            global.backend.disconnect(this._lastDeviceChangedId);
            this._lastDeviceChangedId = 0;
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
