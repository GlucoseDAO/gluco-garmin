import Toybox.Test;

function fixture(now) {
    var base = now - 120000;
    return {"v" => 1, "type" => "snapshot", "sent_ms" => now, "source" => "sensor-1",
        "source_state" => "ok", "reading" => {"t_ms" => base, "mgdl" => 126, "trend" => 3},
        "forecast" => {"base_ms" => base, "model" => "linear", "horizon_min" => 15,
            "points" => [{"t_ms" => base + 300000, "mgdl" => 130.3d},
                {"t_ms" => base + 900000, "mgdl" => 147}]},
        "alarm" => {"id" => "a1", "kind" => "high", "level" => "warning", "t_ms" => now,
            "base_ms" => base, "acknowledged" => false}};
}

// W1: reject invalid known fields. Unknown data never reaches storage.
(:test)
function validatesDictionary(logger as Test.Logger) as Boolean {
    var now = 1760000120000l;
    var packet = fixture(now);
    packet["extension"] = ["ignored"];
    Test.assert(!LinkLogic.parseSnapshot(packet, now).hasKey("extension"));
    Test.assert(LinkLogic.parseSnapshot("{\"v\":1}", now) == null);
    packet["v"] = 2;
    Test.assert(LinkLogic.parseSnapshot(packet, now) == null);
    packet["v"] = 1;
    packet["type"] = "heart_rate";
    Test.assert(LinkLogic.parseSnapshot(packet, now) == null);
    packet["type"] = "snapshot";
    packet["reading"]["trend"] = 10;
    Test.assert(LinkLogic.parseSnapshot(packet, now) == null);
    packet["reading"]["trend"] = 3;
    packet["reading"]["mgdl"] = 601;
    Test.assert(LinkLogic.parseSnapshot(packet, now) == null);
    packet["reading"]["mgdl"] = "126";
    Test.assert(LinkLogic.parseSnapshot(packet, now) == null);
    packet["reading"]["mgdl"] = 126;
    packet["sent_ms"] = now + 120001;
    Test.assert(LinkLogic.parseSnapshot(packet, now) == null);
    packet["sent_ms"] = now + 120000;
    Test.assert(LinkLogic.parseSnapshot(packet, now) != null);
    packet["ack_ids"] = ["a1", "a1"];
    Test.assert(LinkLogic.parseSnapshot(packet, now) == null);
    packet["ack_ids"] = ["a1"];
    packet["source"] = "line\nbreak";
    Test.assert(LinkLogic.parseSnapshot(packet, now) == null);
    return true;
}

// W2 and W4: ordering, source switch, and same-source failure.
(:test)
function keepsLatestSourceState(logger as Test.Logger) as Boolean {
    var now = 1760000120000l;
    var first = fixture(now);
    var good = LinkLogic.accept(first, null, now);
    Test.assert(LinkLogic.accept(first, good, now) == null);
    var last = {"v" => 1, "type" => "snapshot", "sent_ms" => now + 1,
        "source" => "sensor-1", "source_state" => "error"};
    var failed = LinkLogic.accept(last, good, now);
    Test.assertEqual("Source error", GlucoseLogic.status(failed, now));
    Test.assertEqual(126, failed["reading"]["mgdl"]);
    Test.assert(failed["forecast"] == null);
    Test.assert(failed["alarm"] == null);
    Test.assertEqual(now + 1, LinkLogic.newest(failed, good)["sent_ms"]);
    Test.assertEqual(now + 1, LinkLogic.newest(good, failed)["sent_ms"]);
    last["reading"] = {"t_ms" => now - 121000, "mgdl" => 130, "trend" => 3};
    Test.assert(LinkLogic.accept(last, good, now) == null);
    last["source"] = "sensor-2";
    Test.assertEqual(130, LinkLogic.accept(last, good, now)["reading"]["mgdl"]);
    last.remove("reading");
    last["source_state"] = "unavailable";
    var switched = LinkLogic.accept(last, good, now);
    Test.assert(switched["reading"] == null);
    Test.assertEqual("Source unavailable", GlucoseLogic.status(switched, now));
    Test.assertEqual("Waiting for phone", GlucoseLogic.status(null, now));
    return true;
}

// W3, W5, W6 and W7: age boundaries, trend codes, unit rounding and colors.
(:test)
function formatsReading(logger as Test.Logger) as Boolean {
    var now = 1760000120000l;
    var snapshot = fixture(now);
    var reading = snapshot["reading"];
    var time = reading["t_ms"];
    Test.assertEqual("now", GlucoseLogic.ageLabel(reading, time + 59999));
    Test.assertEqual("1 min", GlucoseLogic.ageLabel(reading, time + 60000));
    Test.assertEqual("10 min", GlucoseLogic.ageLabel(reading, time + 600001));
    Test.assertEqual("1 h", GlucoseLogic.ageLabel(reading, time + 3600000));
    Test.assertEqual("2 d", GlucoseLogic.ageLabel(reading, time + 172800000));
    Test.assert(!GlucoseLogic.isFresh(reading, time - 1));
    Test.assertEqual("Check clock", GlucoseLogic.status(snapshot, time - 1));
    Test.assert(GlucoseLogic.isFresh(reading, time + 600000));
    Test.assertEqual("Stale", GlucoseLogic.status(snapshot, time + 600001));
    Test.assertEqual(0x9AA3A8, GlucoseLogic.readingColor(reading, time + 600001));

    var arrows = ["", "⇈", "↑", "↗", "→", "↘", "↓", "⇊", "?", "-"];
    for (var i = 0; i < arrows.size(); i += 1) {
        Test.assertEqual(arrows[i], GlucoseLogic.trendArrow(i));
    }

    Test.assertEqual("7.0", GlucoseLogic.formatValue(126, "mmol/L"));
    Test.assertEqual("127", GlucoseLogic.formatValue(126.5d, "mg/dL"));
    Test.assert(GlucoseLogic.toMgdl(GlucoseLogic.toMmol(126)) > 125.999d);
    Test.assert(GlucoseLogic.toMgdl(GlucoseLogic.toMmol(126)) < 126.001d);
    Test.assertEqual("mmol/L", LinkLogic.settingsOf(snapshot)["unit"]);
    Test.assertEqual(70, LinkLogic.settingsOf(snapshot)["low_mgdl"]);
    Test.assertEqual(180, LinkLogic.settingsOf(snapshot)["high_mgdl"]);
    snapshot["settings"] = {"unit" => "mg/dL", "low_mgdl" => 80, "high_mgdl" => 160};
    Test.assertEqual("mg/dL", LinkLogic.settingsOf(LinkLogic.parseSnapshot(snapshot, now))["unit"]);
    snapshot["settings"]["low_mgdl"] = 160;
    Test.assert(LinkLogic.parseSnapshot(snapshot, now) == null);

    var levels = [20, 45, 58, 68, 80, 160, 185, 225, 280, 600];
    var colors = [0xF0525A, 0xF0525A, 0xF0923A, 0xF2C94C, 0x4FBF85, 0x4FBF85,
        0xF2C94C, 0xF0923A, 0xF0525A, 0xF0525A];
    for (var i = 0; i < levels.size(); i += 1) {
        Test.assertEqual(colors[i], GlucoseLogic.glucoseColor(levels[i]));
    }
    Test.assertEqual(0xA0C468, GlucoseLogic.glucoseColor(74));
    Test.assertEqual(0x4FBF85, GlucoseLogic.readingColor(reading, now));
    return true;
}

// W8: timestamp anchoring, horizon validation, future-only display and expiry.
(:test)
function filtersForecast(logger as Test.Logger) as Boolean {
    var now = 1760000120000l;
    var snapshot = fixture(now);
    Test.assertEqual(2, LinkLogic.forecastPoints(snapshot, now).size());
    Test.assertEqual(1, LinkLogic.forecastPoints(snapshot, now + 180000).size());
    Test.assertEqual(0, LinkLogic.forecastPoints(snapshot, now + 480001).size());
    var forecast = snapshot["forecast"];
    forecast["horizon_min"] = 14;
    Test.assert(LinkLogic.parseSnapshot(snapshot, now) == null);
    forecast["horizon_min"] = 15;
    forecast["base_ms"] += 1;
    Test.assert(LinkLogic.parseSnapshot(snapshot, now) == null);
    Test.assertEqual(0, LinkLogic.forecastPoints(snapshot, now).size());
    forecast["base_ms"] -= 1;
    forecast["points"].add(forecast["points"][1]);
    Test.assert(LinkLogic.parseSnapshot(snapshot, now) == null);
    return true;
}

// W9 and W10: active, prompt deduplication, local ack, receipt, and safe suppression.
(:test)
function handlesAlarm(logger as Test.Logger) as Boolean {
    var now = 1760000120000l;
    var snapshot = fixture(now);
    Test.assert(AlarmLogic.shouldPrompt(snapshot, now, [], null));
    Test.assert(LinkLogic.activeAlarm(snapshot, now - 1) == null);
    Test.assert(LinkLogic.activeAlarm(snapshot, now + 480001) == null);
    var ack = AlarmLogic.queue(snapshot, now, []);
    Test.assertEqual("alarm_ack", ack["type"]);
    Test.assertEqual("sensor-1", ack["source"]);
    Test.assertEqual("a1", ack["alarm_id"]);
    Test.assertEqual(now, ack["t_ms"]);
    Test.assert(!AlarmLogic.shouldPrompt(snapshot, now, [], ack));
    Test.assert(!AlarmLogic.shouldPrompt(snapshot, now, [ack], null));
    Test.assert(AlarmLogic.queue(snapshot, now, [ack]) == null);
    Test.assertEqual(1, AlarmLogic.afterReceipts([ack], snapshot).size());

    snapshot["alarm"]["acknowledged"] = true;
    snapshot["ack_ids"] = ["a1"];
    Test.assertEqual(0, AlarmLogic.afterReceipts([ack], snapshot).size());
    Test.assert(!AlarmLogic.shouldPrompt(snapshot, now, [], null));
    snapshot["alarm"]["acknowledged"] = false;
    snapshot["alarm"]["id"] = "a2";
    Test.assert(AlarmLogic.shouldPrompt(snapshot, now, [], ack));
    snapshot["source_state"] = "demo";
    Test.assert(LinkLogic.activeAlarm(snapshot, now) == null);
    snapshot["source_state"] = "error";
    Test.assert(LinkLogic.activeAlarm(snapshot, now) == null);
    return true;
}

// W11–W13: label synthetic data, retain a scalar result, advertise real capabilities.
(:test)
function demoAndCapabilities(logger as Test.Logger) as Boolean {
    var now = 1760000120000l;
    var demo = DemoData.snapshot(now);
    Test.assert(LinkLogic.isDemo(demo));
    Test.assert(LinkLogic.parseSnapshot(demo, now) != null);
    Test.assert(LinkLogic.forecastPoints(demo, now).size() > 0);
    Test.assert(AlarmLogic.queue(demo, now, []) == null);

    var packet = fixture(now);
    packet["model_result"] = {"name" => "Change", "value" => -2, "unit" => "mg/dL"};
    Test.assertEqual(-2, LinkLogic.parseSnapshot(packet, now)["model_result"]["value"]);
    packet["model_result"]["value"] = "no";
    Test.assert(LinkLogic.parseSnapshot(packet, now) == null);

    var request = Outbound.request(["app", "glance"], ["push", "poll"], true);
    Test.assert(LinkLogic.envelope(request, "request"));
    var caps = request["capabilities"];
    Test.assertEqual(2048, caps["max_message_bytes"]);
    Test.assert(!caps["raw_ppg"]);
    Test.assert(!caps["buttons"]);
    Test.assertEqual("none", caps["heart_rate"]);
    Test.assertEqual("none", caps["beat_intervals"]);
    Test.assertEqual("none", caps["motion"]);
    Test.assert(caps["alarm_ack"]);
    Test.assert(!Outbound.request(["data_field"], ["push", "poll"], false)["capabilities"]["alarm_ack"]);
    return true;
}
