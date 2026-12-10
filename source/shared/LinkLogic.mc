import Toybox.Lang;

(:background, :glance)
module LinkLogic {
    const VERSION = 1;
    const MAX_MESSAGE_BYTES = 2048;
    const FRESH_MS = 600000;
    const FUTURE_SKEW_MS = 120000;
    const MAX_TIME_MS = 253402300799999l;
    const MAX_FORECAST_POINTS = 24;
    const ACK_LIMIT = 8;

    function envelope(message, kind) {
        return message instanceof Lang.Dictionary &&
            integer(message["v"], VERSION, VERSION) &&
            message["type"] instanceof Lang.String && message["type"].equals(kind);
    }

    function integer(value, low, high) {
        return (value instanceof Lang.Number || value instanceof Lang.Long) &&
            value >= low && value <= high;
    }

    function real(value, low, high) {
        return (value instanceof Lang.Number || value instanceof Lang.Long ||
            value instanceof Lang.Float || value instanceof Lang.Double) &&
            value >= low && value <= high;
    }

    function token(value, maxLength) {
        if (!(value instanceof Lang.String) || value.length() < 1 ||
            value.length() > maxLength) {
            return false;
        }
        var chars = value.toCharArray();
        for (var i = 0; i < chars.size(); i += 1) {
            var code = chars[i].toNumber();
            if (code < 32 || code > 126) {
                return false;
            }
        }
        return true;
    }

    function oneOf(value, choices) {
        if (!(value instanceof Lang.String)) {
            return false;
        }
        for (var i = 0; i < choices.size(); i += 1) {
            if (value.equals(choices[i])) {
                return true;
            }
        }
        return false;
    }

    function validTime(value) {
        return integer(value, 1, MAX_TIME_MS);
    }

    function decodeReading(reading, now) {
        if (!(reading instanceof Lang.Dictionary) ||
            !validTime(reading["t_ms"]) || reading["t_ms"] > now + FUTURE_SKEW_MS ||
            !integer(reading["mgdl"], 20, 600) || !integer(reading["trend"], 0, 9)) {
            return null;
        }
        return {"t_ms" => reading["t_ms"], "mgdl" => reading["mgdl"].toNumber(),
            "trend" => reading["trend"].toNumber()};
    }

    function decodeSettings(settings) {
        if (!(settings instanceof Lang.Dictionary) ||
            !oneOf(settings["unit"], ["mg/dL", "mmol/L"]) ||
            !integer(settings["low_mgdl"], 20, 600) ||
            !integer(settings["high_mgdl"], 20, 600) ||
            settings["low_mgdl"] >= settings["high_mgdl"]) {
            return null;
        }
        return {"unit" => settings["unit"], "low_mgdl" => settings["low_mgdl"],
            "high_mgdl" => settings["high_mgdl"]};
    }

    function decodeForecast(forecast, reading) {
        if (!(forecast instanceof Lang.Dictionary) || reading == null ||
            !validTime(forecast["base_ms"]) || forecast["base_ms"] != reading["t_ms"] ||
            !integer(forecast["horizon_min"], 1, 120) || !token(forecast["model"], 32)) {
            return null;
        }
        var points = forecast["points"];
        if (!(points instanceof Lang.Array) || points.size() < 1 ||
            points.size() > MAX_FORECAST_POINTS) {
            return null;
        }
        var baseTime = reading["t_ms"];
        var endTime = baseTime + forecast["horizon_min"] * 60000;
        var lastTime = baseTime;
        var cleanPoints = [];
        for (var i = 0; i < points.size(); i += 1) {
            var point = points[i];
            if (!(point instanceof Lang.Dictionary) || !validTime(point["t_ms"]) ||
                point["t_ms"] <= lastTime || point["t_ms"] > endTime ||
                (i == 0 && point["t_ms"] - baseTime > FRESH_MS) ||
                !real(point["mgdl"], 20, 600)) {
                return null;
            }
            lastTime = point["t_ms"];
            cleanPoints.add({"t_ms" => lastTime, "mgdl" => point["mgdl"]});
        }
        return {"base_ms" => baseTime, "horizon_min" => forecast["horizon_min"],
            "model" => forecast["model"], "points" => cleanPoints};
    }

    function decodeAlarm(alarm, reading, now) {
        if (!(alarm instanceof Lang.Dictionary) || reading == null ||
            !token(alarm["id"], 32) ||
            !oneOf(alarm["kind"], ["urgent_low", "falling_low", "high"]) ||
            !oneOf(alarm["level"], ["warning", "urgent"]) ||
            !validTime(alarm["t_ms"]) || alarm["t_ms"] > now + FUTURE_SKEW_MS ||
            !validTime(alarm["base_ms"]) || alarm["base_ms"] != reading["t_ms"] ||
            alarm["t_ms"] < alarm["base_ms"] ||
            !(alarm["acknowledged"] instanceof Lang.Boolean)) {
            return null;
        }
        return {"id" => alarm["id"], "kind" => alarm["kind"], "level" => alarm["level"],
            "t_ms" => alarm["t_ms"], "base_ms" => alarm["base_ms"],
            "acknowledged" => alarm["acknowledged"]};
    }

    function decodeModel(result) {
        if (!(result instanceof Lang.Dictionary) || !token(result["name"], 32) ||
            !real(result["value"], -1000000000, 1000000000) || !token(result["unit"], 16)) {
            return null;
        }
        return {"name" => result["name"], "value" => result["value"], "unit" => result["unit"]};
    }

    function hasId(ids, id) {
        for (var i = 0; i < ids.size(); i += 1) {
            if (ids[i].equals(id)) {
                return true;
            }
        }
        return false;
    }

    function decodeAckIds(ids) {
        if (!(ids instanceof Lang.Array) || ids.size() > ACK_LIMIT) {
            return null;
        }
        var clean = [];
        for (var i = 0; i < ids.size(); i += 1) {
            if (!token(ids[i], 32) || hasId(clean, ids[i])) {
                return null;
            }
            clean.add(ids[i]);
        }
        return clean;
    }

    // Only keep validated fields. This also keeps extension data out of storage.
    function parseSnapshot(message, now) {
        if (!envelope(message, "snapshot") || !validTime(message["sent_ms"]) ||
            message["sent_ms"] > now + FUTURE_SKEW_MS || !token(message["source"], 64) ||
            !oneOf(message["source_state"], ["ok", "error", "unavailable", "demo"])) {
            return null;
        }
        var clean = {"v" => VERSION, "type" => "snapshot", "sent_ms" => message["sent_ms"],
            "source" => message["source"], "source_state" => message["source_state"]};
        if (message.hasKey("reading")) {
            clean["reading"] = decodeReading(message["reading"], now);
            if (clean["reading"] == null) { return null; }
        }
        if (message.hasKey("settings")) {
            clean["settings"] = decodeSettings(message["settings"]);
            if (clean["settings"] == null) { return null; }
        }
        if (message.hasKey("forecast")) {
            clean["forecast"] = decodeForecast(message["forecast"], clean["reading"]);
            if (clean["forecast"] == null) { return null; }
        }
        if (message.hasKey("alarm")) {
            clean["alarm"] = decodeAlarm(message["alarm"], clean["reading"], now);
            if (clean["alarm"] == null) { return null; }
        }
        if (message.hasKey("model_result")) {
            clean["model_result"] = decodeModel(message["model_result"]);
            if (clean["model_result"] == null) { return null; }
        }
        if (message.hasKey("ack_ids")) {
            clean["ack_ids"] = decodeAckIds(message["ack_ids"]);
            if (clean["ack_ids"] == null) { return null; }
        }
        return clean;
    }

    function newest(first, second) {
        if (first == null || (second != null && second["sent_ms"] > first["sent_ms"])) {
            return second;
        }
        return first;
    }

    function accept(message, previous, now) {
        var next = parseSnapshot(message, now);
        if (next == null || previous == null) {
            return next;
        }
        if (next["sent_ms"] <= previous["sent_ms"]) {
            return null;
        }
        if (next["source"].equals(previous["source"]) && previous["reading"] != null) {
            if (next["reading"] == null) {
                next["reading"] = previous["reading"];
            } else if (next["reading"]["t_ms"] < previous["reading"]["t_ms"]) {
                return null;
            }
        }
        return next;
    }

    function settingsOf(snapshot) {
        if (snapshot != null && snapshot["settings"] != null) {
            return snapshot["settings"];
        }
        return {"unit" => "mmol/L", "low_mgdl" => 70, "high_mgdl" => 180};
    }

    function isDemo(snapshot) {
        return snapshot != null && snapshot["source_state"].equals("demo");
    }

    function activeAlarm(snapshot, now) {
        if (snapshot == null || !snapshot["source_state"].equals("ok") ||
            !GlucoseLogic.isFresh(snapshot["reading"], now)) {
            return null;
        }
        var alarm = snapshot["alarm"];
        if (alarm == null || alarm["base_ms"] != snapshot["reading"]["t_ms"] ||
            now < alarm["t_ms"] || now - alarm["t_ms"] > FRESH_MS) {
            return null;
        }
        return alarm;
    }

    function forecastPoints(snapshot, now) {
        var remaining = [];
        if (snapshot == null || !GlucoseLogic.isFresh(snapshot["reading"], now)) {
            return remaining;
        }
        var forecast = snapshot["forecast"];
        if (forecast == null || forecast["base_ms"] != snapshot["reading"]["t_ms"]) {
            return remaining;
        }
        var points = forecast["points"];
        for (var i = 0; i < points.size(); i += 1) {
            if (points[i]["t_ms"] > now) {
                remaining.add(points[i]);
            }
        }
        return remaining;
    }
}
