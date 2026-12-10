import Toybox.Application;
import Toybox.Time;

(:background, :glance)
module WatchState {
    const FOREGROUND = "snapshot.foreground.v1";
    const BACKGROUND = "snapshot.background.v1";
    const DEMO = "demo.enabled";
    const ACTIONS = "alarms.actions.v1";

    function nowMs() {
        return Time.now().value().toLong() * 1000l;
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

    function emptyInbox() {
        return {"snapshot" => null, "alarms" => {}};
    }

    function emptyActions() {
        return {"pending" => [], "prompted" => {}};
    }

    function inbox(key) {
        var saved = read(key);
        if (saved == null) { return emptyInbox(); }
        // Older installs stored the bare snapshot in each writer slot.
        return saved.hasKey("snapshot") ? saved : recordSnapshot(emptyInbox(), saved);
    }

    function actions() {
        var saved = read(ACTIONS);
        if (saved != null) { return saved; }
        var migrated = emptyActions();
        var pending = read("alarms.pending.v1");
        if (pending != null) { migrated["pending"] = pending; }
        var prompt = read("alarms.lastPrompt.v1");
        if (prompt != null) { migrated["prompted"][prompt["alarm_id"]] = true; }
        return migrated;
    }

    function mergeAlarmHistory(first, second) {
        if (second.size() == 0) { return first; }
        if (first.size() == 0) { return second; }
        var merged = LinkLogic.copy(first);
        var ids = second.keys();
        for (var i = 0; i < ids.size(); i += 1) {
            var id = ids[i];
            if (!merged.hasKey(id) || second[id]) { merged[id] = second[id]; }
        }
        return merged;
    }

    function load() {
        var foreground = inbox(FOREGROUND);
        var background = inbox(BACKGROUND);
        return {"inbox" => {
                    "snapshot" => LinkLogic.newest(foreground["snapshot"], background["snapshot"]),
                    "alarms" => mergeAlarmHistory(foreground["alarms"], background["alarms"])
                }, "actions" => actions()};
    }

    function snapshotOf(state) {
        return state["inbox"]["snapshot"];
    }

    function receive(message, key) {
        var foreground = inbox(FOREGROUND);
        var background = inbox(BACKGROUND);
        var previous = LinkLogic.newest(foreground["snapshot"], background["snapshot"]);
        // A late write to the other slot cannot overwrite the newest send time.
        var next = apply(message, previous, key.equals(FOREGROUND) ? foreground : background, nowMs());
        return next != null && write(key, next);
    }

    function apply(message, previous, writerInbox, now) {
        var next = LinkLogic.parseSnapshot(message);
        if (next == null || (previous != null && next["sent_ms"] <= previous["sent_ms"])) {
            return null;
        }
        var reading = next["reading"];
        var alarm = next["alarm"];
        if (now < next["sent_ms"] - LinkLogic.FUTURE_SKEW_MS ||
            (reading != null && now < reading["t_ms"] - LinkLogic.FUTURE_SKEW_MS) ||
            (alarm != null && now < alarm["t_ms"] - LinkLogic.FUTURE_SKEW_MS)) {
            return null;
        }
        if (previous != null && next["source"].equals(previous["source"])) {
            var oldReading = previous["reading"];
            if (reading == null && oldReading != null) {
                // The schema forbids a forecast or alarm on a snapshot without a reading.
                next["reading"] = oldReading;
            } else if (reading != null && oldReading != null && reading["t_ms"] < oldReading["t_ms"]) {
                return null;
            }
        }
        return recordSnapshot(writerInbox, next);
    }

    function recordSnapshot(inbox, snapshot) {
        // Presence means acknowledged. True additionally means a receipt confirmed the ack.
        var history = inbox["alarms"];
        var receipts = snapshot["ack_ids"];
        if (receipts != null) {
            for (var i = 0; i < receipts.size(); i += 1) {
                var id = receipts[i];
                if (history[id] == true) { continue; }
                if (history == inbox["alarms"]) { history = LinkLogic.copy(history); }
                history[id] = true;
            }
        }
        var alarm = snapshot["alarm"];
        if (alarm != null && alarm["acknowledged"] && !history.hasKey(alarm["id"])) {
            if (history == inbox["alarms"]) { history = LinkLogic.copy(history); }
            history[alarm["id"]] = false;
        }
        return {"snapshot" => snapshot, "alarms" => history};
    }

    function pendingAcks(state) {
        var pending = state["actions"]["pending"];
        var history = state["inbox"]["alarms"];
        var remaining = [];
        for (var i = 0; i < pending.size(); i += 1) {
            if (history[pending[i]["alarm_id"]] != true) { remaining.add(pending[i]); }
        }
        return remaining;
    }

    function currentAlarm(state, now) {
        var snapshot = snapshotOf(state);
        if (snapshot == null || !snapshot["source_state"].equals("ok") ||
            !GlucoseLogic.isFresh(snapshot["reading"], now)) {
            return null;
        }
        var alarm = snapshot["alarm"];
        if (alarm == null || alarm["base_ms"] != snapshot["reading"]["t_ms"] ||
            now < alarm["t_ms"] || now - alarm["t_ms"] > LinkLogic.FRESH_MS) {
            return null;
        }
        if (!alarm["acknowledged"] && isAcknowledged(state, alarm["id"])) {
            alarm = LinkLogic.copy(alarm);
            alarm["acknowledged"] = true;
        }
        return alarm;
    }

    function isAcknowledged(state, id) {
        if (state["inbox"]["alarms"].hasKey(id)) { return true; }
        var pending = state["actions"]["pending"];
        for (var i = 0; i < pending.size(); i += 1) {
            if (pending[i]["alarm_id"].equals(id)) { return true; }
        }
        return false;
    }

    function takeAlarmPrompt(state, now) {
        var alarm = currentAlarm(state, now);
        var prompted = state["actions"]["prompted"];
        if (alarm == null || alarm["acknowledged"] || prompted.hasKey(alarm["id"])) { return null; }
        prompted = LinkLogic.copy(prompted);
        prompted[alarm["id"]] = true;
        return {"prompted" => prompted, "pending" => pendingAcks(state)};
    }

    function acknowledgeAlarm(state, id, now, supported) {
        var alarm = currentAlarm(state, now);
        if (!supported || alarm == null || !alarm["id"].equals(id) || alarm["acknowledged"] ||
            !LinkLogic.validTime(now)) {
            return null;
        }
        var pending = pendingAcks(state);
        pending.add({"v" => LinkLogic.VERSION, "type" => "alarm_ack", "source" => snapshotOf(state)["source"],
            "alarm_id" => id, "t_ms" => now.toLong()});
        return {"prompted" => state["actions"]["prompted"], "pending" => pending};
    }

    function demoEnabled() {
        return read(DEMO) != false;
    }
}
