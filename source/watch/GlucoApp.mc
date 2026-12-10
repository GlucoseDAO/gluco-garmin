import Toybox.Application;
import Toybox.Attention;
import Toybox.Background;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

(:background, :glance)
class GlucoApp extends Application.AppBase {
    const PENDING_ACKS = "alarms.pending.v1";
    const LAST_PROMPT = "alarms.lastPrompt.v1";

    private var _sender;
    private var _shown = false;
    private var _requestNeeded = true;
    private var _lastSend = 0l;
    private var _ackIndex = 0;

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
        return [new GlucoLinkService()];
    }

    function getGlanceView() as [WatchUi.GlanceView] {
        return [new GlucoGlance()];
    }

    function getInitialView() as [WatchUi.Views, WatchUi.InputDelegates] {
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
        WatchUi.requestUpdate();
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
        var snapshot = WatchState.snapshot();
        var pending = pendingAcks();
        var remaining = AlarmLogic.afterReceipts(pending, snapshot);
        if (remaining.size() < pending.size() && WatchState.write(PENDING_ACKS, remaining)) {
            pending = remaining;
        }
        var lastPrompt = WatchState.read(LAST_PROMPT);
        if (AlarmLogic.shouldPrompt(snapshot, now, pending, lastPrompt)) {
            var prompt = {"source" => snapshot["source"], "alarm_id" => snapshot["alarm"]["id"]};
            if (WatchState.write(LAST_PROMPT, prompt) && (Attention has :vibrate)) {
                Attention.vibrate([new Attention.VibeProfile(80, 600)]);
            }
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

    function pendingAcks() {
        var pending = WatchState.read(PENDING_ACKS);
        return pending == null ? [] : pending;
    }

    function acknowledge() {
        if (WatchState.demoEnabled()) { return; }
        var pending = pendingAcks();
        var ack = AlarmLogic.queue(WatchState.snapshot(), WatchState.nowMs(), pending);
        if (ack != null) {
            pending.add(ack);
            if (WatchState.write(PENDING_ACKS, pending)) {
                _ackIndex = pending.size() - 1;
                _lastSend = 0l;
                tick();
            }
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
    function initialize() {
        ServiceDelegate.initialize();
    }

    function onPhoneAppMessage(message as Communications.PhoneAppMessage) as Void {
        WatchState.receive(message.data, WatchState.BACKGROUND);
        Background.exit(null);
    }
}
