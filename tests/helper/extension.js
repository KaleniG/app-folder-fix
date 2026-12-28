// Test-only, never installed: lets tests/drag.sh drive the shell through
// org.gnome.Shell.Eval, without notifications in the way.
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';

export default class TestHelper extends Extension {
    enable() {
        Main.messageTray.bannerBlocked = true;
        global.context.unsafe_mode = true;
    }

    disable() {
        global.context.unsafe_mode = false;
    }
}
