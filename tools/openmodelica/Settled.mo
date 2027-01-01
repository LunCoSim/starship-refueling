model Settled "Transfer.mo with the liquid of the two tanks that give, wired as tools/build_scenes.py wires them"
  parameter Real pace = 1;
  parameter Real load_kg = 100000, from_start_kg = 101000, to_start_kg = 600000;
  Transfer process(pace=pace, load_kg=load_kg, from_start_kg=from_start_kg, to_start_kg=to_start_kg, covered_lox=pre(lox_ready), covered_ch4=pre(ch4_ready));
  LunCo.Storage.TankLiquid lox(pace=pace, radius_m=4.32, height_m=18.2, stir_start_mps=0.03, mass_kg=process.from_lox_kg, accel_y=process.push_mps2, flow_kgs=process.from_lox_kgs);
  LunCo.Storage.TankLiquid ch4(pace=pace, radius_m=4.32, height_m=13.0, density=424, surface_tension=0.0137, stir_start_mps=0.03, mass_kg=process.from_ch4_kg, accel_y=process.push_mps2, flow_kgs=process.from_ch4_kgs);
  discrete Real lox_ready(start = 0, fixed = true), ch4_ready(start = 0, fixed = true);
  discrete output Real opened_s(start = 0, fixed = true) "When the valves open", settled(start = 0, fixed = true) "Share that lies at the outlet then";
equation
  // The scene hands these over once in each step.
  when sample(0.1, 0.1) then
    lox_ready = lox.covered;
    ch4_ready = ch4.covered;
  end when;
  when process.opening > 0.01 then
    opened_s = process.clock_s;
    settled = min(lox.lower, ch4.lower);
  end when;
end Settled;
