(:glance)
module AlarmLogic {
    function sameAlarm(entry, source, id) {
        return entry != null && entry["source"].equals(source) && entry["alarm_id"].equals(id);
    }

    function isAcknowledged(alarm, source, pending) {
        if (alarm["acknowledged"]) { return true; }
        for (var i = 0; i < pending.size(); i += 1) {
            if (sameAlarm(pending[i], source, alarm["id"])) { return true; }
        }
        return false;
    }

    function shouldPrompt(snapshot, now, pending, lastPrompt) {
        var alarm = LinkLogic.activeAlarm(snapshot, now);
        return alarm != null && !isAcknowledged(alarm, snapshot["source"], pending) &&
            !sameAlarm(lastPrompt, snapshot["source"], alarm["id"]);
    }

    function queue(snapshot, now, pending) {
        var alarm = LinkLogic.activeAlarm(snapshot, now);
        if (alarm == null || pending.size() >= LinkLogic.ACK_LIMIT ||
            isAcknowledged(alarm, snapshot["source"], pending)) {
            return null;
        }
        return {"v" => LinkLogic.VERSION, "type" => "alarm_ack", "source" => snapshot["source"],
            "alarm_id" => alarm["id"], "t_ms" => now};
    }

    function afterReceipts(pending, snapshot) {
        if (snapshot == null || snapshot["ack_ids"] == null) { return pending; }
        var remaining = [];
        for (var i = 0; i < pending.size(); i += 1) {
            var entry = pending[i];
            if (!LinkLogic.hasId(snapshot["ack_ids"], entry["alarm_id"])) {
                remaining.add(entry);
            }
        }
        return remaining;
    }

    function label(snapshot, now, pending, compact) {
        var alarm = LinkLogic.activeAlarm(snapshot, now);
        if (alarm == null) { return "No alarm"; }
        var kind = "High";
        if (alarm["kind"].equals("urgent_low")) { kind = "Low"; }
        if (alarm["kind"].equals("falling_low")) { kind = "Falling low"; }
        var level = alarm["level"].equals("urgent") ? "Urgent" : "Warning";
        var acknowledged = isAcknowledged(alarm, snapshot["source"], pending);
        if (compact && acknowledged) { return kind + " (Ack)"; }
        return level + ": " + kind + (acknowledged ? " (Acknowledged)" : "");
    }
}
