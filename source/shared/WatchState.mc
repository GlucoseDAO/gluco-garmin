import Toybox.Application;
import Toybox.Time;

(:background, :glance)
module WatchState {
    const FOREGROUND = "snapshot.foreground.v1";
    const BACKGROUND = "snapshot.background.v1";
    const DEMO = "demo.enabled";

    function nowMs() {
        return Time.now().value().toLong() * 1000;
    }

    function read(key) {
        try {
            return Application.Storage.getValue(key);
        } catch (error) {
            return null;
        }
    }

    function write(key, value) {
        try {
            Application.Storage.setValue(key, value);
            return true;
        } catch (error) {
            return false;
        }
    }

    // Separate writer slots keep a late background write from replacing a newer
    // foreground message, even if both readers saw the same previous state.
    function snapshot() {
        return LinkLogic.newest(read(FOREGROUND), read(BACKGROUND));
    }

    function receive(message, key) {
        var next = LinkLogic.accept(message, snapshot(), nowMs());
        return next != null && write(key, next);
    }

    function demoEnabled() {
        return read(DEMO) != false;
    }
}
