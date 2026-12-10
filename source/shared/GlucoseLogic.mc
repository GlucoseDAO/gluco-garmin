import Toybox.Lang;

(:background, :glance)
module GlucoseLogic {
    const BLACK = 0x000000;
    const WHITE = 0xFFFFFF;
    const GREY = 0x9AA3A8;
    const GREEN = 0x4FBF85;
    const YELLOW = 0xF2C94C;
    const ORANGE = 0xF0923A;
    const RED = 0xF0525A;
    const MGDL_PER_MMOL = 18.016d;

    function isFresh(reading, now) {
        return reading != null && now >= reading["t_ms"] &&
            now - reading["t_ms"] <= LinkLogic.FRESH_MS;
    }

    function shownReading(snapshot, now) {
        var reading = snapshot == null ? null : snapshot["reading"];
        return reading != null && reading["t_ms"] <= now ? reading : null;
    }

    function ageMinutes(reading, now) {
        return reading == null || reading["t_ms"] > now ? null : (now - reading["t_ms"]) / 60000l;
    }

    function isStale(reading, now) {
        return reading != null && now - reading["t_ms"] > LinkLogic.FRESH_MS;
    }

    function ageLabel(reading, now) {
        var minutes = ageMinutes(reading, now);
        if (minutes == null) { return "Check clock"; }
        if (minutes < 1) { return "now"; }
        if (minutes < 60) { return minutes.toString() + " min"; }
        if (minutes < 1440) { return (minutes / 60).toString() + " h"; }
        return (minutes / 1440).toString() + " d";
    }

    function status(snapshot, now) {
        if (snapshot == null) { return "Waiting for phone"; }
        var reading = snapshot["reading"];
        if (reading != null && now < reading["t_ms"]) { return "Check clock"; }
        if (isStale(reading, now)) { return "Stale"; }
        if (snapshot["source_state"].equals("error")) { return "Source error"; }
        if (snapshot["source_state"].equals("unavailable")) { return "Source unavailable"; }
        if (reading == null) { return "No reading"; }
        return "";
    }

    function toMmol(mgdl) { return mgdl / MGDL_PER_MMOL; }
    function toMgdl(mmol) { return mmol * MGDL_PER_MMOL; }

    function formatValue(mgdl, unit) {
        if (unit.equals("mmol/L")) {
            var tenths = (toMmol(mgdl) * 10 + 0.5d).toNumber();
            return (tenths / 10).toString() + "." + (tenths % 10).toString();
        }
        return (mgdl + 0.5d).toNumber().toString();
    }

    function trendArrow(trend) {
        var arrows = ["", "⇈", "↑", "↗", "→", "↘", "↓", "⇊", "?", "-"];
        return arrows[trend];
    }

    function channel(from, to, shift, amount) {
        var a = (from >> shift) & 255;
        var b = (to >> shift) & 255;
        return (a + (b - a) * amount).toNumber();
    }

    function glucoseColor(mgdl) {
        var levels = [45, 58, 68, 80, 160, 185, 225, 280];
        var colors = [RED, ORANGE, YELLOW, GREEN, GREEN, YELLOW, ORANGE, RED];
        if (mgdl <= 45 || mgdl >= 280) { return RED; }
        for (var i = 1; i < levels.size(); i += 1) {
            if (mgdl <= levels[i]) {
                var amount = (mgdl - levels[i - 1]).toFloat() / (levels[i] - levels[i - 1]);
                return (channel(colors[i - 1], colors[i], 16, amount) << 16) |
                    (channel(colors[i - 1], colors[i], 8, amount) << 8) |
                    channel(colors[i - 1], colors[i], 0, amount);
            }
        }
        return RED;
    }

    function readingColor(reading, now) {
        return isFresh(reading, now) ? glucoseColor(reading["mgdl"]) : GREY;
    }
}
