import Toybox.Activity;
import Toybox.Application;
import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class GlucoFieldApp extends Application.AppBase {
    private var _sender;
    private var _requestNeeded = true;
    private var _nextAttempt = 0l;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        _sender = new LinkSender();
        Communications.registerForPhoneAppMessages(method(:onMessage));
        return [new GlucoField(self)];
    }

    function onStop(state as Lang.Dictionary?) as Void {
        Communications.registerForPhoneAppMessages(null);
    }

    function onMessage(message as Communications.PhoneAppMessage) as Void {
        if (LinkLogic.envelope(message.data, "capability_request")) {
            _requestNeeded = true;
            _nextAttempt = 0l;
        } else {
            WatchState.receive(message.data, WatchState.FOREGROUND);
        }
    }

    function tick() {
        var now = WatchState.nowMs();
        if (_sender.takeRequestFailure()) { _requestNeeded = true; }
        if (_requestNeeded && now >= _nextAttempt) {
            _nextAttempt = now + 60000;
            _requestNeeded = !_sender.send(Outbound.request(["data_field"], ["push", "poll"], false));
        }
    }
}

class GlucoField extends WatchUi.DataField {
    private var _app;
    private var _state;
    private var _nextRead = 0l;

    function initialize(app) {
        DataField.initialize();
        _app = app;
        _state = WatchState.load();
    }

    function compute(info as Activity.Info) as Void {
        _app.tick();
        var now = WatchState.nowMs();
        if (now >= _nextRead || now < _nextRead - 5000) {
            _state = WatchState.load();
            _nextRead = now + 5000;
        }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var now = WatchState.nowMs();
        var snapshot = WatchState.snapshotOf(_state);
        var reading = GlucoseLogic.shownReading(snapshot, now);
        var width = dc.getWidth();
        var height = dc.getHeight();
        var font = Graphics.FONT_XTINY;
        var fontHeight = dc.getFontHeight(font);
        GlucoseDisplay.clear(dc);
        if (reading == null) {
            GlucoseDisplay.centered(dc, width / 2, height / 2, font,
                GlucoseLogic.status(snapshot, now), GlucoseLogic.GREY);
            return;
        }

        var unit = LinkLogic.settingsOf(snapshot)["unit"];
        var metric = GlucoseLogic.formatValue(reading["mgdl"], unit) + " " + unit;
        var age = GlucoseDisplay.ageStatus(snapshot, now);
        if (LinkLogic.isDemo(snapshot)) { age = "Demo / " + age; }
        var arrowWidth = reading["trend"] == 0 ? 0 : 14;
        var metricWidth = dc.getTextWidthInPixels(metric, font);
        // Keep a margin in round activity layouts, including small fields.
        var maxWidth = width * 4 / 5;
        if (height < fontHeight * 2 || metricWidth + arrowWidth > maxWidth ||
            dc.getTextWidthInPixels(age, font) > maxWidth) {
            var status = GlucoseLogic.status(snapshot, now);
            GlucoseDisplay.centered(dc, width / 2, height / 2, font,
                status.length() == 0 ? (LinkLogic.isDemo(snapshot) ? "Demo" : "Glucose") : status,
                GlucoseLogic.GREY);
            return;
        }
        var threeRows = height >= fontHeight * 3;
        var y = threeRows ? height / 6 : height / 4;
        var color = GlucoseLogic.readingColor(reading, now);
        GlucoseDisplay.centered(dc, (width - arrowWidth) / 2, y, font, metric, color);
        GlucoseDisplay.trend(dc, (width + metricWidth) / 2, y, 10, reading["trend"], color);
        GlucoseDisplay.centered(dc, width / 2, threeRows ? height / 2 : height * 3 / 4, font,
            age, GlucoseLogic.GREY);
        var alarm = WatchState.currentAlarm(_state, now);
        if (threeRows && alarm != null) {
            GlucoseDisplay.centered(dc, width / 2, height * 5 / 6, font,
                AlarmLogic.label(alarm, true),
                alarm["level"].equals("urgent") ? GlucoseLogic.RED : GlucoseLogic.ORANGE);
        }
    }
}
