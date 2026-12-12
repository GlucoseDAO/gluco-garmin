import Toybox.Communications;

module Outbound {
    function request(screens, delivery, ack) {
        return {"v" => LinkLogic.VERSION, "type" => "request", "horizon_min" => 30,
            "capabilities" => {
                "raw_ppg" => false, "heart_rate" => "none", "beat_intervals" => "none",
                "motion" => "none", "max_message_bytes" => LinkLogic.MAX_MESSAGE_BYTES,
                "screens" => screens, "delivery" => delivery, "alarm_ack" => ack,
                "buttons" => false
            }};
    }
}

(:background)
class LinkSender extends Communications.ConnectionListener {
    private var _busy = false;
    private var _done = null;
    private var _requestInFlight = false;
    private var _requestFailed = false;

    function initialize() {
        ConnectionListener.initialize();
    }

    function send(data) {
        if (_busy || !WatchMessageRules.valid(data)) {
            return false;
        }
        try {
            _busy = true;
            _requestInFlight = data["type"].equals("request");
            Communications.transmit(data, null, self);
            return true;
        } catch (error) {
            _busy = false;
            return false;
        }
    }

    // Called once the send in flight has completed or failed.
    function whenDone(callback) {
        _done = callback;
    }

    function onComplete() as Void {
        _busy = false;
        if (_done != null) { _done.invoke(); }
    }

    function onError() as Void {
        _requestFailed = _requestFailed || _requestInFlight;
        _busy = false;
        if (_done != null) { _done.invoke(); }
    }

    function takeRequestFailure() {
        var failed = _requestFailed;
        _requestFailed = false;
        return failed;
    }
}
