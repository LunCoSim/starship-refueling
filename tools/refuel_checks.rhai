// Shared by the verification cases in sim/scripts/tests: read a model, and judge it against requirements/refueling.sysml.
const REQUIREMENTS = #{
    arrivalPropellant: ["RF-013", "LeftInOrbit"],
    softContact: ["RF-001", "ContactWithinLimits"],
    latched: ["RF-002", "HeldTogether"],
    shortestPulse: ["RF-003", "PulseLongEnough"],
    hardContactRefused: ["RF-004", "NoFailedChecks"],
    propellantKept: ["RF-005", "MassBalance"],
    liquidSettled: ["RF-006", "SettledFirst"],
    delivered: ["RF-007", "LoadArrived"],
    tankerCount: ["RF-008", "SameCount"],
    tankersPlausible: ["RF-009", "PublishedRange"],
    reachesMoon: ["RF-010", "ApogeeAtMoon"],
    rocketEquation: ["RF-011", "SameSpeedChange"],
    budgetHolds: ["RF-012", "BurnInBudget"]
};

fn dependencies(path) {
    let ids = [find_path(path)];
    #{ modelica_entities: ids, entity_reads: ids, entity_writes: [], query_reads: ["ReadPorts", "AnalyzeSysml", "ReadActiveTwinContract"],
       required_inputs: [#{ owner: "sysml.twin-analysis", identity: twin_source_identity() }] }
}

/// Outputs `names` of the model at `path`, or `()` until it reports all of them.
fn read(path, names) {
    let values = #{}; let record = query("ReadPorts", #{ api_id: find_path(path), port_names: names });
    if record == () || record.ports == () { return (); }
    for port in record.ports { values[port.name] = port.value; }
    for n in names { if values[n] == () { return (); } }
    values
}

fn source() { let s = sysml_requirements::source(); if s.ok != true { throw(s.error); } s }

fn check(verification, name, values) {
    let r = global::REQUIREMENTS[name];
    sysml_requirements::constraint_check(r[0], "refueling", "Refueling::" + name, "Refueling::" + verification, "Refueling::" + r[1], values, "derived", 0.0)
}

fn report(source, checks, title, channel) {
    let result = sysml_requirements::evaluate(source, checks);
    if result.non_pass_results == () { result.non_pass_results = []; }
    report_structured_verdict(result, title, channel);
}
