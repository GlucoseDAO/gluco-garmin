(:glance)
module AlarmLogic {
    function label(alarm, compact) {
        if (alarm == null) { return "No alarm"; }
        var kind = "High";
        if (alarm["kind"].equals("urgent_low")) { kind = "Low"; }
        if (alarm["kind"].equals("falling_low")) { kind = "Falling low"; }
        var level = alarm["level"].equals("urgent") ? "Urgent" : "Warning";
        if (compact && alarm["acknowledged"]) { return level + " " + kind + " (Ack)"; }
        return level + ": " + kind + (alarm["acknowledged"] ? " (Acknowledged)" : "");
    }
}
