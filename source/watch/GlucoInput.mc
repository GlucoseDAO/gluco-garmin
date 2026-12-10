import Toybox.WatchUi;

class GlucoInput extends WatchUi.BehaviorDelegate {
    private var _app;

    function initialize(app) {
        BehaviorDelegate.initialize();
        _app = app;
    }

    function onSelect() as Boolean {
        var now = WatchState.nowMs();
        var snapshot = WatchState.demoEnabled() ? null : WatchState.snapshot();
        var alarm = LinkLogic.activeAlarm(snapshot, now);
        if (alarm != null && !AlarmLogic.isAcknowledged(alarm, snapshot["source"], _app.pendingAcks())) {
            _app.acknowledge();
            return true;
        }
        return onMenu();
    }

    function onMenu() as Boolean {
        var menu = new WatchUi.Menu2({:title => "Glucose"});
        if (WatchState.demoEnabled()) {
            menu.addItem(new WatchUi.MenuItem("Use phone data", null, :live, null));
        } else {
            menu.addItem(new WatchUi.MenuItem("Request update", null, :refresh, null));
            menu.addItem(new WatchUi.MenuItem("Start demo", null, :demo, null));
        }
        WatchUi.pushView(menu, new GlucoMenu(_app), WatchUi.SLIDE_UP);
        return true;
    }
}

class GlucoMenu extends WatchUi.Menu2InputDelegate {
    private var _app;

    function initialize(app) {
        Menu2InputDelegate.initialize();
        _app = app;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var action = item.getId();
        if (action == :demo || action == :live) {
            WatchState.write(WatchState.DEMO, action == :demo);
        }
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        if (action == :refresh) { _app.refresh(); }
    }
}
