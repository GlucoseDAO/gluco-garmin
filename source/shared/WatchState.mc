import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;

(:background, :glance)
module WatchState {
    const FOREGROUND = "snapshot.foreground.v1";
    const BACKGROUND = "snapshot.background.v1";
    const DEMO = "demo.enabled";
    const ACTIONS = "alarms.actions.v1";
    // Alarm IDs kept per map: the spec's eight receipts, the current alarm and room for those pending.
    const ALARM_IDS = 16;
    const PENDING_ACKS = 8;
    // RM12: Connect IQ names no phone, so a remembered alarm ID is trusted only near its own time. The phone
    // numbers alarms per pairing (a1, a2, ...) and a new phone starts over; one ID lives at most one repeat
    // interval, two hours at GlucoPhone's longest, so four hours apart is another alarm.
    const ALARM_MEMORY_MS = 14400000;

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

    // A history entry is [confirmed, stamp ms]; installs before RM9 stored the bare Boolean, stamp 0.
    function confirmed(entry) {
        return entry instanceof Array ? entry[0] : entry == true;
    }

    function stamp(entry) {
        if (entry instanceof Array) { return entry[1]; }
        return entry instanceof Long || entry instanceof Number ? entry : 0l;
    }

    function near(time, reference) {
        return reference - time <= ALARM_MEMORY_MS;
    }

    // Keeps the newest `limit` entries by stamp; returns the same map when nothing is dropped.
    function pruned(map, limit) {
        if (map.size() <= limit) { return map; }
        var result = LinkLogic.copy(map);
        while (result.size() > limit) {
            var ids = result.keys();
            var oldest = ids[0];
            for (var i = 1; i < ids.size(); i += 1) {
                if (stamp(result[ids[i]]) < stamp(result[oldest])) { oldest = ids[i]; }
            }
            result.remove(oldest);
        }
        return result;
    }

    function mergeAlarmHistory(first, second) {
        if (second.size() == 0) { return first; }
        if (first.size() == 0) { return second; }
        var merged = LinkLogic.copy(first);
        var ids = second.keys();
        for (var i = 0; i < ids.size(); i += 1) {
            var id = ids[i];
            var mine = merged[id];
            var theirs = second[id];
            if (mine == null || (confirmed(theirs) && !confirmed(mine)) ||
                (confirmed(theirs) == confirmed(mine) && stamp(theirs) > stamp(mine))) {
                merged[id] = theirs;
            }
        }
        return pruned(merged, ALARM_IDS);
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
        // Presence means acknowledged; confirmed means a receipt confirmed the ack. The stamp is the
        // newest snapshot that named the ID, so the IDs the phone still lists are the last pruned.
        var history = inbox["alarms"];
        var sent = snapshot["sent_ms"];
        var receipts = snapshot["ack_ids"];
        if (receipts != null) {
            for (var i = 0; i < receipts.size(); i += 1) {
                if (history == inbox["alarms"]) { history = LinkLogic.copy(history); }
                history[receipts[i]] = [true, sent];
            }
        }
        var alarm = snapshot["alarm"];
        if (alarm != null && alarm["acknowledged"]) {
            var id = alarm["id"];
            if (history == inbox["alarms"]) { history = LinkLogic.copy(history); }
            history[id] = [confirmed(history[id]), sent];
        }
        return {"snapshot" => snapshot, "alarms" => pruned(history, ALARM_IDS)};
    }

    function pendingAcks(state) {
        var pending = state["actions"]["pending"];
        var history = state["inbox"]["alarms"];
        var snapshot = snapshotOf(state);
        var remaining = [];
        for (var i = 0; i < pending.size(); i += 1) {
            // An ack far older than the phone's latest snapshot is not resent: a new phone would take it
            // for its own alarm of the same ID.
            if (!confirmed(history[pending[i]["alarm_id"]]) &&
                (snapshot == null || near(pending[i]["t_ms"], snapshot["sent_ms"]))) {
                remaining.add(pending[i]);
            }
        }
        return remaining;
    }

    // RM8: the background service resends one pending ack per snapshot it takes, while the app is closed.
    // The snapshot's send time picks which, so each is tried in turn.
    function retryAck(state) {
        var pending = pendingAcks(state);
        var snapshot = snapshotOf(state);
        if (pending.size() == 0 || snapshot == null) { return null; }
        return pending[(snapshot["sent_ms"] % pending.size()).toNumber()];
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
        if (!alarm["acknowledged"] && isAcknowledged(state, alarm)) {
            alarm = LinkLogic.copy(alarm);
            alarm["acknowledged"] = true;
        }
        return alarm;
    }

    function isAcknowledged(state, alarm) {
        var id = alarm["id"];
        var history = state["inbox"]["alarms"];
        if (history.hasKey(id) && near(stamp(history[id]), alarm["t_ms"])) { return true; }
        var pending = state["actions"]["pending"];
        for (var i = 0; i < pending.size(); i += 1) {
            if (pending[i]["alarm_id"].equals(id) && near(pending[i]["t_ms"], alarm["t_ms"])) { return true; }
        }
        return false;
    }

    function takeAlarmPrompt(state, now) {
        var alarm = currentAlarm(state, now);
        var prompted = state["actions"]["prompted"];
        var id = alarm == null ? null : alarm["id"];
        if (alarm == null || alarm["acknowledged"] ||
            (prompted.hasKey(id) && near(stamp(prompted[id]), alarm["t_ms"]))) {
            return null;
        }
        prompted = LinkLogic.copy(prompted);
        // The alarm's time orders the map; older installs stored true, which prunes first.
        prompted[alarm["id"]] = alarm["t_ms"];
        return {"prompted" => pruned(prompted, ALARM_IDS), "pending" => pendingAcks(state)};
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
        // The phone can confirm at most eight IDs at once; the oldest unconfirmed ack gives way.
        if (pending.size() > PENDING_ACKS) { pending = pending.slice(-PENDING_ACKS, null); }
        return {"prompted" => state["actions"]["prompted"], "pending" => pending};
    }

    // W4, W11: demo only when the person chose it from the menu; a fresh install waits for the phone,
    // as the Wear OS app does (its D23).
    function demoEnabled() {
        return demoFrom(read(DEMO));
    }

    function demoFrom(saved) {
        return saved == true;
    }
}
