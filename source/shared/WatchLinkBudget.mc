module WatchLinkBudget {
    function fits(compactJson, senderMax, receiverMax) {
        var bytes = compactJson.toUtf8Array().size();
        return bytes <= senderMax && bytes <= receiverMax;
    }

    // The sender supplies the same compact JSON encoder it uses to measure its messages.
    function trim(snapshot, senderMax, receiverMax, encode) {
        if (fits(encode.invoke(snapshot), senderMax, receiverMax)) { return snapshot; }
        var candidate = LinkLogic.copy(snapshot);
        var forecast = snapshot["forecast"];
        if (forecast != null) {
            var shorter = LinkLogic.copy(forecast);
            var points = forecast["points"];
            candidate["forecast"] = shorter;
            for (var count = points.size() - 1; count >= 1; count -= 1) {
                shorter["points"] = points.slice(0, count);
                if (fits(encode.invoke(candidate), senderMax, receiverMax)) { return candidate; }
            }
        }
        if (candidate.hasKey("model_result")) {
            candidate.remove("model_result");
            if (fits(encode.invoke(candidate), senderMax, receiverMax)) { return candidate; }
        }
        if (candidate.hasKey("forecast")) {
            candidate.remove("forecast");
            if (fits(encode.invoke(candidate), senderMax, receiverMax)) { return candidate; }
        }
        return null;
    }
}
