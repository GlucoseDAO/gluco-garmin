import Toybox.Lang;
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
    Test.assert(!LinkLogic.parseSnapshot(packet).hasKey("extension"));
    Test.assert(LinkLogic.parseSnapshot("{\"v\":1}") == null);
    packet["v"] = 2;
    Test.assert(LinkLogic.parseSnapshot(packet) == null);
    packet["v"] = 1;
    packet["type"] = "heart_rate";
    Test.assert(LinkLogic.parseSnapshot(packet) == null);
    packet["type"] = "snapshot";
    packet["reading"]["trend"] = 10;
    Test.assert(LinkLogic.parseSnapshot(packet) == null);
    packet["reading"]["trend"] = 3;
    packet["reading"]["mgdl"] = 601;
    Test.assert(LinkLogic.parseSnapshot(packet) == null);
    packet["reading"]["mgdl"] = "126";
    Test.assert(LinkLogic.parseSnapshot(packet) == null);
    packet["reading"]["mgdl"] = 126;
    packet["sent_ms"] = now + 120001;
    Test.assert(LinkLogic.parseSnapshot(packet) != null);
    Test.assert(WatchState.apply(packet, null, WatchState.emptyInbox(), now) == null);
    packet["sent_ms"] = now + 120000;
    Test.assert(WatchState.apply(packet, null, WatchState.emptyInbox(), now) != null);
    packet["reading"]["mgdl"] = 126.0d;
    Test.assert(LinkLogic.parseSnapshot(packet) == null);
    packet["reading"]["mgdl"] = 126;
    packet["ack_ids"] = ["a1", "a1"];
    Test.assert(LinkLogic.parseSnapshot(packet) == null);
    packet["ack_ids"] = ["a1"];
    packet["source"] = "line\nbreak";
    Test.assert(LinkLogic.parseSnapshot(packet) == null);
    return true;
}

// W2 and W4: ordering, source switch, and same-source failure.
(:test)
function keepsLatestSourceState(logger as Test.Logger) as Boolean {
    var now = 1760000120000l;
    var first = fixture(now);
    first["settings"] = {"unit" => "mg/dL", "low_mgdl" => 85, "high_mgdl" => 170};
    first["model_result"] = {"name" => "Change", "value" => 2, "unit" => "mg/dL"};
    var inbox = WatchState.apply(first, null, WatchState.emptyInbox(), now);
    var good = inbox["snapshot"];
    Test.assert(WatchState.apply(first, good, inbox, now) == null);
    var last = {"v" => 1, "type" => "snapshot", "sent_ms" => now + 1,
        "source" => "sensor-1", "source_state" => "error"};
    var failed = WatchState.apply(last, good, inbox, now)["snapshot"];
    Test.assertEqual("Source error", GlucoseLogic.status(failed, now));
    Test.assertEqual(126, failed["reading"]["mgdl"]);
    Test.assert(failed["forecast"] == null);
    Test.assert(failed["alarm"] == null);
    Test.assert(failed["model_result"] == null);
    Test.assertEqual("mmol/L", LinkLogic.settingsOf(failed)["unit"]);
    Test.assertEqual(now + 1, LinkLogic.newest(failed, good)["sent_ms"]);
    Test.assertEqual(now + 1, LinkLogic.newest(good, failed)["sent_ms"]);
    last["reading"] = {"t_ms" => now - 121000, "mgdl" => 130, "trend" => 3};
    Test.assert(WatchState.apply(last, good, inbox, now) == null);
    last["source"] = "sensor-2";
    Test.assertEqual(130, WatchState.apply(last, good, inbox, now)["snapshot"]["reading"]["mgdl"]);
    last.remove("reading");
    last["source_state"] = "unavailable";
    var switched = WatchState.apply(last, good, inbox, now)["snapshot"];
    Test.assert(switched["reading"] == null);
    Test.assertEqual("Source unavailable", GlucoseLogic.status(switched, now));
    last["sent_ms"] = now;
    Test.assert(WatchState.apply(last, good, inbox, now) == null);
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
    Test.assertEqual("mg/dL", LinkLogic.settingsOf(LinkLogic.parseSnapshot(snapshot))["unit"]);
    snapshot["settings"]["low_mgdl"] = 160;
    Test.assert(LinkLogic.parseSnapshot(snapshot) == null);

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
    Test.assert(LinkLogic.parseSnapshot(snapshot) == null);
    forecast["horizon_min"] = 15;
    forecast["base_ms"] += 1;
    Test.assert(LinkLogic.parseSnapshot(snapshot) == null);
    Test.assertEqual(0, LinkLogic.forecastPoints(snapshot, now).size());
    forecast["base_ms"] -= 1;
    forecast["points"].add(forecast["points"][1]);
    Test.assert(LinkLogic.parseSnapshot(snapshot) == null);
    return true;
}

// W9 and W10: active, prompt deduplication, local ack, receipt, and safe suppression.
(:test)
function handlesAlarm(logger as Test.Logger) as Boolean {
    var now = 1760000120000l;
    var message = fixture(now);
    var state = {"inbox" => WatchState.emptyInbox(), "actions" => WatchState.emptyActions()};
    state["inbox"] = WatchState.apply(message, null, state["inbox"], now);
    Test.assert(WatchState.currentAlarm(state, now - 1) == null);
    Test.assert(WatchState.currentAlarm(state, now + 480001) == null);
    Test.assert(WatchState.acknowledgeAlarm(state, "different", now, true) == null);
    Test.assert(WatchState.acknowledgeAlarm(state, "a1", now, false) == null);
    state["actions"] = WatchState.takeAlarmPrompt(state, now);
    Test.assert(WatchState.takeAlarmPrompt(state, now) == null);
    state["actions"] = WatchState.acknowledgeAlarm(state, "a1", now, true);
    var ack = WatchState.pendingAcks(state)[0];
    Test.assertEqual("alarm_ack", ack["type"]);
    Test.assertEqual("sensor-1", ack["source"]);
    Test.assertEqual("a1", ack["alarm_id"]);
    Test.assertEqual(now, ack["t_ms"]);
    Test.assert(WatchState.currentAlarm(state, now)["acknowledged"]);
    Test.assert(WatchState.acknowledgeAlarm(state, "a1", now, true) == null);

    message["alarm"]["acknowledged"] = true;
    applyNextAlarmSnapshot(state, message, now);
    Test.assertEqual(1, WatchState.pendingAcks(state).size());
    Test.assert(WatchState.currentAlarm(state, now)["acknowledged"]);
    message["source"] = "sensor-2";
    message["alarm"]["acknowledged"] = false;
    message["alarm"]["id"] = "a2";
    message["ack_ids"] = ["a1"];
    applyNextAlarmSnapshot(state, message, now);
    Test.assertEqual(0, WatchState.pendingAcks(state).size());
    state["actions"] = WatchState.takeAlarmPrompt(state, now);
    message.remove("ack_ids");
    message["alarm"]["id"] = "a1";
    applyNextAlarmSnapshot(state, message, now);
    Test.assert(WatchState.currentAlarm(state, now)["acknowledged"]);
    Test.assert(WatchState.takeAlarmPrompt(state, now) == null);
    message["alarm"]["id"] = "a2";
    applyNextAlarmSnapshot(state, message, now);
    Test.assert(!WatchState.currentAlarm(state, now)["acknowledged"]);
    Test.assert(WatchState.takeAlarmPrompt(state, now) == null);

    message["alarm"]["acknowledged"] = true;
    applyNextAlarmSnapshot(state, message, now);
    message["alarm"]["acknowledged"] = false;
    applyNextAlarmSnapshot(state, message, now);
    Test.assert(WatchState.currentAlarm(state, now)["acknowledged"]);
    message["source_state"] = "demo";
    applyNextAlarmSnapshot(state, message, now);
    Test.assert(WatchState.currentAlarm(state, now) == null);
    message["source_state"] = "error";
    applyNextAlarmSnapshot(state, message, now);
    Test.assert(WatchState.currentAlarm(state, now) == null);
    return true;
}

function applyNextAlarmSnapshot(state, message, now) {
    var previous = WatchState.snapshotOf(state);
    message["sent_ms"] = previous["sent_ms"] + 1l;
    var next = WatchState.apply(message, previous, state["inbox"], now);
    Test.assert(next != null);
    state["inbox"] = next;
}

// W11–W13: label synthetic data, retain a scalar result, advertise real capabilities.
(:test)
function demoAndCapabilities(logger as Test.Logger) as Boolean {
    var now = 1760000120000l;
    var demo = DemoData.snapshot(now);
    Test.assert(LinkLogic.isDemo(demo));
    Test.assert(LinkLogic.parseSnapshot(demo) != null);
    Test.assert(LinkLogic.forecastPoints(demo, now).size() > 0);
    var state = {"inbox" => WatchState.recordSnapshot(WatchState.emptyInbox(), demo),
        "actions" => WatchState.emptyActions()};
    Test.assert(WatchState.takeAlarmPrompt(state, now) == null);

    var packet = fixture(now);
    packet["model_result"] = {"name" => "Change", "value" => -2, "unit" => "mg/dL"};
    Test.assertEqual(-2, LinkLogic.parseSnapshot(packet)["model_result"]["value"]);
    packet["model_result"]["value"] = "no";
    Test.assert(LinkLogic.parseSnapshot(packet) == null);

    var request = Outbound.request(["app", "glance"], ["push", "poll"], true);
    Test.assert(WatchMessageRules.valid(request));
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

(:test)
function acceptsInclusiveBounds(logger as Test.Logger) as Boolean {
    var base = 1760000000000l;
    var message = fixture(base + 120000l);
    message["sent_ms"] = 253402300799999l;
    message["reading"]["mgdl"] = 600;
    message["reading"]["trend"] = 9;
    message["settings"] = {"unit" => "mg/dL", "low_mgdl" => 20, "high_mgdl" => 600};
    message["model_result"] = {"name" => "Scale", "value" => -1000000000d, "unit" => "1"};
    message["ack_ids"] = ["a1", "a2", "a3", "a4", "a5", "a6", "a7", "a8"];
    var points = [{"t_ms" => base + 600000l, "mgdl" => 20}];
    for (var minute = 15; minute < 120; minute += 5) {
        points.add({"t_ms" => base + minute * 60000l, "mgdl" => 600});
    }
    points.add({"t_ms" => base + 119 * 60000l, "mgdl" => 600});
    points.add({"t_ms" => base + 120 * 60000l, "mgdl" => 600});
    message["forecast"]["horizon_min"] = 120;
    message["forecast"]["points"] = points;
    Test.assertEqual(24, points.size());
    Test.assert(LinkLogic.parseSnapshot(message) != null);
    message["forecast"]["points"][0]["t_ms"] = base;
    Test.assert(LinkLogic.parseSnapshot(message) == null);
    return true;
}

(:test)
function retainsBackgroundReceiptAfterNewerSnapshot(logger as Test.Logger) as Boolean {
    var now = 1760000120000l;
    var foreground = WatchState.apply(fixture(now), null, WatchState.emptyInbox(), now);
    var state = {"inbox" => foreground, "actions" => WatchState.emptyActions()};
    state["actions"] = WatchState.acknowledgeAlarm(state, "a1", now, true);

    var receipt = {"v" => 1, "type" => "snapshot", "sent_ms" => now + 1l, "source" => "sensor-2",
        "source_state" => "unavailable", "ack_ids" => ["a1"]};
    var background = WatchState.apply(receipt, foreground["snapshot"], WatchState.emptyInbox(), now);
    receipt.remove("ack_ids");
    receipt["sent_ms"] = now + 2l;
    background = WatchState.apply(receipt, background["snapshot"], background, now);

    // Simulate reopening after both background snapshots were persisted.
    state["inbox"] = {"snapshot" => LinkLogic.newest(foreground["snapshot"], background["snapshot"]),
        "alarms" => WatchState.mergeAlarmHistory(foreground["alarms"], background["alarms"])};
    Test.assertEqual(now + 2l, WatchState.snapshotOf(state)["sent_ms"]);
    Test.assertEqual(0, WatchState.pendingAcks(state).size());
    return true;
}

// RM5: alarm text steps down to what fits a round screen's line instead of running past the bezel.
(:test)
function fitsAlarmLabels(logger as Test.Logger) as Boolean {
    Test.assertEqual(1, AlarmLogic.labels(null).size());
    var alarm = {"id" => "a1", "kind" => "falling_low", "level" => "urgent", "acknowledged" => true};
    var labels = AlarmLogic.labels(alarm);
    Test.assertEqual("Urgent: Falling low (Acknowledged)", labels[0]);
    Test.assertEqual("Urgent Falling low (Ack)", labels[1]);
    Test.assertEqual("Falling low (Ack)", labels[2]);
    alarm["acknowledged"] = false;
    alarm["kind"] = "high";
    Test.assertEqual("High!", AlarmLogic.labels(alarm)[2]);
    Test.assert(labels[0].length() > labels[1].length() && labels[1].length() > labels[2].length());
    // RM10 (W9): a two-row glance or field shows the compact label, else the marker.
    alarm["level"] = "warning";
    var compact = AlarmLogic.compactLabels(alarm);
    Test.assertEqual(2, compact.size());
    Test.assertEqual("Warning: High", compact[0]);
    Test.assertEqual("High!", compact[1]);
    Test.assertEqual("No alarm", AlarmLogic.compactLabels(null)[0]);
    Test.assertEqual(GlucoseLogic.ORANGE, AlarmLogic.color(alarm));
    alarm["level"] = "urgent";
    Test.assertEqual(GlucoseLogic.RED, AlarmLogic.color(alarm));

    Test.assertEqual(260, GlucoseDisplay.lineWidth(260, 260, 205, 20, false));
    // Through the middle: the whole diameter less the 10 % margin, less the text's own height.
    Test.assertEqual(233, GlucoseDisplay.lineWidth(260, 260, 130, 10, true));
    // Row 328 of a 416 px screen, 30 px text: 2 * sqrt(208^2 - 135^2) * 0.9 = 284.8, truncated.
    Test.assertEqual(284, GlucoseDisplay.lineWidth(416, 416, 328, 30, true));
    Test.assertEqual(0, GlucoseDisplay.lineWidth(260, 260, 255, 20, true));
    return true;
}

// RM5: a data field's lines keep clear of a round bezel, wherever the layout puts the field.
(:test)
function fitsFieldLines(logger as Test.Logger) as Boolean {
    Test.assertEqual(0, GlucoseDisplay.fieldOrigin(260, 82, true, false));
    Test.assertEqual(178, GlucoseDisplay.fieldOrigin(260, 82, false, true));
    Test.assertEqual(84, GlucoseDisplay.fieldOrigin(260, 92, false, false));
    Test.assertEqual(0, GlucoseDisplay.fieldOrigin(260, 260, true, true));
    // Full screen on fenix7: the middle row keeps the field's own margin; the top row is narrower.
    Test.assertEqual(208, GlucoseDisplay.fieldLineWidth(260, 260, 0, 0, 260, 130, 26, true));
    Test.assertEqual(157, GlucoseDisplay.fieldLineWidth(260, 260, 0, 0, 260, 43, 26, true));
    // The top field of fenix7's three-field layout: its first row touches the bezel, its middle does not.
    Test.assertEqual(0, GlucoseDisplay.fieldLineWidth(260, 260, 0, 0, 260, 13, 26, true));
    Test.assertEqual(153, GlucoseDisplay.fieldLineWidth(260, 260, 0, 0, 260, 41, 26, true));
    // The lower-left quarter of fr265: limited by the bezel on its left.
    Test.assertEqual(114, GlucoseDisplay.fieldLineWidth(416, 416, 0, 209, 206, 103, 30, true));
    Test.assertEqual(208, GlucoseDisplay.fieldLineWidth(260, 260, 0, 0, 260, 13, 26, false));
    return true;
}

// RM9: alarm IDs, prompts and pending acks stay bounded; the IDs the phone still lists are kept.
(:test)
function boundsAlarmState(logger as Test.Logger) as Boolean {
    var now = 1760000120000l;
    var message = fixture(now);
    message.remove("alarm");
    var inbox = WatchState.emptyInbox();
    var previous = null;
    for (var batch = 0; batch < 3; batch += 1) {
        var ids = [];
        for (var i = 0; i < 8; i += 1) { ids.add("r" + (batch * 8 + i)); }
        message["ack_ids"] = ids;
        message["sent_ms"] = now + batch;
        inbox = WatchState.apply(message, previous, inbox, now);
        previous = inbox["snapshot"];
    }
    Test.assertEqual(16, inbox["alarms"].size());
    Test.assert(!inbox["alarms"].hasKey("r7"));
    Test.assert(inbox["alarms"].hasKey("r8") && inbox["alarms"].hasKey("r23"));
    // Listed again, the oldest receipts are the newest and outlive the batch after them.
    message["ack_ids"] = ["r8", "r9"];
    message["sent_ms"] = now + 3;
    inbox = WatchState.apply(message, previous, inbox, now);
    message["ack_ids"] = ["n0", "n1"];
    message["sent_ms"] = now + 4;
    inbox = WatchState.apply(message, inbox["snapshot"], inbox, now);
    Test.assert(inbox["alarms"].hasKey("r8") && inbox["alarms"].hasKey("r9") && inbox["alarms"].hasKey("n1"));
    // Two of r10 to r15, the oldest stamps left, gave way; ties fall in any order.
    var left = 0;
    for (var i = 10; i < 16; i += 1) { if (inbox["alarms"].hasKey("r" + i)) { left += 1; } }
    Test.assertEqual(4, left);

    // Entries stored before RM9 are bare Booleans: still read, and pruned first.
    var legacy = {"old" => true, "local" => false};
    var merged = WatchState.mergeAlarmHistory(legacy, inbox["alarms"]);
    Test.assertEqual(16, merged.size());
    Test.assert(!merged.hasKey("old") && !merged.hasKey("local"));
    Test.assert(WatchState.confirmed(true) && !WatchState.confirmed(false) && !WatchState.confirmed(null));
    merged = WatchState.mergeAlarmHistory({"a" => false}, {"a" => [true, 5l]});
    Test.assert(WatchState.confirmed(merged["a"]));
    merged = WatchState.mergeAlarmHistory({"a" => [true, 5l]}, {"a" => [false, 9l]});
    Test.assertEqual(5l, WatchState.stamp(merged["a"]));

    var prompted = {"legacy" => true};
    for (var i = 0; i < 20; i += 1) { prompted["p" + i] = now + i; }
    prompted = WatchState.pruned(prompted, WatchState.ALARM_IDS);
    Test.assertEqual(16, prompted.size());
    Test.assert(!prompted.hasKey("legacy") && !prompted.hasKey("p3") && prompted.hasKey("p4"));

    var state = {"inbox" => WatchState.apply(fixture(now), null, WatchState.emptyInbox(), now),
        "actions" => WatchState.emptyActions()};
    for (var i = 0; i < 8; i += 1) {
        state["actions"]["pending"].add({"v" => 1, "type" => "alarm_ack", "source" => "sensor-1",
            "alarm_id" => "old" + i, "t_ms" => now - 1000 + i});
    }
    var actions = WatchState.acknowledgeAlarm(state, "a1", now, true);
    Test.assertEqual(8, actions["pending"].size());
    Test.assertEqual("old1", actions["pending"][0]["alarm_id"]);
    Test.assertEqual("a1", actions["pending"][7]["alarm_id"]);
    return true;
}

// RM8: the background service resends a pending ack per snapshot, each in turn, until a receipt clears it.
(:test)
function retriesAckWhileClosed(logger as Test.Logger) as Boolean {
    var now = 1760000120000l;
    var message = fixture(now);
    var state = {"inbox" => WatchState.apply(message, null, WatchState.emptyInbox(), now),
        "actions" => WatchState.emptyActions()};
    Test.assert(WatchState.retryAck(state) == null);
    state["actions"] = WatchState.acknowledgeAlarm(state, "a1", now, true);
    Test.assertEqual("a1", WatchState.retryAck(state)["alarm_id"]);
    state["actions"]["pending"].add({"v" => 1, "type" => "alarm_ack", "source" => "sensor-1",
        "alarm_id" => "a0", "t_ms" => now});
    var seen = {};
    for (var i = 0; i < 2; i += 1) {
        applyNextAlarmSnapshot(state, message, now);
        seen[WatchState.retryAck(state)["alarm_id"]] = true;
    }
    Test.assert(seen.hasKey("a0") && seen.hasKey("a1"));
    message["ack_ids"] = ["a0", "a1"];
    applyNextAlarmSnapshot(state, message, now);
    Test.assert(WatchState.retryAck(state) == null);
    return true;
}

// RM12 (W10): IDs are per pairing and a new phone numbers from a1 again. What the watch remembers of an ID
// holds near that ID's own time only, so the old phone's a1 neither silences nor acknowledges the new one's.
(:test)
function newPhoneReusesAlarmIds(logger as Test.Logger) as Boolean {
    var now = 1760000120000l;
    var message = fixture(now);
    var state = {"inbox" => WatchState.apply(message, null, WatchState.emptyInbox(), now),
        "actions" => WatchState.emptyActions()};
    state["actions"] = WatchState.takeAlarmPrompt(state, now);
    state["actions"] = WatchState.acknowledgeAlarm(state, "a1", now, true);
    state["actions"]["pending"].add({"v" => 1, "type" => "alarm_ack", "source" => "sensor-1",
        "alarm_id" => "a2", "t_ms" => now});
    message["ack_ids"] = ["a1"];
    applyNextAlarmSnapshot(state, message, now);

    // The same pairing, an hour on: the episode's newer reading keeps its ID, still acknowledged.
    var later = now + 3600000l;
    var same = fixture(later);
    same["ack_ids"] = ["a1"];
    state["inbox"] = WatchState.apply(same, WatchState.snapshotOf(state), state["inbox"], later);
    Test.assert(WatchState.currentAlarm(state, later)["acknowledged"]);
    Test.assertEqual(1, WatchState.pendingAcks(state).size());

    // A new phone a day on: its a1 is a new alarm, prompted again; the old a2 ack is not resent to it.
    var day = now + 86400000l;
    state["inbox"] = WatchState.apply(fixture(day), WatchState.snapshotOf(state), state["inbox"], day);
    Test.assert(!WatchState.currentAlarm(state, day)["acknowledged"]);
    Test.assert(WatchState.takeAlarmPrompt(state, day) != null);
    Test.assertEqual(0, WatchState.pendingAcks(state).size());
    Test.assert(WatchState.retryAck(state) == null);
    Test.assert(WatchState.acknowledgeAlarm(state, "a1", day, true) != null);
    return true;
}

// RM11 (W4, W11): demo only when chosen; a fresh install has no saved choice and waits for the phone.
(:test)
function demoOnlyWhenChosen(logger as Test.Logger) as Boolean {
    Test.assert(!WatchState.demoFrom(null));
    Test.assert(!WatchState.demoFrom(false));
    Test.assert(WatchState.demoFrom(true));
    return true;
}
