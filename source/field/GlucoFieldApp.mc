import Toybox.Activity;
import Toybox.Application;
import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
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
        var value = GlucoseLogic.formatValue(reading["mgdl"], unit);
        var metric = value + " " + unit;
        var age = GlucoseDisplay.ageStatus(snapshot, now);
        if (LinkLogic.isDemo(snapshot)) { age = "Demo / " + age; }
        var arrowWidth = reading["trend"] == 0 ? 0 : 14;
        var color = GlucoseLogic.readingColor(reading, now);
        var threeRows = height >= fontHeight * 3;
        var y = threeRows ? height / 6 : height / 4;
        var ageY = threeRows ? height / 2 : height * 3 / 4;
        var metricWidth = dc.getTextWidthInPixels(metric, font);
        if (height < fontHeight * 2 || metricWidth + arrowWidth > rowWidth(dc, y, fontHeight) ||
            dc.getTextWidthInPixels(age, font) > rowWidth(dc, ageY, fontHeight)) {
            // One line: the value alone when it fits, else the status.
            var middle = height / 2;
            var valueWidth = dc.getTextWidthInPixels(value, font);
            var room = rowWidth(dc, middle, fontHeight);
            if (valueWidth + arrowWidth <= room) {
                // W9 (RM10): a current alarm's marker follows the value where it fits.
                var alarm = WatchState.currentAlarm(_state, now);
                var marker = alarm == null ? "" : " " + AlarmLogic.labels(alarm)[2];
                var markerWidth = dc.getTextWidthInPixels(marker, font);
                if (valueWidth + arrowWidth + markerWidth > room) { marker = ""; markerWidth = 0; }
                var left = (width - valueWidth - arrowWidth - markerWidth) / 2;
                GlucoseDisplay.centered(dc, left + valueWidth / 2, middle, font, value, color);
                GlucoseDisplay.trend(dc, left + valueWidth, middle, 10, reading["trend"], color);
                if (markerWidth > 0) {
                    GlucoseDisplay.centered(dc, left + valueWidth + arrowWidth + markerWidth / 2, middle, font,
                        marker, AlarmLogic.color(alarm));
                }
                return;
            }
            var status = GlucoseLogic.status(snapshot, now);
            GlucoseDisplay.centered(dc, width / 2, middle, font,
                status.length() == 0 ? (LinkLogic.isDemo(snapshot) ? "Demo" : "Glucose") : status,
                GlucoseLogic.GREY);
            return;
        }
        GlucoseDisplay.centered(dc, (width - arrowWidth) / 2, y, font, metric, color);
        GlucoseDisplay.trend(dc, (width + metricWidth) / 2, y, 10, reading["trend"], color);
        var alarm = WatchState.currentAlarm(_state, now);
        var compact = alarm == null ? null : AlarmLogic.compactLabels(alarm);
        var alarmY = height * 5 / 6;
        var alarmRoom = threeRows ? rowWidth(dc, alarmY, fontHeight) : 0;
        if (alarm != null &&
            dc.getTextWidthInPixels(compact[compact.size() - 1], font) > alarmRoom) {
            // W9 (RM10): with no third row, or one the bezel cuts too short for the marker (the bottom
            // quarters of a four-field layout), a current alarm takes the age's place; its reading is fresh.
            GlucoseDisplay.centered(dc, width / 2, ageY, font,
                GlucoseDisplay.fitted(dc, font, compact, rowWidth(dc, ageY, fontHeight)), AlarmLogic.color(alarm));
            return;
        }
        GlucoseDisplay.centered(dc, width / 2, ageY, font, age, GlucoseLogic.GREY);
        if (alarm != null) {
            GlucoseDisplay.centered(dc, width / 2, alarmY, font, GlucoseDisplay.fitted(dc, font, compact, alarmRoom),
                AlarmLogic.color(alarm));
        }
    }

    // Width a line at row y of this field can use. On a round screen the field is placed by the edges
    // the bezel covers (its obscurity flags), and the line keeps clear of the bezel.
    private function rowWidth(dc, y, textHeight) {
        var settings = System.getDeviceSettings();
        var flags = getObscurityFlags();
        var fw = dc.getWidth();
        var fh = dc.getHeight();
        var fx = GlucoseDisplay.fieldOrigin(settings.screenWidth, fw,
            (flags & OBSCURE_LEFT) != 0, (flags & OBSCURE_RIGHT) != 0);
        var fy = GlucoseDisplay.fieldOrigin(settings.screenHeight, fh,
            (flags & OBSCURE_TOP) != 0, (flags & OBSCURE_BOTTOM) != 0);
        return GlucoseDisplay.fieldLineWidth(settings.screenWidth, settings.screenHeight, fx, fy, fw, y,
            textHeight, settings.screenShape == System.SCREEN_SHAPE_ROUND);
    }
}
