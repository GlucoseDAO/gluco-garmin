import Toybox.Graphics;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

class GlucoView extends WatchUi.View {
    private var _app;
    private var _timer;
    private var _rendered = false;

    function initialize(app) {
        View.initialize();
        _app = app;
        _timer = new Timer.Timer();
    }

    function onShow() as Void {
        _app.show();
        _timer.start(method(:refresh), 5000, true);
    }

    function onHide() as Void {
        _timer.stop();
        _app.hide();
    }

    function refresh() as Void {
        _app.tick();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var now = WatchState.nowMs();
        var state = WatchState.demoEnabled() ? null : WatchState.load();
        var snapshot = state == null ? DemoData.snapshot(now) : WatchState.snapshotOf(state);
        var reading = GlucoseLogic.shownReading(snapshot, now);
        GlucoseDisplay.clear(dc);
        if (!_rendered) {
            _rendered = true;
            System.println("Gluco Garmin display ready");
        }
        var width = dc.getWidth();
        var height = dc.getHeight();
        var center = width / 2;
        var demo = LinkLogic.isDemo(snapshot);
        GlucoseDisplay.centered(dc, center, height * 16 / 100, Graphics.FONT_SMALL,
            demo ? "Glucose / Demo" : "Glucose", GlucoseLogic.WHITE);
        if (reading == null) {
            GlucoseDisplay.centered(dc, center, height * 44 / 100, Graphics.FONT_SMALL,
                GlucoseLogic.status(snapshot, now), GlucoseLogic.GREY);
            // The menu holds the demo; say so where a fresh install first shows nothing.
            var hintY = height * 62 / 100;
            var hintFont = Graphics.FONT_XTINY;
            var round = System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_ROUND;
            GlucoseDisplay.centered(dc, center, hintY, hintFont, GlucoseDisplay.fitted(dc, hintFont,
                ["Select: demo or update", "Select: menu"], GlucoseDisplay.lineWidth(width, height, hintY,
                dc.getFontHeight(hintFont), round)), GlucoseLogic.GREY);
            return;
        }

        var unit = LinkLogic.settingsOf(snapshot)["unit"];
        var value = GlucoseLogic.formatValue(reading["mgdl"], unit);
        var color = GlucoseLogic.readingColor(reading, now);
        var valueFont = Graphics.FONT_LARGE;
        var arrowOffset = reading["trend"] == 0 ? 0 : width / 18;
        GlucoseDisplay.centered(dc, center - arrowOffset, height * 31 / 100, valueFont, value, color);
        GlucoseDisplay.trend(dc, center + dc.getTextWidthInPixels(value, valueFont) / 2,
            height * 31 / 100, width / 13, reading["trend"], color);
        GlucoseDisplay.centered(dc, center, height * 42 / 100, Graphics.FONT_SMALL,
            unit + " / " + GlucoseDisplay.ageStatus(snapshot, now), GlucoseLogic.GREY);

        var plotted = GlucoseDisplay.graph(dc, snapshot, now, width / 7, height * 50 / 100,
            width * 5 / 7, height * 16 / 100, true);
        GlucoseDisplay.centered(dc, center, height * 70 / 100, Graphics.FONT_XTINY,
            plotted ? "Forecast +" + snapshot["forecast"]["horizon_min"].toString() + " min" :
                "No forecast", GlucoseLogic.GREY);
        var alarm = state == null ? null : WatchState.currentAlarm(state, now);
        var small = Graphics.FONT_XTINY;
        var smallHeight = dc.getFontHeight(small);
        var round = System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_ROUND;
        var alarmY = height * 79 / 100;
        GlucoseDisplay.centered(dc, center, alarmY, small,
            GlucoseDisplay.fitted(dc, small, AlarmLogic.labels(alarm),
                GlucoseDisplay.lineWidth(width, height, alarmY, smallHeight, round)),
            alarm == null ? GlucoseLogic.GREY :
                (alarm["level"].equals("urgent") ? GlucoseLogic.RED : GlucoseLogic.ORANGE));
        if (alarm != null && !alarm["acknowledged"]) {
            var hintY = height * 87 / 100;
            GlucoseDisplay.centered(dc, center, hintY, small,
                GlucoseDisplay.fitted(dc, small, ["Select to acknowledge", "Select: ack"],
                    GlucoseDisplay.lineWidth(width, height, hintY, smallHeight, round)),
                GlucoseLogic.WHITE);
        }
    }
}

(:glance)
class GlucoGlance extends WatchUi.GlanceView {
    function initialize() {
        GlanceView.initialize();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var now = WatchState.nowMs();
        var state = WatchState.demoEnabled() ? null : WatchState.load();
        var snapshot = state == null ? DemoData.snapshot(now) : WatchState.snapshotOf(state);
        var reading = GlucoseLogic.shownReading(snapshot, now);
        GlucoseDisplay.clear(dc);
        var width = dc.getWidth();
        var height = dc.getHeight();
        var font = Graphics.FONT_XTINY;
        if (reading == null) {
            GlucoseDisplay.centered(dc, width / 2, height / 2, font,
                GlucoseLogic.status(snapshot, now), GlucoseLogic.GREY);
            return;
        }

        var unit = LinkLogic.settingsOf(snapshot)["unit"];
        var value = GlucoseLogic.formatValue(reading["mgdl"], unit) + " " + unit;
        var age = GlucoseDisplay.ageStatus(snapshot, now);
        var demo = LinkLogic.isDemo(snapshot);
        if (demo) { age += " / Demo"; }
        var fontHeight = dc.getFontHeight(font);
        var valueWidth = dc.getTextWidthInPixels(value, font);
        var arrowWidth = reading["trend"] == 0 ? 0 : 14;
        var metricWidth = valueWidth + arrowWidth;
        if (height < fontHeight * 2 || width < metricWidth + 4 ||
            width < dc.getTextWidthInPixels(age, font) + 4) {
            GlucoseDisplay.centered(dc, width / 2, height / 2, font, age, GlucoseLogic.GREY);
            return;
        }

        var alarm = state == null ? null : WatchState.currentAlarm(state, now);
        var alarmLabel = AlarmLogic.label(alarm, true);
        var threeRows = height >= fontHeight * 3;
        var graphWidth = width / 4;
        var canPlot = threeRows &&
            dc.getTextWidthInPixels(age, font) + 8 < width - graphWidth &&
            dc.getTextWidthInPixels(alarmLabel, font) + 8 < width - graphWidth &&
            metricWidth + 8 < width - graphWidth;
        var columnWidth = canPlot ? width - graphWidth : width;
        var color = GlucoseLogic.readingColor(reading, now);
        GlucoseDisplay.centered(dc, (columnWidth - arrowWidth) / 2,
            threeRows ? height / 6 : height / 4, font, value, color);
        GlucoseDisplay.trend(dc, (columnWidth + valueWidth) / 2,
            threeRows ? height / 6 : height / 4, 10, reading["trend"], color);
        GlucoseDisplay.centered(dc, columnWidth / 2,
            threeRows ? height / 2 : height * 3 / 4, font, age, GlucoseLogic.GREY);
        if (threeRows) {
            GlucoseDisplay.centered(dc, columnWidth / 2, height * 5 / 6, font, alarmLabel,
                alarm == null ? GlucoseLogic.GREY :
                    (alarm["level"].equals("urgent") ? GlucoseLogic.RED : GlucoseLogic.ORANGE));
        }
        if (canPlot) {
            GlucoseDisplay.graph(dc, snapshot, now, columnWidth + 2, height / 4,
                graphWidth - 7, height / 2, false);
        }
    }
}
