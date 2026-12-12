import Toybox.Application;
import Toybox.Attention;
import Toybox.Background;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

(:background, :glance)
class GlucoApp extends Application.AppBase {
    private var _sender;
    private var _shown = false;
    private var _requestNeeded = true;
    private var _lastSend = 0l;
    private var _ackIndex = 0;
    // The background process may not use WatchUi; the system asks it, and only it, for the service.
    private var _background = false;

    function initialize() {
        AppBase.initialize();
    }

    function onAppInstall() as Void {
        Background.registerForPhoneAppMessageEvent();
    }

    function onAppUpdate() as Void {
        Background.registerForPhoneAppMessageEvent();
    }

    function getServiceDelegate() as [System.ServiceDelegate] {
        _background = true;
        return [new GlucoLinkService()];
    }

    function getGlanceView() as [WatchUi.GlanceView] or [WatchUi.GlanceView, WatchUi.GlanceViewDelegate] or Null {
        return [new GlucoGlance()];
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        Background.registerForPhoneAppMessageEvent();
        _sender = new LinkSender();
        return [new GlucoView(self), new GlucoInput(self)];
    }

    function onStop(state as Lang.Dictionary?) as Void {
        if (_sender != null) {
            Communications.registerForPhoneAppMessages(null);
        }
    }

    function onStorageChanged() as Void {
        // A glance may be redrawn by the system even without a foreground view.
        if (!_background) { WatchUi.requestUpdate(); }
    }

    function show() {
        _shown = true;
        _requestNeeded = true;
        _lastSend = 0l;
        Communications.registerForPhoneAppMessages(method(:onMessage));
        tick();
    }

    function hide() {
        _shown = false;
    }

    function onMessage(message as Communications.PhoneAppMessage) as Void {
        if (LinkLogic.envelope(message.data, "capability_request")) {
            _requestNeeded = true;
            _lastSend = 0l;
            tick();
        } else if (WatchState.receive(message.data, WatchState.FOREGROUND)) {
            tick();
        }
    }

    function tick() {
        WatchUi.requestUpdate();
        if (!_shown || WatchState.demoEnabled()) { return; }
        if (_sender.takeRequestFailure()) { _requestNeeded = true; }
        var now = WatchState.nowMs();
        var state = WatchState.load();
        var pending = WatchState.pendingAcks(state);
        var prompt = WatchState.takeAlarmPrompt(state, now);
        if (prompt != null) {
            if (WatchState.write(WatchState.ACTIONS, prompt) && (Attention has :vibrate)) {
                Attention.vibrate([new Attention.VibeProfile(80, 600)]);
            }
        } else if (pending.size() < state["actions"]["pending"].size()) {
            WatchState.write(WatchState.ACTIONS, {"pending" => pending, "prompted" => state["actions"]["prompted"]});
        }
        if (now >= _lastSend && now - _lastSend < 60000) { return; }
        if (_requestNeeded) {
            if (_sender.send(Outbound.request(["app", "glance"], ["push", "poll"], true))) {
                _requestNeeded = false;
                _lastSend = now;
            }
        } else if (pending.size() > 0) {
            var index = _ackIndex % pending.size();
            if (_sender.send(pending[index])) {
                _ackIndex = index + 1;
                _lastSend = now;
            }
        }
    }

    function acknowledge(id) {
        if (WatchState.demoEnabled()) { return; }
        var actions = WatchState.acknowledgeAlarm(WatchState.load(), id, WatchState.nowMs(), true);
        if (actions != null && WatchState.write(WatchState.ACTIONS, actions)) {
            _ackIndex = actions["pending"].size() - 1;
            _lastSend = 0l;
            tick();
        }
    }

    function refresh() {
        _requestNeeded = true;
        _lastSend = 0l;
        tick();
    }
}

(:background)
class GlucoLinkService extends System.ServiceDelegate {
    private var _sender;

    function initialize() {
        ServiceDelegate.initialize();
    }

    function onPhoneAppMessage(message as Communications.PhoneAppMessage) as Void {
        WatchState.receive(message.data, WatchState.BACKGROUND);
        // W10: an acknowledgement is retried until the phone confirms it, also while the app is closed.
        var ack = WatchState.demoEnabled() ? null : WatchState.retryAck(WatchState.load());
        if (ack != null) {
            _sender = new LinkSender();
            _sender.whenDone(method(:finish));
            if (_sender.send(ack)) { return; }
        }
        finish();
    }

    function finish() as Void {
        Background.exit(null);
    }
}
