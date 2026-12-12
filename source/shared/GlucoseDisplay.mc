import Toybox.Graphics;
import Toybox.Math;

(:glance)
module GlucoseDisplay {
    function ink(dc, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
    }

    function clear(dc) {
        dc.setColor(GlucoseLogic.WHITE, GlucoseLogic.BLACK);
        dc.clear();
    }

    function centered(dc, x, y, font, text, color) {
        ink(dc, color);
        dc.drawText(x, y, font, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function shortStatus(snapshot, now) {
        var status = GlucoseLogic.status(snapshot, now);
        if (status.equals("Stale") && snapshot != null) {
            if (snapshot["source_state"].equals("error")) { return "Stale / error"; }
            if (snapshot["source_state"].equals("unavailable")) { return "Stale / no source"; }
        }
        return status;
    }

    function ageStatus(snapshot, now) {
        var status = shortStatus(snapshot, now);
        var reading = GlucoseLogic.shownReading(snapshot, now);
        if (reading == null) { return status; }
        var age = GlucoseLogic.ageLabel(reading, now);
        return status.length() == 0 ? age : age + " - " + status;
    }

    function arrowHead(dc, x, y, dx, dy) {
        var sideX = -dy / 2;
        var sideY = dx / 2;
        dc.drawLine(x, y, x - dx + sideX, y - dy + sideY);
        dc.drawLine(x, y, x - dx - sideX, y - dy - sideY);
    }

    // Built-in fonts can omit Unicode arrows. Draw them from the trend code.
    function trend(dc, x, y, span, code, color) {
        if (code == 0) { return; }
        if (code >= 8) {
            centered(dc, x, y, Graphics.FONT_XTINY, GlucoseLogic.trendArrow(code), color);
            return;
        }
        ink(dc, color);
        var dx = (code >= 3 && code <= 5) ? span / 2 : 0;
        var dy = code < 4 ? -span / 2 : (code > 4 ? span / 2 : 0);
        if (code == 1 || code == 7) {
            shaft(dc, x - span / 5, y, dx, dy);
            shaft(dc, x + span / 5, y, dx, dy);
        } else {
            shaft(dc, x, y, dx, dy);
        }
    }

    function shaft(dc, x, y, dx, dy) {
        dc.drawLine(x - dx, y - dy, x + dx, y + dy);
        arrowHead(dc, x + dx, y + dy, dx * 2 / 3, dy * 2 / 3);
    }

    function dashed(dc, fromX, fromY, toX, toY) {
        for (var i = 0; i < 6; i += 2) {
            dc.drawLine(fromX + (toX - fromX) * i / 6, fromY + (toY - fromY) * i / 6,
                fromX + (toX - fromX) * (i + 1) / 6, fromY + (toY - fromY) * (i + 1) / 6);
        }
    }

    function graph(dc, snapshot, now, x, y, width, height, showTarget) {
        var points = LinkLogic.forecastPoints(snapshot, now);
        if (points.size() == 0) { return false; }
        var settings = LinkLogic.settingsOf(snapshot);
        var reading = snapshot["reading"];
        var forecast = snapshot["forecast"];
        var firstValue = reading["mgdl"];
        var minValue = firstValue;
        var maxValue = firstValue;
        if (showTarget) {
            if (settings["low_mgdl"] < minValue) { minValue = settings["low_mgdl"]; }
            if (settings["high_mgdl"] > maxValue) { maxValue = settings["high_mgdl"]; }
        }
        for (var i = 0; i < points.size(); i += 1) {
            var value = points[i]["mgdl"];
            if (value < minValue) { minValue = value; }
            if (value > maxValue) { maxValue = value; }
        }
        minValue -= 5;
        maxValue += 5;
        var scale = height.toFloat() / (maxValue - minValue);
        var bottom = y + height;
        var lastX = x;
        var lastY = bottom - (firstValue - minValue) * scale;
        ink(dc, GlucoseLogic.GREY);
        if (showTarget) {
            // Dotted target lines across the graph; a 5-pixel tick was invisible at 260 px.
            var low = bottom - (settings["low_mgdl"] - minValue) * scale;
            var high = bottom - (settings["high_mgdl"] - minValue) * scale;
            for (var tx = x; tx <= x + width; tx += 6) {
                dc.drawPoint(tx, low);
                dc.drawPoint(tx, high);
            }
        }
        dc.setPenWidth(2);
        var horizonMs = (forecast["horizon_min"] * 60000).toFloat();
        for (var i = 0; i < points.size(); i += 1) {
            var px = x + width * (points[i]["t_ms"] - reading["t_ms"]).toFloat() / horizonMs;
            var py = bottom - (points[i]["mgdl"] - minValue) * scale;
            dashed(dc, lastX, lastY, px, py);
            dc.fillCircle(px, py, 2);
            lastX = px;
            lastY = py;
        }
        dc.setPenWidth(1);
        // The base reading, in its own colour, where the forecast starts.
        ink(dc, GlucoseLogic.readingColor(reading, now));
        dc.fillCircle(x, bottom - (firstValue - minValue) * scale, 3);
        return true;
    }

    // Width a text line of the given height can use at screen row y, inside a round screen of the given
    // diameter, with 5 % kept clear at each end. On a rectangular screen it is the whole width.
    function lineWidth(screenWidth, screenHeight, y, textHeight, round) {
        if (!round) { return screenWidth; }
        var radius = (screenWidth < screenHeight ? screenWidth : screenHeight) / 2.0;
        var dy = (y - screenHeight / 2.0).abs() + textHeight / 2.0;
        if (dy >= radius) { return 0; }
        return (2 * Math.sqrt(radius * radius - dy * dy) * 0.9).toNumber();
    }

    // Width a text line centred in a data field can use. The field is fw wide at (fx, fy) on the screen and
    // the line is at row y inside it. A margin of a tenth of the field is kept at its inner edges; on a
    // round screen the line also stays 5 % inside the bezel on whichever side is nearer.
    function fieldLineWidth(screenWidth, screenHeight, fx, fy, fw, y, textHeight, round) {
        var inner = fw * 4 / 5;
        if (!round) { return inner; }
        var radius = (screenWidth < screenHeight ? screenWidth : screenHeight) / 2.0;
        var dy = (fy + y - screenHeight / 2.0).abs() + textHeight / 2.0;
        if (dy >= radius) { return 0; }
        var half = Math.sqrt(radius * radius - dy * dy) * 0.95;
        var centre = fx + fw / 2.0 - screenWidth / 2.0;
        var room = half - centre.abs();
        if (room <= 0) { return 0; }
        var width = (2 * room).toNumber();
        return width < inner ? width : inner;
    }

    // Where a data field sits on the screen, from the edges of the screen it touches.
    function fieldOrigin(screen, size, nearStart, nearEnd) {
        if (nearStart && !nearEnd) { return 0; }
        if (nearEnd && !nearStart) { return screen - size; }
        return (screen - size) / 2;
    }

    // The first text that fits maxWidth, else the last (the shortest).
    function fitted(dc, font, texts, maxWidth) {
        for (var i = 0; i < texts.size(); i++) {
            if (dc.getTextWidthInPixels(texts[i], font) <= maxWidth) { return texts[i]; }
        }
        return texts[texts.size() - 1];
    }
}
