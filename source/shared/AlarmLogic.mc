(:glance)
module AlarmLogic {
    function label(alarm, compact) {
        if (alarm == null) { return "No alarm"; }
        var level = alarm["level"].equals("urgent") ? "Urgent" : "Warning";
        if (compact && alarm["acknowledged"]) { return level + " " + kind(alarm) + " (Ack)"; }
        return level + ": " + kind(alarm) + (alarm["acknowledged"] ? " (Acknowledged)" : "");
    }

    function kind(alarm) {
        if (alarm["kind"].equals("urgent_low")) { return "Low"; }
        if (alarm["kind"].equals("falling_low")) { return "Falling low"; }
        return "High";
    }

    // A short surface's row: the compact label, else the marker. Longest first.
    function compactLabels(alarm) {
        var all = labels(alarm);
        return alarm == null ? all : [label(alarm, true), all[2]];
    }

    function color(alarm) {
        return alarm == null ? GlucoseLogic.GREY :
            (alarm["level"].equals("urgent") ? GlucoseLogic.RED : GlucoseLogic.ORANGE);
    }

    // Longest first: a view draws the first one that fits its line.
    function labels(alarm) {
        if (alarm == null) { return ["No alarm"]; }
        var shortest = kind(alarm) + (alarm["acknowledged"] ? " (Ack)" : "!");
        return [label(alarm, false), label(alarm, true), shortest];
    }
}
