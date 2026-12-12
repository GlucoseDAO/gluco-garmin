import Toybox.Lang;

// Schema checks for watch-to-phone dictionaries. Advertising a stream is separate.
(:background)
module WatchMessageRules {
    function valid(message) {
        if (!(message instanceof Lang.Dictionary) ||
            !LinkLogic.integer(message["v"], LinkLogic.VERSION, LinkLogic.VERSION) ||
            !(message["type"] instanceof Lang.String)) {
            return false;
        }
        switch (message["type"]) {
            case "request":
                return LinkLogic.integer(message["horizon_min"], 0, 120) &&
                    capabilities(message["capabilities"]);
            case "alarm_ack":
                return LinkLogic.token(message["source"], 64) &&
                    LinkLogic.token(message["alarm_id"], 32) && LinkLogic.validTime(message["t_ms"]);
            case "heart_rate":
                return LinkLogic.token(message["id"], 32) && samples(message["samples"], "bpm", 300);
            case "beat_intervals":
                return LinkLogic.token(message["id"], 32) &&
                    LinkLogic.oneOf(message["time_quality"], ["measured", "estimated"]) &&
                    samples(message["beats"], "ibi_ms", 10000);
            case "motion":
                return LinkLogic.token(message["id"], 32) && LinkLogic.validTime(message["start_ms"]) &&
                    message["start_ms"] % 60000l == 0 &&
                    LinkLogic.integer(message["sample_count"], 1, 100000) &&
                    LinkLogic.real(message["rms_mg"], 0, 100000);
            case "button":
                return LinkLogic.token(message["id"], 32) &&
                    LinkLogic.oneOf(message["button"], ["primary", "secondary", "refresh"]) &&
                    LinkLogic.validTime(message["t_ms"]);
        }
        return false;
    }

    function capabilities(value) {
        var sensorModes = ["none", "stream", "batch", "both"];
        return value instanceof Lang.Dictionary &&
            value["raw_ppg"] instanceof Lang.Boolean && value["alarm_ack"] instanceof Lang.Boolean &&
            value["buttons"] instanceof Lang.Boolean && LinkLogic.oneOf(value["heart_rate"], sensorModes) &&
            LinkLogic.oneOf(value["beat_intervals"], sensorModes) &&
            LinkLogic.oneOf(value["motion"], ["none", "minute"]) &&
            LinkLogic.integer(value["max_message_bytes"], 256, 1048576) &&
            uniqueChoices(value["screens"], ["app", "glance", "watch_face", "data_field", "complication"]) &&
            uniqueChoices(value["delivery"], ["push", "poll"]);
    }

    function uniqueChoices(values, choices) {
        if (!(values instanceof Lang.Array) || values.size() < 1 || values.size() > choices.size()) {
            return false;
        }
        var seen = {};
        for (var i = 0; i < values.size(); i += 1) {
            var value = values[i];
            if (!LinkLogic.oneOf(value, choices) || seen.hasKey(value)) { return false; }
            seen[value] = true;
        }
        return true;
    }

    function samples(values, measurement, maximum) {
        if (!(values instanceof Lang.Array) || values.size() < 1 || values.size() > 60) { return false; }
        var previous = 0l;
        for (var i = 0; i < values.size(); i += 1) {
            var entry = values[i];
            if (!(entry instanceof Lang.Dictionary) || !LinkLogic.validTime(entry["t_ms"]) ||
                entry["t_ms"] <= previous || !LinkLogic.integer(entry[measurement], 1, maximum)) {
                return false;
            }
            previous = entry["t_ms"];
        }
        return true;
    }
}
