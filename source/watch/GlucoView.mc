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
        // W6 (RM13): the unit beside the value, on its baseline, then the trend; centred as one group.
        var valueFont = Graphics.FONT_LARGE;
        var unitFont = Graphics.FONT_XTINY;
        var valueY = height * 31 / 100;
        var gap = width / 40;
        var span = width / 13;
        var valueWidth = dc.getTextWidthInPixels(value, valueFont);
        var unitWidth = dc.getTextWidthInPixels(unit, unitFont);
        // An arrow reaches span / 2 + span / 5 either side of its centre (a double arrow's two shafts).
        var arrowWidth = reading["trend"] == 0 ? 0 : gap + span * 7 / 5;
        var left = center - (valueWidth + gap + unitWidth + arrowWidth) / 2;
        GlucoseDisplay.centered(dc, left + valueWidth / 2, valueY, valueFont, value, color);
        var unitY = valueY + dc.getFontHeight(valueFont) / 2 - Graphics.getFontDescent(valueFont) -
            dc.getFontHeight(unitFont) / 2 + Graphics.getFontDescent(unitFont);
        var unitLeft = left + valueWidth + gap;
        GlucoseDisplay.centered(dc, unitLeft + unitWidth / 2, unitY, unitFont, unit, GlucoseLogic.GREY);
        GlucoseDisplay.trend(dc, unitLeft + unitWidth + gap + span * 7 / 10, valueY, span, reading["trend"], color);
        GlucoseDisplay.centered(dc, center, height * 42 / 100, Graphics.FONT_SMALL,
            GlucoseDisplay.ageStatus(snapshot, now), GlucoseLogic.GREY);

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
        if (threeRows) {
            GlucoseDisplay.centered(dc, columnWidth / 2, height / 2, font, age, GlucoseLogic.GREY);
            GlucoseDisplay.centered(dc, columnWidth / 2, height * 5 / 6, font, alarmLabel, AlarmLogic.color(alarm));
        } else if (alarm != null) {
            // W9 (RM10): two rows show a current alarm in the age's place; a current alarm's reading is fresh.
            GlucoseDisplay.centered(dc, columnWidth / 2, height * 3 / 4, font,
                GlucoseDisplay.fitted(dc, font, AlarmLogic.compactLabels(alarm), columnWidth - 4),
                AlarmLogic.color(alarm));
        } else {
            GlucoseDisplay.centered(dc, columnWidth / 2, height * 3 / 4, font, age, GlucoseLogic.GREY);
        }
        if (canPlot) {
            GlucoseDisplay.graph(dc, snapshot, now, columnWidth + 2, height / 4,
                graphWidth - 7, height / 2, false);
        }
    }
}
