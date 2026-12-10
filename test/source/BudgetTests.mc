import Toybox.Lang;
import Toybox.Test;

// The budget fixture uses only printable ASCII strings without quotes or backslashes,
// integers, booleans, arrays and dictionaries.
module BudgetFixture {
    function encode(value) {
        if (value instanceof Lang.Dictionary) {
            var objectText = "{";
            var keys = value.keys();
            for (var i = 0; i < keys.size(); i += 1) {
                if (i > 0) { objectText += ","; }
                objectText += encode(keys[i]) + ":" + encode(value[keys[i]]);
            }
            return objectText + "}";
        }
        if (value instanceof Lang.Array) {
            var arrayText = "[";
            for (var i = 0; i < value.size(); i += 1) {
                if (i > 0) { arrayText += ","; }
                arrayText += encode(value[i]);
            }
            return arrayText + "]";
        }
        if (value instanceof Lang.String) { return "\"" + value + "\""; }
        if (value instanceof Lang.Boolean) { return value ? "true" : "false"; }
        return value.toString();
    }
}

(:test)
function trimsToBothLogicalBudgets(logger as Test.Logger) as Boolean {
    Test.assert(WatchLinkBudget.fits("é", 2, 20));
    Test.assert(!WatchLinkBudget.fits("é", 20, 1));
    Test.assert(!WatchLinkBudget.fits("é", 1, 20));
    var snapshot = fixture(1760000120000l);
    var points = snapshot["forecast"]["points"];
    points[0]["mgdl"] = 130;
    points.add({"t_ms" => snapshot["reading"]["t_ms"] + 1000000l, "mgdl" => 150});
    snapshot["forecast"]["horizon_min"] = 20;
    snapshot["model_result"] = {"name" => "Change", "value" => 2, "unit" => "mg/dL"};
    snapshot["ack_ids"] = ["a0"];
    var encode = new Lang.Method(BudgetFixture, :encode);
    var fullSize = BudgetFixture.encode(snapshot).length();
    Test.assert(WatchLinkBudget.trim(snapshot, fullSize, fullSize, encode) == snapshot);

    var expected = LinkLogic.copy(snapshot);
    expected["forecast"] = LinkLogic.copy(snapshot["forecast"]);
    expected["forecast"]["points"] = points.slice(0, 2);
    var budget = BudgetFixture.encode(expected).length();
    var trimmed = WatchLinkBudget.trim(snapshot, fullSize, budget, encode);
    Test.assertEqual(2, trimmed["forecast"]["points"].size());
    Test.assert(trimmed["model_result"] != null);
    expected["forecast"]["points"] = points.slice(0, 1);
    budget = BudgetFixture.encode(expected).length();
    trimmed = WatchLinkBudget.trim(snapshot, budget, fullSize, encode);
    Test.assertEqual(1, trimmed["forecast"]["points"].size());
    Test.assertEqual(points[0]["t_ms"], trimmed["forecast"]["points"][0]["t_ms"]);
    Test.assert(trimmed["model_result"] != null);

    expected.remove("model_result");
    budget = BudgetFixture.encode(expected).length();
    trimmed = WatchLinkBudget.trim(snapshot, fullSize, budget, encode);
    Test.assertEqual(1, trimmed["forecast"]["points"].size());
    Test.assert(!trimmed.hasKey("model_result"));
    expected.remove("forecast");
    budget = BudgetFixture.encode(expected).length();
    trimmed = WatchLinkBudget.trim(snapshot, fullSize, budget, encode);
    Test.assert(!trimmed.hasKey("forecast"));
    Test.assertEqual(126, trimmed["reading"]["mgdl"]);
    Test.assertEqual("a1", trimmed["alarm"]["id"]);
    Test.assertEqual("a0", trimmed["ack_ids"][0]);
    Test.assert(WatchLinkBudget.trim(snapshot, budget - 1, fullSize, encode) == null);
    Test.assertEqual(3, snapshot["forecast"]["points"].size());
    Test.assert(snapshot.hasKey("model_result"));
    return true;
}
