(:glance)
module DemoData {
    function snapshot(now) {
        var time = now - (now % 300000) - 120000;
        return {"v" => LinkLogic.VERSION, "type" => "snapshot", "sent_ms" => now,
            "source" => "local-demo", "source_state" => "demo",
            "reading" => {"t_ms" => time, "mgdl" => 126, "trend" => 3},
            "forecast" => {"base_ms" => time, "horizon_min" => 20, "model" => "demo",
                "points" => [
                    {"t_ms" => time + 300000, "mgdl" => 132},
                    {"t_ms" => time + 600000, "mgdl" => 139},
                    {"t_ms" => time + 900000, "mgdl" => 144},
                    {"t_ms" => time + 1200000, "mgdl" => 146}
                ]
            }};
    }
}
