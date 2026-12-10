import Toybox.Lang;
import Toybox.Test;
import Toybox.WatchUi;

function acceptsVector(message) {
    return LinkLogic.parseSnapshot(message) != null || LinkLogic.envelope(message, "capability_request") ||
        WatchMessageRules.valid(message);
}

function checkVectors(vectors, accepted, logger) {
    var passed = true;
    for (var i = 0; i < vectors.size(); i += 1) {
        var entry = vectors[i];
        var message = WatchUi.loadResource(entry[1]);
        if (!(message instanceof Lang.Dictionary)) {
            logger.error(entry[0] + " did not load as a dictionary");
            passed = false;
        } else if (acceptsVector(message) != accepted) {
            logger.error(entry[0] + (accepted ? " was rejected" : " was accepted"));
            passed = false;
        }
    }
    return passed;
}

(:test)
function acceptsSharedValidVectors(logger as Test.Logger) as Boolean {
    return checkVectors(VectorCatalog.valid(), true, logger);
}

(:test)
function rejectsSharedInvalidVectors(logger as Test.Logger) as Boolean {
    return checkVectors(VectorCatalog.invalid(), false, logger);
}

(:test)
function replaysSharedStateVector(logger as Test.Logger) as Boolean {
    var steps = WatchUi.loadResource(Rez.JsonData.vector_state);
    if (!(steps instanceof Lang.Array) || steps.size() == 0) {
        logger.error("state.json did not load as a nonempty array");
        return false;
    }
    var state = {"inbox" => WatchState.emptyInbox(), "actions" => WatchState.emptyActions()};
    for (var i = 0; i < steps.size(); i += 1) {
        var step = steps[i];
        var context = "state.json step " + (i + 1).toString();
        var now = step["now_ms"];
        Test.assertMessage(now instanceof Lang.Long, context + " must load UTC milliseconds as Long");
        var message = step["message"];
        if (message != null) {
            Test.assertMessage(acceptsVector(message), context + " invalid message schema");
            if (message["type"].equals("snapshot")) {
                var next = WatchState.apply(message, WatchState.snapshotOf(state), state["inbox"], now);
                if (next != null) { state["inbox"] = next; }
            } else {
                Test.assertMessage(message["type"].equals("alarm_ack"), context + " unexpected action");
                Test.assertEqualMessage(now, message["t_ms"], context + " acknowledgement time");
                Test.assertEqualMessage(WatchState.snapshotOf(state)["source"], message["source"],
                    context + " acknowledgement source");
                var actions = WatchState.acknowledgeAlarm(state, message["alarm_id"], now, true);
                Test.assertMessage(actions != null, context + " acknowledgement was not queued");
                state["actions"] = actions;
            }
        }
        checkStateStep(state, step["expect"], now, context);
    }
    return true;
}

function checkStateStep(state, expect, now, context) {
    var snapshot = WatchState.snapshotOf(state);
    var shown = GlucoseLogic.shownReading(snapshot, now);
    var age = GlucoseLogic.ageMinutes(shown, now);
    var expectedAge = expect["age_min"];
    Test.assertMessage(expectedAge == null ? age == null : expectedAge.toLong() == age, context + " age");
    Test.assertEqualMessage(expect["stale"], GlucoseLogic.isStale(shown, now), context + " stale");
    Test.assertMessage(expect["shown_mgdl"] == (shown == null ? null : shown["mgdl"]), context + " reading");
    Test.assertEqualMessage(expect["forecast_points"], LinkLogic.forecastPoints(snapshot, now).size(),
        context + " visible forecast");
    var alarm = WatchState.currentAlarm(state, now);
    var expectedAlarm = expect["alarm_id"];
    Test.assertMessage(expectedAlarm == null ? alarm == null : alarm != null && expectedAlarm.equals(alarm["id"]),
        context + " alarm ID");
    var pending = WatchState.pendingAcks(state);
    var expectedPending = expect["pending_acks"];
    Test.assertEqualMessage(expectedPending.size(), pending.size(), context + " pending count");
    for (var i = 0; i < pending.size(); i += 1) {
        Test.assertEqualMessage(expectedPending[i], pending[i]["alarm_id"], context + " pending ID");
    }
}
